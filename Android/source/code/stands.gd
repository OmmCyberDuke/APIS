extends Node3D
const Stream=preload("instance_data.gd")
# A patch switches only its mesh. Every plant, seed head and root stays in the
# MultiMesh at every magnification, including the widest aerial views.
class Patch:
	var node:MultiMeshInstance3D
	var forms:Array
	var center:Vector3
	var radius:float
	var near_silhouette:float
	var mid_silhouette:float
	var shadow_range:float
	var coalesced:=false
	var last:=2
	var shade:=false
	# Source data are stored on the CPU at initial upload. No GPU readback
	# while flying through the field or during a camera change.
	var source:=PackedFloat32Array()
	var heads:=PackedVector3Array()
	var selected:=PackedInt32Array()
	var chosen:=PackedInt32Array()
	var atlas=null
	# Dense tufts are promoted per stem, not per 2 m plot. Both buffers
	# are allocated at startup. Sizing stays constant when the lens moves.
	var half_extent:Vector3
	var dense:MultiMeshInstance3D
	var roots:PackedVector3Array
	var height_span:PackedFloat32Array
	var widths:PackedFloat32Array
	var whole:PackedByteArray
	var full_count:=0
	var split_count:=0
	func split_init(other:MultiMeshInstance3D,buf:PackedFloat32Array,envelope:AABB):
		dense=other
		dense.visible=false
		dense.multimesh.visible_instance_count=0
		dense.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		source=buf
		var amount=buf.size()/16
		roots.resize(amount)
		height_span.resize(amount)
		widths.resize(amount)
		whole.resize(amount)
		var r=maxf(maxf(absf(envelope.position.x),absf(envelope.end.x)),maxf(absf(envelope.position.z),absf(envelope.end.z)))
		for j in amount:
			var k=j*16
			roots[j]=Vector3(buf[k+3],buf[k+7],buf[k+11])
			height_span[j]=maxf(.1,envelope.end.y*buf[k+5])
			widths[j]=sqrt(buf[k]*buf[k]+buf[k+8]*buf[k+8])*r+1.42
	func split_near(eye:Vector3,slope:float):
		var changed=false
		var count:=0
		var threshold=near_silhouette*1.17/maxf(.13,slope)
		for j in roots.size():
			var v=roots[j]-eye
			v.y+=clampf(-v.y,.0,height_span[j])
			var mark=whole[j]
			var edge=threshold*(1.189 if mark else 1.)+widths[j]
			var close=int(v.length_squared()<edge*edge)
			if close!=mark:
				changed=true
				whole[j]=close
			count+=close
		if not changed:return
		full_count=count
		if count==0 or count==roots.size():
			unsplit()
			return
		var head=PackedFloat32Array()
		var base=PackedFloat32Array()
		head.resize(source.size())
		base.resize(source.size())
		var i0=0
		var i1=0
		for j in roots.size():
			var k=j*16
			if whole[j]:
				for c in 16:head[i0+c]=source[k+c]
				i0+=16
			else:
				for c in 16:base[i1+c]=source[k+c]
				i1+=16
		split_count=count
		Stream.send(dense.multimesh,head)
		Stream.send(node.multimesh,base)
		dense.multimesh.visible_instance_count=count
		node.multimesh.visible_instance_count=roots.size()-count
		dense.visible=true
	func unsplit():
		if not split_count:return
		split_count=0
		dense.visible=false
		Stream.send(node.multimesh,source)
		node.multimesh.visible_instance_count=-1
		dense.multimesh.visible_instance_count=0
	func prepare(buf:PackedFloat32Array,height:float,details):
		atlas=details
		source=buf
		heads.resize(source.size()/16)
		for j in heads.size():
			var k=j*16
			heads[j]=Vector3(buf[k+3],buf[k+7]+height*buf[k+5],buf[k+11])
	func discover(eye:Vector3,slope:float,look:Vector3,wide:float):
		for j in heads.size():
			var delta=heads[j]-eye
			var d2=delta.length_squared()
			if d2>25600.:continue
			var forward=delta.dot(look)
			if forward<-.4:continue
			var z=sqrt(d2)
			var score=z*slope
			var gate=10.9 if j in selected else 8.93
			if score>gate*1.12 or forward+7.<z*wide:continue
			var off=delta.cross(look).length()
			# Give the flower under the lens priority even on the lowest
			# foliage tier, while keeping the same per-species draw budget.
			score*=lerpf(.90,1.,smoothstep(.38,1.52,off))
			if score>gate:continue
			if off>maxf(.0,forward)*slope*2.14+9.1:continue
			atlas.next.append([score+off*.62,self,j])
	func install():
		if selected==chosen:return
		selected=chosen.duplicate()
		var mm:MultiMesh=node.multimesh
		if selected.is_empty():
			Stream.send(mm,source)
			mm.visible_instance_count=-1
			node.visible=not coalesced
			return
		var tmp=source.duplicate()
		var last_index=heads.size()-1
		for pos in selected:
			while last_index in selected:last_index-=1
			if pos>=last_index:continue
			for c in 16:tmp[pos*16+c]=source[last_index*16+c]
			last_index-=1
		Stream.send(mm,tmp)
		mm.visible_instance_count=heads.size()-selected.size()
		node.visible=not coalesced and mm.visible_instance_count>0
	func refresh(eye:Vector3,slope:float,look:Vector3,wide:float):
		var ray=center-eye
		var forward=ray.dot(look)
		var chord=ray.length()
		# A bounding sphere includes the sky and much of adjacent fields.
		# Measure the minimum distance to the actual swaying envelope.
		var dist=(ray.abs()-half_extent).max(Vector3.ZERO).length()
		var span=dist*slope
		if forward<chord*wide-radius:
			span=maxf(span,dist*.776)
		var upper=near_silhouette
		if dense!=null:upper*=1.24
		var next=0 if span<upper*(1.195 if last==0 or split_count>0 else 1.) else (1 if span<mid_silhouette*(1.166 if last<2 else 1.) else 2)
		if dense!=null:
			if next==0:
				split_near(eye,slope)
				if full_count<roots.size():next=1
			elif full_count:
				whole.fill(0)
				full_count=0
				unsplit()
		if last!=next:
			last=next
			node.multimesh.mesh=forms[next]
		if atlas!=null and next==0 and span<12.5 and dist<160.:
			discover(eye,slope,look,wide)
		var shadow=dist<shadow_range*(1.1 if shade else 1.)
		if shade!=shadow:
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if dense!=null:dense.cast_shadow=node.cast_shadow
			shade=shadow

class Inflorescences:
	var m:MultiMeshInstance3D
	var next=[]
	var previous:Array=[]
	var visible_count:=0
	var total:=0
	const SLOTS=8
	func init(node:MultiMeshInstance3D):
		m=node
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		m.multimesh.visible_instance_count=0
		m.multimesh.custom_aabb=AABB(Vector3(-2350,-283,-2350),Vector3(4700,632,4700))
		m.hide()
	func more_central(a,b):return a[0]<b[0]
	func finish(quality:int):
		var count=mini(next.size(),[1,2,4][quality])
		next.sort_custom(more_central)
		if previous.is_empty() and count==0:return
		var touched=[]
		var current=[]
		for old in previous:
			if not old[0] in touched:
				old[0].chosen.clear()
				touched.append(old[0])
		for j in count:
			var cell=next[j][1]
			var index=next[j][2]
			if not cell in touched:
				cell.chosen.clear()
				touched.append(cell)
			cell.chosen.append(index)
			current.append([cell,index])
		next.clear()
		if previous==current:return
		previous=current
		var buffer=PackedFloat32Array()
		for info in current:
			var lo=16*info[1]
			buffer.append_array(info[0].source.slice(lo,lo+16))
		for cell in touched:cell.install()
		if count>0:
			buffer.resize(SLOTS*16)
			Stream.send(m.multimesh,buffer)
		m.multimesh.visible_instance_count=count
		m.visible=count>0
		visible_count=count
	func detach():
		previous.clear()
		next.clear()

# Beyond every detail and shadow boundary, submit neighboring garden plots
# as a single MultiMesh. Its floats, tint, wind phase and geometry match
# the far tier exactly. Use individual plots again before any can upgrade.
class District:
	var plots:Array[Patch]=[]
	var cover:MultiMeshInstance3D
	var center:Vector3
	var half_extent:Vector3
	var packed:=false
	var far_limit:float
	var shade_limit:float
	func init(node:MultiMeshInstance3D):
		cover=node
		var aabb=plots[0].node.multimesh.custom_aabb
		var joined=PackedFloat32Array()
		for plot in plots:
			aabb=aabb.merge(plot.node.multimesh.custom_aabb)
			joined.append_array(plot.source)
		Stream.send(cover.multimesh,joined)
		cover.multimesh.custom_aabb=aabb
		cover.extra_cull_margin=plots[0].node.extra_cull_margin
		center=aabb.get_center()
		half_extent=aabb.size*.5
		far_limit=plots[0].mid_silhouette*1.186
		shade_limit=plots[0].shadow_range*1.119
		cover.visible=false
	func refresh(eye:Vector3,slope:float,look:Vector3,wide:float):
		var hit=((eye-center).abs()-half_extent).max(Vector3.ZERO).length()
		var combine=cover!=null and hit>maxf(far_limit/slope,shade_limit)*(1. if packed else 1.16)
		if packed and combine:return
		if combine!=packed:
			packed=combine
			cover.visible=combine
			for plot in plots:
				plot.coalesced=combine
				plot.node.visible=not combine and plot.node.multimesh.visible_instance_count!=0
				if plot.dense!=null:plot.dense.visible=not combine and plot.split_count>0
		if not combine:
			for plot in plots:plot.refresh(eye,slope,look,wide)
var districts:Array[District]=[]
var macros:Array[Inflorescences]=[]
const SPECIES=[["len",48.6],["kerep",27.7],["varfu",58.3],["cickafark",54.4],["kigyoszisz",62.8],
	["katang",64.8],["malva",58.3],["imola",56.8],["lednek",43.8],["okorfark",71.3],["pipiter",48.9],["mecsvirag",59.7],["baltacim",57.4]]
func _exit_tree():
	for patch in regions:patch.atlas=null
	for m in macros:m.detach()

var regions:Array[Patch]=[]
var geo
var totals:Dictionary={}
var prev=Vector3.INF
var prev_lens=-2.
var prev_dir=Vector3.ZERO
var quality:=2
func populate(label:String,data:String,mat:Material,cell:float,near:float,middle:float,shade:float,height:=.0):
	var shapes=[geo.shape(label+"0"),geo.shape(label+"1"),geo.shape(label+"2")]
	var envelope:AABB=shapes[0].get_aabb()
	for part in shapes:envelope=envelope.merge(part.get_aabb())
	var amount:=0
	var tiles={}
	var atlas:Inflorescences
	if height>0.:
		atlas=Inflorescences.new()
		atlas.init(geo.batch(self,label+"macro",mat,Inflorescences.SLOTS,true))
		macros.append(atlas)
	for model in geo.sectors(self,label+"2",mat,data,false,cell*1.64,5.):
		var patch=Patch.new()
		patch.forms=shapes
		var buf:PackedFloat32Array=model.get_meta("stems")
		model.remove_meta("stems")
		if atlas:
			patch.prepare(buf,height,atlas)
			atlas.total+=patch.heads.size()
		patch.node=model
		# A MultiMesh may not have computed bounds until first submission.
		# Get the union of all three forms from the authored transforms.
		var bounds:=AABB()
		for k in range(0,buf.size(),16):
			var t=Transform3D(Vector3(buf[k],0.,buf[k+8]),Vector3(0.,buf[k+5],0.),Vector3(buf[k+2],0.,buf[k+10]),Vector3(buf[k+3],buf[k+7],buf[k+11]))
			var box:AABB=t*envelope
			bounds=box if k==0 else bounds.merge(box)
		bounds=bounds.grow(5.1)
		model.multimesh.custom_aabb=bounds
		if not atlas:
			var other=geo.batch(self,label+"0",mat,buf.size()/16,false)
			other.multimesh.custom_aabb=bounds
			other.extra_cull_margin=model.extra_cull_margin
			patch.split_init(other,buf,envelope)
		patch.half_extent=bounds.size*.5
		patch.center=bounds.get_center()
		patch.radius=bounds.size.length()*.5
		patch.near_silhouette=near
		patch.mid_silhouette=middle
		patch.shadow_range=shade*.525
		var index=Vector2i(floori(patch.center.x/1276.),floori(patch.center.z/1276.))
		if not tiles.has(index):tiles[index]=District.new()
		tiles[index].plots.append(patch)
		regions.append(patch)
		amount+=model.multimesh.instance_count
	for tile:District in tiles.values():
		if tile.plots.size()>1:
			var visits=0
			for patch in tile.plots:visits+=patch.source.size()/16
			tile.init(geo.batch(self,label+"2",mat,visits,false))
		else:
			tile.center=tile.plots[0].center
			tile.half_extent=tile.plots[0].half_extent
		districts.append(tile)
	totals[data]=amount

func build(source):
	geo=source
	name="A kaszáló"
	var mat=geo.material("rushes",{"blade":"grass_medium_02_diffuse_2k.jpg","veins":"grass_medium_02_nor_gl_2k.jpg","broad":"weed_plant_02_diffuse_2k.jpg","broad_n":"weed_plant_02_nor_gl_2k.jpg"})
	for cfg in [
		["rush0",193.,24.1,127.,154.],["rush1",208.,23.,119.,145.],
		["awn",215.,14.,136.,121.],["dock",216.,18.7,92.,142.],
		["sorrel",238.,16.,78.,124.],["graze",136.,24.,109.,122.]]:
		var label="grassland_"+("rush1" if cfg[0]=="graze" else cfg[0])
		populate(label,"grassland_"+cfg[0],mat,cfg[1],cfg[2],cfg[3],cfg[4])
	var petals=geo.material("botany")
	for row in SPECIES:
		var id="botany_"+row[0]
		populate(id,id,petals,246.,16.6,89.,149.,row[1])
func refresh(eye:Vector3,fov:float,look:Vector3):
	var lens=tan(deg_to_rad(fov*.5))
	var threshold=.733 if lens<.421 else 1.65
	if absf(lens-prev_lens)<.004 and eye.distance_squared_to(prev)<threshold*threshold and prev_dir.dot(look)>.994:return
	prev=eye
	prev_dir=look
	prev_lens=lens
	var h=lens*get_viewport().get_visible_rect().size.aspect()
	var wide=.87/sqrt(1.+h*h+lens*lens)
	var slope=maxf(.137,lens)*[2.15,1.76,1.49][quality]
	for tile in districts:tile.refresh(eye,slope,look,wide)
	for atlas in macros:atlas.finish(quality)
