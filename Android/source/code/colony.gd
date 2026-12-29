extends Node3D
# A working section follows the gap occupied by the camera. Occluded frames share their meshes.
const PITCH := 3.5
const CENTRE := 4
var hive
var task=preload("bee_tasks.gd").new()
var geo
var wax
var cell_models={}
var day
var faces := []
var backgrounds := []
var residents := []
var gap := 4
var gap_x := 0.0
var active := false
var section := false
var aperture_open:=0.
var lamp_level := 1.
var lamp := SpotLight3D.new()
var bounce := OmniLight3D.new()
var graze := OmniLight3D.new()
var rng := RandomNumberGenerator.new()
var inside_factor := 0.0
var current_focus := Vector3.ZERO
const DANCE=Vector3(-.46,6.6,11.82)
var dancer := DANCE
var royal := Vector3(-.413,12.87,1.35)
# In queen coordinates. The frames are a reference for the dancers' observers too.
const ATTENDANTS=[
	[1.16,-.28,-.102,.95,.143], [.91,.63,.286,1.008,.41],
	[.113,1.26,-.37,.96,.797], [-.91,.928,.074,.911,.582],
	[-1.765,.739,-.31,1.007,.632], [-2.006,-.427,-.065,.932,.252],
	[-1.21,-1.207,-.528,1.013,.087], [-.471,-.983,.27,.917,.712],
	[.442,-1.271,-.21,.977,.386]
]
const ONLOOKERS=[
	[.097,1.644], [.664,1.996], [1.73,2.067], [2.77,2.43],
	[3.369,2.198], [4.23,1.726], [5.084,1.82], [5.672,2.216]
]

func build(geometry,enclosure,light,swarm):
	geo=geometry
	day=light
	hive=enclosure
	swarm.inner=self
	wax=geo.material("wax")
	for name_tag in ["deep","medium","pollen","stores","super"]:
		cell_models[name_tag]=geo.tiles("comb_"+name_tag)
	for sign_x in [1,-1]:
		var surface=Node3D.new()
		surface.name="EastComb" if sign_x==1 else "WestComb"
		add_child(surface)
		if sign_x==-1: surface.rotation.y=PI
		for layer in ["deep","medium"]:
			var area=Node3D.new()
			area.name=layer
			surface.add_child(area)
			for tile in cell_models[layer]:
				var skin=MeshInstance3D.new()
				skin.mesh=tile
				# The closed side of the hive blocks direct sun when looking at
				# the cut plane. The local observation lights still reach the wax.
				skin.layers=4
				skin.material_override=wax
				skin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
				area.add_child(skin)
		faces.append(surface)
	# Distant frames are optically solid. The high-resolution faces flank the visible alley.
	for i in 10:
		var frame=Node3D.new()
		frame.name="WaxCore"+str(i)
		hive.frames[i].add_child(frame)
		for height in ["deep","medium"]:
			var model=BoxMesh.new()
			model.size=Vector3(2.42,20.86 if height=="deep" else 13.23,43.)
			var panel=MeshInstance3D.new()
			panel.mesh=model
			panel.position.y=13.68 if height=="deep" else 34.28
			var mat=StandardMaterial3D.new()
			mat.albedo_color=Color("#b87327")
			mat.roughness=.91
			panel.material_override=mat
			frame.add_child(panel)
		backgrounds.append(frame)
	add_child(lamp)
	add_child(bounce)
	add_child(graze)
	lamp.light_color=Color(1.,.967,.927)
	lamp.spot_angle=68.
	lamp.spot_angle_attenuation=.37
	lamp.shadow_enabled=true
	lamp.shadow_bias=.018
	lamp.shadow_normal_bias=.52
	lamp.shadow_blur=1.486
	lamp.light_size=.47
	lamp.light_specular=1.1
	bounce.light_color=Color(.961,.967,.997)
	bounce.light_specular=.559
	graze.light_color=Color(1.,.94,.83)
	graze.light_specular=1.02
	rng.seed=73928
	for s in [1,-1]:
		var group=[]
		place_workers(group,s,4.12,23.14,367)
		place_workers(group,s,28.59,39.82,156)
		reserve_walks(group,s)
		residents.append(group)
	# These nodes and their local bounds belong to the hive. Cache the
	# bindings once, outside the per-frame movement and drawing code.
	for root in [self,hive,swarm]:
		for item in root.find_children("*","GeometryInstance3D",true,false):
			if not item.ignore_occlusion_culling:section_meshes.append(item)
	for child in swarm.get_children():
		if child is MultiMeshInstance3D and child.multimesh.custom_aabb==AABB():
			bee_streams.append(child.multimesh)
	set_view(false,false,4,true)

var section_meshes:Array[GeometryInstance3D]=[]
var bee_streams:Array[MultiMesh]=[]
const FLIGHT_AREA=AABB(Vector3(-2350.,-283.,-2350.),Vector3(4700.,632.,4700.))

# Once the cut changes, the previous occluders still include the closed
# timber frames for one draw. Keep the viewport's occluder update running,
# but exempt only the hive and its occupants until that draw completes.
# A swarm that was empty before the cut also needs valid bounds immediately.
func present_section():
	if RenderingServer.frame_post_draw.is_connected(restore_visibility):return
	for mesh in section_meshes:mesh.ignore_occlusion_culling=true
	for stream in bee_streams:stream.custom_aabb=FLIGHT_AREA
	RenderingServer.frame_post_draw.connect(restore_visibility,CONNECT_ONE_SHOT)

func restore_visibility():
	for mesh in section_meshes:mesh.ignore_occlusion_culling=false
	for stream in bee_streams:stream.custom_aabb=AABB()

func place_workers(group:Array,s:int,bottom:float,top:float,count:int):
	var occupied={}
	var made=0
	var attempts=0
	while made<count and attempts<count*28:
		attempts+=1
		var y=rng.randf_range(bottom,top)
		var z=rng.randf_range(-20.45,20.45)
		var p = Vector2(y,z)
		var key=Vector2i(floori(y/1.25),floori(z/1.25))
		var possible=true
		for dy in range(-1,2):
			for dz in range(-1,2):
				for v in occupied.get(key+Vector2i(dy,dz),[]):
					if p.distance_squared_to(v)<1.673:
						possible=false
						break
		if not possible:continue
		if not occupied.has(key):occupied[key]=[]
		occupied[key].append(p)
		var angle=rng.randf_range(-PI,PI)
		var phase=rng.randf()*TAU
		var variation=rng.randf_range(.04,.93)
		group.append([y,z,angle,phase,variation,rng.randf_range(.881,1.048),rng.randf()>.952 and y<24.,rng.randf()])
		made+=1

func reserve_walks(group:Array,s:int):
	# A minority of workers cross several cells. Keep the whole strip
	# unoccupied when placing the more sedentary workers beside them.
	var omit:Dictionary={}
	for r in group:r.append(.0)
	var total:=0
	var sites:=PackedVector2Array()
	for r in group:sites.append(Vector2(r[1],r[0]))
	for i in group.size():
		var r:Array=group[i]
		if omit.has(i) or r[6] or r[7]>.167:continue
		var p:=sites[i]
		var l:=1.34+.95*float(r[4])
		var direction:=Vector2.from_angle(r[2])
		var half:=direction*(l*.5)
		var lower:bool=p.y<25.
		if absf(p.x)+absf(half.x)>20.28 or p.y-absf(half.y)<(4.1 if lower else 28.63) or p.y+absf(half.y)>(23.04 if lower else 39.74):continue
		if s==1:
			if lower and p.x> -3. and p.x<19.7 and p.y<17.:continue
			if not lower and p.distance_squared_to(Vector2(-4.81,34.2))<13.:continue
		var after:=p+half
		var before:=p-half
		var remove:=-1
		var clear:=true
		for j in sites.size():
			var test:=sites[j]
			if i==j or test.distance_squared_to(p)>7.63 or omit.has(j):continue
			var near:=Geometry2D.get_closest_point_to_segment(test,before,after)
			if near.distance_squared_to(test)<1.86 or (group[j][8]>0. and near.distance_squared_to(test)<5.9):
				if group[j][8]>0. or remove>=0:
					clear=false
					break
				remove=j
		if not clear:continue
		r[8]=l
		if remove>=0:omit[remove]=true
		total+=1
		if total==32:break
	for i in range(group.size()-1,-1,-1):
		if omit.has(i):group.remove_at(i)

func lower_pattern(index:int)->String:
	var offset=absf(float(index)-4.5)
	if offset>=3.5:return "stores"
	if offset>=2.5:return "pollen"
	return "deep"

func change_skin(side:int,frame_index:int):
	if frame_index<0 or frame_index>9:return
	var pattern=lower_pattern(frame_index)
	var low=faces[side].get_child(0)
	var high=faces[side].get_child(1)
	var upper="medium" if frame_index in [1,3,4,5,8] else "super"
	for j in low.get_child_count():low.get_child(j).mesh=cell_models[pattern][j]
	for j in high.get_child_count():high.get_child(j).mesh=cell_models[upper][j]

func set_view(inside:bool,cut:bool,new_gap:int=4,force:=false):
	new_gap=clampi(new_gap,-1,9)
	if inside or active:present_section()
	if not force and active==inside and section==cut and gap==new_gap:return
	last_alley=Vector2(INF,INF)
	yield_sides.clear()
	active=inside
	section=cut
	gap=new_gap
	gap_x=PITCH*(gap-4.)
	if active:
		change_skin(0,gap)
		if not cut:change_skin(1,gap+1)
	faces[0].visible=active and gap>=0
	faces[1].visible=active and not section and gap<9
	faces[0].position.x=gap_x-PITCH*.5
	faces[1].position.x=gap_x+PITCH*.5
	reveal(1. if section else 0.)
	# Light just the comb and its workers, never the nearby meadow.
	for key in [lamp,bounce,graze]:
		key.light_cull_mask=6 if section else 7
		key.shadow_caster_mask=6 if section else 7
	for i in 10:
		hive.frames[i].visible=i<=gap or not section
		backgrounds[i].visible=not active or (i!=gap and i!=gap+1)
	if not active:geo.material("wings").set_shader_parameter("comb_fill",0.)
	geo.material("bee").set_shader_parameter("sky_bounce",1.-float(active))
	lamp.visible=active
	bounce.visible=active
	graze.visible=active
	day.sun.visible=not active or section
	day.sun.light_cull_mask=3
	day.sun.shadow_caster_mask=3
	day.sun.light_energy=day.sun_power
	day.environment.fog_density=day.SUMMER_MIST
	inside_factor=1. if active else 0.
	day.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR if active else Environment.AMBIENT_SOURCE_SKY
	day.environment.ambient_light_color=Color("#e9c2a8")
	day.environment.ambient_light_sky_contribution=0.0 if active else 1.0
	day.environment.ambient_light_energy=.39 if active else .66
	day.environment.fog_enabled=not active
	day.environment.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED if active else Environment.REFLECTION_SOURCE_SKY
	day.environment.tonemap_exposure=1.12 if active else 1.04

func reveal(value:float):
	aperture_open=clampf(value,0.,1.)
	hive.walls.east.visible=aperture_open<.99999
	hive.walls.east.set_instance_shader_parameter("inspection",aperture_open)
	hive.walls.floor.set_instance_shader_parameter("skylight",aperture_open)

func transition(weight:float):
	if not active:return
	if absf(inside_factor-weight)<.00001:return
	inside_factor=weight
	var out=1.-weight
	day.sun.visible=section or out>.003
	day.sun.light_energy=day.sun_power if section else day.sun_power*out
	var env=day.environment
	env.fog_enabled=out>.003
	env.fog_density=day.SUMMER_MIST*out
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY if out>.003 else Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution=out
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY if out>.004 else Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_exposure=lerpf(1.04,1.12,weight)

func light_at(focus:Vector3):
	if not active:return
	current_focus=focus
	var cam=day.camera
	var center=Vector3(gap_x-.45, clampf(focus.y,3.,40.8),clampf(focus.z,-20.,20.))
	if section:
		# From the field, light the whole frame. Inside the observation
		# window let the local fill follow the point on the wax continuously.
		var eye:Vector3=cam.position
		var forward:Vector3=-cam.global_basis.z
		var span=maxf(.0,eye.x-center.x)
		var aim=eye+forward*(span/maxf(.25,-forward.x))
		aim.y=clampf(aim.y,3.,40.8)
		aim.z=clampf(aim.z,-20.,20.)
		aim.x=center.x
		var close=1.-smoothstep(8.,45.,span)
		var across=smoothstep(.12,.79,-forward.x)
		var weight=close*across*(1.-smoothstep(21.,29.,absf(aim.z)))*(1.-smoothstep(19.,26.,absf(aim.y-22.)))
		transition(weight)
		center=Vector3(gap_x-.45,21.7,0.).lerp(aim.lerp(center,.71),close*across)
		current_focus=center
		var aperture=clampf(cam.position.distance_to(center)*.58,5.6,32.)
		lamp.position=center+Vector3(.977,.577,-.539)*aperture
		lamp.look_at(center,Vector3.UP)
		lamp.spot_range=aperture*2.7
		lamp.spot_attenuation=.67
		lamp.light_size=aperture*.039
		lamp.light_energy=4.83*lamp_level
		bounce.position=center+Vector3(.74,-.31,.43)*aperture
		bounce.omni_range=aperture*2.4
		bounce.omni_attenuation=.69
		bounce.light_energy=1.285*lamp_level
		graze.position=center+Vector3(.32,.23,.81)*aperture
		graze.omni_range=aperture*1.93
		graze.omni_attenuation=.84
		graze.light_energy=.866*lamp_level
	else:
		var forward=-cam.global_basis.z
		var local_source=Vector3(lerpf(cam.position.x,gap_x,smoothstep(.8,2.1,cam.position.y)),clampf(cam.position.y+.49,.28,41.),cam.position.z+.18)
		lamp.position=local_source
		lamp.look_at(cam.position+forward*3.1,Vector3.UP)
		lamp.spot_range=19.
		lamp.spot_attenuation=.83
		lamp.light_energy=1.02*lamp_level*inside_factor
		lamp.light_size=.041
		bounce.position=cam.position+forward*.47
		bounce.omni_range=6.5
		bounce.omni_attenuation=.72
		bounce.light_energy=.617*lamp_level*inside_factor
		graze.position=Vector3(gap_x,cam.position.y+.86,cam.position.z-7.5)
		graze.omni_range=10.4
		graze.omni_attenuation=.81
		graze.light_energy=.75*lamp_level*inside_factor
	wax.set_shader_parameter("light_position",lamp.position)
	wax.set_shader_parameter("artificial",lamp_level)
	geo.material("bee").set_shader_parameter("royal_fill",lamp_level)
	geo.material("wings").set_shader_parameter("comb_fill",lamp_level*inside_factor)
	geo.material("bee").set_shader_parameter("sky_bounce",1.-inside_factor)
	day.environment.ambient_light_energy=lerpf(.66,(.376 if section else .171)*(.07+.93*lamp_level),inside_factor)

func matrix(sign_x:int,heading:float) -> Basis:
	var along=Vector3(0.,sin(heading),cos(heading))
	var up=Vector3(sign_x,0.,0.)
	return Basis(along,up,along.cross(up))

func lip(y:float,z:float,s:int)->float:
	var rz:=z*s
	var x:=1.241+.020*sin(1.334*y+rz*.51)+.022*cos(rz*1.04-.67*y)+.018*sin(3.02*y-1.72*rz)
	var brood:=Vector2((y-11.)/8.2,rz/15.1).length()
	x+=.034*(1.-smoothstep(.72,1.08,brood))+.021*smoothstep(34.15,37.71,y)
	return gap_x+s*(x+.035-1.75)

# Keep the middle lanes free for arriving and departing pollen gatherers.
const CLEANERS=[
	[2.73,19.74,1.587,2.34],[-2.68,16.46,1.535,3.98],
	[5.13,15.87,1.663,2.18],[-5.19,19.97,1.51,2.56],
	[2.69,13.43,1.49,1.73],[-2.68,10.87,1.584,1.83],
	[5.16,7.44,1.536,2.49],[-5.08,13.44,1.632,3.27],
	[2.72,6.51,-1.61,3.51],[-2.63,2.36,-1.523,2.69],
	[5.09,1.81,-1.47,1.88],[-5.15,4.44,1.544,2.15],
	[2.65,-4.41,1.51,2.28],[-2.66,-3.96,-1.58,2.87],
	[9.11,18.16,.551,3.63],[-10.5,19.94,-.238,2.26],
	[10.23,11.67,-1.13,4.19],[-8.26,14.05,1.33,2.66],
	[-13.65,7.82,.38,1.96],[12.68,4.67,2.28,3.27],
	[9.6,-7.01,1.46,3.08],[-12.32,-5.52,-2.16,2.32],
	[6.33,-18.95,.36,1.65],[-9.96,-16.3,-1.76,3.11],
	[13.13,-13.93,-.161,1.37],[-2.82,-19.46,-.199,3.52]
]
func at_floor(bees,time:float):
	for i in CLEANERS.size():
		var c=CLEANERS[i]
		var size:=.941+.054*sin(3.176*i)
		task.patrol(Vector2(c[0],c[1]),c[2],c[3],time,1.517*i,size,1.,true)
		var p:=Vector3(task.point.x,.001,task.point.y)
		bees.show_bee(p,bees.horizontal(task.theta),Color(i*1.51,task.phase,0.,.28+.18*sin(i)),"worker",size,true,task.stroke,task.count)

func send(bees,s:int,seed:float,tint:float,caste:String,size:float)->Vector3:
	var z:float=task.point.x
	var y:float=task.point.y
	var p:=Vector3(lip(y,z,s),y,z)
	bees.show_bee(p,matrix(s,task.theta),Color(seed,task.phase,0.,tint),caste,size,true,task.stroke,task.count)
	return p

func nurses(bees,time:float):
	# These two paths end over a larval cell and an open nectar cell
	# in the packed central frame. They leave the surrounding cells visible.
	task.visit(Vector2(6.582,12.919),2.823,.453,time,4.288,.971,1.,1.02)
	send(bees,1,31.737,4.567,"worker",.971)
	task.visit(Vector2(-6.377,33.715),.192,.485,time,3.081,.946,1.,.959)
	send(bees,1,12.217,4.321,"worker",.946)

func dance_position(t:float):
	# A 13 Hz waggle in the forward part of each circuit. The return
	# describes a loop on alternate sides, tangent at both ends.
	var loop=2.28
	var straight=.80
	var phase=fposmod(t,loop)
	var side=1. if floori(t/loop)%2==0 else -1.
	var axis=Vector3(0.,.8549,.5188)
	var tangent=Vector3(0.,-.5188,.8549)*side
	var stretch=.641
	if phase<straight:
		var ratio=phase/straight
		return DANCE+axis*stretch*(ratio*2.-1.)
	var u=(phase-straight)/(loop-straight)
	var longitudinal=stretch*cos(PI*u)+.319*sin(TAU*u)
	var transverse=.737*(1.-cos(TAU*u))
	return DANCE+axis*longitudinal+tangent*transverse

func dance(bees,time:float):
	dancer=dance_position(time)
	var heading=dance_position(time+.009)-dance_position(time-.009)
	var phase=fposmod(time,2.28)
	var wiggle=smoothstep(0.,.065,phase)*(1.-smoothstep(.72,.80,phase))
	var tremor=sin(TAU*13.0*time)
	var angle=atan2(heading.y,heading.z)
	var pose=matrix(1,angle+.296*tremor*wiggle)
	dancer-=pose.z*.017*tremor*wiggle
	dancer.x=lip(dancer.y,dancer.z,1)
	bees.show_bee(dancer,pose,Color(17.2,fposmod((1.6025*minf(phase,.8)+2.723*maxf(0.,phase-.8))/.166+.5,2.),-.123*wiggle,1.823),"worker",1.01,true,Vector4(.165,.0,.0,.0),0)
	# Followers approach the straight section and orient their antennae to the dancer.
	for i in ONLOOKERS.size():
		var a:float=ONLOOKERS[i][0]
		var dist:float=ONLOOKERS[i][1]
		var p=DANCE+Vector3(0.,sin(a),cos(a))*dist
		var size:=.959+.059*sin(i*3.412)
		task.visit(Vector2(p.z,p.y),a+PI,.223,time,i*.8194+.202,size,1.,.38)
		send(bees,1,i*3.1,.066+.116*i,"worker",size)

# Residents move across the wax when a narrow observation path approaches.
# Keep the chosen side until the camera is clear, even if it rotates or
# stops. This avoids hiding whole animals at a fixed distance from the eye.
var last_alley:=Vector2(INF,INF)
var yield_sides:Dictionary={}
var travel_axis:=Vector2(-1.,0.)
const REACH:=2.46

func update_motion(bees):
	var current=Vector2(bees.eye.z,bees.eye.y)
	var travel=current-last_alley
	if not last_alley.is_finite() or travel.length_squared()>REACH*REACH:
		yield_sides.clear()
		travel=Vector2(bees.dir.z,bees.dir.y)
		travel_axis=travel.normalized() if travel.length_squared()>.005 else Vector2(-1.,0.)
	elif travel.length_squared()>.0000001:travel_axis=travel.normalized()
	last_alley=current

func yield_space(key:int,offset:Vector2,s:int)->Vector2:
	var d=offset.length_squared()
	if d>=REACH*REACH:
		yield_sides.erase(key)
		return Vector2.ZERO
	if not yield_sides.has(key):
		var lateral=travel_axis.orthogonal()
		var outward=offset.dot(lateral)
		var sign_out=signf(outward) if absf(outward)>.021 else float(s)
		yield_sides[key]=lateral*sign_out
	var lateral:Vector2=yield_sides[key]
	var side=offset.dot(lateral)
	var along=absf(offset.cross(lateral))
	var step_aside=(1.-smoothstep(.0,2.33,along))*(1.-smoothstep(1.38,REACH,sqrt(d)))
	var shift=.863*exp(-maxf(.0,side)*.946)-minf(.0,side)*.807
	var move=lateral*(step_aside*minf(1.327,shift))
	return move

func populate(bees,time:float):
	if not active:return
	if not section:update_motion(bees)
	var center=gap==CENTRE
	if center:
		dance(bees,time)
		nurses(bees,time)
		var royal_basis=matrix(1,.532)
		var heart:=Vector3(-.413,12.92,1.35)
		task.visit(Vector2(heart.z,heart.y)-Vector2.from_angle(.532)*.158,.532,.332,time,4.657,1.029,1.,.361)
		royal=send(bees,1,3.17,8.736,"queen",1.029)
		for i in ATTENDANTS.size():
			var r=ATTENDANTS[i]
			var flank:float=r[1]
			var x:float=r[0]
			var p=heart+royal_basis.x*x+royal_basis.z*flank
			var dir=heart-royal_basis.x*clampf(-x*.55,-.26,.925)-p
			var a=atan2(dir.y,dir.z)+r[2]
			task.visit(Vector2(p.z,p.y)-Vector2.from_angle(a)*(.158*r[3]),a,.143,time,3.59+i*1.031,r[3],1.,.292)
			send(bees,1,3.82+i*7.81,r[4],"worker",r[3])
	var sides=1 if section else 2
	for side in sides:
		if not faces[side].visible:continue
		var s=1 if side==0 else -1
		var outer=lower_pattern(gap+side)=="stores"
		var idx=0
		var radius=54.
		if section and bees.dir.x<-.92 and bees.eye.x<gap_x+13.:
			radius=clampf(bees.eye.distance_to(current_focus)*bees.horiz_tan*2.9+3.1,5.2,54.)
		for r in residents[side]:
			idx+=1
			if outer and idx%4==0:continue
			var y:float=r[0]
			var z:float=r[1]
			if not center:
				# Distinct positions on the comb in each alley, never outside the wooden rails.
				z=wrapf(z+float(gap-CENTRE)*4.85,-20.45,20.45)
			if section and (absf(current_focus.y-y)>radius or absf(current_focus.z-z)>radius):continue
			if not section and absf(y-bees.eye.y)>20.:continue
			if center and s==1 and Vector2(y-12.72,z-.99).length_squared()<8.33:continue
			if center and s==1 and Vector2(y-DANCE.y,z-DANCE.z).length_squared()<10.73:continue
			if center and s==1 and Vector2(y-13.,z-5.31).length_squared()<1.47:continue
			if s==1 and Vector2(y-33.8,z+4.5).length_squared()<1.6:continue
			if center and s==1 and (Vector2(y-12.919,z-6.582).length_squared()<2.12 or Vector2(y-33.715,z+6.377).length_squared()<2.19):continue
			if center and y<12.5 and z>10. and z<20.:
				var lane=Vector2(y,z)
				var near_path=Geometry2D.get_closest_point_to_segment(lane,Vector2(2.62,18.3),Vector2(8.81,14.72))
				if y>8.81:near_path=Geometry2D.get_closest_point_to_segment(lane,Vector2(8.81,14.72),Vector2(11.04,11.81))
				if lane.distance_squared_to(near_path)<1.17:continue
			var offset=Vector2.ZERO
			if not section:
				if center and Vector2(z-19.43,y-10.22).length_squared()<1.67:continue
				var clear=Vector2(z-bees.eye.z,y-bees.eye.y)
				if clear.length_squared()<6.06:
					offset=yield_space(idx*s,clear,s)
					z=clampf(z+offset.x,-20.49,20.49)
					y=clampf(y+offset.y,4.07 if y<25.5 else 28.45,23.24 if y<25.5 else 40.1)
				elif not yield_sides.is_empty():yield_sides.erase(idx*s)
			var phase:float=r[3]
			var a:float=r[2]+.65*(gap-CENTRE)
			task.comb(Vector2(z,y),a,time,r,s,offset)
			var food:int=4 if r[7]>.53 and not r[6] else 0
			send(bees,s,phase*8.,r[4]+food,"drone" if r[6] else "worker",r[5])
