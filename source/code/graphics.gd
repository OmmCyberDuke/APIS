extends RefCounted
# Projector, monitor and window keep their native UI. The user's explicit
# choice is a vertical *3D* resolution, independent of the quality preset.
# Zero tracks native pixels. Automatic scaling follows the preset.
const HEIGHTS=[-1,0,720,900,1080,1200,1440,1620,1800,2160]
const LIMITS=[30,40,45,50,60,75,90,120,144,0]
const NAMES=["shadows","foliage","edges","ao","indirect","glow"]
const PRESETS=[
	[1,0,1,0,0,0],
	[2,1,1,1,0,1],
	[3,2,2,2,1,1]]
const MAX=[3,2,2,2,1,1]
const DEFAULT_PROFILE=1
const DEFAULT_LINES=1080
var profile:=DEFAULT_PROFILE
var values:Array=PRESETS[DEFAULT_PROFILE].duplicate()
var resolution:=DEFAULT_LINES
var vsync:=true
var limit:=60
var fps:=false
var markers:=true
var locale:="hu"
var atlas_size:=int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size",4096))
var last_shadow:=-1
var last_resolution:=Vector2i.ZERO

func restore(file:ConfigFile,preset:int):
	reset(preset)
	resolution=int(file.get_value("display","lines",-1))
	limit=int(file.get_value("display","fps_cap",60))
	locale=str(file.get_value("interface","language","hu"))
	if locale!="en":locale="hu"
	if resolution not in HEIGHTS:resolution=-1
	if limit not in LIMITS:limit=60
	vsync=file.get_value("display","vsync",true)==true
	fps=file.get_value("display","fps_meter",false)==true
	markers=file.get_value("interface","markers",true)==true
	for i in NAMES.size():
		var v=int(file.get_value("graphics",NAMES[i],values[i]))
		if v>=0 and v<=MAX[i]:values[i]=v

func save(file:ConfigFile):
	file.set_value("display","lines",resolution)
	file.set_value("display","fps_cap",limit)
	file.set_value("display","vsync",vsync)
	file.set_value("display","fps_meter",fps)
	file.set_value("interface","markers",markers)
	file.set_value("interface","language",locale)
	for i in NAMES.size():file.set_value("graphics",NAMES[i],values[i])

func reset(id:int):
	profile=clampi(id,0,2)
	values=PRESETS[profile].duplicate()

func custom()->bool:return values!=PRESETS[profile]
func shadows()->int:return values[0]
func vegetation()->int:return values[1]
func antialias()->int:return values[2]
func ao()->int:return values[3]
func indirect()->bool:return values[4]>0
func bloom()->bool:return values[5]>0

func window_extent(app)->Vector2i:
	var actual:Vector2i=app.get_window().size
	if actual.x<=0 or actual.y<=0:actual=Vector2i(1600,900)
	return actual

func scale_for(height:int)->float:
	if resolution<0:
		if profile==2 or height<=0:return 1.
		var target=clampf(float(height)*[.58,.81][profile],[720.,900.][profile],[1080.,1440.][profile])
		return minf(1.,roundf(target*.5)*2./float(height))
	if not resolution or height<=0:return 1.
	return clampf(float(resolution)/float(height),.25,1.)

func pixels(size:Vector2i)->Vector2i:
	var ratio=scale_for(size.y)
	return Vector2i(roundi(ratio*size.x),roundi(ratio*size.y))

func sizes(app)->Array:
	var ext=window_extent(app)
	var high=ext.y
	if not app.is_qa and not app.prefer_fullscreen:
		var frame=DisplayServer.screen_get_usable_rect(app.get_window().current_screen).size
		high=maxi(high,mini(frame.y-62,roundi(float(frame.x-24)*9./16.)))
	var list=[]
	for h in HEIGHTS:
		if h<high or h==resolution:list.append(h)
	return list

func apply_scale(app):
	var size=window_extent(app)
	var factor=scale_for(size.y)
	if not is_equal_approx(app.get_viewport().scaling_3d_scale,factor):
		app.get_viewport().scaling_3d_scale=factor
	last_resolution=pixels(size)
	if app.ui:app.ui.queue_redraw()

func window_size(space:Vector2i,height:int)->Vector2i:
	# Keep the selected frame proportional on projectors with a narrow
	# desktop as well as when moving a saved choice to a smaller monitor.
	var lines:=mini(height,mini(space.y,floori(space.x*9./16.)))
	return Vector2i(roundi(lines*16./9.),lines).max(Vector2i(640,360))

func reframe(app,mode_change:=false):
	if not app.is_qa:
		var win:Window=app.get_window()
		if mode_change:
			win.mode=Window.MODE_FULLSCREEN if app.prefer_fullscreen else Window.MODE_WINDOWED
		if not app.prefer_fullscreen and (mode_change or resolution>0):
			var usable=DisplayServer.screen_get_usable_rect(win.current_screen)
			var space=usable.size-Vector2i(24,62)
			var lines=resolution if resolution>0 else 900
			var target=window_size(space,lines)
			if win.mode==Window.MODE_MAXIMIZED:win.mode=Window.MODE_WINDOWED
			win.size=target
			win.move_to_center()
	apply_scale(app)

func pace(app):
	if app.is_qa:return
	Engine.max_fps=limit if app.focused else 15
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)

func setup(app):
	var viewport:Viewport=app.get_viewport()
	var sun:DirectionalLight3D=app.day.sun
	var env:Environment=app.day.environment
	var shade=shadows()
	viewport.msaa_3d=Viewport.MSAA_2X if antialias()==2 else Viewport.MSAA_DISABLED
	viewport.use_taa=antialias()!=0
	apply_scale(app)
	env.ssil_enabled=indirect()
	env.ssao_enabled=ao()>0
	env.glow_enabled=bloom()
	sun.shadow_enabled=shade>0
	app.colony.lamp.shadow_enabled=shade>0
	sun.shadow_blur=.91 if shade>1 else .66
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if shade==3 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.light_angular_distance=.58 if shade==3 else 0.
	if shade!=last_shadow:
		last_shadow=shade
		var dimension:int=[2048,2048,4096,8192][shade]
		if dimension!=atlas_size:
			RenderingServer.directional_shadow_atlas_set_size(dimension,false)
			atlas_size=dimension
		var q=RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if shade==3 else RenderingServer.SHADOW_QUALITY_SOFT_LOW
		RenderingServer.directional_soft_shadow_filter_set_quality(q)
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_MEDIUM if profile>0 else RenderingServer.DOF_BLUR_QUALITY_LOW,false)
	if ao()==2:
		RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH,false,.5,2,300.,900.)
	else:
		RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM,true,.5,2,195.,643.)
	viewport.mesh_lod_threshold=[2.5,1.7,1.][vegetation()]
	app.meadow.stands.quality=vegetation()
	app.meadow.coppice.detail_level(vegetation())
	app.meadow.stands.prev=Vector3.INF
	# Vary only the grass, never flower counts, stems used as perches, or
	# the high-resolution botanical specimens.
	var amount:float=[.45,.81,1.][vegetation()]
	for field in app.meadow.bunches:
		var mm:MultiMesh=field.multimesh
		mm.visible_instance_count=maxi(1,roundi(mm.instance_count*amount))
	for entry in app.prairie.edging:
		var mm:MultiMesh=entry[0].multimesh
		mm.visible_instance_count=maxi(1,roundi(mm.instance_count*amount))
	if app.still:app.still.discard()
	if app.ui:
		app.ui.show_fps=fps
		app.ui.reset_meter()
		app.ui.queue_redraw()
