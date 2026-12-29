extends Node3D
var prairie=preload("prairie.gd").new()
var nest=preload("nest.gd").new()
var geo=preload("geometry.gd").new()
var day=preload("day.gd").new()
var hive=preload("hive.gd").new()
var meadow=preload("meadow.gd").new()
var bees=preload("bees.gd").new()
var visitors=preload("visitors.gd").new()
var colony=preload("colony.gd").new()
var observer=preload("observer.gd").new()
var passage=preload("passage.gd").new()
var at_time:=-1.
var positions:PackedFloat64Array
var sample_clock:=false
var shot_index:=0
var survey:=[]
var proof_views:PackedInt32Array=[]
var reel
var ambiance=preload("soundscape.gd").new()
var ui
var camera:Camera3D
var still=preload("still.gd").new()
var elapsed:=0.0
var frame:=0
var quality:=1
var graphics=preload("graphics.gd").new()
var focused:=true
var is_qa:=false
var capture:=""
var topographic:=false
var timing:=0
var limit:=36
var args:=[]
var prefer_fullscreen:=true
var settings:=ConfigFile.new()
var preferences:="user://apis.cfg"
var gallery:=""
var sample_t:=0.0
var save_clean:=false
var bench:=false
var times:PackedFloat64Array=[]
var prev_time:=0
var checks
var audio_test:=false
var journey

var render_probe
var opening
var preparing:=false
const Words=preload("words.gd")
func word(s:String)->String:
	return Words.english(s) if graphics.locale=="en" else s

func _ready():
	args=OS.get_cmdline_user_args() if OS.has_feature("editor") else []
	var start=1
	for arg in args:
		if arg.begins_with("view="): start=int(arg.trim_prefix("view="))
		if arg.begins_with("frames="):limit=maxi(20,int(arg.trim_prefix("frames=")))
		if arg.begins_with("capture="):capture=arg.trim_prefix("capture=")
		if arg.begins_with("album="):gallery=arg.trim_prefix("album=")
		if arg.begins_with("only="):
			for n in arg.trim_prefix("only=").split(","):
				if int(n) in range(1,13):proof_views.append(int(n))
		if arg.begins_with("times="):
			sample_clock=true
			positions=arg.trim_prefix("times=").split_floats(",")
		if arg.begins_with("waypoints="):positions=arg.trim_prefix("waypoints=").split_floats(",")
		if arg.begins_with("path="):at_time=clampf(float(arg.trim_prefix("path=")),0.,13.5)
		if arg.begins_with("moment="):sample_t=float(arg.trim_prefix("moment="))
	is_qa=not capture.is_empty() or not gallery.is_empty() or "selftest" in args
	if is_qa and "render_timing" in args:render_probe=preload("render_probe.gd").new(get_viewport())
	if is_qa and not proof_views.is_empty():start=proof_views[0]
	bench="bench" in args
	audio_test="with_sound" in args
	graphics.device_defaults(self,"SM-S948B" if "s26" in args else OS.get_model_name())
	if not is_qa:
		read_options()
		if OS.has_feature("android"):DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		graphics.pace(self)
	elif "english" in args:graphics.locale="en"
	if is_qa and "portable_insects" in args:graphics.portable_insects=true
	if (not is_qa or "loading_test" in args) and DisplayServer.get_name()!="headless":
		preparing=true
		var veil=CanvasLayer.new()
		veil.layer=112
		add_child(veil)
		opening=preload("opening.gd").new()
		opening.english=graphics.locale=="en"
		veil.add_child(opening)
		if is_qa:opening.proof=capture
		get_viewport().disable_3d=true
		await opening.mark(.036,"A napfény és az égbolt előkészítése")
	day.setup(self)
	camera=day.camera
	for scene in [hive,meadow,bees,visitors,colony,ambiance]:add_child(scene)
	if opening:await opening.mark(.093,"A kaptár és a lépek betöltése")
	hive.build(geo)
	if opening:await opening.mark(.23,"A fű, a vadvirágok és a fák betöltése")
	geo.open_plots()
	meadow.build(geo)
	if opening:await opening.mark(.53,"A gyűjtőméhek és a beporzók betöltése")
	bees.build(geo,camera)
	visitors.build(geo)
	if opening:await opening.mark(.639,"A méhcsalád előkészítése")
	colony.build(geo,hive,day,bees)
	observer.setup(self)
	meadow.pasture.add_child(prairie)
	if opening:await opening.mark(.736,"Az erdőszél állatainak betöltése")
	prairie.build(self)
	geo.close_plots()
	if opening:await opening.mark(.868,"A termeszjáratok előkészítése")
	add_child(nest)
	nest.hide()
	nest.build(self)
	prairie.insects.connect_colony()
	passage.build(self)
	change_view(start)
	if is_qa and "macro_eye" in args:observer.enter_eye()
	if is_qa:
		for arg in args:
			if arg.begins_with("bloom="):observer.enter_bloom(int(arg.trim_prefix("bloom="))-1)
			if arg.begins_with("detail="):observer.enter_detail(int(arg.trim_prefix("detail="))-1)
			if arg.begins_with("tripod="):
				var s=arg.trim_prefix("tripod=").split(",")
				var off=visitors.meadow.get(s[0],Vector3.ZERO)
				observer.eye=off+Vector3(float(s[1]),float(s[2]),float(s[3]))
				observer.look(off+Vector3(float(s[4]),float(s[5]),float(s[6])))
				observer.anchor=off
				observer.fov=float(s[7])
				observer.wanted_fov=observer.fov
				observer.lens_distance=observer.radius
				observer.update_lens(1.)
	if is_qa:
		for arg in args:
			if arg.begins_with("gap="):observer.slide_gap(int(arg.trim_prefix("gap="))-observer.gap)
	if not positions.is_empty():
		if sample_clock: sample_t=positions[0]
		else:at_time=positions[0]
	if at_time>=0.:
		passage.begin(true)
		passage.seek(at_time)
		passage.running=false
	if opening:await opening.mark(.935,"A rét hangjainak betöltése")
	ambiance.build(camera,(not is_qa or audio_test))
	for x in args:
		if x.begins_with("light="):colony.lamp_level=clampf(float(x.trim_prefix("light=")),0.,1.4)
		if x.begins_with("quality="):quality=clampi(int(x.trim_prefix("quality=")),0,3)
	if is_qa:graphics.reset(quality)
	graphics.setup(self)
	get_window().size_changed.connect(resized_output)
	if is_qa and "inspect" in args:
		var poses=preload("survey.gd").VANTAGES
		for arg in args:
			if arg.begins_with("angles="):
				for n in arg.trim_prefix("angles=").split(","):
					if n.is_valid_int() and int(n) in range(poses.size()):survey.append(poses[int(n)])
		for arg in args:
			if not arg.begins_with("study="):continue
			for view in arg.trim_prefix("study=").split("~",false):
				if view=="eye":survey.append([-1])
				elif view.begins_with("z") or view.begins_with("g"):
					var parts=view.substr(1).split("@")
					if parts[0].is_valid_int():survey.append([-6 if view.begins_with("z") else -4,int(parts[0])-1,float(parts[1]) if parts.size()>1 else -1.])
				elif view.begins_with("u"):survey.append([-3,int(view.trim_prefix("u"))-1])
				elif view.begins_with("t"):survey.append([-5,float(view.trim_prefix("t"))])
				elif view.begins_with("k"):
					var parts=view.trim_prefix("k").split("@")
					if parts[0].is_valid_int():survey.append([-2,int(parts[0])-1,float(parts[1]) if parts.size()>1 else -1.])
				elif view.begins_with("b") and view.trim_prefix("b").is_valid_int():
					survey.append([0,int(view.trim_prefix("b"))-1])
				elif view.is_valid_int() and int(view) in range(1,13):survey.append([int(view)])
				else:
					var v=view.split(",")
					if v.size()!=8:continue
					var row=[1 if v[0]=="-" else 7,Vector3(float(v[1]),float(v[2]),float(v[3])),Vector3(float(v[4]),float(v[5]),float(v[6])),float(v[7])]
					if v[0]!="-":
						if not visitors.meadow.has(v[0]):continue
						row.append(v[0])
					survey.append(row)
		if survey.is_empty():survey=poses.duplicate()
		inspect_view()
	if is_qa and "reel" in args:
		reel=preload("expedition.gd").new() if "expedition" in args else preload("reel.gd").new()
		reel.setup(self,args)
	if "no_taa" in args:get_viewport().use_taa=false
	if "no_msaa" in args:get_viewport().msaa_3d=Viewport.MSAA_DISABLED
	if is_qa:
		for arg in args:
			if arg.begins_with("pull="):
				observer.pull_focus(float(arg.trim_prefix("pull=")))
				observer.update_lens(1.)
	if is_qa and "low_dof" in args:RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_LOW,false)
	if is_qa and "low_sun" in args:RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	if is_qa and "high_sun" in args:RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	if is_qa and "high_dof" in args:RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_HIGH,false)
	if "no_glow" in args:day.environment.glow_enabled=false
	if "no_ssil" in args:day.environment.ssil_enabled=false
	if "no_ssao" in args:day.environment.ssao_enabled=false
	if "no_ss" in args:
		day.environment.ssil_enabled=false
		day.environment.ssao_enabled=false
	if "no_blur" in args:observer.dof=false
	if is_qa and "no_lens" in args:day.print_layer.visible=false
	topographic=is_qa and "topographic" in args
	if topographic:
		observer.dof=false
		observer.eye=Vector3(0.,2220.,.21)
		observer.look(Vector3.ZERO)
		observer.fov=88.
		observer.wanted_fov=88.
	var auto_insects:=false
	if (not is_qa and OS.has_feature("android")) or (is_qa and "probe_render" in args):
		if opening:await opening.mark(.958,"A rovarok megjelenítésének ellenőrzése")
		auto_insects=await preload("insect_check.gd").new().run(self)
	start_ui()
	if auto_insects and ui:ui.notice("Insect rendering switched to Compatible" if graphics.locale=="en" else "A rovarok megjelenítése kompatibilis módra váltott")
	for arg in args:
		if arg.begins_with("prairie="):prairie.observe(self,int(arg.trim_prefix("prairie="))-1)
		if arg.begins_with("portrait="):prairie.portrait(int(arg.trim_prefix("portrait="))-1)
		if arg.begins_with("nest="):
			nest.enter(self,int(arg.trim_prefix("nest="))-1)
		if arg.begins_with("tour="):
			nest.enter(self,0)
			nest.touring=true
			nest.seek(float(arg.trim_prefix("tour=")))
	if is_qa and "still" in args:still.toggle(self)
	if opening:
		await opening.mark(.98,"Az első kép előkészítése")
		get_viewport().disable_3d=false
		preparing=false
	if not is_qa:
		sync_focus(true if OS.has_feature("android") else get_window().has_focus())
		observer.sync_pointer()
	if is_qa and "drive_check" in args:
		journey=preload("journey.gd").new()
		journey.setup(self)
	print("Scene ready ",Time.get_ticks_msec()," ms")
	if is_qa and "touch_qa" in args and OS.has_feature("editor"):
		var qa=load(ProjectSettings.globalize_path("res://").path_join("../tools/qa_mobile.gd").simplify_path()).new()
		await qa.run(self)
		return
	if is_qa and "flora_test" in args:
		set_process(false)
		get_tree().quit(preload("flowers_audit.gd").new().run(self))
	if is_qa and "passages" in args:
		set_process(false)
		var proof=preload("passages.gd").new()
		get_tree().quit(proof.run(self))

func inspect_view():
	var pose=survey.pop_front()
	if pose.size()<4:
		if pose[0] in [-6,-4] and pose.size()==3 and pose[2]>=0.:sample_t=pose[2]
		if pose[0]==-2:
			if pose[2]>0.:sample_t=pose[2]
			observer.enter_detail(pose[1])
		elif pose[0]==-6:prairie.portrait(pose[1])
		elif pose[0]==-5:
			observer.select(1)
			nest.seek(pose[1])
		elif pose[0]==-4:prairie.observe(self,pose[1])
		elif pose[0]==-3:
			if pose[1]<0:nest.approach()
			else:nest.enter(self,pose[1])
		elif pose[0]==-1:observer.enter_eye()
		elif pose[0]==0:observer.enter_bloom(pose[1])
		else:observer.select(pose[0])
		return
	observer.select(pose[0])
	var off=Vector3.ZERO
	if pose.size()>4:
		off=visitors.meadow[pose[4]]
		observer.anchor=off
	observer.eye=pose[1]+off
	observer.look(pose[2]+off)
	observer.fov=pose[3]
	observer.wanted_fov=pose[3]
	observer.lens_distance=observer.radius
	observer.changed=pose.size()==4
	observer.update_lens(1.)

func start_ui():
	if is_qa and not ("hud" in args or "atlas" in args or "views" in args or "display" in args or "help" in args or "credits" in args or "selftest" in args):return
	var layer=CanvasLayer.new()
	add_child(layer)
	ui=preload("mobile.gd").new()
	layer.add_child(ui)
	ui.build(self)
	if "atlas" in args:
		ui.set_panel("atlas")
		if "herbs" in args:ui.atlas.select_tab(3)
		if "june" in args:ui.atlas.select_tab(4)
		if "mammals" in args:ui.atlas.select_tab(5)
		if "bugs_b" in args:ui.atlas.select_tab(1)
		if "bugs_c" in args:ui.atlas.select_tab(2)
	if "views" in args:ui.set_panel("views")
	if "help" in args:ui.set_panel("help")
	if "display" in args:ui.set_panel("display")
	if "credits" in args:ui.set_panel("credits")
	if "fps" in args:ui.show_fps=true
	if "information" in args:ui.info=true
	if "selftest" in args:
		checks=preload("checks.gd").new()
		checks.begin(self)

func read_options():
	if settings.load(preferences)==OK:apply_options()

func apply_options():
	quality=clampi(int(settings.get_value("display","quality",1)),0,3)
	graphics.restore(settings,quality)
	observer.dof=settings.get_value("display","focus",true)
	# Convert the previously implicit 100% once. Never reset a custom
	# value or a user choosing 100% in the new controls.
	var speed=float(settings.get_value("camera","speed",observer.DEFAULT_SPEED))
	if not is_finite(speed) or (not settings.has_section_key("camera","controls_revision") and is_equal_approx(speed,1.)):
		speed=observer.DEFAULT_SPEED
	observer.manual_speed=clampf(speed,.25,4.)
	observer.sensitivity=clampf(float(settings.get_value("camera","sensitivity",1.)),.25,4.)
	prefer_fullscreen=settings.get_value("display","fullscreen",true)
	ambiance.muted=settings.get_value("sound","muted",false)
	ambiance.master=clampf(float(settings.get_value("sound","gain",.66)),0.,1.)
	colony.lamp_level=clampf(float(settings.get_value("display","light",1.)),0.,1.4)

func store_options():
	if is_qa:return
	gather_options()
	if settings.save(preferences)!=OK and ui:
		ui.notice("Settings could not be saved" if graphics.locale=="en" else "A beállításokat nem sikerült menteni")

func gather_options():
	if ui:graphics.fps=ui.show_fps
	graphics.save(settings)
	settings.set_value("camera","controls_revision",1)
	settings.set_value("camera","speed",observer.manual_speed)
	settings.set_value("camera","sensitivity",observer.sensitivity)
	settings.set_value("display","quality",quality)
	settings.set_value("display","focus",observer.dof)
	settings.set_value("display","fullscreen",prefer_fullscreen)
	settings.set_value("display","light",colony.lamp_level)
	settings.set_value("sound","muted",ambiance.muted)
	settings.set_value("sound","gain",ambiance.master)

func resized_output():
	graphics.apply_scale(self)
	if ui:
		ui.cancel_touches()
		ui.reset_meter()
		ui.layout_changed()
	if still and still.frozen:still.discard()

func set_quality(v:int):
	quality=wrapi(v,0,4)
	graphics.reset(quality)
	graphics.setup(self)
	store_options()

func toggle_fullscreen():
	prefer_fullscreen=not prefer_fullscreen
	graphics.reframe(self,true)
	store_options()

func step_view(delta:int):
	if nest.active:nest.enter(self,nest.station+delta)
	elif observer.field_view>=0:prairie.observe(self,observer.field_view+delta)
	else:change_view(observer.index+delta)

func travel(reverse:=false):
	if nest.active or nest.touring or nest.near_gate():
		if ui:ui.set_panel("")
		nest.toggle_tour(reverse)
	else:passage.begin(observer.is_garden())

func change_view(id:int):
	passage.running=false
	observer.select(id)
	if ui:ui.view_changed()
	prev_time=0

func flowers(position:int):
	passage.running=false
	observer.enter_bloom(position)
	if ui:ui.view_changed()
	prev_time=0

func details(position:int):
	passage.running=false
	observer.enter_detail(position)
	if ui:ui.view_changed()
	prev_time=0

func eye_close():
	passage.running=false
	observer.enter_eye()
	if ui:ui.view_changed()
	prev_time=0


var exposing
var lens_writer:Thread
var last_photo:=""
var last_lens_size:=Vector2i.ZERO
var last_lens_drift:=0.
var last_lens_samples:=0

func photo_file(mode:String)->String:
	if is_qa:
		if mode=="Lens" and not checks:return capture
		return capture.get_basename()+"-"+mode+str(frame)+".png"
	var path=OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("Apis")
	if DirAccess.make_dir_recursive_absolute(path)!=OK:return ""
	var now=Time.get_datetime_string_from_system().replace(":","-")
	var stem=path.path_join("Apis-"+now+"-"+str(Time.get_ticks_msec()%1000))
	if mode=="Lens":stem+="-Makro"
	var file=stem+".png"
	var count=1
	while FileAccess.file_exists(file):
		file=stem+"-"+str(count)+".png"
		count+=1
	return file

func _exit_tree():
	if nest and not nest.is_inside_tree():
		nest.life.free()
		nest.free()
	if lens_writer and lens_writer.is_started():lens_writer.wait_to_finish()

func write_lens_image(image:Image,path:String)->int:
	# Leave existing files untouched until the new PNG is complete.
	var partial=path+".part"
	var result=image.save_png(partial)
	if result==OK:result=DirAccess.rename_absolute(partial,path)
	return result

func detailed_photo():
	if exposing or save_clean or (ui and ui.panel!=""):return
	observer.release()
	still.discard()
	var begin=Time.get_ticks_msec()
	exposing=preload("aperture.gd").new()
	save_clean=true
	if ui:
		ui.reset_meter()
		ui.fps_tag.visible=false
		ui.modulate.a=1.
		ui.queue_redraw()
	var samples=128 if observer.dof else 24
	var size=exposing.film_size(Vector2i(get_viewport().get_visible_rect().size))
	var strength=1.
	if checks:
		size=Vector2i(640,360)
		samples=16
	elif is_qa:
		for arg in args:
			if arg.begins_with("rays="):samples=clampi(int(arg.trim_prefix("rays=")),1,512)
			if arg.begins_with("pupil="):strength=clampf(float(arg.trim_prefix("pupil=")),0.,2.)
	var image:Image=await exposing.expose(self,size,samples,strength)
	var elapsed_ms=Time.get_ticks_msec()-begin
	var result=ERR_CANT_CREATE
	var cancelled:bool=exposing.cancelled
	last_photo=""
	last_lens_drift=exposing.max_drift
	last_lens_samples=exposing.completed
	last_lens_size=size
	if not cancelled and image and not image.is_empty() and image.get_size()==size:
		var file=photo_file("Lens")
		if not file.is_empty():
			exposing.writing=true
			if ui:ui.queue_redraw()
			lens_writer=Thread.new()
			if lens_writer.start(write_lens_image.bind(image,file))==OK:
				while lens_writer.is_alive():await get_tree().process_frame
				result=lens_writer.wait_to_finish()
			else:result=write_lens_image(image,file)
			lens_writer=null
			if result==OK:last_photo=file
			print("Capture ",file," ",size," err=",result)
	if is_qa:
		print("Lens: ",last_lens_samples," samples, ",exposing.lens_radius," at ",exposing.focus_distance,", max drift ",last_lens_drift,"px in ",elapsed_ms," ms. Total ",Time.get_ticks_msec()-begin," ms")
	exposing=null
	save_clean=false
	if ui:
		ui.modulate.a=ui.alpha
		ui.notice("Fotózás megszakítva" if cancelled else (word("Fotó mentve   ·   %d × %d   ·   Képek / Apis")%[size.x,size.y] if result==OK else "A fotót nem sikerült menteni"))
	if is_qa and not checks:get_tree().quit(0 if result==OK else 1)
func _process(dt):
	if preparing:return
	if opening and frame>=4:
		opening.finish()
		opening=null
	if render_probe:render_probe.start()
	# The test sequence advances on the next observable state, not on the
	# number of frames it takes a background PNG encoder to reach disk.
	if checks and save_clean:return
	if exposing and not exposing.writing:return
	if not is_qa and not OS.has_feature("android"):sync_focus(get_window().has_focus())
	if not focused and OS.has_feature("android"):return
	frame+=1
	if journey:
		journey.next()
		dt=1./60.
	if not still.frozen:elapsed+=dt
	var flow_time=sample_t if sample_t>0. else elapsed
	if reel:
		if sample_clock:
			reel.start=sample_t
			flow_time=reel.apply(0)
		else:flow_time=reel.apply(frame-1)
	observer.camera_time=flow_time
	passage.update_tracks(flow_time)
	var allow=focused and (not ui or ui.panel=="") and (not is_qa or journey!=null or "touch_qa" in args)
	# Polling also catches a direction already held before a tour starts.
	if allow and (passage.running or nest.touring) and observer.has_direction():
		if passage.running:passage.halt()
		nest.touring=false
	if nest.touring:
		if allow:nest.advance(minf(dt,.056))
	elif reel:pass
	elif passage.running:
		if passage.circling:
			# Don't move past an animal while another application has focus.
			if focused and (not ui or ui.panel==""):
				passage.advance(minf(dt,.096))
		else:passage.advance(minf(dt,.052))
	else:observer.tick(minf(dt,.056),allow)
	var scene_time:float=passage.face_clock(flow_time)
	RenderingServer.global_shader_parameter_set("apis_time",scene_time)
	RenderingServer.global_shader_parameter_set("apis_fauna_time",scene_time)
	nest.tick(dt,scene_time)
	var outdoor=not observer.shaded_by_frame and (observer.realm!=observer.AISLE or (observer.eye.z>14. and observer.eye.y<3.))
	var plant_focus:float=observer.pull_distance if observer.locked_focus>0. else observer.last_focal
	if observer.realm==observer.AISLE or nest.occluded:RenderingServer.global_shader_parameter_set("apis_lane_to",Vector4.ZERO)
	if nest.occluded and observer.portrait_zoom and not observer.changed and prairie.insects.has(observer.field_view):
		observer.align_portrait()
	if not nest.occluded:
		if observer.realm!=observer.AISLE and not observer.shaded_by_frame and not observer.framed_window:
			prairie.refresh(observer.eye,observer.fov)
			if observer.portrait_zoom and not observer.changed:
				observer.align_portrait()
				if observer.locked_focus<0.:plant_focus=observer.last_focal
		meadow.flower_resolution(observer.eye,observer.fov,observer.direction(),plant_focus if observer.dof else -1.)
		bees.update(scene_time,outdoor,still.frozen)
		visitors.update(scene_time,still.frozen)
	if topographic:
		# A scale drawing for the in-world atlas, using the actual landscape.
		# Orthographic projection maps a centimetre to the same size everywhere.
		camera.set_orthogonal(4340.,67.,3500.)
		camera.global_transform=Transform3D(Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP),Vector3(0.,2220.,.0))
		day.sun.directional_shadow_max_distance=2680.
		day.sun.directional_shadow_split_1=.47
		day.sun.directional_shadow_split_2=.713
		day.sun.directional_shadow_split_3=.861
		day.environment.fog_enabled=false
		day.environment.ssao_enabled=false
		day.environment.ssil_enabled=false
		day.lens.dof_blur_far_enabled=false
		day.lens.dof_blur_near_enabled=false
		day.print_layer.visible=false
	ambiance.update(dt,observer,bees,focused or audio_test)
	if still.frozen:still.update(self,dt)
	graphics.adapt(self,dt)
	if ui:ui.refresh(dt)
	if checks:checks.step(frame)
	if journey:journey.post()
	if render_probe:
		if "hide_stands" in args:meadow.stands.visible=false
		if "hide_trees" in args:meadow.coppice.visible=false
		if "hide_wildlife" in args:prairie.fauna.visible=false
		if "hide_horizon" in args:meadow.horizon.visible=false
		if "no_sun_shadows" in args:day.sun.shadow_enabled=false
		render_probe.sample(frame,limit)
	if frame==14:
		timing=Time.get_ticks_usec()
		prev_time=timing
		times.clear()
	elif frame>14 and is_qa:
		var us=Time.get_ticks_usec()
		times.append((us-prev_time)*.001)
		prev_time=us
	if is_qa and frame==limit and not checks:
		if OS.has_feature("editor") and "batch_probe" in args:load(ProjectSettings.globalize_path("res://").path_join("../tools/measure.gd").simplify_path()).new().run(self)
		print("Rate ",(limit-14)*1000000.0/maxf(1.,float(Time.get_ticks_usec()-timing))," fps, ",bees.generated," bees, ",observer.index," view")
		if "census" in args:
			var field_counts=[0,0,0]
			var visible_cells:=0
			for cell in meadow.field_manager.areas:
				for i in 3:
					var item=cell.nodes[i]
					if item.visible:
						field_counts[i]+=item.multimesh.visible_instance_count if item.multimesh.visible_instance_count>=0 else item.multimesh.instance_count
						visible_cells+=1
			print("Plants ",field_counts," in ",visible_cells," groups, focus=",observer.lens_distance, " eye=",observer.eye," fov=",observer.fov)
		if bench:
			times.sort()
			var n=times.size()
			print("Timing view ",observer.index," | p50=%.3fms p95=%.3fms p99=%.3fms worst=%.3fms"%[times[n/2],times[int(n*.95)],times[int(n*.99)],times[-1]])
			if (nest.active or observer.field_view>=0) and "inspect" not in args:
				if "all_sites" in args:
					frame=0
					if nest.active and nest.station<6:nest.enter(self,nest.station+1)
					elif nest.active:prairie.observe(self,0)
					elif observer.field_view<6:prairie.observe(self,observer.field_view+1)
					else:get_tree().quit()
				else:get_tree().quit()
			elif "inspect" in args:
				if survey.is_empty():get_tree().quit()
				else:
					frame=0
					inspect_view()
					if ui:ui.view_changed()
			elif not proof_views.is_empty():
				shot_index+=1
				if shot_index>=proof_views.size():
					get_tree().quit()
				else:
					frame=0
					change_view(proof_views[shot_index])
			elif observer.index==observer.SHOTS.size():get_tree().quit()
			else:
				frame=0
				change_view(observer.index+1)
		elif "aperture" in args:detailed_photo()
		else:snap()

func snap():
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	var file=capture if gallery=="" else gallery+"/view%02d.png"%observer.index
	if "inspect" in args:file=gallery+"/test%02d.png"%shot_index
	if not positions.is_empty() and gallery!="":file=gallery+"/spot%02d.png"%shot_index
	if nest.active and gallery!="" and positions.is_empty() and "inspect" not in args:file=gallery+"/nest%02d.png"%(nest.station+1)
	if observer.field_view>=0 and gallery!="" and positions.is_empty() and "inspect" not in args:file=gallery+"/prairie%02d.png"%(observer.field_view+1)
	var err=img.save_png(file)
	print("Capture ",file," ",img.get_size()," err=",err," | ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," calls, ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," tris, ",Time.get_ticks_msec()," ms")
	if observer.field_view>=0 and positions.is_empty() and "inspect" not in args:
		if gallery=="" or observer.field_view+1>=prairie.guide.size():get_tree().quit()
		else:
			frame=0
			prairie.observe(self,observer.field_view+1)
		return
	if nest.active and positions.is_empty() and "inspect" not in args:
		if gallery=="" or nest.station+1>=nest.VIEWS.size():get_tree().quit()
		else:
			frame=0
			nest.enter(self,nest.station+1)
		return
	if "inspect" in args:
		shot_index+=1
		if survey.size()==0:get_tree().quit()
		else:
			frame=0
			inspect_view()
		return
	if not positions.is_empty() and gallery!="":
		shot_index+=1
		if shot_index==positions.size():get_tree().quit()
		else:
			frame=0
			if sample_clock:sample_t=positions[shot_index]
			else:passage.seek(positions[shot_index])
		return
	if not proof_views.is_empty() and gallery!="":
		shot_index+=1
		if shot_index>=proof_views.size():get_tree().quit()
		else:
			frame=0
			change_view(proof_views[shot_index])
		return
	if gallery=="" or observer.index==observer.SHOTS.size():
		get_tree().quit()
	else:
		frame=0
		change_view(observer.index+1)

func photo():
	if save_clean:return
	save_clean=true
	if ui:
		ui.visible=false
		ui.fps_tag.visible=false
	await RenderingServer.frame_post_draw
	var img=get_viewport().get_texture().get_image()
	var file=photo_file("Quick")
	var result=ERR_CANT_CREATE
	if ui:ui.visible=true
	if not file.is_empty():
		lens_writer=Thread.new()
		if lens_writer.start(write_lens_image.bind(img,file))==OK:
			while lens_writer.is_alive():await get_tree().process_frame
			result=lens_writer.wait_to_finish()
		else:result=write_lens_image(img,file)
		lens_writer=null
	save_clean=false
	if ui:
		ui.visible=true
		ui.notice("Fotó mentve a Képek / Apis mappába" if result==OK else "A fotót nem sikerült menteni")
	print("Photo ",file," ",result)

func sync_focus(active:bool):
	if is_qa or active==focused:return
	focused=active
	if ui:ui.reset_meter()
	if not active:
		if ui:ui.cancel_touches()
		observer.release()
		if ui and ui.slider!="":
			ui.slider=""
			store_options()
	Engine.max_fps=graphics.limit if active else 15
	observer.sync_pointer()

func _notification(what):
	if preparing or not is_node_ready():return
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if ui:ui.system_back()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		if what==NOTIFICATION_APPLICATION_PAUSED and not is_qa:store_options()
		sync_focus(false)
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
		sync_focus(true)
		if ui:ui.layout_changed()

func _input(event):
	if preparing or not focused or not ui:return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		ui.handle(event)
		get_viewport().set_input_as_handled()

func _unhandled_input(event):
	if preparing:return
	if exposing and not exposing.writing:
		if event is InputEventKey and event.pressed and event.keycode in [KEY_ESCAPE,KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_LEFT,KEY_W,KEY_S,KEY_D,KEY_A,KEY_E,KEY_Q]:
			exposing.stop()
		return
	if (is_qa and not checks and not journey) or (not focused and not is_qa):return
	if passage.running:
		if event is InputEventKey and event.pressed and not event.echo:
			if passage.circling:
				match event.keycode:
					KEY_F3:
						if event.shift_pressed:passage.through_meadow(true)
						else:passage.halt(true)
						return
					KEY_R:
						passage.look_offset=Vector2.ZERO
						passage.over_grass()
						return
					KEY_P,KEY_F12:
						passage.halt(true)
					KEY_SHIFT,KEY_CTRL,KEY_ALT:return
			match event.keycode:
				KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
					passage.halt()
					return
				KEY_B,KEY_C,KEY_M,KEY_L,KEY_H,KEY_P,KEY_F12,KEY_F11,KEY_F:pass
				_:passage.halt()
		elif event is InputEventMouseButton and event.pressed:passage.halt()
	if passage.parked>=0. and (not ui or ui.panel==""):
		if event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_ESCAPE:
					passage.abandon()
					return
				KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_Q,KEY_E,KEY_W,KEY_S,KEY_A,KEY_D:
					passage.abandon()
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			passage.abandon()
	if ui and ui.handle(event):return
	if nest.touring:
		if event is InputEventKey and event.pressed and event.keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_Q,KEY_E,KEY_SPACE,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
			nest.touring=false
		elif event is InputEventMouseButton and event.pressed:nest.touring=false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode>=KEY_1 and event.keycode<=KEY_9:
			change_view(event.keycode-KEY_1+1)
			return
		match event.keycode:
			KEY_F3:passage.through_meadow(event.shift_pressed)
			KEY_U:
				if nest.active or nest.near_gate():nest.enter(self,nest.station+1)
				else:nest.approach()
			KEY_G:prairie.observe(self,wrapi(observer.field_view+1,0,prairie.fauna.first) if observer.field_view<prairie.fauna.first else 0)
			KEY_Y:prairie.next_herb(observer.field_view)
			KEY_F4:
				if not event.alt_pressed:prairie.insects.next(observer.field_view,-1 if event.shift_pressed else 1)
			KEY_O:
				var sites=[prairie.fauna.first,0,1]
				var i=sites.find(observer.field_view)
				prairie.observe(self,sites[(i+1)%3])
			KEY_Z:
				var pos=observer.field_view-prairie.fauna.first
				if prairie.insects.has(observer.field_view):
					prairie.insects.show_site(observer.field_view-prairie.insects.first,not prairie.insects.portrait)
				elif observer.field_view in [0,1]:
					if observer.small_portrait:prairie.observe(self,observer.field_view)
					else:prairie.portrait(prairie.fauna.DATA.size()+observer.field_view)
				else:prairie.fauna.observe(pos if pos>=0 and pos<prairie.fauna.DATA.size() else 0,prairie.fauna.close_id<0)
			KEY_0:change_view(10)
			KEY_T:change_view(11)
			KEY_V:change_view(12)
			KEY_J:flowers(observer.next_bloom())
			KEY_N:flowers(observer.next_bloom(true))
			KEY_K:details(observer.detail_view+1)
			KEY_SPACE:still.toggle(self)
			KEY_X:
				if observer.eye_macro:change_view(3)
				else:eye_close()
			KEY_HOME:change_view(1)
			KEY_ENTER,KEY_KP_ENTER:travel(event.shift_pressed)
			KEY_BACKSPACE:
				if nest.active or nest.near_gate():travel(true)
			KEY_R:
				if prairie.insects.has(observer.field_view):prairie.insects.show_site(observer.field_view-prairie.insects.first,prairie.insects.portrait)
				elif nest.active:nest.enter(self,nest.initial_station)
				elif nest.near_gate():nest.approach()
				elif observer.portrait_radius>0. and observer.field_view>=prairie.fauna.first and observer.field_view<prairie.herb_first:
					# A turn lets the animal move again. Remember the selected
					# portrait so R still returns to the original composition.
					prairie.fauna.observe(observer.field_view-prairie.fauna.first,true)
				elif observer.small_portrait and observer.field_view in [0,1]:prairie.portrait(prairie.fauna.DATA.size()+observer.field_view)
				elif observer.field_view>=0:prairie.observe(self,observer.field_view)
				elif observer.eye_macro:eye_close()
				elif observer.detail_view>=0:details(observer.detail_view)
				elif observer.bloom_view>=0:flowers(observer.bloom_view)
				else:change_view(observer.index)
			KEY_COMMA,KEY_BRACKETLEFT:observer.slide_gap(-1)
			KEY_PERIOD,KEY_BRACKETRIGHT:observer.slide_gap(1)
			KEY_PAGEUP:step_view(-1)
			KEY_PAGEDOWN:step_view(1)
			KEY_F11,KEY_F:toggle_fullscreen()
			KEY_P,KEY_F12:
				if event.ctrl_pressed and event.keycode==KEY_P:detailed_photo()
				else:photo()
				return
			KEY_M:
				ambiance.muted=not ambiance.muted
				store_options()
			KEY_L:
				colony.lamp_level=0. if colony.lamp_level>=1. else (1. if colony.lamp_level>.1 else .48)
				if ui:ui.notice(word("Belső fény   %d%%")%roundi(colony.lamp_level*100.))
				store_options()
			KEY_C:
				observer.auto_focus()
				if ui:ui.notice("Automatikus fókusz" if observer.dof else "Háttérelmosás kikapcsolva")
			KEY_B:
				observer.auto_focus()
				observer.dof=not observer.dof
				if ui:ui.notice("Mélységélesség bekapcsolva" if observer.dof else "Háttérelmosás kikapcsolva")
				store_options()
			KEY_ESCAPE:
				if not ui:get_tree().quit()
	observer.handle(event)
