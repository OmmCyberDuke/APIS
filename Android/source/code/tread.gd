extends RefCounted
# Small localised sounds, referenced to the same 60 Hz toe curves as
# Locomotion. No file reads, decoding or new audio nodes while walking.
const HZ=60.
const VOICES=9
const RECORD=8
var bank:Array[AudioStreamWAV]=[]
var cues:Array[PackedFloat32Array]=[]
var beginnings:Array[PackedInt32Array]=[]
var ticks:=PackedInt32Array()
var clocks:=PackedFloat64Array()
var channels:Array[AudioStreamPlayer3D]=[]
var strengths:=PackedFloat32Array()
var variants:=0
var played:=PackedInt32Array()
var cursor:=0
var enabled:=false

func build(owner:Node):
	var stream=FileAccess.open("res://audio/footprints.inst",FileAccess.READ)
	if not stream or stream.get_buffer(4).get_string_from_ascii()!="APFT":return
	var rate=stream.get_32()
	variants=stream.get_32()
	var count=stream.get_32()
	if count!=variants*2 or count>100 or variants<1 or rate!=48000:return
	for i in count:
		var s=AudioStreamWAV.new()
		s.format=AudioStreamWAV.FORMAT_16_BITS
		s.mix_rate=rate
		var bytes=stream.get_32()
		if bytes<=8 or bytes>65000:return
		s.data=stream.get_buffer(bytes)
		bank.append(s)
	var animals=stream.get_32()
	if animals!=3:return
	played.resize(animals)
	clocks.resize(animals)
	clocks.fill(-INF)
	for i in animals:
		var period=stream.get_32()
		var n=stream.get_32()
		if period<=10 or period>60000 or n>24000:return
		var rows=stream.get_buffer(n*RECORD*4).to_float32_array()
		if rows.size()!=n*RECORD:return
		var starts=PackedInt32Array()
		starts.resize(period+1)
		var q=0
		for j in period+1:
			starts[j]=q
			while q<n and int(rows[q*RECORD])==j:q+=1
		if q!=n:return
		beginnings.append(starts)
		cues.append(rows)
		ticks.append(period)
	if stream.get_position()!=stream.get_length():return
	stream.close()
	strengths.resize(VOICES)
	for i in VOICES:
		var channel=AudioStreamPlayer3D.new()
		channel.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
		channel.panning_strength=.535
		channel.max_distance=0.
		channel.attenuation_filter_cutoff_hz=18300.
		channel.max_polyphony=1
		channel.volume_db=-65.
		owner.add_child(channel)
		channels.append(channel)
	enabled=true

func sound(eye:Vector3,pos:Vector3,index:int,power:float,pitch:float,span:float,level:float)->bool:
	var d=eye.distance_squared_to(pos)/(span*span)
	if d>=14.44:return false
	var amp=power*(1.-smoothstep(6.76,14.44,d))/(1.+d)
	if amp*level<.0026:return false
	for k in VOICES:
		var j=(cursor+k)%VOICES
		var slot=channels[j]
		if slot.playing:continue
		cursor=(j+1)%VOICES
		slot.stream=bank[index]
		slot.global_position=pos
		slot.pitch_scale=pitch
		strengths[j]=amp
		slot.volume_db=linear_to_db(amp*level)
		slot.play()
		return true
	return false

func step(rig,level:float):
	if not enabled:return
	var prairie=rig.app.prairie
	var wild=prairie.fauna
	var pos:Vector3=rig.eye
	for j in channels.size():
		var ch=channels[j]
		if ch.playing:
			if level<=.0002:ch.stop()
			else:ch.volume_db=linear_to_db(maxf(.00004,level*strengths[j]))
	for i in clocks.size():
		var track=wild.tracks[i] if i<1 else prairie.little[i-1]
		var at:float=track.last
		var old:float=clocks[i]
		clocks[i]=at
		# Skip jumps and restarts, including a return from F3 or suspended
		# simulation. A held pose never retriggers its most recent impact.
		if not track.active or not is_finite(at) or level<.001 or at<=old or at-old>.153:continue
		if track.mount.origin.distance_squared_to(pos)>749.*749.:continue
		var first=floori(old*HZ+.000001)+1
		var last=floori(at*HZ+.000001)
		var starts=beginnings[i]
		var data=cues[i]
		for frame in range(first,last+1):
			var k=posmod(frame,ticks[i])
			for row in range(starts[k],starts[k+1]):
				var n=row*RECORD
				var pt=Vector3(data[n+1],data[n+2],data[n+3])
				if sound(pos,pt,int(data[n+4]),data[n+5],data[n+6],data[n+7],level):played[i]+=1
