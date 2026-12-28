extends RefCounted
# Coordinates in centimetres. The body tracks and the continuous master
# came from the same clock. Sampling is independent of the display rate.
const DURATION=90.
const RATE=60.
var pair=PackedVector4Array()
var offset=PackedFloat64Array()
var spans=[]
var lookat=Vector3.ZERO
var position=Vector3.ZERO
var angle=26.2
var focal=1.
var intent:=0.

func _init():
	# The same uncut camera path is sampled in the renderer and in F3.
	offset=PackedFloat64Array([0.,0.,0.])
	var reader=FileAccess.open("res://geo/fieldloop.inst",FileAccess.READ)
	pair=reader.get_var(false)
	reader.close()
	var schedule=JSON.parse_string(FileAccess.get_file_as_string("res://geo/tour17.json"))
	if schedule.get("edition",0)==17:spans=schedule.stops
	assert(pair.size()==(roundi(DURATION*RATE)+1)*2)

func sample(time:float):
	var phase=clampf(time,.0,DURATION)*RATE
	var j=mini(floori(phase)*2,pair.size()-4)
	var factor=phase-.5*j
	var eye=pair[j].lerp(pair[j+2],factor)
	var aim=pair[j+1].lerp(pair[j+3],factor)
	lookat=Vector3(aim.x,aim.y,aim.z)
	position=Vector3(eye.x,eye.y,eye.z)
	focal=position.distance_to(lookat)
	angle=eye.w
	intent=aim.w

func pose(rig,time:float):
	sample(time)
	rig.eye=position
	rig.look(lookat)
	rig.wanted_fov=angle
	rig.fov=angle
	rig.lens_distance=rig.radius
	rig.changed=true
	rig.need_focus=false
	rig.tour_focus=intent
	rig.update_lens(1.)

func subject(t:float)->int:
	for span in spans:
		if t>=span[0] and t<span[3]:return int(span[4])
	return -1

func station(t:float,first:int)->int:
	var i=subject(t)
	return i if i>=0 else -1
