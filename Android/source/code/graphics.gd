extends RefCounted

# Touch targets and text use the actual display. Limit only the 3D framebuffer.
const HEIGHTS=[-1,480,540,720,900,1080,0]
const LIMITS=[30,40,60]
const PRESETS=[
	[0,0,1,0,0,0],
	[1,0,1,0,0,0],
	[2,1,2,0,0,0],
	[3,2,2,0,0,1]]
const NAMES=["shadows","foliage","edges","ao","indirect","glow"]
const MAX=[3,2,2,0,0,1]
const INITIAL=[480,648,900,1080]
const LOWEST=[384,456,540,720]
var profile:=1
var values:Array=PRESETS[1].duplicate()
var resolution:=-1
var vsync:=true
var limit:=30
var fps:=false
var markers:=true
var locale:="hu"
var atlas_size:=2048
var last_shadow:=-1
var last_resolution:=Vector2i.ZERO
var auto_height:=648
var stable_time:=0.
var slow_time:=0.
var wait_until:=.0
var measured:=.0333
var handed:=false
var invert_look_y:=true
var ultra_phone:=false
var portable_insects:=false
var edge_aa:=false
var insect_skins:Array=[]
const SHELL_MATERIALS=[
	preload("res://shaders/omma.gdshader"),
	preload("res://shaders/omma_portable.gdshader")]
const WING_MATERIALS=[
	preload("res://shaders/membrane.gdshader"),
	preload("res://shaders/membrane_portable.gdshader")]

func insect_skin(wing:=false)->ShaderMaterial:
	var mat=ShaderMaterial.new()
	var shaders=WING_MATERIALS if wing else SHELL_MATERIALS
	mat.shader=shaders[int(portable_insects)]
	insect_skins.append([mat,shaders])
	return mat

func apply_insect_mode():
	# Preserve the pigments, gait, articulation axes and time, including
	# arrays and texture handles, even if a driver drops an unused sampler.
	for entry in insect_skins:
		var mat:ShaderMaterial=entry[0]
		var shader:Shader=entry[1][int(portable_insects)]
		if mat.shader==shader:continue
		var params={}
		for prop in mat.shader.get_shader_uniform_list():
			var key:StringName=prop.name
			if key==&"apis_time" or key==&"apis_wing_focus" or prop.type==TYPE_NIL:continue
			var value=mat.get_shader_parameter(key)
			if value!=null:params[key]=value
		mat.shader=shader
		for key in params:mat.set_shader_parameter(key,params[key])


func device_defaults(app,model:String):
	var phone=model.to_upper().strip_edges()
	ultra_phone=phone.begins_with("SM-S948") or "S26 ULTRA" in phone
	app.quality=2 if ultra_phone else 1
	resolution=0 if ultra_phone else -1
	edge_aa=false
	limit=30
	reset(app.quality)

func reset(id:int):
	profile=clampi(id,0,3)
	values=PRESETS[profile].duplicate()
	auto_height=INITIAL[profile]
	clear_adaptation()
func clear_adaptation():
	stable_time=0.
	slow_time=0.
	wait_until=3.
	measured=1./float(limit)

func restore(file:ConfigFile,preset:int):
	reset(preset)
	portable_insects=file.get_value("display","portable_insects",false)==true
	edge_aa=file.get_value("display","edge_aa",false)==true
	resolution=int(file.get_value("display","lines",-1))
	limit=int(file.get_value("display","fps_cap",30))
	locale=str(file.get_value("interface","language","hu"))
	if locale!="en":locale="hu"
	if resolution not in HEIGHTS:resolution=-1
	# Older auto mode could repeatedly reallocate the screen target while
	# turning. Start at panel size on this device. A later manual choice
	# of Auto or a fixed resolution must survive the next start.
	if ultra_phone and resolution==-1 and not file.has_section_key("display","direct_revision"):
		resolution=0
	if limit not in LIMITS:limit=30
	fps=file.get_value("display","fps_meter",false)==true
	markers=file.get_value("interface","markers",true)==true
	handed=file.get_value("interface","left_handed",false)==true
	invert_look_y=file.get_value("camera","invert_look_y",true)==true
	clear_adaptation()

func save(file:ConfigFile):
	file.set_value("display","portable_insects",portable_insects)
	file.set_value("display","edge_aa",edge_aa)
	file.set_value("display","direct_revision",1)
	file.set_value("display","lines",resolution)
	file.set_value("display","fps_cap",limit)
	file.set_value("display","fps_meter",fps)
	file.set_value("interface","language",locale)
	file.set_value("interface","markers",markers)
	file.set_value("interface","left_handed",handed)
	file.set_value("camera","invert_look_y",invert_look_y)

func custom()->bool:return values!=PRESETS[profile]
func shadows()->int:return values[0]
func vegetation()->int:return values[1]
func antialias()->int:return values[2]
func ao()->int:return 0
func indirect()->bool:return false
func bloom()->bool:return values[5]>0

func window_extent(app)->Vector2i:
	var actual:Vector2i=app.get_window().size
	if actual.x<=0 or actual.y<=0:actual=Vector2i(1280,720)
	return actual

func scale_for(height:int)->float:
	if resolution==0 or height<=0:return 1.
	return clampf(float(auto_height if resolution<0 else resolution)/height,.25,1.)

func pixels(size:Vector2i)->Vector2i:
	var ratio=scale_for(size.y)
	return Vector2i(roundi(ratio*size.x),roundi(ratio*size.y))

func sizes(app)->Array:
	var ext=window_extent(app)
	var list=[]
	for h in HEIGHTS:
		if h<ext.y or h==resolution:list.append(h)
	return list

func apply_scale(app):
	var size=window_extent(app)
	var factor=scale_for(size.y)
	if not is_equal_approx(app.get_viewport().scaling_3d_scale,factor):
		app.get_viewport().scaling_3d_scale=factor
	last_resolution=pixels(size)
	if app.ui:app.ui.queue_redraw()

func reframe(app,_mode_change:=false):
	apply_scale(app)

func pace(app):
	if not app.is_qa:Engine.max_fps=limit if app.focused else 10

func adapt(app,dt:float):
	if app.is_qa or resolution>=0 or not app.focused or (app.ui and app.ui.panel!=""):return
	if wait_until>0.:
		wait_until-=minf(dt,.1)
		return
	# Use a sustained window, never a single late frame. The first shot and
	# navigation jumps may compile a shader, so they must not chase resolution.
	measured=lerpf(measured,minf(dt,.125),1.-exp(-dt*2.35))
	var budget=1./float(limit)
	slow_time=(slow_time+dt) if measured>budget*1.17 else maxf(0.,slow_time-dt*1.5)
	stable_time=(stable_time+dt) if measured<budget*1.044 else 0.
	var before=auto_height
	var top=mini(window_extent(app).y,INITIAL[profile])
	if slow_time>1.8:
		auto_height=maxi(mini(top,LOWEST[profile]),mini(top,auto_height)-72)
	elif stable_time>10. and auto_height<top:
		auto_height=mini(top,auto_height+36)
	if before!=auto_height:
		clear_adaptation()
		apply_scale(app)

func setup(app):
	var viewport:Viewport=app.get_viewport()
	var sun:DirectionalLight3D=app.day.sun
	var env:Environment=app.day.environment
	var shade=shadows()
	apply_insect_mode()
	# Draw directly on GLES by default. Do not mix a multisampled colour
	# target and a separate depth or screen copy on the mobile path.
	var direct=not app.day.depth_supported
	var use_aa=edge_aa if direct else antialias()==2
	viewport.msaa_3d=Viewport.MSAA_2X if use_aa and not portable_insects else Viewport.MSAA_DISABLED
	# Vulkan Mobile supports FXAA. Compatibility on older GPUs uses the
	# hardware MSAA setting above and has no screen-space AA pass.
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		viewport.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if antialias()>0 else Viewport.SCREEN_SPACE_AA_DISABLED
	apply_scale(app)
	env.glow_enabled=bloom() and not direct
	# Keep texture on white ray florets when shadows and the final
	# photographic highlight roll-off are both disabled.
	app.geo.material("flora").set_shader_parameter("ray_light",.76 if shade==0 and app.day.depth_supported else 1.)
	if not app.day.depth_supported:
		sun.shadow_bias=.48
		sun.shadow_normal_bias=.34
	sun.shadow_enabled=shade>0
	app.colony.lamp.shadow_enabled=shade>0
	sun.shadow_blur=.87 if shade>1 else .62
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL if shade<3 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.light_angular_distance=0.
	if shade!=last_shadow:
		last_shadow=shade
		var dimension:int=[1024,1536,2048,3072][shade]
		if dimension!=atlas_size:
			RenderingServer.directional_shadow_atlas_set_size(dimension,false)
			atlas_size=dimension
		var q=RenderingServer.SHADOW_QUALITY_SOFT_LOW if shade>1 else RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW
		RenderingServer.directional_soft_shadow_filter_set_quality(q)
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_MEDIUM if profile>=2 else RenderingServer.DOF_BLUR_QUALITY_LOW,false)
	viewport.mesh_lod_threshold=[4.,3.,2.15,1.56][profile]
	app.meadow.stands.quality=vegetation()
	app.meadow.coppice.detail_level(vegetation())
	app.meadow.stands.prev=Vector3.INF
	app.bees.mobile_quality=profile
	app.day.print_layer.visible=profile>0 and not direct
	var amount:float=[.132,.204,.295,.413][profile]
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
	clear_adaptation()
	pace(app)
