extends Node3D
# APIS • the visible slice of the colony. Distances are centimetres.
var factory=preload("termite_models.gd").new()
var props=preload("termite_props.gd").new()
var flock:Array=[]
var blockers:Array[Vector4]=[]
var targets:Array[Vector4]=[]
var egg_sites:Array[Vector2]=[]
var queen:Node3D
var porter:Node3D
var rng=RandomNumberGenerator.new()
var nest
var marker:=0
var porters=Node3D.new()
const TEAM=146
# Clearances for adults tending eggs, patrolling and carrying forage.
# A third of a millimetre of free space can keep two heads from crossing.
# tools/burrow17.py tests these origins, turning ranges and worker lanes.
const PERCHES={
	148:["soldier",-1.288671,-1.447741,2.947827],
	149:["soldier",0.855158,-4.893975,3.093276],
	150:["soldier",1.16891,-7.999468,0.726903],
	154:["soldier",0.916673,-37.321963,2.570587],
	156:["worker",-1.892503,0.733814,1.001838],
	162:["worker",0.988802,-10.990784,-1.140797],
	168:["worker",-1.808511,-9.262325,1.934607],
	172:["worker",-0.834903,-28.258279,1.528318],
	173:["worker",-1.047284,-29.18631,1.296088],
	177:["worker",1.013367,-30.758853,-1.681339],
	179:["worker",0.992533,-29.000358,-2.245692],
	181:["worker",0.503207,-31.898438,-3.116304],
	182:["nymph",0.514993,-30.618381,12.669997],
	183:["worker",-0.653144,-30.516137,0.170969],
	215:["worker",-1.213082,-40.932311,0.672594],
	221:["worker",1.14474,-43.732242,3.215395],
	228:["worker",3.315265,-43.272555,2.980816],
	233:["worker",-3.874065,-42.901028,1.591495],
	234:["worker",-3.89162,-43.483703,1.728253],
	235:["worker",4.269764,-40.737452,-1.346993]}
var stream:PackedVector3Array
var circuit:=0.
var delivery:=0.
var props_on_floor=[]

static func floor_at(z:float)->float:
	return -2.*smoothstep(20.,24.,-z)-smoothstep(33.,37.,-z)

static func ground(x:float,z:float)->Vector3:
	return Vector3(x,floor_at(z)+.003,z)

func decorate(thing:Node3D,x:float,z:float,s:float):
	add_child(thing)
	thing.position=ground(x,z)
	thing.scale*=s
	props_on_floor.append(thing)

func spawn(caste:String,x:float,z:float,heading:float,mode:="",a:=0.,b:=0.,c:=0.):
	var id=flock.size()
	if PERCHES.has(id):
		var pin=PERCHES[id]
		assert(caste==pin[0])
		x=pin[1]
		z=pin[2]
		heading=pin[3]
	var bug=factory.create(caste,id)
	if mode=="haul":porters.add_child(bug)
	else:add_child(bug)
	bug.position=ground(x,z)
	bug.rotation.y=heading
	var prop=null
	if mode=="haul":
		prop=props.fragment(id)
		bug.add_child(prop)
		prop.position=Vector3(0,.06,-.332)
		prop.rotation.z=rng.randf_range(-.27,.27)
		prop.rotation.y=rng.randf_range(-.27,.27)
	# origin, yaw, motion, phase, speed, radius, cargo, species
	flock.append([bug,bug.position,heading,mode,a,b,c,prop,caste])
	return bug

func build(owner_nest):
	nest=owner_nest
	nest.hill.add_child(porters)
	porters.name="A táplálék útja"
	var route_file=FileAccess.open("res://geo/trail15.inst",FileAccess.READ)
	circuit=route_file.get_float()
	delivery=route_file.get_float()
	var q=route_file.get_buffer(route_file.get_length()-8).to_float32_array()
	route_file.close()
	stream.resize(q.size()/3)
	for j in stream.size():stream[j]=Vector3(q[j*3],q[j*3+1],q[j*3+2])
	rng.seed=41729
	# Irregular, lobed combs stand on separate patches of soil alongside the trail.
	for spot in [Vector3(-3.55,1.07,-12.1),Vector3(-4.1,.99,-16.46),Vector3(3.41,1.08,-14.5),
				Vector3(4.14,.72,-10.65),Vector3(-1.83,.56,-18.48),Vector3(4.41,.84,-17.87),
				Vector3(1.95,.49,-10.56),Vector3(-5.96,.68,-10.47)]:
		var s:float=spot.y
		var comb=props.comb(marker)
		decorate(comb,spot.x,spot.z,s)
		blockers.append(Vector4(spot.x,1.*s,spot.z,1.62*s))
		targets.append(Vector4(spot.x,1.07*s,spot.z,1.89*s))
		marker+=1
	for site in [Vector2(-1.38,1.4),Vector2(2.07,-.2),Vector2(2.6,.64),Vector2(-2.41,-2.),
			Vector2(-1.32,-8.22),Vector2(1.02,-11.75),Vector2(-1.86,-14.73),Vector2(1.18,-16.17)]:
		decorate(props.grass(marker),site.x,site.y,rng.randf_range(.68,1.29))
		marker+=1
	for site in [Vector2(-1.07,-28.76),Vector2(-1.89,-29.47),Vector2(-2.47,-28.48),
				Vector2(1.48,-30.25),Vector2(1.66,-28.53),Vector2(.63,-31.2),
				Vector2(-1.22,-31.03),Vector2(2.22,-27.35),Vector2(-2.14,-26.44)]:
		var s=rng.randf_range(.8,1.18)
		decorate(props.eggs(marker),site.x,site.y,s)
		var eggs=ground(site.x,site.y)+Vector3.UP*.1
		targets.append(Vector4(eggs.x,eggs.y,eggs.z,.42*s))
		egg_sites.append(site)
		marker+=1
	# Two one-way lanes form a continuous returning loop, including deposition
	# of plant material near the fungus gardens. No teleportation at the turns.
	for i in TEAM:
		var bug=spawn("worker",0.,0.,0.,"haul",(i+.13*sin(i*1.361))/float(TEAM),1.02,0.)
		bug.visible=false
		if i==5:porter=bug
	# Separate watch posts, red-headed soldiers turn and tap their antennae.
	for p in [Vector3(-.84,3.54,.12),Vector3(1.59,2.4,-3.65),Vector3(-1.48,2.32,-1.47),
				Vector3(.93,2.48,-5.7),Vector3(1.15,.84,-8.),Vector3(-1.21,.66,-19.8),
				Vector3(.96,3.5,-25.1),Vector3(-1.05,2.91,-32.),Vector3(.88,2.4,-37.32)]:
		spawn("soldier",p.x,p.z,p.y,"sentry",rng.randf_range(0,TAU))
	for p in [Vector2(-1.04,1.136),Vector2(-2.09,.86),Vector2(-1.9,-1.18),Vector2(1.33,-.39),
			Vector2(2.22,-1.1),Vector2(1.22,.61),Vector2(-.83,-7.2),Vector2(1.07,-10.94),
			Vector2(-1.22,-12.32),Vector2(-1.22,-13.47),Vector2(-1.81,-14.08),
			Vector2(1.18,-15.28),Vector2(1.17,-13.92),Vector2(-2.03,-9.41),
			Vector2(-2.93,-14.21),Vector2(2.54,-12.11),Vector2(1.22,-17.63)]:
		spawn("worker",p.x,p.y,PI*.5*signf(-p.x),"tend",rng.randf_range(0.,TAU))
	# Nursery attendants and young. Keep walking lanes clear of the egg clutches.
	for i in egg_sites.size():
		var p=egg_sites[i]
		var side=1. if p.x<0 else -1.
		var dir=Vector2(side*.74,.47*signf(sin(i+1.)))
		spawn("worker",p.x+dir.x,p.y+dir.y,atan2(dir.x,dir.y),"tend",i*.95)
		if i!=0:spawn("nymph",p.x-.15,p.y+.61,float(i)*2.5,"tend",i*1.6)
	for i in 20:
		var z=-19.4-(i%10)*1.95
		spawn("worker",-.19 if i<10 else .23,z,0.,"procession",float(i)/20.,.84)
	queen=spawn("queen",.16,-42.33,PI*.5)
	spawn("king",-2.93,-43.27,2.2,"sentry",.54)
	# Several smaller collision spheres preserve the shape of the royal pair.
	for i in 9:
		var x=-3.13+.771*i
		var r=.22 if i==0 else (.49 if i in [1,8] else .824)
		var pt=Vector4(x,-3.+r*.85,-42.33,r)
		targets.append(pt)
		blockers.append(pt)
	for i in 13:
		var x=-3.48+i*.575+rng.randf_range(-.112,.125)
		var dz=.68 if i<3 else 1.18-.37*smoothstep(9.,12.,float(i))
		for sign_z in [-1,1]:
			if (sign_z<0 and i<4) or (sign_z>0 and i in [3,7,11]):continue
			var z=-42.33+(dz+rng.randf_range(-.123,.337))*sign_z
			spawn("worker",x,z,(0. if sign_z>0 else PI)+rng.randf_range(-.97,.83),"tend",i*2.35+sign_z)
	for side in [-1,1]:
		for i in 5:
			spawn("worker",side*(4.06+.21*cos(i)), -40.72-i*.73, -side*PI*.5,"tend",i*1.65)
	tick(.001,Vector3.ZERO)

# Two half-circles join straight stretches with tangent continuity.
func route(distance:float,head:float,tail:float,width:float)->Vector2:
	var span=head-tail
	var arc=PI*width
	var s=fposmod(distance,2.*(span+arc))
	if s<span:return Vector2(-width,head-s)
	s-=span
	if s<arc:return Vector2(-width*cos(s/width),tail-width*sin(s/width))
	s-=arc
	if s<span:return Vector2(width,tail+s)
	s-=span
	return Vector2(width*cos(s/width),head+width*sin(s/width))

func track(dist:float,upper:bool)->Vector3:
	if upper:
		var u=fposmod(dist,circuit)*(stream.size()/circuit)
		var lower=floori(u)%stream.size()
		return stream[lower].lerp(stream[(lower+1)%stream.size()],u-floorf(u))
	var p=route(dist,-18.81,-39.62,.31)
	var z=p.y
	var offset=.047*sin(z*2.3)+.043*sin(z*1.4)
	offset+=.116*cos(z*.883)
	return ground(p.x+offset,z)

func freight(t:float,eye:Vector3):
	var slope=tan(deg_to_rad(nest.app.camera.fov*.5))
	porters.visible=absf(eye.x)<57. and eye.z> -34. and eye.z<143. and absf(eye.y)<66. and nest.hill.throat.visible
	if not porters.visible:return
	for i in TEAM:
		var rec=flock[i]
		var bug:MeshInstance3D=rec[0]
		var phase:float=rec[4]
		var d=fposmod(phase*circuit+t*rec[5]+.062*sin(t*3.1+phase*39.),circuit)
		var pos=track(d,true)
		var gap=eye.distance_squared_to(pos)
		bug.visible=gap<1510. and (eye.z<22. or pos.z>5.5)
		if not bug.visible:continue
		bug.position=pos
		var tangent=track(d+.093,true)-track(d-.093,true)
		bug.rotation=Vector3(atan2(tangent.y,Vector2(tangent.x,tangent.z).length()),atan2(-tangent.x,-tangent.z),0.)
		bug.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if gap<216. else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mask=preload("hill.gd").EARTH_LAYER
		if pos.z>43.:mask|=1
		if bug.layers!=mask:bug.layers=mask
		var item:MeshInstance3D=rec[7]
		item.visible=d<delivery+.18 and i%4!=3
		if item.visible:
			item.layers=mask
			item.scale=Vector3.ONE*maxf(.025,smoothstep(0.,.42,d)*(1.-smoothstep(delivery-.22,delivery+.18,d)))
		bug.detail(gap,slope)
		factory.animate(bug,t,rec[5]+.1922*cos(t*3.1+phase*39.),t*rec[5]+.062*sin(t*3.1+phase*39.))

func tick(t:float,eye:Vector3):
	var slope=tan(deg_to_rad(nest.app.camera.fov*.5))
	# Visibility belongs to the underground scene. Depth testing against
	# the true tunnel, not distance from the lens, hides the royal pair,
	# attendants and nursery. The engine still culls off-screen objects.
	for i in range(TEAM,flock.size()):
		var rec=flock[i]
		var bug:Node3D=rec[0]
		var pos:Vector3=rec[1]
		var speed=0.
		var travelled:=NAN
		var phase:float=rec[4]
		var dir:float=rec[2]
		match rec[3]:
			"procession":
				var upper=false
				var loop=2.*(20.81+PI*.31)
				var d=fposmod(phase*loop+t*rec[5]+.062*sin(t*3.1+phase*39.),loop)
				travelled=t*rec[5]+.062*sin(t*3.1+phase*39.)
				speed=rec[5]+.1922*cos(t*3.1+phase*39.)
				pos=track(d,upper)
				var tangent=track(d+.035,upper)-track(d-.035,upper)
				dir=atan2(-tangent.x,-tangent.z)
				bug.rotation=Vector3(atan2(tangent.y,Vector2(tangent.x,tangent.z).length()),dir,0.)

			"sentry":
				bug.rotation.y=dir+.12*sin(2.*t+phase)+.055*cos(t*4.8+phase)
			"tend":
				# Tending workers advance, pause, clean and back up a few steps.
				# Absolute travel keeps the feet registered on a frame-by-frame seek.
				var freq=1.169+.271*cos(phase*3.738)
				var when=t*freq+phase+.294*sin(t*.614+phase*1.517)
				var dt=freq+.294*.614*cos(t*.614+phase*1.517)
				var leg=cos(when)
				var reach=sin(when)
				var drift=.037 if rec[8]=="nymph" else .079
				travelled=drift*reach*(1.+.5*leg*leg)
				pos+=Vector3(-sin(dir),0,-cos(dir))*travelled
				bug.rotation.y=dir+.131*sin(2.01*t+phase)+.087*sin(when*1.76+.154*phase)
				speed=absf(1.5*drift*dt*leg*leg*leg)
		bug.position=pos
		if bug==queen:bug.position.y-=.008
		bug.detail(pos.distance_squared_to(eye),slope)
		factory.animate(bug,t,speed,travelled)
