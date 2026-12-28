extends RefCounted
# Perch-space locomotion on the flat worn crown of the log. One distance
# parameter drives the root and all six feet. A foot's target is held in
# bark space until its next lift, including during turns and long pauses.
const STEP_COUNT=42.
const TAU_PER_STEP=TAU/STEP_COUNT
const PERIOD=20.741
var coxa=PackedVector3Array()
var knee=PackedVector3Array()
var ankle=PackedVector3Array()
var delta=PackedVector3Array()
var phase=PackedFloat32Array()

static func xyz(a):
	return Vector3(float(a[0]),float(a[1]),float(a[2]))

func configure(data,m):
	for k in range(6):
		var leg=data.legs[k]
		coxa.append(xyz(leg[0]))
		knee.append(xyz(leg[1]))
		ankle.append(xyz(leg[2]))
		delta.append(Vector3.ZERO)
		phase.append(0.)
	delta.resize(24)
	phase.resize(24)
	m.set_shader_parameter("coxa",coxa)
	m.set_shader_parameter("knee",knee)
	m.set_shader_parameter("ankle",ankle)

func steps(t:float)->float:
	var x=fposmod(t,PERIOD)
	# Bursts of walking separated by inspection of seeds and the bark.
	var q=6.*smoothstep(.691,2.411,x)+11.*smoothstep(3.018,5.911,x)+4.*smoothstep(7.238,8.981,x)
	q+=9.*smoothstep(10.331,12.623,x)+7.*smoothstep(13.811,16.181,x)+5.*smoothstep(17.231,19.339,x)
	return q

static func route(u:float)->Transform3D:
	var a=TAU_PER_STEP*u
	var x=-.971*cos(a)-.085*cos(2.*a)+.071*sin(3.*a-.391)
	var z=1.241*sin(a)+.11*sin(2.*a-.404)
	var dx=.971*sin(a)+.17*sin(2.*a)+.213*cos(3.*a-.391)
	var dz=1.241*cos(a)+.22*cos(2.*a-.404)
	var theta=atan2(dx,dz)
	var lean=.014*sin(TAU*u)
	var pitch=.009*cos(TAU*u*2.)
	var bob=.0028*cos(TAU*u*2.)
	return Transform3D(Basis(Vector3.UP,theta)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,lean),Vector3(x,bob,z))

func update(m,t:float):
	var u=steps(t)
	var now=route(u)
	var inverse=now.inverse()
	for k in range(6):
		# Two alternating tripods, with a small metachronal lag.
		var bias=.5*float(k%2)+.027*float(k%3)-.021
		var cycle=floorf(u+bias)
		var stage=u+bias-cycle
		var plant_time=cycle-bias+.292
		var v=smoothstep(.587,.998,stage)
		var a=route(plant_time)
		var b=route(plant_time+1.)
		var target=(a*ankle[k]).lerp(b*ankle[k],v)
		target.y=ankle[k].y+.0317*sin(v*PI)
		# Counter-rotate the tarsus while its pad is in contact.
		var vec=a.basis.z.lerp(b.basis.z,v)
		var forward=inverse.basis*vec
		phase[k]=atan2(forward.x,forward.z)
		delta[k]=inverse*target-ankle[k]
	m.set_shader_parameter("step_to",delta)
	m.set_shader_parameter("foot_turn",phase)
