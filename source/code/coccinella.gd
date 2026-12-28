extends RefCounted
# Ground contact for four beetles on flowers with independent normals,
# diameters and animation phases. All frames are computed analytically
# so entering portrait mode mid-step or seeking a movie does not jump.
const LABELS=["daisy8","daisy4","daisy7","daisy14"]
const PERIOD=19.783
const STEPS=32.
var coat:ShaderMaterial
var wing:ShaderMaterial
var legs=[]
var delta=PackedVector3Array()
var yaw=PackedFloat32Array()
var cfg
var sizes:Array[float]=[]
var heads:Array[Transform3D]=[]
var scale_factors=[1.,1.074,.943,.843]
var names=LABELS

static func xyz(a):
	return Vector3(float(a[0]),float(a[1]),float(a[2]))

func build(host):
	cfg=JSON.parse_string(FileAccess.get_file_as_string("res://geo/glint_coccinella.json"))
	for label in LABELS:
		sizes.append(float(host.sizes[label]))
		heads.append(Transform3D(host.normals[label],host.meadow[label]))
	coat=host.polish(14,cfg)
	wing=host.polish(14,cfg,true)
	var col=[]
	for j in 4:col.append(PackedVector3Array())
	for segment in cfg.legs:
		for j in 4:col[j].append(xyz(segment[j]))
	legs=col
	for i in 3:coat.set_shader_parameter(["coxa","knee","ankle"][i],legs[i])
	delta.resize(24)
	yaw.resize(24)

func walk(t:float,i:int)->float:
	var x=fposmod(t*([1.,1.061,.912,.789][i])+i*3.761+.871,PERIOD)
	var steps=6.*smoothstep(.212,2.079,x)+5.*smoothstep(3.229,4.873,x)
	steps+=8.*smoothstep(5.661,7.636,x)+3.*smoothstep(8.832,9.279,x)
	steps+=6.*smoothstep(14.029,16.493,x)+4.*smoothstep(17.352,18.792,x)
	return steps

func air(t:float,i:int)->Vector4:
	if i>=2:return Vector4.ZERO
	var x=fposmod(t*([1.,1.061][i])+i*3.761+.871,PERIOD)
	var open=smoothstep(9.893,10.103,x)-smoothstep(13.328,13.511,x)
	var unfold=smoothstep(10.03,10.169,x)-smoothstep(13.119,13.373,x)
	var stroke=smoothstep(10.124,10.252,x)-smoothstep(13.002,13.143,x)
	var journey=smoothstep(10.212,13.041,x)
	return Vector4(open,unfold,stroke,journey)

func local_route(u:float,i:int)->Transform3D:
	var a=TAU*u/STEPS+i*2.381+.581
	var radius=(.223+.018*sin(2.*a)+.022*cos(a+.673))*sizes[i]
	var rot=Basis(Vector3.UP,a)
	return Transform3D(rot,-rot.x*radius-rot.y*(.033*sizes[i]))

func path(i:int,t:float)->Transform3D:
	var x=air(t,i)
	var s:float=scale_factors[i]
	var base=local_route(walk(t,i),i)
	var angle=x.w*TAU
	var fly=sin(PI*x.w)
	var turn=Basis(Vector3.UP,angle)
	var spin=Basis(Vector3.RIGHT,-.368*x.z+.24*fly+.141*sin(2.*angle)*fly)
	var bank=Basis(Vector3.BACK,.177*fly*sin(angle*1.5))
	var natural=base.basis*turn*spin*bank
	var root=heads[i]
	var host=root.origin+preload("blossom.gd").sway(root.origin,t)
	var away=Vector3(3.24*(1.-cos(angle)),6.441*fly+.61*fly*sin(angle*3.),3.61*sin(angle))
	var now=Transform3D(root.basis*natural.scaled(Vector3.ONE*s),host+root.basis*(base.origin+base.basis*away))
	return now

static func disc(radius:float)->float:
	var r=clampf(radius,0.,.861)
	var d=r*r
	return -.021-.083*d-.132*d*d-.240*d*d*d*d-.062*exp(-d*79.)+.023*smoothstep(.56,.742,r)

func plants(index:int,t:float):
	var u=walk(t,index)
	var x=air(t,index)
	var now=local_route(u,index)
	var inverse=now.inverse()
	var s:float=scale_factors[index]
	var plant_radius=sizes[index]
	for k in range(6):
		var bias=.5*float(k%2)+.031*float(k%3)-.021
		var cycle=floorf(u+bias)
		var stage=u+bias-cycle
		var plant_time=cycle-bias+.288
		var v=smoothstep(.58,1.,stage)
		var a=local_route(plant_time,index)
		var b=local_route(plant_time+1.,index)
		var ankle:Vector3=legs[2][k]
		var q:Vector3=legs[3][k]
		var mid=(a*(s*q)).lerp(b*(s*q),v)
		var target=(a*(s*ankle)).lerp(b*(s*ankle),v)
		var height=disc(Vector2(mid.x,mid.z).length()/plant_radius)*plant_radius
		var lower=disc(Vector2(target.x,target.z).length()/plant_radius)*plant_radius
		target.y=clampf(.62*height+.38*lower,-.085,-.009)-.003+s*(ankle.y+.0234*sin(PI*v))
		var forward=inverse.basis*a.basis.z.lerp(b.basis.z,v)
		var down=(inverse*target)/s-ankle
		var fold=Vector3(-.051*signf(ankle.x),-.021-(.019 if k%3==2 else .0),-.117+.047*float(k%3))
		var pos=6*index+k
		delta[pos]=down.lerp(fold,x.z)
		yaw[pos]=lerpf(atan2(forward.x,forward.z),.431*signf(ankle.x),x.z)

func upload():
	coat.set_shader_parameter("step_to",delta)
	coat.set_shader_parameter("foot_turn",yaw)
