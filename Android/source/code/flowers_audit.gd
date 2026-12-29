extends RefCounted
# In-engine test for plant populations, promotion to 3D macro form,
# clipping and arbitrary reversals of the continuous zoom.
var failures:=0
var checks:=0
var sizes={}
var flags={}
var started:=0
func result(ok:bool,msg:String):
	checks+=1
	if not ok:
		if failures<26:print("FLORA FAIL ",msg)
		failures+=1
func inspect(app,e:Vector3,fov:float,target:Vector3,id:int):
	var field=app.meadow.field_manager
	var lawn=app.meadow.stands
	var look=(target-e).normalized()
	app.meadow.flower_resolution(e,fov,look,e.distance_to(target))
	var fields=0
	for area in field.areas:
		for n in area.nodes:
			if n.visible:
				var count=n.multimesh.visible_instance_count
				fields+=n.multimesh.instance_count if count<0 else count
	result(fields==field.count,"central field "+str(fields))
	var outer:=0
	for area in app.meadow.margin_flowers.areas:
		for n in area.nodes:
			if n.visible:outer+=n.multimesh.visible_instance_count
	result(outer==7816,"outer field "+str(outer))
	var mix:=PackedInt32Array()
	mix.resize(lawn.macros.size())
	var detailed:Array=[]
	for i in lawn.macros.size():
		var a=lawn.macros[i]
		var plate=a.m.multimesh
		mix[i]=plate.visible_instance_count if a.m.visible else 0
		detailed.append(mix[i])
		flags[i]=maxi(flags.get(i,0),mix[i])
	for tile in lawn.districts:
		if not tile.cover:continue
		result(tile.packed==tile.cover.visible,"packed plot visibility")
		if not tile.packed:continue
		var amount:=0
		for slot in tile.plots:
			result(slot.coalesced and not slot.node.visible and (not slot.dense or not slot.dense.visible) and slot.selected.is_empty(),"duplicate packed stem")
			amount+=slot.node.multimesh.instance_count
		var buffer:MultiMesh=tile.cover.multimesh
		result(buffer.instance_count==amount and buffer.visible_instance_count==-1 and tile.cover.visibility_range_end==0.,"packed population")
		result(buffer.mesh==tile.plots[0].forms[2],"distant mesh")
		if tile.plots[0].atlas:mix[lawn.macros.find(tile.plots[0].atlas)]+=amount
	for patch in lawn.regions:
		var n=patch.node
		if patch.coalesced:continue
		if not patch.atlas:
			var base=n.multimesh.visible_instance_count
			var second=patch.dense.multimesh.visible_instance_count if patch.dense.visible else 0
			var actual=(base if base>=0 else n.multimesh.instance_count)+second
			result(n.visible and actual==patch.roots.size() and second==patch.split_count and n.visibility_range_end==0.,"missing grasses")
			continue
		var m=n.multimesh
		var i=lawn.macros.find(patch.atlas)
		var count=m.visible_instance_count
		if n.visible:mix[i]+=m.instance_count if count<0 else count
		if patch.selected.size():
			result(m.instance_count-patch.selected.size()==maxi(0,count),"duplicate visible slots")
		result(n.visibility_range_end==0.,"range end")
	for j in lawn.macros.size():result(mix[j]==lawn.macros[j].total,"missing species "+str(j)+" "+str(mix[j]))
	for rec in app.prairie.stands:
		result(rec[0].visible and rec[0].visibility_range_end==0.,"old flower disabled")
	if id>=0:
		result(detailed[id]>0,"guide "+str(id)+" macro")
		print("Guide ",id," • ",mix," • ",detailed)
		if detailed[id]==0:
			for rec in lawn.regions:
				if rec.atlas==lawn.macros[id] and rec.heads[0].distance_to(target)<13.:
					print("Missing detail model ",rec.last," bounds=",rec.center,"±",rec.radius," head=",rec.heads[0]," target=",target," prev=",lawn.prev," macro=",rec.atlas.visible_count)

func run(app)->int:
	started=Time.get_ticks_msec()
	var field=app.prairie
	print("Meadow ",app.meadow.stands.totals)
	var insect_start=field.herb_first+field.HERBS.size()
	result(field.HERBS.size()==13 and field.herb_first==8 and field.insects.first==insect_start,"botanical guide and insect boundary")
	result(field.insects.stations.size()==20 and field.guide.size()==insect_start+field.insects.SITES.size(),"all 41 field stations")
	for i in field.insects.SITES.size():
		var card=field.insects.SITES[i]
		var item=field.guide[insect_start+i]
		result(item[3]==card[1] and item[4]==card[2] and item[5]==card[3],"insect atlas entry "+str(i))
		result(not field.herb_view(i+insect_start),"insect is outside the wildflower sequence "+str(i))
	result(field.small_fauna.size()==2,"small mammals")
	for stem in field.edging:
		result(stem[0].visible and stem[0].visibility_range_end==0.,"meadow margin clipping")
	for zoom in [8.,76.,12.,44.,18.,74.]:
		field.refresh(Vector3(0.,128.,60.),zoom)
		for a in field.small_fauna:
			result(a[0].visible and a[0].mesh in [a[1],a[2]],"lost small mammal")
	for i in field.HERBS.size():
		field.observe(app,field.herb_first+i)
		var entry=field.guide[field.herb_first+i]
		var a:Vector3=entry[0]
		var b:Vector3=entry[1]
		inspect(app,a,entry[2],b,i)
		for s in [1.01,2.4,6.32,14.7,51.57,1.4,.719,1.62,8.,.98]:
			inspect(app,b+(a-b)*s,clampf(entry[2]*sqrt(s)*.711,8.,77.),b,-1)
		for angle in [8.,11.3,17.,21.9,37.,67.3,78.,31.,16.,7.]:
			inspect(app,a,angle,b,-1)
		field.next_herb(field.herb_first+i)
		result(app.observer.field_view==field.herb_first+(i+1)%field.HERBS.size(),"herb cycle")
	var promoted={}
	for area in app.meadow.margin_flowers.areas:
		var label=area.nodes[2].multimesh.mesh.get_instance_id()
		if label in promoted:continue
		promoted[label]=true
		var target=area.points[0]
		# Zoom past both tier boundaries, then return to the same flower.
		var threshold=1./(sqrt(area.inv[0])*tan(deg_to_rad(16.)))
		for tier in [0,1,2,2,1,0]:
			var span=threshold*[.72*sqrt(area.full),.78*sqrt(area.mid),1.81*sqrt(area.mid)][tier]
			inspect(app,target+Vector3(.1,.83,.49).normalized()*span,32.,target,-1)
			result(area.marks[0]==tier,"outer petal layer "+str(tier))
	result(promoted.size()==4,"outer species count")
	for i in 23:
		var phi=i*2.39996323
		var p=Vector3(cos(phi)*1422.,111.+i*14.,sin(phi)*1422.)
		inspect(app,p,27.+(i%9)*6.,Vector3.ZERO,-1)
	print("FLORA checks=",checks," failures=",failures," variants=",flags," ms=",Time.get_ticks_msec()-started)
	return 1 if failures>0 else 0
