extends Node
# The exterior bed and the hive sum in a different proportion at the entrance.
var breeze:AudioStreamPlayer
var birds:AudioStreamPlayer
var nest_bed:AudioStreamPlayer
var hum:AudioStreamPlayer
var flies:Array[AudioStreamPlayer3D]=[]
var listener:Camera3D
var muted:=false
var master:=.66
var gain:=0.0
var enabled:=true
var current:=0.0
var interior_mix:=0.0
var elapsed:=0.0
var tread=preload("tread.gd").new()

func bed(name:String)->AudioStreamPlayer:
	var channel=AudioStreamPlayer.new()
	channel.stream=load("res://audio/"+name+".ogg")
	channel.stream.loop=true
	channel.volume_db=-65.
	add_child(channel)
	channel.play()
	return channel

func build(cam,play_sound:=true):
	listener=cam
	enabled=play_sound
	if not enabled:return
	tread.build(self)
	breeze=bed("breeze")
	birds=bed("birds")
	hum=bed("colony")
	nest_bed=bed("nest")
	for i in 5:
		var snd=AudioStreamPlayer3D.new()
		snd.stream=load("res://audio/flight.ogg")
		snd.stream.loop=true
		snd.volume_db=-70.
		snd.pitch_scale=.844+.042*i
		snd.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
		snd.max_distance=0.
		snd.panning_strength=.586
		snd.attenuation_filter_cutoff_hz=15600.
		add_child(snd)
		snd.play(i*1.12)
		flies.append(snd)

func set_level(player,level:float,dt:float):
	var prev=db_to_linear(player.volume_db)
	player.volume_db=linear_to_db(maxf(.000038,lerpf(prev,gain*level,1.-exp(-dt*5.7))))

func update(dt:float,rig,swarm,focused:bool):
	if not enabled:return
	elapsed+=dt
	var distance=listener.global_position.distance_to(Vector3(0.,2.,25.7))
	var inside=rig.realm==rig.AISLE
	var chamber=1. if inside else 0.
	if rig.colony.section:
		var p:Vector3=listener.global_position
		var window=Vector3(rig.colony.gap_x,clampf(p.y,3.8,40.),clampf(p.z,-20.,20.))
		chamber=.95*(1.-smoothstep(5.,47.,p.distance_to(window)))*rig.colony.aperture_open
	interior_mix=lerpf(interior_mix,chamber,1.-exp(-dt*3.1))
	current=lerpf(current,1.-smoothstep(7.,191.,distance),1.-exp(-dt*4.6))
	gain=lerpf(gain,master if not muted and focused else 0.,1.-exp(-dt*9.2))
	var active=not muted and focused and not inside and not rig.app.nest.active and not rig.app.still.frozen
	active=active and rig.app.passage.parked<0. and (not rig.app.ui or rig.app.ui.panel=="")
	tread.step(rig,gain if active else .0)
	if rig.app.nest.dark:
		for track in [birds,breeze,hum]:set_level(track,0.,dt)
		for f in flies:set_level(f,0.,dt)
		set_level(nest_bed,.48 if not rig.app.still.frozen else 0.,dt)
		return
	var soil:float=rig.app.nest.depth
	set_level(nest_bed,.48*soil if not rig.app.still.frozen else 0.,dt)
	var daylight=(1.-interior_mix)*(1.-soil)
	set_level(breeze,.20*daylight+.012,dt)
	set_level(birds,.59*daylight+.032,dt)
	set_level(hum,.543*interior_mix+daylight*(.349*current+.142*(1.-smoothstep(91.,325.,distance))),dt)
	var closest=[]
	for pos in swarm.air_positions:
		var d=listener.global_position.distance_to(pos)
		if d<102.:closest.append([d,pos])
	closest.sort_custom(func(a,b):return a[0]<b[0])
	for i in flies.size():
		var snd=flies[i]
		var power=.0
		if i<closest.size() and not rig.app.still.frozen:
			var d:float=closest[i][0]
			snd.global_position=closest[i][1]
			var near=1./(1.+d*d*.0034)
			power=(.146*near+.004)*daylight
			snd.pitch_scale=lerpf(snd.pitch_scale,.855+.041*i+.026*sin(elapsed*3.8+i*7.2),minf(1.,dt*5.))
		set_level(snd,power,dt)
