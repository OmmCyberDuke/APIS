extends Node3D
# APIS • A cutaway of a Namibian Macrotermes michaelseni nest embedded
# in the meadow as an exhibit. Every position below is local to the collar.
const Hill=preload("hill.gd")
const ORIGIN=Hill.ORIGIN
const LEAD=13.6
var hill=Hill.new()
var shaded:Environment
var dark:=false
var occluded:=false
var sections=[]
var depth:=0.
var at_gate:=false
var backward:=false
var joining:=0.
var departure:Vector3
var initial_dir:Vector3
var initial_fov:float
const VIEWS=[
	[Vector3(-2.41,1.12,2.98),Vector3(-.21,.175,.21),36.5,
	"Úton a fészek felé","A dolgozók száraz növényi részeket hoznak a fészekbe. A szembejövők már üres rágóval indulnak vissza."],
	[Vector3(-1.85,.56,1.66),Vector3(-.69,.161,.14),30.,
	"Őrség a járatban","Nézd meg a katona erős rágóit és széles fejét. A dolgozók jóval kisebbek, a testük világosabb."],
	[Vector3(.32,1.62,-9.25),Vector3(-2.28,.96,-12.39),46.7,
	"A gombakertek","A dolgozók az elfogyasztott növényi anyagból porózus ágyást építenek. Ezen nő a Termitomyces gomba."],
	[Vector3(.34,1.04,-13.68),Vector3(-1.48,.48,-12.44),29.3,
	"A gombafonalak között","A világos göbök a gomba tápanyagban gazdag részei. A gomba segít lebontani a növényi maradványokat."],
	[Vector3(.51,-.82,-26.91),Vector3(-.89,-1.848,-28.61),30.6,
	"A nevelőkamra","A dolgozók gondozzák a petéket és a fiatalokat. A termeszek fejlődéséből kimarad a bábállapot."],
	[Vector3(-.45,-.76,-38.24),Vector3(-.04,-2.41,-42.27),59.8,
	"A királyi kamra","A hatalmas potrohú királynő mellett a király is a fészekben marad. A kisebb dolgozók gondozzák őket."],
	[Vector3(-4.14,-2.41,-41.13),Vector3(-3.11,-2.746,-42.35),29.8,
	"A királynő közelről","A királynő potroha a petetermeléssel megnagyobbodik. Figyeld meg a sötétebb fejét és a körülötte mozgó dolgozókat."]]
const TOUR=[
	[0.,Vector3(-.12,1.19,7.47),Vector3(-.51,.10,3.8),51.],
	[3.6,Vector3(-.214,.698,2.1),Vector3(-.722,.183,.092),36.7],
	[5.1,Vector3(.034,.721,.62),Vector3(-.871,.186,.157),40.2],
	[6.556,Vector3(.091,.653,-.836),Vector3(-1.469,.232,-1.44),39.5],
	[7.45,Vector3(.158,.803,-1.794),Vector3(-1.23,.287,-3.87),43.1],
	[8.3,Vector3(-.121,.773,-2.9),Vector3(.05,.46,-6.66),44.],
	[11.1,Vector3(-.18,1.28,-8.25),Vector3(-1.84,.85,-12.9),47.],
	[13.8,Vector3(-.6,1.29,-10.65),Vector3(-2.34,1.08,-12.29),45.],
	[16.1,Vector3(-.48,.93,-13.21),Vector3(-.12,.28,-16.7),44.],
	[18.5,Vector3(-.04,1.42,-18.48),Vector3(.07,.01,-21.6),49.],
	[21.6,Vector3(-.12,.34,-22.05),Vector3(-.08,-1.52,-25.1),49.],
	[24.4,Vector3(.22,-.92,-26.44),Vector3(-1.26,-1.83,-29.22),35.],
	[27.6,Vector3(.21,-1.48,-28.06),Vector3(-.93,-1.86,-28.93),32.],
	[30.,Vector3(.04,-1.24,-29.67),Vector3(.28,-1.77,-32.01),45.],
	[32.4,Vector3(-.07,-.82,-33.5),Vector3(.05,-2.42,-37.4),47.],
	[35.3,Vector3(.03,-1.39,-37.),Vector3(.05,-2.26,-41.62),51.],
	[38.5,Vector3(-.45,-.76,-38.24),Vector3(-.04,-2.41,-42.27),59.8],
	[42.,Vector3(-2.41,-1.88,-40.08),Vector3(-2.5,-2.56,-42.28),36.],
	[46.,Vector3(-4.14,-2.41,-41.13),Vector3(-3.11,-2.746,-42.35),29.8]]
var app
var rig
var active:=false
var station:=-1
var initial_station:=0
var elapsed:=0.
var touring:=false
var look_offset:=Vector2.ZERO
var life=preload("nest_life.gd").new()
var lamps:Array=[]
var fill:OmniLight3D
var air:PackedByteArray
var ny:int
var nz:int
var origin:Vector3
var scale_map:float
var world:Environment

var last_t:=-100.
var last_eye:=Vector3.INF

func build(root):
	app=root
	rig=app.observer
	var geo=app.geo
	var soil=geo.material("nest_earth",{"soil":"nest_earth.png","relief_map":"nest_earth_relief.png"})
	position=ORIGIN
	hill.build(root,soil)
	for piece in geo.tiles("nest_galleries"):
		var section=MeshInstance3D.new()
		section.mesh=piece
		section.material_override=soil
		add_child(section)
		sections.append([section,piece.get_aabb().get_center().z,100.])
	for i in 4:
		var dust=geo.single(self,"nest_dust"+str(i),soil)
		sections.append([dust,dust.mesh.get_aabb().get_center().z,100.])
	# Stop sunlight from rendering underground geometry in four cascades.
	root.day.sun.light_cull_mask &= ~Hill.EARTH_LAYER
	root.day.sun.shadow_caster_mask &= ~Hill.EARTH_LAYER
	var f=FileAccess.open("res://geo/nest_clearance.inst",FileAccess.READ)
	var nx=f.get_32()
	ny=f.get_32()
	nz=f.get_32()
	origin=Vector3(f.get_float(),f.get_float(),f.get_float())
	scale_map=1./f.get_float()
	air=f.get_buffer(nx*ny*nz)
	f.close()
	assert(air.size()==nx*ny*nz)
	add_child(life)
	life.build(self)
	for object in find_children("*","MeshInstance3D",true,false):object.layers=Hill.EARTH_LAYER
	shaded=app.day.environment.duplicate()
	shaded.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world=app.day.environment.duplicate()
	world.background_mode=Environment.BG_COLOR
	world.background_color=Color("#130d0a")
	world.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color=Color("#eed1be")
	world.ambient_light_sky_contribution=0.
	world.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	world.ambient_light_energy=.175
	world.tonemap_exposure=1.08
	world.adjustment_saturation=1.012
	world.ssao_radius=.39
	world.ssao_intensity=3.23
	world.ssao_light_affect=.43
	world.ssil_radius=1.54
	world.ssil_intensity=.76
	world.fog_enabled=true
	world.fog_density=.021
	world.fog_light_color=Color("#90543a")
	world.fog_light_energy=.135
	world.fog_aerial_perspective=0.
	# Warm grazing keys and neutral fill are observation lights, not daylight
	# leaking through a fictitious opening in the sealed mound.
	for a in [
		[Vector3(-1.4,2.62,.65),"ffdeb1",4.8,6.6],
		[Vector3(.65,1.34,-2.24),"ffae72",2.3,4.6],
		[Vector3(.34,1.66,5.63),"ffbb80",2.,4.7],
		[Vector3(-.26,1.72,-6.84),"ffb97a",1.33,4.4],
		[Vector3(-.38,3.79,-12.34),"ffe4ba",7.5,8.5],
		[Vector3(-1.86,2.82,-15.86),"ff9d62",3.9,6.2],
		[Vector3(2.56,2.8,-11.93),"ffcf91",3.,5.3],
		[Vector3(.41,2.,-19.72),"ffba78",2.6,5.1],
		[Vector3(-.34,-.16,-24.83),"ffb673",2.,5.4],
		[Vector3(-1.56,.31,-28.7),"ffe6c2",3.98,6.1],
		[Vector3(1.,-.24,-31.66),"ffa364",2.6,5.6],
		[Vector3(-.18,-.9,-35.82),"ffb871",1.9,4.8],
		[Vector3(-2.8,-.52,-41.12),"ffe0bb",4.1,6.7],
		[Vector3(1.7,-.18,-43.05),"ffc88a",5.,6.97],
		[Vector3(-2.46,-1.51,-44.12),"ffa86c",2.12,4.95]]:
		lamps.append([light(a[0],Color(a[1]),a[2],a[3]),a[2]])
	fill=light(Vector3.ZERO,Color("#dce8ff"),.94,5.06)
	fill.shadow_enabled=false

func light(point:Vector3,tint:Color,power:float,span:float)->OmniLight3D:
	var bulb=OmniLight3D.new()
	add_child(bulb)
	bulb.position=point
	bulb.light_cull_mask=Hill.EARTH_LAYER
	bulb.shadow_caster_mask=Hill.EARTH_LAYER
	bulb.light_color=tint
	bulb.light_energy=power
	bulb.light_specular=.77
	bulb.omni_range=span
	bulb.omni_shadow_mode=OmniLight3D.SHADOW_CUBE if RenderingServer.get_current_rendering_method()=="gl_compatibility" else OmniLight3D.SHADOW_DUAL_PARABOLOID
	bulb.omni_attenuation=1.19
	bulb.shadow_enabled=true
	bulb.shadow_bias=.013
	bulb.shadow_normal_bias=.58
	bulb.shadow_blur=1.39
	bulb.light_size=.155
	return bulb

func reset_camera():
	app.still.discard()
	app.passage.running=false
	rig.select(1)
	rig.release()
	rig.auto_focus()
	rig.changed=false
	rig.zoom_left=0.
	rig.focus_tween=0.
	rig.need_focus=false
	rig.anchor=Vector3.ZERO
	rig.field_view=-1
	touring=false
	backward=false
	joining=0.

func approach():
	reset_camera()
	rig.eye=ORIGIN+Hill.PORCH
	rig.look(ORIGIN+Hill.axis(42.))
	rig.fov=38.4
	rig.wanted_fov=rig.fov
	rig.lens_distance=rig.radius
	at_gate=true
	sync_space()
	rig.update_lens(1.)
	if app.ui:
		app.ui.view_changed()
		app.ui.notice(app.ui.either("A járatba a lejátszás gombbal is beléphetsz","Tap play to enter the tunnel"))

func enter(root,n:int):
	if not app:
		root.add_child(self)
		build(root)
	reset_camera()
	station=wrapi(n,0,VIEWS.size())
	initial_station=station
	var shot=VIEWS[station]
	rig.eye=ORIGIN+shot[0]
	rig.look(ORIGIN+shot[1])
	rig.fov=shot[2]
	rig.wanted_fov=rig.fov
	rig.lens_distance=rig.radius
	sync_space()
	rig.update_lens(1.)
	if app.ui:app.ui.view_changed()

func leave():
	touring=false
	joining=0.
	station=-1
	at_gate=false
	if not active and not dark:return
	active=false
	depth=0.
	dark=false
	occluded=false
	app.still.discard()
	hide()
	app.day.env_node.environment=app.day.environment
	for node in [app.meadow,app.hive,app.colony,app.bees,app.visitors,app.day.sun]:node.show()
	app.day.sun.light_energy=app.day.sun_power
	app.camera.far=6000.
	app.colony.set_view(false,false,4,true)
	hill.refresh(Vector3(0.,260.,0.),false,0.)

func near_gate()->bool:
	return rig.is_garden() and Hill.near_mouth(rig.eye-ORIGIN)

# Environment changes are driven by world coordinates, not by shortcuts.
# The opening stays visible until a bend fully occludes the outdoor world.
func sync_space():
	var p:Vector3=rig.eye-ORIGIN
	var inside=rig.is_garden() and Hill.in_channel(p)
	var gate=near_gate() and not inside
	var redraw=gate!=at_gate or inside!=active
	if inside:
		if not active:
			active=true
			rig.field_view=-1
			rig.bloom_view=-1
			rig.detail_view=-1
			rig.eye_macro=false
			rig.anchor=Vector3.ZERO
			if station<0:
				station=0
				initial_station=0
			show()
		depth=1.-smoothstep(15.,46.5,p.z)
		var below=p.z<5.5
		dark=below
		# The meadow is behind the camera when descending, but still visible
		# through the mouth when looking back up the slope.
		var shade=below or (p.z<43. and rig.direction().z< -.45)
		if occluded!=shade:
			occluded=shade
			for node in [app.meadow,app.hive,app.colony,app.bees,app.visitors]:node.visible=not shade
		app.day.sun.visible=not below
		if below:
			app.day.env_node.environment=world
			# The entrance and royal chamber share a sightline through both bends.
			# Include the outer lip on a reverse approach as well.
			app.camera.far=112.
		else:
			app.day.env_node.environment=shaded
			app.camera.far=6000.
			shaded.ambient_light_color=world.ambient_light_color
			shaded.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED if depth>.72 else Environment.REFLECTION_SOURCE_SKY
			shaded.background_energy_multiplier=lerpf(1.,.04,1.-smoothstep(5.5,17.2,p.z))
			shaded.ambient_light_sky_contribution=1.-depth
			shaded.ambient_light_energy=lerpf(.66,world.ambient_light_energy,depth)
			shaded.tonemap_exposure=lerpf(1.04,1.08,depth)
			shaded.ssao_radius=lerpf(.54,.39,depth)
			shaded.ssao_enabled=app.graphics.ao()>0
			shaded.ssil_enabled=app.graphics.indirect()
			shaded.glow_enabled=app.graphics.bloom()
			shaded.fog_density=lerpf(app.day.environment.fog_density,.018,depth*depth)
			shaded.fog_light_color=app.day.environment.fog_light_color.lerp(world.fog_light_color,depth)
			shaded.fog_light_energy=lerpf(.72,world.fog_light_energy,depth)
			app.day.sun.light_energy=app.day.sun_power*(1.-depth)
			app.day.sun.visible=depth<.999
	elif active:
		var carry=touring
		var tmp=joining
		leave()
		touring=carry
		joining=tmp
		rig.update_lens(.03)
	at_gate=gate
	hill.refresh(p,occluded,app.colony.lamp_level)
	if redraw and app.ui:app.ui.queue_redraw()

func rail_time(p:Vector3)->float:
	if p.z>=7.47:
		return -LEAD*clampf((sqrt(1.+4.*4.*(p.z-7.47)/16.106)-1.)/8.,0.,1.)
	for j in TOUR.size()-1:
		if p.z>=TOUR[j+1][1].z:
			var u=inverse_lerp(TOUR[j][1].z,TOUR[j+1][1].z,p.z)
			return lerpf(TOUR[j][0],TOUR[j+1][0],u)
	return TOUR[-1][0]

func turn(angle:Vector2):
	# A tour supplies the route. Let the observer pan over it using the
	# same free-look convention as the meadow and hive tours.
	var pitch:float=rig.pitch
	rig.turn(angle)
	look_offset.x=wrapf(look_offset.x+angle.x,-PI,PI)
	look_offset.y+=rig.pitch-pitch
	rig.need_focus=true

func toggle_tour(reverse:=false):
	if touring:
		touring=false
		joining=0.
	else:
		rig.release()
		rig.auto_focus()
		rig.focus_tween=0.
		rig.zoom_left=0.
		rig.need_focus=false
		rig.changed=true
		app.still.discard()
		app.passage.running=false
		look_offset=Vector2.ZERO
		joining=1.
		departure=rig.eye
		initial_dir=rig.direction()
		initial_fov=rig.fov
		elapsed=rail_time(rig.eye-ORIGIN)
		backward=reverse or elapsed>=45.7
		touring=true
	if app.ui:
		app.ui.view_changed()
		app.ui.notice(app.ui.either("Kifelé","Leaving the mound") if touring and backward else (app.ui.either("A fészek mélyén","Inside the nest") if touring else app.ui.either("Szabad mozgás","Free exploration")))

func position_on_rail(seconds:float,aim:=false)->Vector3:
	if seconds<0.:
		var v=-seconds/LEAD
		var z=7.47+16.106*v*(1.+4.*v)
		var blend=smoothstep(7.47,12.1,z)
		var p=Hill.axis(z)
		var span=lerpf(4.,24.,smoothstep(22.,65.,z))
		if aim:return TOUR[0][2].lerp(Hill.axis(maxf(6.6,z-span)),blend)
		return p+(TOUR[0][1]-Hill.axis(7.47))*(1.-blend)
	var i=0
	while i<TOUR.size()-2 and seconds>=TOUR[i+1][0]:i+=1
	var j=2 if aim else 1
	var t=clampf((seconds-TOUR[i][0])/(TOUR[i+1][0]-TOUR[i][0]),0.,1.)
	return TOUR[i][j].cubic_interpolate(TOUR[i+1][j],TOUR[maxi(i-1,0)][j],TOUR[mini(i+2,TOUR.size()-1)][j],t)

func seek(sec:float):
	elapsed=clampf(sec,-LEAD,TOUR[-1][0])
	var i=0
	while i<TOUR.size()-2 and elapsed>=TOUR[i+1][0]:i+=1
	var b=TOUR[i]
	var c=TOUR[i+1]
	var t=clampf((elapsed-b[0])/(c[0]-b[0]),0.,1.)
	var dest=ORIGIN+position_on_rail(elapsed)
	var aim=ORIGIN+position_on_rail(elapsed,true)
	var f=lerpf(b[3],c[3],smoothstep(0.,1.,t))
	if elapsed<0.:f=lerpf(51.,43.,smoothstep(0.,LEAD,-elapsed))
	if backward:
		aim=ORIGIN+position_on_rail(elapsed-1.6)
		if elapsed< -LEAD+1.6:aim=ORIGIN+Hill.axis(dest.z-ORIGIN.z+18.)
		f=49.
	if joining>0.:
		var w=smoothstep(0.,1.,joining)
		var dir=(aim-dest).normalized()
		var rot=Basis(Quaternion(dir,initial_dir).slerp(Quaternion.IDENTITY,1.-w))
		var span=dest.distance_to(aim)
		var step=bounds(rig.eye,dest.lerp(departure,w))
		var remain=step.distance_to(dest)
		if remain>.13 and joining<=.001:
			# From an off-axis chamber, never jump across a blocked wall.
			touring=false
			if app.ui:app.ui.notice(app.ui.either("Közelíts a járat közepéhez, majd érintsd meg a lejátszás gombot","Move to the centre of the passage and tap play"))
		dest=step
		aim=dest+rot*dir*span
		f=lerpf(f,initial_fov,w)
	rig.eye=dest
	rig.look(aim)
	if touring and not look_offset.is_zero_approx():
		var base_pitch:float=rig.pitch
		rig.turn(look_offset)
		look_offset.y=rig.pitch-base_pitch
	rig.fov=f
	rig.wanted_fov=f
	sync_space()
	rig.update_lens(.05)
	if (elapsed>=TOUR[-1][0] and not backward) or (elapsed<=-LEAD and backward):
		touring=false
		joining=0.

func advance(dt:float):
	if joining>0.:
		joining=maxf(.0001,joining-dt*.72)
		seek(elapsed)
		if joining<=.001:joining=0.
	else:seek(elapsed+dt*(-1.56 if backward else 1.))

func tick(_dt:float,t:float):
	sync_space()
	var p:Vector3=rig.eye-ORIGIN
	life.freight(t,p)
	if not active:return
	if last_t!=t or last_eye!=rig.eye:
		for segment in sections:
			segment[0].visible=absf(segment[1]-p.z)<segment[2]+(4. if segment[1]>2. else .0)
		life.visible=p.z<22.
		if life.visible:life.tick(t,p)
		last_t=t
		last_eye=rig.eye
	var z:float=p.z
	if touring or rig.changed:
		var selected=0
		if z< -38. and p.x< -1.85:selected=6
		elif z< -35.:selected=5
		elif z< -22.:selected=4
		elif z< -8.:selected=3 if z> -14.9 and p.x< -.81 else 2
		elif z< -.05 and z> -4.7:selected=1
		if selected!=station:
			station=selected
			if app.ui:app.ui.queue_redraw()
	world.ssao_enabled=app.graphics.ao()>0
	world.ssil_enabled=app.graphics.indirect()
	world.glow_enabled=app.graphics.bloom()
	var brightness:float=app.colony.lamp_level
	world.ambient_light_energy=.015+.151*brightness
	world.fog_light_energy=.126*brightness
	for rec in lamps:
		var light_node:OmniLight3D=rec[0]
		var dist=absf(light_node.position.z-z)
		# Each lamp already has a finite physical radius. Keep its illumination
		# in the room it belongs to even when a long lens is looking down the
		# galleries. Fade only the costlier shadow maps, without a hard edge.
		light_node.visible=brightness>.001
		if light_node.visible:
			light_node.light_energy=rec[1]*brightness
			# Retain the same illumination on every chamber. Limit shadow casters
			# to the light radius plus a soft transition into the adjacent room.
			var reach=light_node.omni_range*[.0,.76,1.05,1.48][app.graphics.shadows()]
			var opacity=1.-smoothstep(reach*.43,reach,dist) if reach>.1 else 0.
			light_node.shadow_opacity=opacity
			light_node.shadow_enabled=opacity>.0001 and app.graphics.shadows()>0
	fill.position=p+app.camera.global_basis*Vector3(.34,.26,.23)
	fill.light_energy=brightness*lerpf(.41,1.69,smoothstep(.35,5.,rig.radius))
	fill.omni_range=clampf(rig.radius*1.79,2.1,8.5)

# The baked field is shared with the isosurface. Positive distances are air.
func space(p:Vector3)->float:
	var v=(p-origin)*scale_map
	var x=floori(v.x)
	var y=floori(v.y)
	var z=floori(v.z)
	var row=ny*nz
	var i=x*row+y*nz+z
	if x<0 or y<0 or z<0 or y>=ny-1 or z>=nz-1 or i+row+nz+1>=air.size():return -1.
	var fx=v.x-x
	var fy=v.y-y
	var fz=v.z-z
	var a=lerpf(lerpf(air[i],air[i+1],fz),lerpf(air[i+nz],air[i+nz+1],fz),fy)
	i+=row
	var b=lerpf(lerpf(air[i],air[i+1],fz),lerpf(air[i+nz],air[i+nz+1],fz),fy)
	return (lerpf(a,b,fx)-64.)*.0125

func local_free(p:Vector3)->float:
	if p.z<8. and p.y<7. and absf(p.x)<14. and p.z> -56.:
		var free=space(p)
		for blob:Vector4 in life.blockers:
			if absf(p.z-blob.z)>blob.w+free:continue
			free=minf(free,p.distance_to(Vector3(blob.x,blob.y,blob.z))-blob.w)
		return free
	var a=hill.at(p)
	var r2=p.x*p.x+(p.z+37.)*(p.z+37.)
	if r2>119.*119.:
		var p2=Vector2(p.x+ORIGIN.x,p.z+ORIGIN.z)
		a=minf(a,p.y+ORIGIN.y-app.prairie.soil(p2)-.154)
	return a

func clearance(p:Vector3)->float:
	return local_free(p-ORIGIN)

func intersects(from:Vector3,to:Vector3)->bool:
	var p=from-ORIGIN
	var q=to-ORIGIN
	return minf(p.x,q.x)<165. and maxf(p.x,q.x)> -165. and minf(p.z,q.z)<128. and maxf(p.z,q.z)> -202. and minf(p.y,q.y)<244.

func guided(direction:Vector3)->Vector3:
	# A lone fore/aft key follows the bend when aimed along the passage.
	# Sideways, vertical and Alt movements always give full manual control.
	var p:Vector3=rig.eye-ORIGIN
	if p.z< -1.6 or p.z>102. or absf(direction.z)<.64:return direction
	var axis=Hill.axis(p.z)
	var w=Hill.width(p.z)
	if p.distance_to(axis)>w*1.35:return direction
	var look=clampf(w*.87,1.27,8.)
	var target=Hill.axis(p.z+signf(direction.z)*look)
	var aim=(target-p).normalized()
	var weight=smoothstep(-1.6,6.,p.z)*(1.-smoothstep(83.,102.,p.z))
	return direction.lerp(aim,.94*weight).normalized()

func speed_limit()->float:
	var p:Vector3=rig.eye-ORIGIN
	if p.z<6. or p.z>139. or absf(p.x)>46.:return INF
	if p.distance_to(Hill.axis(p.z))>Hill.width(p.z)*1.58+2.:return INF
	return 2.96+15.2*smoothstep(8.,56.,p.z)+52.*smoothstep(60.,136.,p.z)

func bounds(from:Vector3,to:Vector3)->Vector3:
	var d=to-from
	var p=from-ORIGIN
	if d.is_zero_approx():return from
	if p.z<8. and active:d=d.limit_length(12.)
	var remaining=d.length()
	var axis=d/remaining
	# Small steps at the collar and walls. Coarse steps well clear of terrain.
	for k in 530:
		if remaining<.000008:break
		var inside=Hill.in_channel(p)
		var step=minf(remaining,.071 if inside and p.z<8. else (.229 if inside else .86))
		if not inside and not Hill.footprint(p):step=minf(remaining,4.0)
		var inc=axis*step
		var q=p+inc
		var free=local_free(q)
		if free>.115:p=q
		else:
			var a=.041 if inside else .19
			var gx=Vector3(a,0.,0.)
			var gy=Vector3(0.,a,0.)
			var gz=Vector3(0.,0.,a)
			var n=Vector3(local_free(q+gx)-local_free(q-gx),local_free(q+gy)-local_free(q-gy),local_free(q+gz)-local_free(q-gz)).normalized()
			var slide=p+inc.slide(n)+n*.003
			if local_free(slide)>.115 and (slide-p).dot(inc)>0.:p=slide
			else:
				for index in 3:
					q=p
					q[index]+=inc[index]
					if local_free(q)>.115:p=q
		remaining-=step
	return p+ORIGIN

# Raymarch the same volume for picking. Skip empty space before the AABB.
func hillside(from:Vector3,ray:Vector3,best:float)->float:
	var local=from-ORIGIN
	var box=AABB(Vector3(-164.,-17.,-200.),Vector3(328.,259.,327.))
	var dist=.06
	if not box.has_point(local):
		var hit=box.intersects_ray(local,ray)
		if not hit is Vector3:return best
		dist=local.distance_to(hit)+.02
	for i in 245:
		if dist>=best:return best
		var p=local+ray*dist
		if not box.has_point(p):break
		var d=local_free(p)
		if d<.04:return dist
		dist+=clampf(d*.62,.034,1.97)
	return best
func cast(world_from:Vector3,ray:Vector3)->Dictionary:
	var from=world_from-ORIGIN
	var dist=.07
	for i in 165:
		var d=local_free(from+dist*ray)
		if d<.02 or dist>maxf(22.,from.z*1.32):break
		dist+=clampf(d*.64,.025,.5)
	var pt=from+ray*dist
	var extent=.43
	for s:Vector4 in life.targets:
		var loc=Vector3(s.x,s.y,s.z)
		var a=(loc-from).dot(ray)
		if a<.07:continue
		var b=s.w*s.w-(loc-from-ray*a).length_squared()
		if b<=0.:continue
		var near=a-sqrt(b)*.8
		if near<.065 or near>dist:continue
		dist=near
		pt=from+ray*dist
		extent=s.w
	for rec in life.flock:
		var bug:Node3D=rec[0]
		if not bug.visible or bug==life.queen:continue
		var h=.202 if rec[8] in ["king","soldier"] else .109
		var c=bug.position+Vector3.UP*h
		var a=(c-from).dot(ray)
		if a>.064 and a<dist and (c-from-ray*a).length()<h*1.81:
			dist=a
			extent=h*2.7
			pt=c
	return {"where":pt+ORIGIN,"distance":dist,"size":extent}
