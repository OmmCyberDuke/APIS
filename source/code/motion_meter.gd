extends RefCounted

# Optional on-screen meter. Measure real presentation intervals independently
# of the simulation's bounded delta. No keys or locations are written to disk.
const GAP_US:=200000
const HOLD_US:=6000000
var last_us:=0
var window_us:=0
var frames:=0
var last_pos:=Vector3.ZERO
var motion_us:=0
var travel:=0.
var delay_us:=0
var expires:=0
var first:=true

func reset():
	last_us=0
	window_us=0
	frames=0
	motion_us=0
	travel=0.
	delay_us=0
	expires=0
	first=true

func pace(cm:float)->String:
	var speed=""
	if cm>=100.:speed="%.2f m/s"%(cm/100.)
	elif cm>=1.:speed="%.1f cm/s"%cm
	elif cm>.004:speed="%.1f mm/s"%(cm*10.)
	else:speed="0 cm/s"
	return speed.replace(".",",")

func tick(now:int,eye:Vector3,direction:bool)->String:
	var step_us=now-last_us
	var step=last_pos.distance_to(eye)
	var init=last_us==0
	last_us=now
	last_pos=eye
	if init or step_us<=0:return ""
	if now>=expires:delay_us=0
	var warning=step_us>=GAP_US and step_us>=delay_us
	if warning:
		delay_us=step_us
		expires=now+HOLD_US
	frames+=1
	window_us+=step_us
	# A station jump while a direction is held must not become walking speed.
	if direction and step<=minf(57.,.00096*step_us+2.):
		motion_us+=step_us
		travel+=step
	if window_us<450000 and not warning and (not first or frames<5):return ""
	first=false
	var fps=1000000.*frames/window_us
	var line="%d FPS"%roundi(fps) if fps>=1. else "<1 FPS"
	if motion_us>0:line+="   ·   "+pace(travel*1000000./motion_us)
	if delay_us>=GAP_US:line+="   ·   %d ms szünet"%roundi(.001*delay_us)
	window_us=0
	frames=0
	travel=0.
	motion_us=0
	return line
