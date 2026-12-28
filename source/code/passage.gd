extends RefCounted

# A continuous 13.5 s camera glide along the real entrance and into the middle alley.
# Keys contain world-space eye, point of interest and horizontal framing via vertical FOV.
const PATH=[
	[0.0,Vector3(77,38,163),Vector3(-11.4,16,6),23.8],
	[1.6,Vector3(26.47,12.43,79.18),Vector3(-2.01,4.38,23.18),27.9],
	[3.0,Vector3(3.21,4.1,46.21),Vector3(.32,.68,26.24),34.6],
	[4.4,Vector3(.53,1.485,34.92),Vector3(.19,.62,25.23),43.0],
	[5.46,Vector3(.265,.862,29.28),Vector3(.1,.627,23.5),53.56],
	[6.1,Vector3(.13,.774,26.72),Vector3(.04,.711,21.88),59.6],
	[6.87,Vector3(.04,.738,24.04),Vector3(.036,.915,19.5),64.82],
	[7.94,Vector3(.014,.944,20.80),Vector3(.0,1.942,16.9),71.45],
	[9.13,Vector3(.0,2.52,18.55),Vector3(-.064,4.49,15.56),75.6],
	[10.45,Vector3(.0,5.83,16.72),Vector3(-.10,7.99,13.43),76.6],
	[11.74,Vector3(.0,9.42,14.22),Vector3(-.21,10.38,10.63),75.4],
	[13.5,Vector3(.022,11.02,11.8),Vector3(-.327,11.24,8.29),70.4]]
var sim
var view
var running:=false
var t:=0.
var inbound:=true
var duration:=13.5
var look_offset:=Vector2.ZERO
var flight=preload("circuit.gd").new()
var circling:=false
var parked:=-1.
var rest:=Vector3.ZERO
var rest_fov:=1.
# Synchronise wind, feeding, wing strokes and body motion when F3 is paused.
# Match the warm-up used by the 60 Hz film recorder. Preserve the time
# difference after the viewer takes over, so nothing snaps to a new phase.
var micro_shift:=.0
func face_clock(time:float)->float:
	return time+micro_shift
func abandon():
	parked=-1.
	view.tour_focus=-1.
	sim.prairie.fauna.lane_subject=-1


func turn(angle:Vector2):
	# Tilt is limited against the path's current up/down angle, avoiding a
	# dead zone when looking back from a steep part of the curve.
	var old_pitch=view.pitch
	view.turn(angle)
	look_offset.x=wrapf(look_offset.x+angle.x,-PI,PI)
	look_offset.y+=view.pitch-old_pitch

func build(root):
	sim=root
	view=root.observer

func begin(inwards:bool):
	view.tour_focus=-1.
	sim.prairie.fauna.lane_subject=-1
	circling=false
	parked=-1.
	view.release()
	look_offset=Vector2.ZERO
	inbound=inwards
	running=true
	t=0.0 if inbound else duration
	view.select(1 if inbound else 6)
	view.changed=true
	view.zoom_left=0.
	if sim.ui:
		if sim.ui.panel!="":sim.ui.set_panel("")
		sim.ui.view_changed()
		sim.ui.idle=sim.ui.delay+.7
	seek(t)

func can_continue()->bool:
	return parked>=0. and not running and view.is_garden() and not sim.nest.active and view.eye.distance_to(rest)<.0025 and absf(view.fov-rest_fov)<.001

func through_meadow(restart:=false):
	var resume=not restart and can_continue()
	var yaw=view.yaw
	var pitch=view.pitch
	var start=parked if resume else .0
	view.select(1)
	sim.prairie.fauna.close_id=-1
	sim.prairie.insects.portrait=false
	view.release()
	view.changed=true
	view.zoom_left=.0
	look_offset=Vector2.ZERO
	parked=-1.
	t=start
	circling=true
	running=true
	over_grass()
	if resume:
		look_offset=Vector2(wrapf(yaw-view.yaw,-PI,PI),pitch-view.pitch)
		over_grass()
	if sim.ui:
		if sim.ui.panel!="":sim.ui.set_panel("")
		sim.ui.view_changed()
		sim.ui.idle=sim.ui.delay+.7

func synchronise(at:float):
	var fauna=sim.prairie.fauna
	var raw:float=view.camera_time
	var delta:float=at-raw
	micro_shift=delta+22./60.
	for i in flight.offset.size():
		var anim=fauna.tracks[0] if i==0 else sim.prairie.little[i-1]
		var phase=delta-flight.offset[i]
		if absf(anim.offset-phase)>1.e-9:
			anim.offset=phase
			fauna.last_time=-INF
	fauna.advance_pose(raw)

func update_tracks(time:float):
	if circling and running:
		# advance() will sample once at the final clock value. Stay put
		# while the window has lost focus or the settings page is open.
		if not sim.focused or (sim.ui and sim.ui.panel!=""):synchronise(t)
		return
	if parked>=0.:
		if can_continue():
			synchronise(parked)
			return
		abandon()
	sim.prairie.fauna.advance_pose(time)

func over_grass():
	synchronise(t)
	var fauna=sim.prairie.fauna
	view.field_view=flight.station(t,fauna.first)
	fauna.lane_subject=-1
	flight.pose(view,t)
	fauna.lane_power=clampf(flight.intent*1.54,.0,1.)
	if not look_offset.is_zero_approx():
		var base_pitch=view.pitch
		view.turn(look_offset)
		look_offset.y=view.pitch-base_pitch
		view.update_lens(1.)

func halt(leave_here:=false):
	if circling:
		parked=t if leave_here else -1.
		if not leave_here:
			view.tour_focus=-1.
			sim.prairie.fauna.lane_subject=-1
		rest=view.eye
		rest_fov=view.fov
		circling=false
		if sim.ui:sim.ui.view_changed()
	running=false
	if not look_offset.is_zero_approx():view.need_focus=true
	if sim.ui:sim.ui.wake(2.4)

func advance(dt:float):
	if not running:return
	if not sim.is_qa and (Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_E)):
		halt()
		return
	if circling:
		t=minf(t+dt,flight.DURATION)
		if t>flight.DURATION-.000001:t=flight.DURATION
		over_grass()
		if t>=flight.DURATION:
			halt()
			if look_offset.is_zero_approx():view.select(1)
		return
	t=clampf(t+(dt if inbound else -dt),0.,duration)
	seek(t)
	if (inbound and t>=duration) or (not inbound and t<=0.):
		halt()
		if not inbound:
			if look_offset.is_zero_approx():view.select(1)
			else:view.index=1

func interpolate(a,b,c,d,h:float,pre:float,after:float,span:float):
	# A cubic interpolant with a world-time tangent at each key.
	var ab=(c-a)*span/maxf(.001,pre+span)
	var cd=(d-b)*span/maxf(.001,after+span)
	var h2=h*h
	var h3=h2*h
	return b*(2.*h3-3.*h2+1.)+c*(-2.*h3+3.*h2)+ab*(h3-2.*h2+h)+cd*(h3-h2)

func seek(time:float):
	var k=0
	while k<PATH.size()-2 and time>PATH[k+1][0]:k+=1
	var a=PATH[maxi(0,k-1)]
	var b=PATH[k]
	var c=PATH[k+1]
	var d=PATH[mini(k+2,PATH.size()-1)]
	var span=c[0]-b[0]
	var h=clampf((time-b[0])/span,0.,1.)
	var values=[]
	for i in [1,2,3]:
		values.append(interpolate(a[i],b[i],c[i],d[i],h,b[0]-a[0],d[0]-c[0],span))
	view.eye=values[0]
	var inside=view.eye.z<24.94
	if inside and view.realm!=view.AISLE:
		view.index=6
		view.set_realm(view.AISLE)
	if not inside and view.realm!=view.GARDEN:
		view.index=2
		view.set_realm(view.GARDEN)
	view.look(values[1])
	if not look_offset.is_zero_approx():
		var base_pitch=view.pitch
		view.turn(look_offset)
		look_offset.y=view.pitch-base_pitch
	view.fov=values[2]
	view.wanted_fov=view.fov
	view.lens_distance=view.radius if not inside else minf(1.63,view.radius)
	view.update_lens(1.)
