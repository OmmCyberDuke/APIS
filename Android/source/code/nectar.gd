extends RefCounted
# Mouth and flower share the same analytical pose for rendering, the movie,
# and the moving camera. All lengths are centimetres.
const Bloom=preload("blossom.gd")
const INTERVAL:=.442
var apertures:=PackedVector3Array()
var axes:=PackedVector3Array()
var radius:=PackedFloat32Array()
var station:Dictionary
var last_index:=-31273
var current:int
var upcoming:int
var crossing:=0.
var insertion:=0.

func setup(params:Dictionary, azimuth:float):
	station=params
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://geo/nectar.json"))
	var b=Basis(Vector3.UP,azimuth)
	for item in data:
		apertures.append(station.target+b*Vector3(item[0],item[1],item[2])*station.span)
		axes.append(b*Vector3(item[3],item[4],item[5]))
		radius.append(item[6]*station.span)

func step(time:float)->float:
	var pause=smoothstep(.15,.927,.5+.5*cos(time*1.168))
	return .064*sin(time*2.35)*pause+.026*cos(time*.771)

func pose(time:float)->Transform3D:
	var pause=smoothstep(.15,.927,.5+.5*cos(time*1.168))
	var angle=-.21+.344*sin(.739*time)+.194*cos(1.158*time)+.067*pause*sin(3.21*time)
	var plane:Basis=station.plane*Basis(Vector3.UP,-angle)
	var body=plane*Basis(Vector3.BACK,.221)
	var p:Vector3=station.target+Bloom.sway(station.target,time)
	p+=plane*Vector3(-.167,-.023,0.)*station.size+body.x*step(time)
	return Transform3D(body,p)

func choose(i:int)->int:
	# Aim across a small arc of the disc. Use the actual nearest open throat,
	# avoiding reverse motion while the bee stands nearly still.
	var t=(float(i)+.341)*INTERVAL
	var shift=Vector3(.391+.026*sin(2.07*i),-.026,.071*sin(1.817*i)+.029*cos(.615*i))
	var free=pose(t)*(shift*station.size)-Bloom.sway(station.target,t)
	var score=999.
	var which=0
	for k in apertures.size():
		var delta:Vector3=station.plane.transposed()*(apertures[k]-free)
		var d=delta.x*delta.x+delta.z*delta.z+.071*delta.y*delta.y
		if d<score:
			score=d
			which=k
	return which

func goal(time:float,xf:Transform3D)->Vector3:
	var t=time/INTERVAL
	var i=floori(t)
	if i!=last_index:
		current=upcoming if i==last_index+1 else choose(i)
		upcoming=choose(i+1)
		last_index=i
	crossing=smoothstep(.622,.9997,t-i)
	var lift=sin(PI*crossing) if current!=upcoming else 0.
	var wave=.5+.5*sin(TAU*(5.32+.416*sin(station.seed))*time+station.seed)
	insertion=.019+.041*(.5-.5*cos(PI*wave))-.097*lift
	var tip=apertures[current].lerp(apertures[upcoming],crossing)
	var n=axes[current].lerp(axes[upcoming],crossing).normalized()
	var goal_world=tip+Bloom.sway(tip,time)-n*insertion
	return xf.basis.transposed()*(goal_world-xf.origin)/station.size
