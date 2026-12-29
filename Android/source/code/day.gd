extends RefCounted

const SUMMER_MIST:=.000036
var environment := Environment.new()
var sun := DirectionalLight3D.new()
var lens := CameraAttributesPractical.new()
var depth_supported:=RenderingServer.get_current_rendering_method()!="gl_compatibility"
var sun_power:=2.23 if depth_supported else 1.52
var camera := Camera3D.new()
var env_node := WorldEnvironment.new()
var sky_mat := ShaderMaterial.new()
var photo_filter:=ShaderMaterial.new()
var print_layer:=CanvasLayer.new()

func setup(parent: Node3D):
	parent.add_child(env_node)
	env_node.environment = environment
	var sky := Sky.new()
	sky_mat.shader = load("res://shaders/summer.gdshader")
	sky_mat.set_shader_parameter("landscape", load("res://art/meadow_2_8k.hdr"))
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = .66
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_agx_white = 6.62
	environment.tonemap_agx_contrast = 1.36 if depth_supported else 1.12
	environment.tonemap_exposure = 1.04
	environment.tonemap_white = 5.7
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.054 if depth_supported else .947
	environment.adjustment_saturation = 1.11 if depth_supported else 1.17
	environment.ssao_enabled = false
	environment.ssao_radius = 1.68
	environment.ssao_intensity = 2.55
	environment.ssao_power = 1.34
	environment.ssao_detail = .62
	environment.ssao_light_affect = .18
	environment.ssil_enabled = false
	environment.ssil_radius = 5.0
	environment.ssil_intensity = .54
	environment.glow_enabled = depth_supported
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	environment.glow_intensity = .35
	environment.glow_strength = .86
	environment.glow_bloom = .02
	environment.glow_hdr_threshold = 1.28
	environment.fog_enabled = true
	environment.fog_density = SUMMER_MIST
	environment.fog_sky_affect = .012
	environment.fog_light_color = Color(.8,.856,.906)
	environment.fog_light_energy = .72
	environment.fog_sun_scatter = .11
	environment.fog_aerial_perspective = .22
	sun.name = "June"
	parent.add_child(sun)
	sun.light_energy = sun_power
	sun.light_color = Color(1.,.954,.863)
	sun.light_angular_distance = 0.
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 620.
	sun.directional_shadow_split_1 = .212
	sun.directional_shadow_split_2 = .184
	sun.directional_shadow_split_3 = .51
	sun.directional_shadow_blend_splits = false
	sun.shadow_bias = .034
	sun.shadow_normal_bias = .944
	sun.shadow_blur = .89
	sun.look_at(-Vector3(-.715,.665,.61).normalized(), Vector3.UP)
	parent.add_child(camera)
	camera.name = "Observer"
	camera.near = .065
	camera.far = 6000.
	camera.attributes = lens
	camera.current = true
	lens.dof_blur_far_enabled = depth_supported
	lens.dof_blur_near_enabled = depth_supported
	lens.dof_blur_amount = .14
	# The filter sits between the 3D image and all text and controls.
	print_layer.name="Lens"
	print_layer.visible=depth_supported
	print_layer.layer=0
	parent.add_child(print_layer)
	var screen=ColorRect.new()
	print_layer.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	photo_filter.shader=load("res://shaders/optics.gdshader")
	if depth_supported:screen.material=photo_filter
	else:screen.hide()

func aim(eye:Vector3, center:Vector3, fov:float):
	camera.global_transform = Transform3D(Basis.looking_at(center-eye,Vector3.UP),eye)
	camera.fov = fov
	var dist = eye.distance_to(center)
	lens.dof_blur_far_distance = dist*1.14
	lens.dof_blur_far_transition = dist*2.35
	lens.dof_blur_near_distance = dist*.79
	lens.dof_blur_near_transition = dist*.61
