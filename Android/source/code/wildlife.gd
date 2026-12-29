extends Node3D
# A single tree squirrel, with two small mammals tracked in prairie.gd.
# Index 0 is the oak, 1 and 2 are the ground contacts in the verge.
const DATA=[
	["squirrel","Vörös mókus","Sciurus vulgaris","A tölgyön fejjel lefelé is fut. Hátsó lábfejét hátrafordítja, hogy karmai beleakadjanak a kéregbe.",
	Vector3(-31,12.6,36.),Vector3(0.,11.1,2.1),36.6,Vector3(-17.7,14.4,31.8),Vector3(-.84,14.48,10.9),
	Vector4(11.,5.,.147,.128),Vector4(16.,21.,1.,.87),Vector4(.894,.026,.441,.562),Vector4(6.,16.,.2,-12.),.449],
]
const PELAGE=preload("res://shaders/coat.gdshader")
var animals=[]
var app
var first:int
var portraits=[]
var gallery=[]
var still_pose:=false
var last_frozen:=false
var last_look=Vector3.ZERO
var last_view=-1
var close_id=-1
var settled=PackedFloat32Array([0.])
var release_weight=PackedFloat32Array([0.])
var last_pulse:=-1.

const SOLES=[
	[Vector2(1.34,2.26), Vector2(-1.5,.4),Vector2(1.5,.4),Vector2(-4.,6.1),Vector2(4.,6.1)],
]
const SHADE=[Vector4(5.,6.5,.1,.325)]
var soil_material:ShaderMaterial
var sward_material:ShaderMaterial
var step_position=PackedVector4Array()
var sole_lift=PackedVector4Array()
var clearance=PackedVector4Array()
var grazing=PackedVector4Array()
var footprints=[]
var sampled_step=PackedVector4Array()
func footprint_map():
	soil_material=app.geo.material("earth")
	sward_material=app.geo.material("trailside")
	for i in animals.size():
		var a:Node3D=animals[i][0]
		var turf=app.geo.single(self,"trailside_"+DATA[i][0],sward_material)
		turf.transform=a.transform
		turf.set_instance_shader_parameter("occupant",i)
		turf.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		turf.extra_cull_margin=6.
		var cs=cos(a.rotation.y)
		var sn=sin(a.rotation.y)
		sites.append(Vector4(a.position.x,a.position.z,cs,sn))
		footprints.append(PackedVector4Array([Vector4.ZERO,Vector4.ZERO,Vector4.ZERO,Vector4.ZERO]))
		sampled_step.append(Vector4.ONE*-1000.)
		var size=SOLES[i][0]
		for k in range(1,5):
			var p:Vector2=SOLES[i][k]
			feet.append(Vector4(p.x,p.y,size.x,size.y))
	step_position.resize(1)
	sole_lift.resize(3)
	sites.resize(3)
	for k in 8:feet.append(Vector4(.0,.0,1.,1.))
	clearance=PackedVector4Array(SHADE)
	if tracks[0].active:clearance[0]=Vector4(5.,6.5,.1,.0)
	clearance.append(Vector4(1.476,2.51,.0,.63))
	clearance.append(Vector4(5.7,11.9,.61,.397))
	grazing.resize(3)
	soil_material.set_shader_parameter("sites",sites)
	soil_material.set_shader_parameter("feet",feet)
	sward_material.set_shader_parameter("sites",sites)
	sward_material.set_shader_parameter("feet",feet)
	sward_material.set_shader_parameter("body",clearance)
	soil_material.set_shader_parameter("body",clearance)

func build(root,field):
	app=root
	name="Az erdő lakói"
	first=field.guide.size()
	subject_base=field.subjects.size()
	cornea.resize(DATA.size())
	still_pose="resting" in app.args
	var locations=JSON.parse_string(FileAccess.get_file_as_string("res://geo/biome15.json")).animals
	for i in DATA.size():
		var a=DATA[i]
		var key:String=a[0]
		var spot=locations[i]
		assert(key==spot[0])
		var actor=Node3D.new()
		actor.name=a[1]
		var base=field.location(Vector2(spot[1],spot[2]))
		add_child(actor)
		actor.position=base-Vector3.UP*.021
		actor.rotation.y=spot[3]
		var coat=ShaderMaterial.new()
		coat.shader=PELAGE
		coat.set_shader_parameter("mandibular",HINGE[i] if i in ARTICULATE else Vector4.ZERO)
		coat.set_shader_parameter("dental_scale",.427)
		coat.set_shader_parameter("landscape",load("res://art/meadow_2_8k.hdr"))
		coat.set_shader_parameter("pelt",load("res://art/fur_"+key+".png"))
		coat.set_shader_parameter("neck",a[9])
		coat.set_shader_parameter("ear",a[10])
		coat.set_shader_parameter("eye",a[11])
		coat.set_shader_parameter("flank",a[12])
		coat.set_shader_parameter("phase",18.8235)
		var prefix="fauna_"+key+"_"
		var body=app.geo.single(actor,prefix+"far",coat)
		var near=app.geo.shape(prefix+"base")
		var face=app.geo.single(actor,prefix+"face",coat)
		var gloss=app.geo.single(actor,prefix+"fines",coat,Vector3.ZERO,false)
		var guard=app.geo.single(actor,prefix+"guard",coat,Vector3.ZERO,false)
		var silk=app.geo.single(actor,prefix+"silk",coat,Vector3.ZERO,false)
		for piece in [body,face,gloss,guard,silk]:
			piece.extra_cull_margin=86.*a[13]
		silk.hide()
		guard.hide()
		gloss.hide()
		var fine=app.geo.single(actor,"eyecoat_"+key,coat,Vector3.ZERO,false)
		fine.extra_cull_margin=34.*a[13]
		fine.hide()
		animals.append([actor,coat,body,body.mesh,near,face,gloss,guard,silk,fine])
		var basis=actor.global_transform
		var point:Vector3=basis*a[4]
		var face_focus:Vector3=basis*a[8]
		field.guide.append([point, basis*a[5],a[6],a[1],a[2],a[3],Vector3.ZERO])
		field.subjects.append([face_focus,6.37*a[13]])
		field.subjects.append([basis*a[5],a[13]*21.])
		var lens:=38.3
		portraits.append([basis*a[7],face_focus,lens,a[1],a[2],a[3],Vector3.ZERO])
		gallery.append(basis)
		var cycle=Motion.new(key,basis,still_pose)
		tracks.append(cycle)
		if cycle.active:
			coat.set_shader_parameter("articulated",true)
			face.set_instance_shader_parameter("skin_weights",true)
			for mesh in [body,guard,silk]:
				mesh.set_instance_shader_parameter("skin_weights",true)
	footprint_map()
	refresh(root.observer.eye,root.observer.fov,0.)

func observe(i:int,portrait:=false):
	i=wrapi(i,0,DATA.size())
	app.prairie.observe(app,first+i)
	if portrait:
		var rig=app.observer
		var pic=portraits[i]
		rig.eye=pic[0]
		rig.look(pic[1])
		rig.fov=pic[2]
		rig.wanted_fov=rig.fov
		rig.lens_distance=rig.radius
		close_id=i
		rig.start_portrait()
		follow(rig,true)
		rig.update_lens(1.)
	else:close_id=-1

const Motion=preload("locomotion.gd")
var tracks=[]
var sites:=PackedVector4Array()
var feet:=PackedVector4Array()
var subject_base:=0
var last_time:=-INF
var focus_start:=0.
var steering_id:=-1
var drawn:=false
var interrupted:=false
var playback:=false
var previous_mount:=Transform3D.IDENTITY
# Catch up at the beginning of a rendered frame, before camera tracking.
# The same method also supports time-independent frame samples.
func advance_pose(time:float):
	if last_time==time:return
	last_time=time
	app.prairie.step_small(time)
	for i in animals.size():
		var anim=tracks[i]
		var host:Node3D=animals[i][0]
		var coat:ShaderMaterial=animals[i][1]
		if not anim.sample(time):continue
		host.global_transform=anim.pose
		coat.set_shader_parameter("joint_row",anim.bones)
		coat.set_shader_parameter("plume",anim.plume)
		coat.set_shader_parameter("pace",Vector4(anim.drive,anim.beat,anim.brush,anim.looking))
		var stage:Transform3D=anim.surface
		sites[i]=Vector4(stage.origin.x,stage.origin.z,stage.basis.z.z,stage.basis.z.x)
		var sole=Vector4.ZERO
		for j in 4:
			var pad:Vector4=anim.frame[6+j]
			var size:Vector2=SOLES[i][0]
			feet[i*4+j]=Vector4(pad.x,pad.z,size.x,size.y)
			sole[j]=pad.w
		sole_lift[i]=sole
		app.prairie.subjects[subject_base+2*i+1][0]=anim.pose*DATA[i][5]
	for id in 2:
		var i=id+1
		var anim=app.prairie.little[id]
		var host:MeshInstance3D=app.prairie.small_fauna[id][0]
		var anchor:Transform3D=anim.surface
		sites[i]=Vector4(anchor.origin.x,anchor.origin.z,anchor.basis.z.z,anchor.basis.z.x)
		if not anim.active:continue
		var dist=Vector4.ZERO
		for j in 4:
			var pad=anim.frame[6+j]
			var dim=Vector2(.186,.394) if id==0 else Vector2(.863,1.357)
			feet[4*i+j]=Vector4(pad.x,pad.z,dim.x,dim.y)
			dist[j]=pad.w+((1.-anim.bend)*1.676 if id==0 and j>=2 else .0)
		sole_lift[i]=dist
		var lip=host.global_transform*(Vector3(.0,2.77-1.6*anim.bend,-2.62-.72*anim.bend) if id==0 else Vector3(.0,2.28-1.41*anim.food,-14.51))
		var at=anchor.affine_inverse()*lip
		grazing[i]=Vector4(at.x,lip.y,at.z,.58 if id==0 else 1.49)
	for mat in [soil_material,sward_material]:
		mat.set_shader_parameter("sites",sites)
		mat.set_shader_parameter("feet",feet)
		mat.set_shader_parameter("step_y",sole_lift)
		mat.set_shader_parameter("body",clearance)

func registration(i:int,time:float,portrait:bool)->Transform3D:
	var original:Transform3D=gallery[i]
	var base:Transform3D=tracks[i].mount
	if portrait:
		base=tracks[i].pose
	return base*original.affine_inverse()

func offset_for(view:int,time:float)->Vector3:
	var i=view-first
	if i<0 or i>=DATA.size():return Vector3.ZERO
	advance_pose(time)
	var origin:Vector3=gallery[i].origin
	return registration(i,time,close_id==i)*origin-origin

func follow(rig,initial:=false):
	var i:int=rig.field_view-first
	if i<0 or i>=DATA.size():return
	advance_pose(rig.camera_time)
	if initial:
		previous_mount=Transform3D.IDENTITY
		steering_id=i
		focus_start=rig.camera_time
	if steering_id!=i:return
	var anim=tracks[i]
	if not anim.lens.is_empty():
		var j=2 if close_id==i else 0
		var frame:Vector4=anim.lens[j]
		var point:=Motion.xyz(frame)
		var heading=Motion.xyz(anim.lens[j+1]).normalized()
		var r:float=frame.w if initial else rig.radius
		rig.eye=point+heading*r
		rig.look(point)
		rig.radius=r
		if rig.portrait_radius>.0:rig.portrait_home=point
		return
	var x=registration(i,rig.camera_time,close_id==i)
	if x==previous_mount:return
	var correction=x*previous_mount.affine_inverse()
	var center:Vector3=rig.eye+rig.direction()*rig.radius
	center=correction*center
	rig.eye=correction*rig.eye
	var floor_y=app.prairie.soil(Vector2(rig.eye.x,rig.eye.z))+.42
	rig.eye.y=maxf(rig.eye.y,floor_y)
	rig.look(center)
	if rig.portrait_radius>.0:rig.portrait_home=correction*rig.portrait_home
	previous_mount=x

# The camera follows a real point on the moving cornea. Mirror the
# lightweight head transform in coat.gdshader, including the shoulder
# displacement while both diagonal pairs take a step. Values in cm.
# Signed local eye centre and distance to the corneal apex in half widths.
const CORNEAS=[
	Vector4(-2.48,14.688,10.614,.165)]
var cornea:=PackedVector3Array()
func head_point(i:int,p:Vector3,lean:float,reach:float,bank:float,balance:float,tilt:float,turn:float,breath:float,travel:Vector4)->Vector3:
	var lens:Vector4=DATA[i][11]
	var joint:Vector4=DATA[i][9]
	var ear:Vector4=DATA[i][10]
	var flank:Vector4=DATA[i][12]
	var skull=smoothstep(-.43,.88,(p.y-joint.x)*joint.z+(p.z-joint.y)*joint.w)
	var body=smoothstep(flank.x*.48,flank.y,p.y)*(1.-.86*skull)
	p.y+=lean*skull
	p.z+=reach*skull
	var pivot=Vector3(0.,ear.x-2.*lens.w,0.)
	p=(p-pivot).rotated(Vector3.BACK,skull*bank)+pivot
	p.x+=lens.w*balance*body
	p.x*=1.+.014*breath*body
	p.y+=body*breath*.132*lens.w
	var nape=Vector3(0.,joint.x,joint.y)
	p=(p-nape).rotated(Vector3.RIGHT,tilt*skull).rotated(Vector3.UP,turn*skull)+nape
	p+=Vector3(travel.x,travel.y-travel.w*lens.w*.48*skull,travel.z)
	return p
const HINGE=[Vector4(12.99,9.876,11.647,12.434)]
const ARTICULATE=[0]
var jaw_opening=PackedFloat32Array([0.])

func articulation(i:int,time:float,grazing_weight:float,chewing:float,sniff:float)->Vector4:
	if still_pose or i not in ARTICULATE:return Vector4.ZERO
	var path=tracks[i]
	var t:float=time+(path.offset if path.active else .0)
	var feed=clampf(grazing_weight,.0,1.)
	var p=clampf(chewing,0.,1.16)
	var u=t*14.351+10.555
	var shift=cos(u)*.054*(.31+.69*feed)
	return Vector4(p*.072,.0,shift,p)

func movements(i:int,time:float,pinned:bool):
	var body_time=app.passage.face_clock(time)
	var t=body_time*1.71+18.8235
	var respiration=sin(t*2.176+.26*sin(t*.71))+.171*sin(t*4.352)
	var twitch=pow(maxf(.0,cos(t*1.527+.87)),22.)*sin(t*20.17)
	var twitch_b=pow(maxf(.0,cos(t*1.188+2.72)),16.)*sin(t*17.82)
	var tail=.13*sin(t*.73)+.16*sin(t*1.29+.3)
	var tilt=.042*sin(t*1.33)+.025*cos(t*.81)
	var sniff=sin(t*11.83)*pow(.5+.5*cos(t*1.497),4.)
	var turn=.179*sin(.673*t)+.046*sin(1.43*t)+.144*tanh(4.*sin(t*.534-.633))
	var pause=pow(maxf(0.,cos(t*.674+2.58)),4.)
	var ankle=.0
	tilt+=.073*sniff+.128*pause
	tail*=1.24
	var blink=1.-smoothstep(.0,.118,absf(fposmod(body_time*.913+4.195,4.78)-.527-.3*sin(body_time*.343)))
	# A live portrait settles as the observer approaches and releases without
	# a single-frame jerk of the head when the arrow keys take over.
	var k:float=1. if pinned else .0
	var delta=clampf(time-last_pulse,.0,.12)
	if last_pulse<.0 or app.is_qa:release_weight[i]=k
	else:release_weight[i]=lerpf(release_weight[i],k,1.-exp(-delta*6.4))
	turn*=lerpf(1.,.269,release_weight[i])
	tilt*=lerpf(1.,.192,release_weight[i])
	if still_pose:
		turn=.0
		tilt=.0
		blink=.0
		ankle=.0
		twitch=.0
		twitch_b=.0
		tail=.0
		respiration=.0
	# Pauses are longer than small saccades and ear checks. The neutral
	# stance is off centre even when a close lens is being held still.
	var calm=sin(.311*t+2.07)+.32*sin(1.015*t)
	var balance=sin(.609*t)*.501+.20*sin(1.193*t)
	var lean=.0
	var reach=.0
	var bank=.0
	var pitch=.0
	var gaze=.0
	pitch=-.202 if tracks[i].active else .321
	bank=-.119+.094*calm
	gaze=-.095
	turn*=.651
	if still_pose:
		calm=.0
		balance=.0
	turn+=gaze
	tilt+=pitch
	var path=tracks[i]
	if path.active:
		# Head anticipates a new direction while the back remains on
		# the previous tangent. A carried brush lags the shoulder.
		var running:float=path.drive
		var follow_head:float=1.-.84*release_weight[i]
		ankle=.0
		turn=lerpf(turn,turn*.237+clampf(path.looking*.417,-.39,.39),running*follow_head)
		turn+=follow_head*running*.016*path.brush
		tilt=lerpf(tilt,pitch+path.beat*.014+.051*sniff,running*follow_head*.831)
		lean-=path.beat*DATA[i][11].w*.408*follow_head
		balance*=1.-.774*running
		bank+=running*.017*path.brush
		tail=.0
		bank*=.617
		tilt+=.06*running-.034*(1.-running)
	if pinned or last_pulse<.0 or app.is_qa:settled[i]=k
	else:settled[i]=move_toward(settled[i],.0,delta*.612)
	var feed=clampf(path.food,.0,1.)*(1.-smoothstep(.0,1.,settled[i]))
	if app.is_qa and still_pose and "skull" in app.args:
		lean=.0
		turn=.0
		tilt=.0
		bank=.0
		reach=.0

	var coat:ShaderMaterial=animals[i][1]
	var travel=Vector4.ZERO
	var lens:Vector4=DATA[i][11]
	var origin:Vector4=CORNEAS[i]
	var axis=Vector3(lens.x*signf(origin.x),lens.y,lens.z).normalized()
	var apex=Vector3(origin.x,origin.y,origin.z)+axis*(lens.w*origin.w)
	cornea[i]=animals[i][0].global_transform*head_point(i,apex,lean,reach,bank,balance,tilt,turn,respiration,travel)
	app.prairie.subjects[subject_base+2*i][0]=cornea[i]
	var nose:=Vector2(12.76,13.78)
	var chewing=pow(.5+.5*sin(t*.71+.375),2.)*(.54+.46*sin(t*11.6))
	var nosing=.324*sin(t*3.07)+sniff
	var bite=.317
	var muzzle=Vector4(.0 if still_pose else bite*chewing,nose.x,nose.y,.0 if still_pose else nosing)
	var speech=articulation(i,time,feed,chewing,sniff)
	jaw_opening[i]=speech.x
	if i in ARTICULATE:muzzle.x=0.
	coat.set_shader_parameter("oral_pose",speech)
	coat.set_shader_parameter("muzzle",muzzle)
	coat.set_shader_parameter("posture",Vector4(lean,reach,bank,balance))
	coat.set_shader_parameter("action",Vector4(turn,tilt,blink,respiration))
	coat.set_shader_parameter("gesture",Vector4(twitch*.19,twitch_b*.213,tail,ankle))

const LANE_WIDTH=[12.,8.7,21.4]
const LANE_HEIGHT=[2.4,.51,1.63]
var lane_subject:=-1
var lane_power:=1.
func sight_line(eye:Vector3):
	var rig=app.observer
	var i:int=0 if rig.field_view==first else -1
	if rig.field_view in [0,1]:i=rig.field_view+1
	if (rig.changed and lane_subject<0) or not rig.is_garden():i=-1
	if lane_subject>=0:i=lane_subject
	if i<0:
		RenderingServer.global_shader_parameter_set("apis_lane_to",Vector4.ZERO)
		return
	var end:Vector3=rig.eye+rig.direction()*rig.radius
	var span:float=LANE_WIDTH[i]
	if i==close_id or rig.small_portrait:span*=.663
	var floor_h:float=LANE_HEIGHT[i]
	if i==0:
		var altitude=end.y-app.prairie.soil(Vector2(end.x,end.z))
		span=21.*(1.-smoothstep(89.,137.,altitude))
		floor_h=maxf(3.,altitude-39.)
	if lane_subject>=0:
		span*=lane_power
		floor_h+=41.*(1.-lane_power)
	RenderingServer.global_shader_parameter_set("apis_lane_from",Vector4(eye.x,eye.y,eye.z,floor_h))
	RenderingServer.global_shader_parameter_set("apis_lane_to",Vector4(end.x,end.y,end.z,span))
func refresh(eye:Vector3,fov:float,t:float):
	advance_pose(t)
	sight_line(eye)
	var slope=tan(deg_to_rad(fov*.5))
	var selected:int=app.observer.field_view-first
	if selected!=close_id or app.observer.changed:close_id=-1
	for i in animals.size():
		var a=animals[i]
		var tag=DATA[i]
		var scale:float=tag[13]
		var host:Node3D=a[0]
		var p=host.global_transform.affine_inverse()*eye
		movements(i,t,i==close_id)
		var distance=minf(p.distance_to(tag[5]),p.distance_to(tag[8]))
		var extent=distance*slope/scale
		var reduced=1. if app.quality==2 else (1.216 if app.quality==1 else 1.47)
		var near=extent<154.*(1.21 if a[2].mesh==a[4] else 1.)
		if near!=(a[2].mesh==a[4]):a[2].mesh=a[4] if near else a[3]
		a[5].visible=extent<620.
		if extent>431. and i in ARTICULATE:a[1].set_shader_parameter("oral_pose",Vector4.ZERO)
		a[6].visible=extent<132.
		var guard:MeshInstance3D=a[7]
		var silk:MeshInstance3D=a[8]
		var d=1.-smoothstep(134.,304.,extent*reduced)
		var extra=1.-smoothstep(54.,146.,extent*reduced)
		guard.visible=d>.002
		silk.visible=extra>.002
		if guard.visible:guard.set_instance_shader_parameter("density",d)
		if silk.visible:silk.set_instance_shader_parameter("density",extra)
		# Protect the small surface fibres at high magnification. Stable
		# random ranks keep the transition gradual as the head recedes.
		var down:MeshInstance3D=a[9]
		var close=maxf(.0,1.-smoothstep(8.7,51.,extent*reduced))
		down.visible=close>.001
		if down.visible:down.set_instance_shader_parameter("density",close)
	sward_material.set_shader_parameter("grazing",grazing)
