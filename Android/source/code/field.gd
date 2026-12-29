extends RefCounted
const Stream=preload("instance_data.gd")
# Projected distances are evaluated at the flower head. A shaft rising half
# a metre above its roots otherwise loses too much detail from ground level.
# Within each cell, upload only the transforms that have changed tier.
const FORMS={
	"cornflower":[54.4,6.8,29.3],
	"clover":[33.7,6.27,22.6],
	"umbel":[61.6,8.36,44.1],
	"mist":[48.2,5.15,30.4],
	"daisy":[37.6,11.9,37.3],
	"sage":[44.95,8.15,59.7],
	"poppy":[46.35,8.4,41.9],
	"buttercup":[33.2,7.06,22.16],
	"drop":[41.87,5.48,25.61]
}

class Cell:
	var nodes:Array[MultiMeshInstance3D]=[]
	var points:=PackedVector3Array()
	var inv:=PackedFloat32Array()
	var marks:=PackedByteArray()
	var stems:Array[PackedFloat32Array]=[]
	var full:float
	var mid:float
	var center:Vector3
	var range_sq:float
	var distant:=false
	var atlas_bounds:=AABB()
	var lowest:=0.
	var hi:=0.
	var volumes:Array=[]

	func decode(info:Array):
		points=info[0]
		inv=info[1]
		atlas_bounds=info[2]
		hi=info[3]
		volumes=info[4]
		stems.assign(info[5])
		marks.resize(points.size())
		marks.fill(3)

	func encode()->Array:
		return [points,inv,atlas_bounds,hi,volumes,stems]

	func record(data:PackedFloat32Array,p:Vector3,shrink:float):
		atlas_bounds=atlas_bounds.expand(p) if points.size() else AABB(p,Vector3.ZERO)
		stems.append(data)
		points.append(p)
		inv.append(shrink*shrink)
		hi=maxf(hi,1./shrink)
		marks.append(3)

	func build(parent:Node3D,geom,model:String,paint:Material,margin:Material=null):
		var span=FORMS[model]
		center=atlas_bounds.get_center()
		full=span[1]*span[1]
		mid=span[2]*span[2]
		lowest=atlas_bounds.size.length()*.5
		# The outer plots share the exact same flower centres, tints and wind.
		# Use their much lighter silhouettes only where petals project small.
		if margin:
			full*=.847
			mid*=.79
		range_sq=pow(hi*span[2]*1.18,2.)
		var far="horizon_"+model if margin else model+"far"
		for level in [model,model+"mid",far]:
			var draw=margin if margin and level==far else paint
			var n:MultiMeshInstance3D=geom.batch(parent,level,draw,points.size(),level!=far)
			# Bound the real transforms only. Padded slots in a partially
			# visible buffer are zero, but are never rendered at the origin.
			if volumes.size()==nodes.size():
				var mesh_box:AABB=n.multimesh.mesh.get_aabb()
				var bounds:=AABB()
				for index in stems.size():
					var a:PackedFloat32Array=stems[index]
					var basis:=Basis(Vector3(a[0],a[4],a[8]),Vector3(a[1],a[5],a[9]),Vector3(a[2],a[6],a[10]))
					var b:Transform3D=Transform3D(basis,Vector3(a[3],a[7],a[11]))
					var item:AABB=b*mesh_box
					bounds=item if index==0 else bounds.merge(item)
				volumes.append(bounds.grow(6.9))
			n.multimesh.custom_aabb=volumes[nodes.size()]
			n.extra_cull_margin=.1
			if level!=far and model!="mist" and not geom.petal_shadow(draw):
				n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			n.visible=false
			nodes.append(n)

	func refresh(eye:Vector3,look:Vector3,sq:float,focus:float,cone:float):
		var zone=maxf(.0,center.distance_to(eye)-lowest)
		var behind=zone*zone*sq>range_sq
		if behind and distant:return
		distant=behind
		var dirty:=false
		for i in points.size():
			var state:=2
			if not behind:
				var ray:=points[i]-eye
				var d2:=ray.length_squared()
				var aim:=ray.dot(look)
				var projected:float=d2*sq*inv[i]
				# Keep out-of-frame shadow casters, with bounded tessellation
				# even under the most powerful telephoto lens.
				var end_margin=11.6/maxf(.55,sqrt(inv[i]))
				var radius=cone*maxf(0.,aim)+end_margin
				if aim < -end_margin or d2-aim*aim>radius*radius:
					projected=maxf(projected,maxf(full*1.35,d2*inv[i]*.217))
				elif focus>.1 and aim>focus*1.58:
					# Optical blur increases with the difference in dioptres.
					# Retain the full budget while the focus ring reaches a stem.
					var blur=smoothstep(1.58,4.27,aim/focus)
					projected*=1.+5.886*blur
				if projected<full*(1.17 if marks[i]==0 else 1.):state=0
				elif projected<mid*(1.18 if marks[i]==1 else 1.):state=1
			if marks[i]!=state:
				marks[i]=state
				dirty=true
		if not dirty:return
		var batch:Array[PackedFloat32Array]=[PackedFloat32Array(),PackedFloat32Array(),PackedFloat32Array()]
		for i in points.size():batch[marks[i]].append_array(stems[i])
		for j in 3:
			var size:=batch[j].size()/16
			var patch:=nodes[j]
			if size>0:
				# Reserve the patch once, change only its visible prefix.
				batch[j].resize(points.size()*16)
				Stream.send(patch.multimesh,batch[j])
				patch.multimesh.visible_instance_count=size
			patch.visible=size>0

var areas:Array[Cell]=[]
var old_eye:=Vector3.INF
var old_look:=Vector3.ZERO
var old_scale:float=-1.
var old_focus:float=-1.
var old_cone:float=-1.
var count:int=0
var state:=Node3D.new()

func build(parent:Node3D,geom,bloom:Material,grass:Material,margin:Material=null):
	parent.add_child(state)
	state.name="Mezei virágok" if margin else "Vadvirágok"
	var palette=["poppy","cornflower","daisy","umbel"] if margin else FORMS.keys()
	for model in palette:
		var label="land_horizon_"+model if margin else model+"_field"
		var cache=geom.fetch_plot(label)
		if not cache.is_empty():
			for info in cache.values():
				var cell=Cell.new()
				cell.decode(info)
				cell.build(state,geom,model,grass if model=="mist" else bloom,margin)
				count+=cell.points.size()
				areas.append(cell)
			continue
		var file=FileAccess.open("res://geo/"+label+".inst",FileAccess.READ)
		var data:PackedFloat32Array=file.get_var(false)
		file.close()
		geom.replant(data,label)
		var groups:Dictionary={}
		var h:float=FORMS[model][0]
		for k in range(0,data.size(),16):
			var root=Vector3(data[k+3],data[k+7],data[k+11])
			var axis=Vector3(data[k+1],data[k+5],data[k+9])
			var p=root+h*axis
			var size=624. if margin else (192. if root.length()<299. else 385.)
			var region=Vector3i(floori(p.x/size),floori(p.z/size),int(size))
			if not groups.has(region):groups[region]=Cell.new()
			groups[region].record(data.slice(k,k+16),p,1./maxf(.42,axis.length()))
			count+=1
		for region in groups:
			var cell:Cell=groups[region]
			cell.build(state,geom,model,grass if model=="mist" else bloom,margin)
			areas.append(cell)
			if geom.baking:cache[region]=cell.encode()
		if geom.baking:geom.plots[label]=cache
	refresh(Vector3(77,38,163),Vector3(-.486,-.125,-.866),.23)

func refresh(eye:Vector3,look:Vector3,scale:float,focus:float=-1.,cone:float=.62):
	if old_scale>0. and eye.distance_squared_to(old_eye)<.139 and old_look.dot(look)>.99943 and absf(scale-old_scale)<.0017 and absf(focus-old_focus)<maxf(.029,.032*absf(focus)) and absf(cone-old_cone)<.006:return
	old_cone=cone
	old_focus=focus
	old_eye=eye
	old_scale=scale
	old_look=look
	var sq=maxf(.0039,scale*scale)
	for area in areas:area.refresh(eye,look,sq,focus,cone)
