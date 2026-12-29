extends RefCounted

# Deterministic camera used only by the movie writer. The same models, lights,
# real-time animations and soundscape run in the interactive scene.
const CUTS=[0.,4.,7.5,11.,16.4,26.8,30.,34.5,37.5,40.5,43.5,46.,48.5,50.5,53.8,57.4,60.2,62.9,65.4,68.,70.5,74.,77.4,80.]
const VIEWS=[1,12,2,3,1,11,4,9,5,8,10,7,7,7,7,7,7,7,7,7,7,1,1]
const GARDEN={12:1,13:0,14:4,15:2,16:5,17:6,18:8,19:7,20:9,21:10}
var sim
var camera
var last:=-1
var start:=0.
var rate:=60.
var lock:=-1
var lead:=0

func setup(world,args):
	sim=world
	camera=world.observer
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_HIGH,false)
	for item in args:
		if item.begins_with("start="):start=float(item.trim_prefix("start="))
		if item.begins_with("rate="):rate=float(item.trim_prefix("rate="))
		if item.begins_with("lock="):lock=int(item.trim_prefix("lock="))
		if item.begins_with("lead="):lead=int(item.trim_prefix("lead="))

func apply(i:int)->float:
	var time=start+float(i-lead)/rate
	var shot=0
	while shot<CUTS.size()-2 and time>=CUTS[shot+1]:shot+=1
	if lock>=0:shot=lock
	if shot!=last:
		if GARDEN.has(shot):camera.enter_bloom(GARDEN[shot])
		else:camera.select(VIEWS[shot])
		last=shot
		print("Reel ",shot," frame ",i," @",time)
	var u=clampf((time-CUTS[shot])/(CUTS[shot+1]-CUTS[shot]),0.,1.)
	var v=.55*u+.45*smoothstep(0.,1.,u)
	var local=time-CUTS[shot]
	var now=time+.43
	camera.camera_time=now
	var pose=camera.SHOTS[VIEWS[shot]-1]
	var eye=pose[0]
	var focus=pose[1]
	var fov=pose[2]
	match shot:
		0:
			eye=Vector3(54.,46.,194.).lerp(Vector3(81.,38.,159.),v)
			focus=Vector3(-12.,15.,12.).lerp(Vector3(-10.,16.,6.),v)
			fov=lerpf(26.56,26.3,v)
		1:
			now=time-CUTS[1]+.186
			eye=Vector3(1.23,2.52,4.92).lerp(Vector3(2.15,1.73,4.39),v)
			focus=Vector3(-.368,.509,0.)
			fov=lerpf(26.9,29.,v)
		2:
			now=1.6+local
			eye=Vector3(11.45,6.27,45.55).lerp(Vector3(4.44,3.8,43.72),v)
			focus=Vector3(1.82,.38,28.96).lerp(Vector3(-1.26,.59,28.53),v)
			fov=lerpf(30.8,27.7,v)
		3:
			now=local+.27
			var approach=.14*u+.86*smoothstep(.106,.849,u)
			var tight=sim.bees.eye_pose(now)
			camera.eye_macro=true
			var initial=Vector3(1.05,1.94,33.13)
			eye=initial.lerp(tight*(camera.EYE_OFFSET*.936),approach)
			focus=Vector3(-.168,.335,29.992).lerp(tight.origin,approach)
			fov=lerpf(21.34,18.61,approach)
		4:
			camera.changed=true
			sim.passage.seek(3.1+10.4*u)
			return local+3.628
		5:
			eye=Vector3(10.,7.16,9.3).lerp(Vector3(8.67,7.44,12.19),v)
			fov=31.2
		6:
			eye=Vector3(8.82,14.89,4.55).lerp(Vector3(5.39,12.52,1.87),v)
			focus=Vector3(-.165,12.86,1.17)
			fov=lerpf(27.13,25.4,v)
		7:
			eye=Vector3(4.89,13.72,5.95).lerp(Vector3(3.88,13.24,5.11),v)
			focus=Vector3(-.91,12.55,5.51).lerp(Vector3(-.89,13.04,5.26),v)
			fov=lerpf(25.9,23.44,v)
		8:
			eye=Vector3(6.7,35.63,-7.16).lerp(Vector3(7.48,34.38,-4.58),v)
			focus=Vector3(-.34,33.42,-5.58).lerp(Vector3(-.35,34.32,-3.96),v)
		9:
			eye=Vector3(46.,26.14,9.04).lerp(Vector3(59.3,22.17,2.21),v)
			focus=Vector3(-.42,24.56,0.).lerp(Vector3(0.,21.81,0.),v)
			fov=lerpf(43.6,45.1,v)
		10:
			now=local+.21
			eye=Vector3(1.98,2.27,4.33).lerp(Vector3(1.03,1.87,3.73),v)
			focus=Vector3(.034,.12,.02)
			fov=26.23
		11:
			now=local+3.43
			eye=Vector3(4.15,7.83,12.76).lerp(Vector3(1.81,7.26,10.81),v)
			focus=Vector3(-.27,.552,.03)
			fov=29.2
		12:
			now=local+2.629
			eye=Vector3(8.76,9.12,5.56).lerp(Vector3(5.96,9.18,7.31),v)
			focus=Vector3(.007,-.235,.183)
			fov=lerpf(36.8,35.42,v)
		13:
			now=local+.186
			eye=Vector3(1.31,2.29,4.06).lerp(Vector3(1.49,1.19,2.64),v)
			focus=Vector3(-.318,.311,.068).lerp(Vector3(.003,.229,.056),v)
			fov=lerpf(27.22,21.88,v)
		14:
			now=local+.31
			var drink=smoothstep(.0,.886,u)*.73+u*.27
			eye=Vector3(-3.87,1.361,1.17).lerp(Vector3(-2.141,.507,1.139),drink)
			focus=Vector3(-.052,.262,.002).lerp(Vector3(-.059,.208,.491),drink)
			fov=lerpf(20.13,18.64,drink)
		15:
			now=local+.634
			eye=Vector3(4.271,-9.821,6.882).lerp(Vector3(3.627,-8.332,5.697),v)
			focus=Vector3(1.548,-9.822,.331).lerp(Vector3(1.61,-9.593,.224),v)
			fov=lerpf(27.5,24.96,v)
		16:
			now=local+1.236
			eye=Vector3(5.372,5.91,7.91).lerp(Vector3(2.648,5.317,7.57),v)
			focus=Vector3(-.231,.082,.18)
			fov=lerpf(27.82,26.8,v)
		17:
			now=local+.172
			eye=Vector3(4.24,6.21,2.117).lerp(Vector3(3.128,5.41,3.073),v)
			focus=Vector3(.043,.115,-.093)
			fov=lerpf(32.4,30.23,v)
		18:
			now=local+1.37
			eye=Vector3(.112,3.96,5.144).lerp(Vector3(2.137,3.146,4.838),v)
			focus=Vector3(.076,-.023,.053)
			fov=lerpf(33.1,31.47,v)
		19:
			now=local+1.391
			eye=Vector3(5.241,13.332,4.31).lerp(Vector3(2.871,11.221,5.996),v)
			focus=Vector3(.411,.032,-.181)
			fov=lerpf(34.266,32.464,v)
		20:
			now=local+.786
			eye=Vector3(-.472,1.617,2.486).lerp(Vector3(.414,.881,1.81),v)
			focus=Vector3(-.151,.298,.05).lerp(Vector3(.035,.243,.071),v)
			fov=lerpf(28.31,26.317,v)
		21:
			now=local+1.408
			eye=Vector3(37.,53.17,-40.).lerp(Vector3(52.,57.7,-47.),v)
			# Pull focus from the middle distance to the near stand of poppies.
			focus=eye.lerp(Vector3(-71.,33.,-305.).lerp(Vector3(-54.,34.,-308.),v),lerpf(.62,.543,v))
			fov=lerpf(20.3,22.72,v)
		22:
			now=local+3.782
			eye=Vector3(80.,38.1,162.).lerp(Vector3(59.3,42.4,187.),v)
			focus=Vector3(-10.52,16.,6.).lerp(Vector3(-10.,14.,8.),v)
			fov=lerpf(26.41,27.23,v)
	var offset=camera.anchor
	if offset!=Vector3.ZERO:
		offset+=preload("blossom.gd").sway(offset,now)
		if VIEWS[shot]==12:offset+=sim.visitors.bumble_offset(0,now*.74)
	camera.eye=eye+offset
	camera.look(focus+offset)
	camera.fov=fov
	camera.wanted_fov=fov
	camera.lens_distance=camera.radius
	camera.camera_time=now
	camera.update_lens(1.)
	return now
