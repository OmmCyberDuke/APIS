extends RefCounted
# Optional capture of the same sequence as F3. All coordinates in cm.
var sim
var start=0.
var lead:=0
var rate=60.
func setup(world,args):
	sim=world
	for a in args:
		if a.begins_with("start="):start=float(a.trim_prefix("start="))
		if a.begins_with("lead="):lead=int(a.trim_prefix("lead="))
		if a.begins_with("rate="):rate=float(a.trim_prefix("rate="))
	sim.passage.through_meadow(true)
func apply(i:int)->float:
	var path=sim.passage
	path.t=clampf(start+(i-lead)/rate,0.,path.flight.DURATION)
	sim.observer.camera_time=path.t+22./60.
	path.over_grass()
	return sim.observer.camera_time
