extends Node3D
# The camera, vegetation and terrain mesh all use the same height survey.
const RANGE=2260.
const EDGE=391
static var levels:PackedFloat32Array
const MOUSE=Vector2(-500.,-56.)
const HEDGE=Vector2(268.,556.)
const SITES=[Vector2(-355.,268.),Vector2(114.,412.),Vector2(482.,-353.),Vector2(-267.,-401.)]
const FLOWERS=preload("wild14.gd")
var guide:Array=[]
var insects=preload("insects.gd").new()
var fauna=preload("wildlife.gd").new()
# New species use the same stand geometry as the rest of the map.
# [foot, cluster height, relative camera, aim correction, vertical FOV, notes]
const HERBS=[
	[Vector2(-386.,-41.),48.6,Vector3(2.71,3.8,8.48),Vector3(-.04,.316,.25),26.8,
	"Évelő len","Linum perenne","Az égkék pártát öt könnyű szirom alkotja. A sziromlemez világos tövétől finom erek futnak a széle felé."],
	[Vector2(471.,222.),27.7,Vector3(4.21,-1.47,6.82),Vector3(.02,.413,.18),25.3,
	"Szarvaskerep","Lotus corniculatus","A sárga virágok kis csomókban ülnek a hajtásokon. Egy virágban a nagy vitorla alatt két evező és a csónak helyezkedik el."],
	[Vector2(527.,-88.),58.3,Vector3(2.81,5.33,9.42),Vector3(.0,.61,.09),28.3,
	"Mezei varfű","Knautia arvensis","A lila virágzat sok apró virágból áll. A peremén nyílók nagyobbak és szabálytalanabbak a középen lévőknél."],
	[Vector2(-115.,-503.),54.4,Vector3(-3.4,9.6,11.38),Vector3(.0,-.03,.22),31.1,
	"Közönséges cickafark","Achillea millefolium","A lapos virágzat apró fészkekből áll. A fehér nyelves virágok között a sárgás csöves virágokat is megfigyelheted."],
	[Vector2(-462.,439.),62.8,Vector3(-3.07,2.41,11.79),Vector3(-.28,1.48,1.38),29.9,
	"Terjőke kígyószisz","Echium vulgare","A rózsaszín bimbókból kék, tölcséres virágok nyílnak. A pártából hosszú porzószálak nyúlnak ki. A szár érdes, serteszőrös."],
	[Vector2(284,446),64.8,Vector3(2.114,7.88,10.813),Vector3(0,0.17,0.1),24.9,
	"Mezei katáng","Cichorium intybus","Egy kék fészekben sok nyelves virág nyílik. A nyelvek csúcsán öt apró fogat, a közepükön két ágra nyíló bibét figyelhetsz meg."],
	[Vector2(-584,161),58.3,Vector3(-2.304,5.51,11.44),Vector3(-0.04,0.214,0.39),25.6,
	"Erdei mályva","Malva sylvestris","Az öt rózsaszín szirom szélén bemetszés látszik. Sötét ereik a virág közepe felé futnak, ahol a porzószálak oszloppá nőttek össze."],
	[Vector2(585,119),56.8,Vector3(-3.63,6.45,9.81),Vector3(0,0.51,0.19),23.8,
	"Réti imola","Centaurea jacea","A barna fészekpikkelyek tetőcserépszerűen fedik egymást. Fölöttük keskeny cimpákra hasadó bíborszínű virágok nyílnak."],
	[Vector2(-426,-265),43.8,Vector3(4.722,3.126,11.386),Vector3(0.483,0.577,2.104),24.7,
	"Mogyorós lednek","Lathyrus tuberosus","A hajtás kacsokkal kapaszkodik a szomszédos növényekre. A rózsaszín virág felső szirma a vitorla, alatta két evező és a csónak látszik."],
	[Vector2(325,-535),71.3,Vector3(2.12,3.741,12.422),Vector3(0.18,0.081,2.26),24.2,
	"Lila ökörfarkkóró","Verbascum phoeniceum","Az alulról felfelé nyíló fürt csúcsán még bimbók ülnek. A kinyílt virág közepén nézd meg a lila szőrökkel borított porzószálakat."],
	[Vector2(-179,567),48.9,Vector3(3.621,8.94,9.122),Vector3(0.081,0.19,0.09),24.1,
	"Festő pipitér","Anthemis tinctoria","A fészek szélén hosszú, aranysárga nyelves virágok ülnek. Középen a tömött, domború korongot apró csöves virágok alkotják."],
	[Vector2(52,-476),59.7,Vector3(-3.97,4.163,7.23),Vector3(-0.072,0.061,0.17),22.4,
	"Fehér mécsvirág","Silene latifolia","Az öt fehér szirom mélyen behasadt, így tíznek is tűnhet. Ezen a termős virágon öt bibeszál emelkedik a párta fölé."],
	[Vector2(407,555),57.4,Vector3(4.29,2.244,10.27),Vector3(0.241,0.38,1.08),26.4,
	"Takarmánybaltacim","Onobrychis viciifolia","A fürtön apró pillangós virágok nyílnak. Figyeld meg a rózsaszín vitorla sötét ereit és a lefelé hajló csónakot."]]
var herb_first:=8
func add_herbs():
	herb_first=guide.size()
	for entry in HERBS:
		var center:Vector3=location(entry[0])+Vector3.UP*entry[1]
		var point:Vector3=center+entry[3]
		var track=Vector3(center.x,entry[1]-27.65,center.z)
		guide.append([center+entry[2],point,entry[4],entry[5],entry[6],entry[7],track])
		subjects.append([point,1.93])
func herb_view(index:int)->bool:
	return index>=herb_first and index<herb_first+HERBS.size()
func next_herb(index:int):
	observe(context,wrapi(index+1,herb_first,herb_first+HERBS.size()) if herb_view(index) else herb_first)
var context
var subjects:Array=[]
var mouse:MeshInstance3D
var hedgehog:MeshInstance3D
var small_fauna=[]
const SmallTrack=preload("locomotion.gd")
var little=[]
func mount_small():
	for i in 2:
		var actor=small_fauna[i][0]
		var key="mouse" if i==0 else "hedgehog"
		little.append(SmallTrack.new(key,actor.global_transform,"resting" in context.args))
	step_small(.0)
func step_small(time:float):
	for i in little.size():
		var track=little[i]
		if not track.sample(time):continue
		var actor:MeshInstance3D=small_fauna[i][0]
		var suede:ShaderMaterial=actor.material_override
		actor.global_transform=track.pose
		suede.set_shader_parameter("joint_row",track.bones)
		suede.set_shader_parameter("forage",Vector4(track.bend,track.food,track.drive,1.))
		subjects[i][0]=actor.global_transform*(Vector3(.0,2.18-.659*track.bend,-.78-.381*track.bend) if i==0 else Vector3(.84,4.43,-8.71))
func follow_small(rig,initial:=false):
	var i:int=rig.field_view
	if i<0 or i>=little.size():return
	step_small(rig.camera_time)
	var track=little[i]
	if track.lens.is_empty():return
	var j=2 if rig.small_portrait else 0
	var station:Vector4=track.lens[j]
	var point=SmallTrack.xyz(station)
	var ray=SmallTrack.xyz(track.lens[j+1]).normalized()
	var r:float=station.w if initial else rig.radius
	rig.eye=point+ray*r
	rig.look(point)
	rig.radius=r
	if rig.portrait_radius>.0:rig.portrait_home=point

var edging=[]
var beds:Array=[]
var stands:Array=[]

static func terrain(x:float,z:float)->float:
	var d=Vector2(x,z).length()
	return -27.65+(1.15*sin(x*.041+z*.025)+.58*cos(z*.077-x*.036))*(1.-exp(-d/85.))+minf(1.,d/645.)*(6.*sin(x*.008)+5.2*sin(z*.012))-.065*maxf(0.,d-310.)

static func soil(p:Vector2)->float:
	if levels.is_empty():
		levels=FileAccess.get_file_as_bytes("res://geo/heights15.inst").to_float32_array()
		assert(levels.size()==EDGE*EDGE)
	var sx=clampf((p.x+2336.)/12.,0.,EDGE-1.0001)
	var sz=clampf((p.y+2336.)/12.,0.,EDGE-1.0001)
	var i=floori(sz)*EDGE+floori(sx)
	var tx=sx-floorf(sx)
	var tz=sz-floorf(sz)
	var e=levels[i+1]
	var s=levels[i+EDGE]
	if tx+tz<=1.:return (1.-tx-tz)*levels[i]+tx*e+tz*s
	return (tx+tz-1.)*levels[i+1+EDGE]+(1.-tz)*e+(1.-tx)*s
static func location(p:Vector2)->Vector3:
	return Vector3(p.x,soil(p),p.y)

# Fixed-camera macro portraits. Keep these head rotations in step with
# harvest_mouse.gdshader and hedgehog.gdshader. Local coordinates in cm.
func near_eye(index:int,time:float)->Vector3:
	if insects.has(index):return insects.zoom_mark(index-insects.first,time)
	var k=index-fauna.first
	if k>=0 and k<fauna.cornea.size():return fauna.cornea[k]
	var t=context.passage.face_clock(time)+2.39996323
	var neck:Vector3
	var p:Vector3
	var pitch:float
	var yaw:float
	var actor:Node3D
	if index==0:
		t+=.548
		actor=mouse
		neck=Vector3(0.,2.674,-1.02)
		p=Vector3(.581,3.309,-2.127)+Vector3(.126,.025,-.138)
		var pulse=.48*sin(39.2*t)+.18*sin(22.39*t)+.2*sin(13.71*t)
		var attention=smoothstep(.03,.94,.55+.40*cos(1.33*t)+.27*sin(2.46*t+.3))
		pitch=.015*pulse+.021*sin(t*4.52)+.114*attention-.029
		yaw=.099*sin(1.381*t)+.104*cos(t*.862)+.041*sin(t*4.37)
	elif index==1:
		actor=hedgehog
		neck=Vector3(0.,5.53,-7.03)
		p=Vector3(1.773,4.879,-10.671)+Vector3(.342,.077,-.317)
		var breath=sin(3.21*t+.16*cos(t*.76))+.21*sin(6.42*t+.24)
		pitch=.034*breath+.053*sin(t*.923+.56*sin(t*.4))+.013*sin(9.3*t)
		if little.size()>1:pitch-=little[1].food*(.18+.178*sin(2.612*t))
		yaw=.104*sin(.853*t)+.053*cos(1.38*t)
	else:return Vector3.ZERO
	var pt=(p-neck).rotated(Vector3.RIGHT,pitch).rotated(Vector3.UP,-yaw)+neck
	if index==0 and little.size()>0:
		var crouch:float=little[0].bend
		var hinge=Vector3(.0,3.117,-1.601)
		pt=(pt-hinge).rotated(Vector3.RIGHT,-.164*crouch)+hinge
		pt-=Vector3(.0,1.526,.663)*crouch
	return actor.global_transform*pt

func specimen(thing:Node3D,site:Vector2,yaw:float,cam:Vector3,target:Vector3,fov:float,title:String,latin:String,info:String):
	if thing:
		add_child(thing)
	var spin=Basis(Vector3.UP,yaw)
	var foot=location(site)
	var dx=soil(site+Vector2.RIGHT*2.)-soil(site-Vector2.RIGHT*2.)
	var dz=soil(site+Vector2.DOWN*2.)-soil(site-Vector2.DOWN*2.)
	var normal=Vector3(-dx,4.,-dz).normalized()
	var orientation=Basis(Quaternion(Vector3.UP,normal))*spin
	if thing:
		thing.basis=orientation
		thing.position=foot+Vector3.UP*.024
	guide.append([foot+orientation*cam,foot+orientation*target,fov,title,latin,info,Vector3.ZERO])
	subjects.append([foot+orientation*target,2.1 if site==MOUSE else 6.7])

func build(root):
	context=root
	var geo=root.geo
	mouse=preload("harvest_mouse.gd").new().create(geo,1)
	specimen(mouse,MOUSE,2.73,Vector3(5.,3.15,-7.2),Vector3(.0,2.18,-.78),40.,"Törpeegér","Micromys minutus","Kapaszkodófarkával a fűszálakat is át tudja fogni. Figyeld meg a szimatoló orrát és a bajuszszálakat.")
	hedgehog=preload("hedgehog.gd").new().create(geo,1)
	specimen(hedgehog,HEDGE,3.04,Vector3(19,5.8,-28),Vector3(.84,4.43,-8.71),30.,"Keleti sün","Erinaceus roumanicus","A sün többnyire alkonyat után keres táplálékot. A hátán módosult szőrszálakból álló tüskék védik.")
	small_fauna=[[mouse,mouse.mesh,geo.shape("harvest_mouse_range"),87.],[hedgehog,hedgehog.mesh,geo.shape("hedgehog_range"),176.]]
	mount_small()
	var f=FLOWERS.new()
	for i in 4:
		var plant:MeshInstance3D=f.create(geo,i)
		add_child(plant)
		plant.position=location(SITES[i])
		var target=plant.position+f.TIPS[i]
		guide.append([target+f.EYES[i],target,27.,f.SPECIES[i],f.LATIN[i],f.INFO[i],target])
		subjects.append([target,1.8])
		var id="wild14_"+str(i)
		beds.append([plant,plant.mesh,geo.shape(id+"far"),target])
		for node in geo.sectors(self,id+"far",plant.material_override,"prairie_bloom"+str(i),false,243.,4.51):
			node.visibility_range_end=0.
			node.visibility_range_end_margin=0.
			stands.append([node,node.multimesh.get_aabb().get_center()])
	guide.append([Vector3(-302.,116.,467.),Vector3(21.,-4.,-31.),31.5,
		"A rét peremén","Nyári kaszáló","A távolban látszik a kaptár. Süllyedj le a Q-val, és nézz körül egészen a fű tövében.",Vector3.ZERO])
	var grass=geo.material("grass")
	for key in ["fescue","bent","grain","oats"]:
		var stalk=key=="grain" or key=="oats"
		for patch in geo.sectors(self,key+"far" if stalk else key,grass,"prairie_"+key,true,217.,6.8):
			patch.visibility_range_end=0.
			if not stalk:patch.extra_cull_margin=6.
			edging.append([patch,patch.get_aabb().get_center(),193.])
	for label in ["weed_plant_02_0","dandelion_01_1","shrub_sorrel_01_4","grass_medium_02_4"]:
		var leaf:Material
		for node in root.meadow.vegetation:
			if node is MultiMeshInstance3D and node.multimesh.mesh==geo.shape(label):
				leaf=node.material_override
				break
		if not leaf:continue
		for patch in geo.sectors(self,label,leaf,"prairie_"+label,true,239.,5.73,true):
			patch.visibility_range_end=0.
			edging.append([patch,patch.get_aabb().get_center(),216.])
	add_child(fauna)
	fauna.build(root,self)
	for k in 2:
		var turf=geo.single(self,"trailside_mouse" if k==0 else "trailside_hedgehog",fauna.sward_material,location(MOUSE if k==0 else HEDGE))
		turf.rotation.y=2.73 if k==0 else 3.04
		turf.set_instance_shader_parameter("occupant",1+k)
		turf.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		turf.extra_cull_margin=2.
		var litter=geo.single(self,"litter_mouse" if k==0 else "litter_hedgehog",fauna.sward_material)
		litter.transform=turf.transform
		litter.set_instance_shader_parameter("occupant",1+k)
		litter.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		litter.extra_cull_margin=2.
	add_herbs()
	add_child(insects)
	insects.populate(root,self)
	refresh(root.observer.eye,root.observer.fov)

func refresh(eye:Vector3,fov:float):
	fauna.refresh(eye,fov,context.observer.camera_time)
	insects.refresh(eye,fov,context.observer.camera_time)
	var slope=tan(deg_to_rad(fov*.5))
	for a in small_fauna:
		var actor:MeshInstance3D=a[0]
		var close=eye.distance_to(actor.position)*slope<a[3]*(1.186 if actor.mesh==a[1] else 1.)
		var model=a[1] if close else a[2]
		if actor.mesh!=model:actor.mesh=model
	for rec in edging:
		var plant:MultiMeshInstance3D=rec[0]
		var distance=eye.distance_to(rec[1])
		var shadow=distance<rec[2]
		if shadow!=(plant.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF):
			plant.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for rec in beds:
		var host:MeshInstance3D=rec[0]
		var close=eye.distance_to(rec[3])*slope<44.*(1.2 if host.mesh==rec[1] else 1.)
		var model=rec[1] if close else rec[2]
		if host.mesh!=model:host.mesh=model
	# Keep individual stems in their authored place. A denser geometry
	# budget is reserved for the four primary macro subjects.
	for rec in stands:
		var node:MultiMeshInstance3D=rec[0]
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if eye.distance_squared_to(rec[1])<30700. else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func portrait(i:int):
	# The study and atlas both use the same local head framing as Z.
	if i<fauna.DATA.size():
		fauna.observe(i,true)
		return
	var small=i-fauna.DATA.size()
	if small not in [0,1]:return
	observe(context,small)
	var pose:Transform3D=(mouse if small==0 else hedgehog).global_transform
	var rig=context.observer
	rig.small_portrait=true
	rig.eye=pose*(Vector3(4.33,3.54,-5.85) if small==0 else Vector3(15.84,6.17,-22.67))
	rig.look(pose*(Vector3(.13,3.09,-1.96) if small==0 else Vector3(1.,4.28,-10.525)))
	rig.fov=22.3 if small==0 else 21.96
	rig.wanted_fov=rig.fov
	follow_small(rig,true)
	rig.lens_distance=rig.radius
	rig.start_portrait()
	rig.update_lens(1.)
	if context.ui:context.ui.view_changed()

func observe(root,n:int):
	root.passage.running=false
	fauna.close_id=-1
	insects.portrait=false
	var rig=root.observer
	var next_view=wrapi(n,0,guide.size())
	if next_view==insects.first+insects.SENTINEL:root.nest.enter(root,1)
	else:rig.select(1)
	rig.field_view=next_view
	var shot=guide[rig.field_view]
	rig.eye=shot[0]
	rig.look(shot[1])
	rig.anchor=shot[6]
	if rig.field_view>=fauna.first and rig.field_view<herb_first:fauna.follow(rig,true)
	if rig.field_view in [0,1]:follow_small(rig,true)
	rig.fov=shot[2]
	rig.wanted_fov=rig.fov
	rig.lens_distance=rig.radius
	if insects.has(rig.field_view):insects.align(rig,true)
	rig.update_lens(1.)
	if root.ui:root.ui.view_changed()
