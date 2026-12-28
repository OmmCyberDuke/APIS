extends RefCounted

# Visible rendering with the normal input path, local test events only.
var app
var rig
var marks=[]
var held=[]
var results=[]
var previous=Vector3.ZERO
var stamp:=0
var began:=0
var stutter:int=0
var missed:int=0
var records=[]
var speed:=.42583356695048274
var i:=-1
var frames:=0
var frame_gap:=0.
var moved:=0.
var stalled:=0
var gap:=0
var last_us:=0
var biggest:=""
var old_pos
var dead:=0

func setup(context):
	app=context
	rig=context.observer
	rig.manual_speed=speed
	marks=[
		["preheat",22,[]],
		["meadow_up",49,[KEY_UP]],
		["meadow_down",49,[KEY_DOWN]],
		["meadow_left",63,[KEY_LEFT]],
		["meadow_right",63,[KEY_RIGHT]],
		["flower_to_sky",181,[KEY_UP]],
		["restore_field",36,[KEY_DOWN]],
		["close_out",181,[KEY_DOWN]],
		["hedgehog",125,[KEY_RIGHT]],
		["hive_route",36,[]],
		["route_arrows",50,[KEY_LEFT]],
		["first_nest",36,[]],
		["nest_tour",14,[]],
		["nest_override",36,[KEY_UP]],
		["nest_side",35,[KEY_RIGHT]],
		["back",62,[KEY_LEFT]],
		["paused",40,[]],
		["paused_key",47,[KEY_RIGHT]],
		["end",5,[]]]
	app.limit=900000
func key(k:int,down:bool):
	var e=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func set_chord(keys):
	for k in held:
		if k not in keys:key(k,false)
	for k in keys:
		if k not in held:key(k,true)
	held=keys.duplicate()

func begin_mark():
	var code=marks[i][0]
	match code:
		"flower_to_sky":
			app.prairie.observe(app,3)
			rig.turn(Vector2(.013,1.76))
		"restore_field":app.prairie.observe(app,6)
		"close_out":app.prairie.observe(app,2)
		"hedgehog":app.prairie.observe(app,1)
		"hive_route":
			app.change_view(1)
			app.travel()
		"first_nest":app.nest.enter(app,0)
		"nest_tour":app.nest.toggle_tour()
		"back":app.change_view(1)
		"paused":app.still.toggle(app)
		"end":
			if app.still.frozen:app.still.toggle(app)
	set_chord(marks[i][2])
	frame_gap=0.
	moved=0.
	stalled=0
	dead=0
	gap=0
	frames=0
func next():
	var start=Time.get_ticks_usec()
	if i>=0:
		var dt_ms=(start-stamp)/1000.
		frame_gap=maxf(frame_gap,dt_ms)
		if dt_ms>stutter:
			stutter=ceili(dt_ms)
			biggest=marks[i][0]+"@"+str(frames)
		var d=previous.distance_to(rig.eye)
		moved+=d
		if not held.is_empty():
			for code in held:
				if not Input.is_key_pressed(code):missed+=1
			if d<.0004:
				dead+=1
				stalled+=1
				gap=maxi(gap,dead)
			else:dead=0
		if dt_ms>100.:
			print("PAUSE ",marks[i][0]," @",frames," ",snapped(dt_ms,.1),"ms, CPU ",snapped((last_us-stamp)/1000.,.1),"ms. Eye ",rig.eye)
		if frames==marks[i][1]:
			if app.ui and app.ui.show_fps:
				var meter=app.ui.fps_tag
				print("HUD ",marks[i][0]," ",meter.text)
				if marks[i][0]=="flower_to_sky":
					if not meter.visible or not "m/s" in meter.text or meter.get_rect().end.x>app.get_viewport().get_visible_rect().end.x:
						push_error("Missing or clipped flight meter")
			print("DRIVE %s n=%d moved=%.3f peak=%.1fms still=%d longest=%d radius=%.3f"%[marks[i][0],frames,moved,frame_gap,stalled,gap,rig.radius])
	if i<0 or frames==marks[i][1]:
		i+=1
		if i>=marks.size():
			print("ROAD DONE missed=",missed," peak=",stutter,"ms ",biggest)
			app.get_tree().quit(0 if missed==0 else 1)
			return
		begin_mark()
	stamp=start
	previous=rig.eye
	frames+=1
func post():
	last_us=Time.get_ticks_usec()
