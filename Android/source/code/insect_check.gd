extends RefCounted

# A successful mesh upload does not prove that the graphics driver drew
# its fragments. Try the four affected body materials in a separate,
# transparent 3D world during loading. No scenery, UI or user image is read.
# The rested bodies cover about 20%, 29%, 13% and 20% of this crop at the
# authored field cameras. Allow for raster and wing-position differences.
const MIN_COVERAGE={5:.138,6:.188,3:.072,10:.13}
const SIZE=Vector2i(832,416)
const VERSION="a7.1"

func fingerprint()->String:
	return VERSION+"|"+RenderingServer.get_current_rendering_method()+"|"+RenderingServer.get_video_adapter_name()+"|"+RenderingServer.get_video_adapter_api_version()

func sample_image(pic:Image)->float:
	if pic==null or pic.is_empty() or pic.get_size()!=SIZE:return -1.
	var hits=0
	var lit=0
	var zones=0
	# Skip the margins, where the model is never expected. One loose
	# triangle, a glint or just a pair of legs must not be sufficient.
	for y in range(56,SIZE.y-56,4):
		for x in range(216,SIZE.x-216,4):
			var pixel=pic.get_pixel(x,y)
			if pixel.a<.62:continue
			hits+=1
			if maxf(pixel.r,maxf(pixel.g,pixel.b))>.036:lit+=1
			zones|=1<<((1 if x>=416 else 0)+(2 if y>=208 else 0))
	if hits<300 or lit<hits*.26 or zones!=15:return 0.
	return float(hits)/7600.

func inspect(app,box:SubViewport,head:Camera3D,model:MeshInstance3D,portable:bool)->bool:
	var valid=true
	for i in MIN_COVERAGE:
		var s=app.prairie.insects.stations[i]
		var part=s.parts[0]
		model.mesh=part[2]
		model.material_override=part[0].material_override
		model.visible=not (app.is_qa and "probe_missing" in app.args and not portable and (i==10 if "probe_dragonfly" in app.args else i==5))
		head.transform=Transform3D(Basis.looking_at(s.aim-s.camera,Vector3.UP),s.camera)
		head.fov=s.angle
		box.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var pic=box.get_texture().get_image()
		var amount=sample_image(pic)
		if app.is_qa and "probe_render" in app.args:
			if pic!=null and not pic.is_empty() and not app.gallery.is_empty():
				pic.save_png(app.gallery.path_join("probe_%d_%d.png"%[int(portable),i]))
			print("APIS Probe body ",i," compatible=",portable," coverage=",amount)
		if amount<MIN_COVERAGE[i] or amount>.84:
			valid=false
			if not app.is_qa:break
	return valid

# The post-process must leave a nearby red surface sharp and keep the
# colour of an out-of-focus green one. Both surfaces are synthetic.
func verify_veil(app,box:SubViewport,head:Camera3D,model:MeshInstance3D)->bool:
	if not app.day.depth_supported:return false
	model.visible=false
	head.transform=Transform3D.IDENTITY
	head.fov=60.
	for near_object in [false,true]:
		var quad=MeshInstance3D.new()
		quad.mesh=QuadMesh.new()
		quad.mesh.size=Vector2(.58,.65) if near_object else Vector2(11.,6.)
		quad.position=Vector3(-.5,0.,-1.) if near_object else Vector3(0.,0.,-3.)
		quad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color=Color(.84,.05,.04) if near_object else Color(.06,.77,.13)
		quad.material_override=m
		head.add_child(quad)
	var veil=app.observer.make_veil(head)
	var material=veil.material_override
	material.set_shader_parameter("depth_limits",Vector4(.8,.3,1.2,.7))
	material.set_shader_parameter("blur_size",.018)
	box.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var pic=box.get_texture().get_image()
	if not pic or pic.is_empty() or pic.get_size()!=SIZE:return false
	if app.is_qa and "probe_render" in app.args and not app.gallery.is_empty():
		pic.save_png(app.gallery.path_join("probe_optics.png"))
	var red=0
	var green=0
	for y in range(148,269,10):
		for x in range(203,270,6):
			var a=pic.get_pixel(x,y)
			var b=pic.get_pixel(SIZE.x-1-x,y)
			if a.r>.18 and a.r>1.5*maxf(a.g,a.b):red+=1
			if b.g>.18 and b.g>1.5*maxf(b.r,b.b):green+=1
	if app.is_qa and "probe_unavailable" in app.args:return false
	return red>=142 and green>=142

func run(app):
	if DisplayServer.get_name()=="headless" or app.graphics.portable_insects:return false
	var key=fingerprint()
	if app.settings.get_value("display","insect_check","")==key:
		app.observer.separated_focus=bool(app.settings.get_value("display","insect_focus",false))
		return false
	var box=SubViewport.new()
	box.size=SIZE
	box.own_world_3d=true
	box.transparent_bg=true
	box.render_target_update_mode=SubViewport.UPDATE_DISABLED
	box.msaa_3d=app.get_viewport().msaa_3d
	var head=Camera3D.new()
	head.near=.004
	head.far=80.
	var light=Environment.new()
	light.background_mode=Environment.BG_COLOR
	light.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	light.ambient_light_color=Color.WHITE
	light.ambient_light_energy=1.2
	head.environment=light
	var model=MeshInstance3D.new()
	model.extra_cull_margin=6.7
	model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box.add_child(head)
	box.add_child(model)
	app.add_child(box)
	head.current=true
	var good=await inspect(app,box,head,model,false)
	var fallback=false
	if not good:
		app.graphics.portable_insects=true
		app.graphics.apply_insect_mode()
		box.msaa_3d=Viewport.MSAA_DISABLED
		fallback=await inspect(app,box,head,model,true)
		app.graphics.portable_insects=fallback
		app.graphics.setup(app)
	app.observer.separated_focus=false
	if good:app.observer.separated_focus=await verify_veil(app,box,head,model)
	box.queue_free()
	if good or fallback:
		app.settings.set_value("display","insect_focus",app.observer.separated_focus)
		app.settings.set_value("display","insect_check",key)
		app.store_options()
	print("APIS Probe detailed=",good," compatible=",fallback," focus=",app.observer.separated_focus)
	return fallback
