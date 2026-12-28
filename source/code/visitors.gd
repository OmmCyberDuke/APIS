extends Node3D
# Every insect may reach the observer. Keep the fully groomed model when
# close and near the camera cone. The rest keep moving and casting shadows.
class Bank:
	var near_mesh:MultiMesh
	var far_mesh:MultiMesh
	var touches:=0
	var outlying:=0
	var casting:MultiMesh
	var grades:=PackedByteArray()
	var radius:=1.
	var span:=5.
	func _init(owner,geo,label:String,mat:Material,count:int,extent:float,limit:float,casts:bool=true):
		radius=extent
		span=limit
		var fine=geo.batch(owner,label,mat,count,casts)
		fine.extra_cull_margin=extent+1.
		near_mesh=fine.multimesh
		if casts:
			fine.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var silhouette=geo.batch(owner,label+"mid",mat,count,true)
			silhouette.extra_cull_margin=extent+1.
			silhouette.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			casting=silhouette.multimesh
			casting.visible_instance_count=0
		var soft=geo.batch(owner,label+"mid",mat,count,casts)
		soft.extra_cull_margin=extent+1.
		far_mesh=soft.multimesh
		grades.resize(count)
		near_mesh.visible_instance_count=0
		far_mesh.visible_instance_count=0

	func begin():
		touches=0
		outlying=0

	func append(id:int,location:Vector3,rotation:Basis,data:Color,eye:Vector3,eye_axes:Basis,frame:Vector2)->bool:
		var local=eye_axes*(location-eye)
		var depth=-local.z
		# Compare projected size in the image plane, including each animal's
		# own scale. Depth avoids a downgrade at the corners of a wide shot.
		# Keep a fringe for antennae, moving wings and the flowers' sway.
		var size=rotation.x.length()
		var range_limit=span*size*(1.21 if grades[id] else 1.)
		var pad=radius*size+1.4
		var fine=depth > -pad and depth*frame.y<=range_limit
		if fine:
			fine=absf(local.x)<maxf(depth,0.)*frame.x+pad and absf(local.y)<maxf(depth,0.)*frame.y+pad
		grades[id]=1 if fine else 0
		var mesh:=near_mesh if fine else far_mesh
		var index:=touches if fine else outlying
		mesh.set_instance_transform(index,Transform3D(rotation,location))
		mesh.set_instance_custom_data(index,data)
		if fine and casting:
			casting.set_instance_transform(index,Transform3D(rotation,location))
			casting.set_instance_custom_data(index,data)
		if fine:touches+=1
		else:outlying+=1
		return fine

	func finish():
		near_mesh.visible_instance_count=touches
		far_mesh.visible_instance_count=outlying
		if casting:casting.visible_instance_count=touches

var wings:Bank
var cardui_info:Dictionary
var beetles:Bank
var underwings:Bank
var lady=preload("coccinella.gd").new()

func polish(sp:int,cfg:Dictionary,clear:=false):
	var coat=ShaderMaterial.new()
	coat.shader=preload("res://shaders/membrane.gdshader") if clear else preload("res://shaders/omma.gdshader")
	coat.set_shader_parameter("species",sp)
	coat.set_shader_parameter("panorama",load("res://art/meadow_2_8k.hdr"))
	coat.set_shader_parameter("light_dir",get_parent().day.sun.global_transform.basis.z)
	if not clear:coat.set_shader_parameter("antenna",preload("coccinella.gd").xyz(cfg.ax))
	if not clear and cfg.has("pivot"):coat.set_shader_parameter("hinge",preload("coccinella.gd").xyz(cfg.pivot))
	if cfg.has("wing"):coat.set_shader_parameter("wing",preload("coccinella.gd").xyz(cfg.wing))
	return coat

var wild:Bank
var hover:Bank
var episyrphus:Dictionary
var fly_skin:ShaderMaterial
var fly_film:ShaderMaterial
var membranes:Bank
var far_veil:MultiMesh
var camera:Camera3D
var pupil:Vector3
var eye_axes:Basis
var field:Vector2
var veil:MultiMesh
var nerves:MultiMesh
var meadow := {}
var normals := {}
var sizes := {}
var flower: Vector3
var resting: Vector3
var bumble: Vector3
var insect_flight := Vector3.ZERO

func build(geo):
	camera=get_viewport().get_camera_3d()
	var m=JSON.parse_string(FileAccess.get_file_as_string("res://geo/blooms.json"))
	m.merge(JSON.parse_string(FileAccess.get_file_as_string("res://geo/wild.json")))
	for label in m:
		meadow[label]=Vector3(m[label][0],m[label][1],m[label][2])+geo.verge_shift(label)
		normals[label]=preload("blossom.gd").plane(m[label])
		sizes[label]=m[label][4]
	meadow["dew"]=preload("blossom.gd").WATER
	# Individual wild carrot florets measured on the sculpt, relative to
	# the two host heads. One fly feeds, the second leaves its host.
	meadow["syrphid"]=meadow.umbel1+Vector3(-1.411507,.054326,.012881)
	meadow["syrphid2"]=meadow.umbel3+Vector3(1.084799,.04413,-.371228)
	flower=meadow.daisy0
	resting=meadow.daisy8
	bumble=meadow.daisy10
	cardui_info=JSON.parse_string(FileAccess.get_file_as_string("res://geo/glint_vanessa.json"))
	var visiting=polish(15,cardui_info)
	visiting.set_shader_parameter("pigment_map",load("res://art/cardui_dorsal.jpg"))
	visiting.set_shader_parameter("ventral_map",load("res://art/cardui_ventral.jpg"))
	# In a 2160-line frame, the fine meshes now extend to about 85 px
	# of butterfly span, 50 px of beetle and 120 px of bumblebee.
	wings=Bank.new(self,geo,"vanessa",visiting,6,3.8,62.)
	lady.build(self)
	beetles=Bank.new(self,geo,"coccinella",lady.coat,4,1.04,18.4)
	underwings=Bank.new(self,geo,"coccinellafilm",lady.wing,4,1.04,18.4,false)
	wild=Bank.new(self,geo,"bombus",geo.material("bee"),3,1.67,14.6)
	episyrphus=JSON.parse_string(FileAccess.get_file_as_string("res://geo/glint_syrphid.json"))
	fly_skin=polish(16,episyrphus)
	fly_skin.set_shader_parameter("landing",meadow.syrphid)
	fly_skin.set_shader_parameter("other_landing",meadow.syrphid2)
	fly_film=polish(16,episyrphus,true)
	hover=Bank.new(self,geo,"syrphid",fly_skin,2,1.21,19.1)
	membranes=Bank.new(self,geo,"syrphidfilm",fly_film,2,1.21,19.1,false)
	var packets=geo.batch(self,"wings1",geo.material("wings"),33,false)
	packets.extra_cull_margin=3.
	far_veil=packets.multimesh
	packets=geo.batch(self,"wings2",geo.material("wings"),33,false)
	packets.extra_cull_margin=3.
	veil=packets.multimesh
	packets=geo.batch(self,"venation_bombus",geo.material("venation"),3)
	packets.extra_cull_margin=3.
	nerves=packets.multimesh
	update(0.)

func place(mm:MultiMesh,i:int,p:Vector3,mat:Basis,data:Color):
	mm.set_instance_transform(i,Transform3D(mat,p))
	mm.set_instance_custom_data(i,data)

func bumble_offset(which:int,phase:float)->Vector3:
	var h=smoothstep(.41,.94,sin(phase*.51))
	if which==0:return h*Vector3(cos(phase*1.77)*2.22,2.34+sin(phase*1.32)*1.01,1.26*sin(phase*2.15))
	return h*Vector3(cos(phase*2.)*4.8,5.63+sin(phase*3.1)*1.8,sin(phase*2.84)*7.4)

func syrphid_pose(second:bool,t:float)->Transform3D:
	var plant:Vector3=meadow.syrphid2 if second else meadow.syrphid
	var phase=syrphid_flight(t) if second else 0.
	var away=Vector3(.581*sin(1.37*t)+1.62*cos(t*.944),2.51+.132*sin(3.21*t),2.44*sin(t*1.381))
	var pos=plant+preload("blossom.gd").sway(plant,t)*(1.-phase)+away*phase
	var spin=Basis(Vector3.UP,(3.009 if second else 5.83)+phase*(.651*cos(t*.71)-.22))
	spin*=Basis(Vector3.BACK,phase*(.232+.04*cos(5.47*t)))
	spin*=Basis(Vector3.UP,PI*.5)
	return Transform3D(spin.scaled(Vector3.ONE*(.861 if second else 1.06)),pos)

static func feeding_dip(t:float)->Basis:
	var dip=.048*(.5+.5*sin(6.88*t+1.83*cos(2.396*t)))
	var turn=.046*sin(1.861*t+.04)+.024*cos(5.017*t)
	var tilt=.023*sin(t*2.83+.138*sin(t*5.447))
	return Basis(Vector3.BACK,tilt)*Basis(Vector3.UP,-turn)*Basis(Vector3.RIGHT,dip)

func syrphid_flight(t:float)->float:
	return smoothstep(.19,.62,sin(t*.527+.531))

func bumble_pose(i:int,t:float,visual:=true)->Transform3D:
	var label=["daisy10","daisy11","daisy6"][i]
	var p:Vector3=meadow[label]
	var a=t*(.74+.11*i)+i*3.1
	var ang=.46*sin(a*.6)-.16 if i==0 else a*.35
	var flying=smoothstep(.41,.94,sin(a*.51))
	var rest:Basis=normals[label]*Basis(Vector3.UP,-ang)
	var airborne=Basis(Vector3.UP,-ang)*Basis(Vector3.BACK,-.20+.11*sin(a*2.17))*Basis(Vector3.RIGHT,.18*sin(a*3.1))
	var tr=rest.slerp(airborne,flying)
	var scale=1.255+.067*i
	if i==2:scale=1.034
	p-=tr.x*.294+tr.y*.045
	p+=bumble_offset(i,a)
	if i==0 and not visual:RenderingServer.global_shader_parameter_set("apis_pile",p-tr.x*.074)
	var m=tr.scaled(Vector3.ONE*scale)
	if visual:p+=preload("blossom.gd").sway(p,t)
	return Transform3D(m,p)

func vanessa_pose(t:float)->Transform3D:
	# Several feeding pits within a single composite flower. The butterfly
	# pauses on one floret before turning to the next.
	var head=flower+preload("blossom.gd").sway(flower,t)
	var x=fposmod(t,16.91)
	var move=.331*smoothstep(1.09,2.411,x)-.643*smoothstep(6.104,7.779,x)+.312*smoothstep(12.49,14.61,x)
	var orientation:Basis=normals.daisy0*Basis(Vector3.UP,PI*.5+.227+move+.029*sin(t*.534))
	return Transform3D(orientation,head-orientation.z*.3228-orientation.y*.026)

static func cardui_wings(t:float)->Color:
	var x=fposmod(t,12.974)
	var shut=smoothstep(.911,1.623,x)-smoothstep(3.47,4.217,x)
	var lift=smoothstep(7.23,7.86,x)-smoothstep(8.012,8.483,x)
	var second=smoothstep(10.03,10.36,x)-smoothstep(11.13,11.742,x)
	var q=.171+.118*sin(3.167*x)+.057*cos(5.11*t)+.657*lift+.773*second
	var resting=lerpf(q,1.432+.042*sin(2.604*t),shut)
	return Color(resting,.931*sin(t*5.49)*lift,sin(t*2.813),.0)

func update(t:float,stopped:=false):
	if not visible:return
	pupil=camera.global_position
	var tangent=tan(deg_to_rad(camera.fov*.5))
	var ratio=get_viewport().get_visible_rect().size.aspect()
	eye_axes=camera.global_basis.transposed()
	field=Vector2(tangent*ratio,tangent)
	for group in [wings,beetles,underwings,wild,hover,membranes]:group.begin()
	for i in 2:
		var transform3d=syrphid_pose(i==1,t)
		var stage=syrphid_flight(t) if i==1 else 0.
		var beat=t+1.51*i
		var cycle=fposmod(1196.17*beat+7.13*sin(3.21*beat),TAU)
		var data=Color(beat,i,sqrt(stage),cycle)
		for batch in [hover,membranes]:
			batch.append(i,transform3d.origin,transform3d.basis,data,pupil,eye_axes,field)
	var near_samples:=0
	var far_samples:=0
	var feeding=vanessa_pose(t)
	wings.append(0,feeding.origin,feeding.basis,cardui_wings(t),pupil,eye_axes,field)
	RenderingServer.global_shader_parameter_set("apis_alight",feeding.origin-preload("blossom.gd").sway(flower,t))
	for k in range(1,6):
		var a=t*(.315+.026*k)+k*1.571
		var point=Vector3((-1. if k%2==1 else 1.)*(92.+42.*cos(a)),22.+14.*sin(a*1.81+1.)+4.*sin(4.78*t+k),22.+71.*sin(a)+k*15.)
		var offset=Vector3((-1. if k%2==1 else 1.)*(-42.*sin(a)),0.,71.*cos(a)).normalized()
		var angle=atan2(offset.z,offset.x)
		var orientation=Basis(Vector3.UP,-angle)*Basis(Vector3.RIGHT,.36*cos(t*1.7+k))*Basis(Vector3.BACK,.29*sin(t*3.+k))
		orientation*=Basis(Vector3.UP,PI*.5)
		var pulse=t*(42.6+.84*k)+float(k)*1.61
		var instant=Color(.47+.897*sin(pulse),cos(pulse),sin(t*3.1+k),1.)
		wings.append(k,point,orientation.scaled(Vector3.ONE*(.68+.037*k)),instant,pupil,eye_axes,field)
	for i in 4:
		var frame0=lady.path(i,t)
		var x=lady.air(t,i)
		var data=Color(i,x.x,x.z,x.y)
		var full=beetles.append(i,frame0.origin,frame0.basis,data,pupil,eye_axes,field)
		if full:lady.plants(i,t)
		if x.y>.021:underwings.append(i,frame0.origin,frame0.basis,data,pupil,eye_axes,field)
		if i==0:RenderingServer.global_shader_parameter_set("apis_walk",frame0.origin-frame0.basis.y*.003-preload("blossom.gd").sway(resting,t))
	if beetles.touches:lady.upload()
	for i in 3:
		var mount=bumble_pose(i,t,false)
		var p=mount.origin
		var m=mount.basis
		var flying=smoothstep(.41,.94,sin((t*(.74+.11*i)+i*3.1)*.51))
		var data=Color(i+2.42,-1.,sqrt(flying),18.48)
		var use_full=wild.append(i,p,m,data,pupil,eye_axes,field)
		if use_full:
			place(nerves,wild.touches-1,p,m,data)
		var v:MultiMesh=veil if use_full else far_veil
		var k:=1
		if not stopped and data.b>.015:k+=10
		var start:=near_samples if use_full else far_samples
		place(v,start,p,m,data)
		for j in range(1,k):
			var extra=data
			extra.g=-2.-j
			place(v,start+j,p,m,extra)
		if use_full:near_samples+=k
		else:far_samples+=k
	nerves.visible_instance_count=wild.touches
	veil.visible_instance_count=near_samples
	far_veil.visible_instance_count=far_samples
	for group in [wings,beetles,underwings,wild,hover,membranes]:group.finish()
