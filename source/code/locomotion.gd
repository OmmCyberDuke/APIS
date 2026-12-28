extends RefCounted
# Per actor. Positions, contacts and the inverse bind transformations share
# one clock so pausing or scrubbing to any time also freezes individual toes.
const STRIDE=58
const HZ=60.
var data:=PackedVector4Array()
var frame:=PackedVector4Array()
var bones:=PackedVector4Array()
var sight:=PackedVector4Array()
var lens:=PackedVector4Array()
var trail:=PackedVector4Array()
var plume:=PackedVector4Array()
var mount:=Transform3D.IDENTITY
var surface:=Transform3D.IDENTITY
var pose:=Transform3D.IDENTITY
var heading:=0.
var looking:=0.
var lift:=0.
var weight:=0.
var beat:=0.
var food:=0.
var brush:=0.
var drive:=0.
var bend:=0.
var still:=false
var last:=-INF
var offset:=0.
var duration:=0.
var name:String
var active:=false

func _init(key:String,initial:Transform3D,rest:bool):
	name=key
	pose=initial
	mount=initial
	surface=initial
	heading=atan2(initial.basis.z.x,initial.basis.z.z)
	still=rest
	var path="res://geo/motion_"+name+".inst"
	if not FileAccess.file_exists(path) or still:return
	var reader=FileAccess.open(path,FileAccess.READ)
	data=reader.get_var(false)
	reader.close()
	assert(data.size()%STRIDE==0 and data.size()>STRIDE)
	duration=float(data.size())/(STRIDE*HZ)
	frame.resize(STRIDE)
	bones.resize(48)
	var path2="res://geo/watch_"+name+".inst"
	if FileAccess.file_exists(path2):
		var camera=FileAccess.open(path2,FileAccess.READ)
		sight=camera.get_var(false)
		camera.close()
		assert(sight.size()*STRIDE==data.size()*4)
		lens.resize(4)
	if key=="squirrel":
		var fan=FileAccess.open("res://geo/plume_squirrel.inst",FileAccess.READ)
		trail=fan.get_var(false)
		fan.close()
		assert(trail.size()*STRIDE==data.size()*26)
		plume.resize(26)
	active=true

static func xyz(v:Vector4)->Vector3:
	return Vector3(v.x,v.y,v.z)
func sample(time:float)->bool:
	if not active:return false
	time+=offset
	if last==time:return false
	last=time
	var x=fposmod(time,duration)*HZ
	var t=x-floorf(x)
	var a=(floori(x)*STRIDE)%data.size()
	var b=(a+STRIDE)%data.size()
	for j in STRIDE:frame[j]=data[a+j].lerp(data[b+j],t)
	for j in 48:bones[j]=frame[j+10]
	var basis=Basis(xyz(frame[1]),xyz(frame[2]),xyz(frame[3])).orthonormalized()
	if not sight.is_empty():
		var ia=floori(x)*4%sight.size()
		var ib=(ia+4)%sight.size()
		for q in 4:lens[q]=sight[ia+q].lerp(sight[ib+q],t)
	if not trail.is_empty():
		var pa=floori(x)*26%trail.size()
		var pb=(pa+26)%trail.size()
		for q in 26:plume[q]=trail[pa+q].lerp(trail[pb+q],t)
	pose=Transform3D(basis,xyz(frame[0]))
	heading=lerp_angle(data[a+4].w,data[b+4].w,t)
	surface=Transform3D(Basis(Vector3.UP,heading),xyz(frame[4]))
	mount=surface
	food=frame[0].w
	beat=frame[1].w
	weight=frame[2].w
	lift=frame[3].w
	drive=frame[5].x
	looking=frame[5].y
	bend=frame[5].z
	brush=frame[5].w
	return true
