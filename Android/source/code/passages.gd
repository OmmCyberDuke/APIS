extends RefCounted
# Test the production observer against the real, packed hill and gallery grids.
var fail:=0
func expect(flag:bool,label:String):
	if not flag:
		fail+=1
		print("FAIL ",label)
func key(code:int,down:bool):
	var e=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func run(app)->int:
	var n=app.nest
	var rig=app.observer
	var lowest=INF
	var previous:Vector3
	var largest=0.
	var at=0.
	var checksum=n.hill.voxels.size()
	print("air volume ",checksum)
	n.approach()
	expect(n.near_gate() and not n.active,"outside entrance")
	previous=rig.eye
	for j in range(-816,2761):
		var sec=float(j)/60.
		n.seek(sec)
		var d=n.clearance(rig.eye)
		if d<lowest:
			lowest=d
			at=sec
		largest=maxf(largest,rig.eye.distance_to(previous))
		previous=rig.eye
	print("rail t=",at," min=",lowest," max_step=",largest)
	expect(lowest>.115 and largest<.34,"safe continuous rail")
	for k in range(7):
		n.enter(app,k)
		expect(n.active and n.clearance(rig.eye)>.115,"station "+str(k))
		n.toggle_tour(true)
		previous=rig.eye
		largest=0.
		lowest=INF
		for i in 2000:
			if not n.touring:break
			n.advance(.03)
			largest=maxf(largest,rig.eye.distance_to(previous))
			lowest=minf(lowest,n.clearance(rig.eye))
			previous=rig.eye
		print("Exit ",k," ",rig.eye-n.ORIGIN," min ",lowest," gap ",largest)
		expect(n.near_gate() and not n.active and not n.touring and lowest>.1 and largest<1.8,"exit "+str(k))
	n.approach()
	n.toggle_tour()
	previous=rig.eye
	largest=0.
	for i in 2200:
		if not n.touring:break
		n.advance(.03)
		largest=maxf(largest,rig.eye.distance_to(previous))
		previous=rig.eye
	expect(n.active and not n.touring and largest<1. and (rig.eye-n.ORIGIN).z< -40.,"enter from outside")
	for cfg in [[.4258335,60,false],[1.,30,false],[4.,20,true],[.25,24,true]]:
		n.approach()
		rig.manual_speed=cfg[0]
		var step=1./cfg[1]
		var delta=0.
		lowest=INF
		if cfg[2]:key(KEY_SHIFT,true)
		for cmd in [KEY_UP,KEY_DOWN]:
			var inward=cmd==KEY_UP
			key(cmd,true)
			delta=0.
			for i in range(cfg[1]*46):
				rig.tick(step,true)
				n.sync_space()
				lowest=minf(n.clearance(rig.eye),lowest)
				var p=rig.eye-n.ORIGIN
				delta+=step
				if (inward and p.z<7.) or (not inward and p.z>=78.):break
			key(cmd,false)
			print("Steering ",cfg," ",cmd," t=",delta," ",rig.eye-n.ORIGIN," min ",lowest)
			expect(n.active==inward and lowest>.1 and delta<45.99,"manual passage")
		if cfg[2]:key(KEY_SHIFT,false)
	print("PASSAGE failures=",fail)
	return int(fail!=0)
