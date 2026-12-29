extends RefCounted

# Local smoke test invoked by the project test runner. No OS input or user settings are changed.
var root
var ui
var view
var errors:=[]
var passed:=0
var folder:=""
var last_position:Vector3
var last_dist:float
var last_fov:float
var stopped_at:=0.

func begin(app):
	root=app
	view=app.observer
	ui=app.ui
	folder=app.capture.get_base_dir()
	check(app.is_qa,"isolated test")
	check(ui!=null and is_instance_valid(ui),"interface instance")
	check(app.hive.frames.size()==10,"ten dual frames")
	# Check the name in the compiled shader as well as the value on the material.
	# Setting a parameter on a shader that does not consume it need not yield an error.
	var paint_slots:=[]
	for param in app.hive.wood.shader.get_shader_uniform_list():paint_slots.append(str(param.name))
	for slot in ["pine","pine_n","pine_r","old","old_n","old_r","peel","peel_n","patina","patina_n","patina_r"]:
		check(slot in paint_slots and app.hive.wood.get_shader_parameter(slot) is Texture2D,"weathered hive surface "+slot)
	var grove=app.meadow.coppice
	check(grove.hulls.size()==8 and grove.contacts.size()==grove.EDGE.size()+1,"all trees support focusing and camera contact")
	for kind in ["oakwood","birchwood","cherrywood","pinewood","firwood","orchardwood"]:
		var trunk=grove.materials[kind]
		check(trunk.get_shader_parameter("skin").get_width()>=4096 and trunk.get_shader_parameter("profile").get_width()>=2048,"close bark "+kind)
	check(app.bees.steps.field.size()==app.bees.steps.SIZE and app.bees.steps.texture!=null,"five wax support charts and foot motion")
	var bark=app.meadow.coppice.materials["birchwood"]
	check(bark.shader!=app.hive.wood.shader and bark.get_shader_parameter("skin") is Texture2D and bark.get_shader_parameter("detail") is Texture2D,"separate tree surface")
	check(app.camera.current,"live observer")
	check((app.day.sun.light_cull_mask&3)==3,"meadow and bees share daylight on startup")
	check((app.day.sun.shadow_caster_mask&3)==3,"daylight shadows on startup")
	check(app.nest.hill.throat.layers==9 and app.nest.fill.light_cull_mask==8,"independent underground lights")
	check(app.gallery=="" and root.visitors.meadow.has("daisy0"),"walking environment")
	check(app.ambiance.enabled,"environmental sound")
	check(ProjectSettings.get_setting("application/config/version","")=="1.6.3.0","application version")
	var tread=app.ambiance.tread
	check(tread.enabled and tread.channels.size()==9 and tread.bank.size()==18,"contact effect pool and PCM sample bank")
	check(tread.cues.size()==3 and tread.ticks.size()==3,"one footstep timeline per mammal")
	for j in tread.cues.size():
		var walk=app.prairie.fauna.tracks[j] if j<1 else app.prairie.little[j-1]
		check(tread.beginnings[j][-1]*8==tread.cues[j].size() and is_equal_approx(walk.duration,tread.ticks[j]/60.),"pose sync "+walk.name)
	check(app.meadow.heads.size()==15 and app.meadow.sepals.size()==8,"individual daisies and hairy calyces")
	check(FileAccess.get_file_as_bytes("res://geo/dewlight.bin").size()==131072,"baked refraction data")
	check(FileAccess.file_exists("res://geo/forest.lod"),"plant detail index tables")
	check(app.meadow.field_manager.count==4400,"near and middle meadow placements")
	var background:=int(app.meadow.margin_flowers.count)
	check(background==7816,"four species with promotion in the outer meadow")
	for clump in app.meadow.horizon.get_children():
		if clump is MultiMeshInstance3D:background+=clump.multimesh.instance_count
	check(background==10478,"five distant species")
	var margins=root.meadow.pasture.get_node("Erdőszegély")
	var banks:=0
	var art:=0
	var woody:=0
	for group in margins.get_children():
		if group is MultiMeshInstance3D:
			banks+=group.multimesh.instance_count
			if group.multimesh.mesh.get_aabb().size.y>129.:woody+=group.multimesh.instance_count
		elif group is MeshInstance3D:
			art+=1 if group.mesh.get_aabb().size.x>8000. else 0
	check(banks==36963 and art==1,"continuous outlying meadow and understory groups")
	check(woody==242,"far shrubs beyond the extended meadow")
	check(root.meadow.coppice.parts.size()==67 and root.meadow.coppice.forms.size()==15,"structured trees and saplings")
	check(root.prairie.fauna.animals.size()==1 and root.prairie.small_fauna.size()==2 and root.prairie.guide.size()==41,"all wildlife and flower stations")
	for tree in root.meadow.coppice.parts:
		check(tree[4].size()>=2 and tree[4][0][1].size()==3,"all three resolutions of every tree")
	for actor in root.prairie.fauna.animals:
		check(actor[4].get_surface_count()==1 and actor[5].mesh.get_surface_count()==1 and actor[8].mesh.get_surface_count()==1,"mammal skin, face and hairs")
	var organized:=0
	var complete:=true
	for c in app.meadow.field_manager.areas:
		organized+=c.points.size()
		complete=complete and c.nodes.size()==3 and c.stems.size()==c.points.size()
	check(organized==app.meadow.field_manager.count and complete,"complete distance levels")
	var relief=app.geo.material("flora").get_shader_parameter("tissue_atlas")
	check(relief is ImageTexture and relief.get_width()==2048 and relief.get_height()==2048,"petal tissue")
	check(relief==app.geo.material("grass").get_shader_parameter("tissue_atlas"),"blade relief")
	var fauna=app.visitors
	var spot:Vector3=fauna.meadow.syrphid
	var rest_error:=0.
	var on_stem:=false
	var in_air:=false
	for k in 241:
		var t:=k*.1
		var point:Vector3=fauna.syrphid_pose(false,t).origin
		rest_error=maxf(rest_error,point.distance_to(spot+preload("blossom.gd").sway(spot,t)))
		var lift:float=fauna.syrphid_pose(true,t).origin.y-fauna.meadow.syrphid2.y
		on_stem=on_stem or absf(lift)<.025
		in_air=in_air or lift>2.3
	check(rest_error<.0001,"insect follows its umbel in the wind")
	check(on_stem and in_air,"second hoverfly alights and leaves")
	check(fauna.hover.near_mesh.instance_count==2 and fauna.membranes.far_mesh.instance_count==2,"two hoverflies and wings")
	check(fauna.hover.near_mesh.mesh.get_faces().size()>fauna.hover.far_mesh.mesh.get_faces().size(),"insect detail hierarchy")
	check(app.bees.harvest.apertures.size()==179,"open corollas")
	var ribs=app.geo.material("wings").get_shader_parameter("pattern")
	var shadows=app.geo.material("dock").get_shader_parameter("beads")
	check(ribs is ImageTexture and ribs.get_width()==2048 and ribs.get_height()==1024,"membranes and vein relief")
	check(shadows is ImageTexture and shadows.get_width()==2048 and shadows.get_height()==1280,"water contact shadows")
	var drink=app.geo.material("dew").get_shader_parameter("focused_light")
	check(drink is ImageTexture and drink.get_width()==256 and drink.get_height()==256,"water irradiance texture")
	if app.ambiance.enabled:
		for node in [app.ambiance.birds,app.ambiance.hum,app.ambiance.breeze,app.ambiance.flies[0]]:
			check(node.playing and node.stream.loop,"loaded loop "+node.stream.resource_path)

func check(ok:bool,what:String):
	if ok:
		passed+=1
		print("PASS ",what)
	else:
		errors.append(what)
		print("FAIL ",what)

func key(k:int,ctrl:=false,shift:=false):
	var e=InputEventKey.new()
	e.pressed=true
	e.ctrl_pressed=ctrl
	e.shift_pressed=shift
	e.keycode=k
	root._unhandled_input(e)

func mouse(p:Vector2,btn:int,down:bool,double:=false,ctrl:=false,shift:=false):
	var e=InputEventMouseButton.new()
	e.button_index=btn as MouseButton
	e.position=p
	e.double_click=double
	e.pressed=down
	e.ctrl_pressed=ctrl
	e.shift_pressed=shift
	root._unhandled_input(e)

func click(target:String):
	if not ui.zones.has(target):
		check(false,"click target "+target)
		return
	var p=ui.zones[target].get_center()
	mouse(p,1,true)
	mouse(p,1,false)

func slide(p:Vector2,delta:Vector2):
	var e=InputEventMouseMotion.new()
	e.position=p
	e.relative=delta
	root._unhandled_input(e)

func set_fraction(target:String,value:float):
	if not ui.zones.has(target):
		check(false,"missing slider "+target)
		return
	var rect=ui.zones[target]
	var pt=rect.get_center()
	var dest=Vector2(rect.position.x+rect.size.x*value,pt.y)
	mouse(pt,1,true)
	slide(dest,dest-pt)
	mouse(dest,1,false)

func check_portrait(i:int):
	# Reach the eye with the normal wheel path and with its optical
	# modifier. A real release event must always restore manual control.
	var label="eye detail "+str(i)
	var start:float=view.radius
	var lens:float=view.fov
	var optical=i%2==1
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_WHEEL_UP
	e.pressed=true
	e.factor=5.
	e.ctrl_pressed=optical
	for j in 2:
		view.handle(e)
		for k in 21:
			view.tick(1./30.,false)
			if i==0:root.prairie.fauna.movements(i,view.camera_time,true)
			view.align_portrait()
	var pole:Vector3=root.prairie.near_eye(view.field_view,view.camera_time)
	check(view.portrait_zoom and not view.changed and view.focus.distance_to(pole)<.003,label+" target")
	var narrowed=view.fov<lens*.53 and absf(view.radius-start)<.003
	var travelled=view.radius<start*.24 and absf(view.fov-lens)<.003
	check(narrowed if optical else travelled,label+" wheel")
	var motion=InputEventMouseMotion.new()
	motion.relative=Vector2(7.84,-3.18)
	motion.screen_relative=motion.relative
	view.ignore_motion_frame=root.frame-1
	view.look_around(motion)
	root.prairie.fauna.refresh(view.eye,view.fov,view.camera_time)
	check(view.changed and is_zero_approx(view.zoom_left),label+" manual release")

func check_look(center:Vector2):
	check(view.free_look and view.looking(),"free look is the default")
	check(view.pointer_mode(true)==Input.MOUSE_MODE_CAPTURED,"relative mouse position")
	check(view.pointer_mode(false)==Input.MOUSE_MODE_VISIBLE,"release on loss of focus")
	for point in [1,6,8]:
		view.select(point)
		var prev_eye=view.eye
		var prev_yaw=view.yaw
		var prev_pitch=view.pitch
		slide(center,Vector2(119.,-42.))
		view.tick(.016,false)
		check(view.yaw>prev_yaw+.12 and view.pitch>prev_pitch+.045 and view.eye==prev_eye,"buttonless yaw and pitch "+str(point))
		slide(center,Vector2(-119.,42.))
		check(absf(view.yaw-prev_yaw)<.00001 and absf(view.pitch-prev_pitch)<.00001,"no pointer drift "+str(point))
		var e=InputEventMouseMotion.new()
		e.position=center
		e.relative=Vector2(60.,-20.)
		e.screen_relative=Vector2(120.,-40.)
		root._unhandled_input(e)
		check(absf(view.yaw-prev_yaw-view.mouse_angle(e.screen_relative).x)<.00001,"physical-pixel sensitivity "+str(point))
		var full_turn=TAU/view.mouse_angle(Vector2(1.,0.)).x
		var initial=view.direction()
		for i in 12:slide(center,Vector2(full_turn/12.,0.))
		check(view.direction().distance_to(initial)<.00001,"continuous full turn "+str(point))
		slide(center,Vector2(0.,-18000.))
		view.tick(.016,false)
		check(view.pitch<PI*.5 and view.pitch>1.5 and view.camera.global_basis.is_finite(),"upright at zenith "+str(point))
		slide(center,Vector2(0.,36000.))
		view.tick(.016,false)
		check(view.pitch>-PI*.5 and view.pitch< -1.5 and view.camera.global_basis.is_finite(),"upright at nadir "+str(point))
	key(KEY_HOME)
	var angle=view.yaw
	var old_rate=view.mouse_angle(Vector2(25.,0.)).x
	view.fov=7.
	check(view.mouse_angle(Vector2(25.,0.)).x<old_rate*.35,"precision when zoomed")
	key(KEY_HOME)
	mouse(center,2,true)
	mouse(center,2,false)
	check(not view.looking() and view.pointer_mode(true)==Input.MOUSE_MODE_VISIBLE,"right click for pointer")
	slide(center,Vector2(164.,84.))
	check(view.yaw==angle,"cursor motion leaves camera in place")

func check_menus(center:Vector2):
	var angle=view.yaw
	click("info")
	check(ui.info,"HUD button available in pointer mode")
	click("info")
	mouse(center,2,true)
	mouse(center,2,false)
	check(view.looking(),"right click for free look again")
	key(KEY_F1)
	check(view.pointer_mode(true)==Input.MOUSE_MODE_VISIBLE and not view.looking(),"settings release cursor")
	slide(center,Vector2(270.,3.))
	check(view.yaw==angle,"no turn under settings")

func check_travel(center:Vector2):
	key(KEY_HOME)
	key(KEY_ENTER)
	root.passage.seek(4.4)
	var pos=view.eye
	var base=view.yaw
	slide(center,Vector2(87.,-28.))
	var turned=view.yaw
	root.passage.seek(4.4)
	check(root.passage.running and view.eye==pos and absf(view.yaw-turned)<.00001 and turned>base+.1,"look during glide without changing route")
	root.passage.seek(11.9)
	var at_end=view.direction()
	key(KEY_ENTER)
	view.tick(.016,false)
	check(view.direction().distance_to(at_end)<.0001 and not root.passage.running,"stop without losing aim")
	key(KEY_ENTER)
	slide(center,Vector2(60.,15.))
	root.passage.seek(0.)
	var heading=view.direction()
	root.passage.t=.001
	root.passage.advance(.016)
	check(view.is_garden() and view.index==1 and view.direction().distance_to(heading)<.0001,"look survives arrival outside")
	key(KEY_HOME)

func check_insects():
	var insects=root.prairie.insects
	var keys:Dictionary={}
	var types:Dictionary={}
	check(insects.SITES.size()==20 and insects.first==21 and insects.stations.size()==20,"all 20 insect stations")
	key(KEY_HOME)
	for i in insects.SITES.size():
		var entry=insects.SITES[i]
		var current=insects.stations[i]
		var st=insects.first+i
		var nm=entry[2]
		check(not keys.has(nm) and root.prairie.guide[st][4]==nm,"individual species "+nm)
		keys[nm]=true
		key(KEY_F4)
		check(view.field_view==st and not insects.portrait and view.is_garden(),"F4 "+nm)
		check(root.nest.active==(i==insects.SENTINEL),"correct layer "+nm)
		var pin=insects.frame(i,view.camera_time)
		var subject=pin*current.aim
		check(view.focus.distance_to(subject)<.001 and view.radius>1.,"preset axis "+nm)
		if i<insects.SPECIALISTS:
			check(current.parts.size()>=2,"roost and animal "+nm)
			for layer in current.parts:
				var coarse=layer[1].surface_get_array_index_len(0)
				var rich=layer[2].surface_get_array_index_len(0)
				check(coarse>0 and rich>=coarse and layer[0].material_override!=null,"detail levels "+nm)
			var extent=current.parts[0][2].surface_get_array_index_len(0)
			check(extent>470000 and current.ready and current.minimum>.02,"macro mesh "+nm)
		key(KEY_Z)
		var eye=insects.portrait_mark(i,view.camera_time)
		if i==7:
			# The neutral Z view should include both compound eyes, even as the head turns.
			var bridge=pin.affine_inverse()*view.focus
			var turn=insects.head_rotation(i,view.camera_time)
			var local=current.pivot+turn.transposed()*(bridge-current.pivot)
			check(local.distance_to(Vector3(.06694,2.57136,2.31817))<.00028,"mantis full face")
			var pupil=pin.affine_inverse()*insects.zoom_mark(i,view.camera_time)
			var centre=current.pivot+turn*(Vector3(.34028,2.62289,2.19696)-current.pivot)
			check(absf(pupil.distance_to(centre)-.153)<.009 and (pupil-centre).normalized().dot((current.macro-current.eye).normalized())>.985,"mantis optical axis")
		check(insects.portrait and view.field_view==st and view.focus.distance_to(eye)<.00025,"detail anchor "+nm)
		check(view.photo_plane()>.08 and view.photo_plane()<10.,"macro plane "+nm)
		check_portrait(3+i)
		key(KEY_R)
		check(view.field_view==st and insects.portrait and not view.changed and view.focus.distance_to(eye)<.00025,"return to portrait "+nm)
		key(KEY_Z)
		check(not insects.portrait and view.field_view==st,"full insect "+nm)
	key(KEY_F4)
	check(not root.nest.active and view.field_view==21 and root.day.sun.visible,"from soldier to butterfly")
	key(KEY_F4,false,true)
	check(root.nest.active and view.field_view==40,"reverse through all insects")
	key(KEY_U)
	check(root.nest.active and view.field_view==-1,"soldier to galleries")
	key(KEY_HOME)
	for member in root.nest.life.flock:
		var role=member[8]
		if types.has(role):continue
		types[role]=true
		var bug=member[0]
		check(bug.portrait_shape.surface_get_array_index_len(0)>=990000,"fine caste surface "+role)
		if role!="queen":
			bug.detail(24000.,1.)
			check(bug.mesh==bug.far_shape,"far "+role)
			bug.detail(bug.extent*bug.extent,.891)
			check(bug.mesh==bug.near_shape,"near "+role)
			bug.detail(.0001,.15)
			check(bug.mesh==bug.portrait_shape,"portrait "+role)
	check(types.size()==5 and root.nest.life.flock.size()==240,"nest roles")
	key(KEY_HOME)

func markers(page:int,code:String):
	var a=ui.atlas
	check(ui.panel=="atlas" and a.page==page and ui.zones.has(a.TABS[page]),"atlas page "+code)
	save(code)
	for i in [0,1]+a.group():
		for prefix in ["pin_","site_","mark_"]:
			var tag=prefix+str(i)
			check(ui.zones.has(tag) and ui.zone_at(ui.zones[tag].get_center())==tag,"map "+code+" "+tag)
		var tex=a.thumbnails[i]
		check(tex!=a.AERIAL and tex.get_width()>=265 and tex.get_height()>=149,"photograph "+str(i))
		var rect:Rect2=a.boxes[i]
		for j in [0,1]+a.group():
			if i==j:continue
			check(not rect.intersects(a.boxes[j]),"separate labels "+code+" "+str(i)+" "+str(j))

func check_circuit():
	var flight=root.passage
	var insects=root.prairie.insects
	key(KEY_HOME)
	var begin_point=view.eye
	key(KEY_F3)
	check(flight.running and flight.circling and view.is_garden() and view.eye.distance_to(begin_point)<.025,"the meadow flight leaves the hive")
	var last_free=view.free_look
	view.free_look=true
	view.ignore_motion_frame=-1
	var center=root.get_viewport().get_visible_rect().get_center()
	check(flight.flight.spans.size()>=10,"continuous 90-second tour with insect stops")
	for row in flight.flight.spans:
		var station:int=int(row[4])
		var target:int=station-insects.first
		var hit:float=lerpf(row[1],row[2],.53)
		flight.t=hit
		flight.over_grass()
		var shift=view.eye
		var forward=view.direction()
		var f=view.fov
		slide(center,Vector2(97.,25.))
		flight.over_grass()
		var aimed=view.direction()
		check(view.field_view==station and view.eye.distance_to(shift)<.001 and aimed.distance_to(forward)>.02,"look around subject "+str(target)+" without moving")
		key(KEY_F3)
		check(flight.can_continue() and not flight.running and view.direction().distance_to(aimed)<.0001,"pause in place "+str(target))
		var clock:float=view.camera_time
		var reading=flight.face_clock(clock)
		var copy=insects.eye_point(target,clock)
		view.camera_time=clock+8.349
		flight.update_tracks(view.camera_time)
		check(copy.distance_to(insects.eye_point(target,view.camera_time))<.0004 and absf(reading-flight.face_clock(view.camera_time))<.00001,"frozen posture "+str(target))
		view.camera_time=clock
		flight.update_tracks(view.camera_time)
		key(KEY_F3)
		check(flight.running and absf(flight.t-hit)<.0001 and view.eye.distance_to(shift)<.001 and view.direction().distance_to(aimed)<.0001 and absf(f-view.fov)<.001,"continue same camera "+str(target))
		key(KEY_R)
		check(flight.running and view.direction().distance_to(forward)<.0001,"reframe subject "+str(target))
		key(KEY_Z)
		check(not flight.running and view.field_view==station and view.portrait_radius>0.,"portrait directly from route "+str(target))
		key(KEY_F3)
	for k in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_A,KEY_W,KEY_S,KEY_D,KEY_Q,KEY_E]:
		flight.t=48.
		flight.over_grass()
		var here=view.eye
		key(k)
		check(not flight.running and not flight.can_continue() and view.eye.distance_to(here)<.001,"manual direction leaves flight "+str(k))
		key(KEY_F3)
	flight.t=67.3
	flight.over_grass()
	key(KEY_F3)
	key(KEY_ESCAPE)
	check(not flight.running and not flight.can_continue() and view.tour_focus<0.,"escape from paused route")
	key(KEY_F3)
	flight.t=67.3
	flight.over_grass()
	mouse(center,MOUSE_BUTTON_WHEEL_UP,true)
	check(not flight.running and absf(view.zoom_left)>.01,"zoom leaves the route")
	key(KEY_F3)
	key(KEY_F2)
	check(not flight.running and ui.panel=="atlas","map opens from the flight")
	key(KEY_F2)
	key(KEY_F3)
	key(KEY_U)
	check(not flight.running and root.nest.near_gate(),"switch to tower")
	key(KEY_ENTER)
	check(root.nest.touring,"turn into tunnel")
	key(KEY_F3)
	check(flight.running and flight.circling and not root.nest.touring and not root.nest.active,"start flight from the tunnel")
	key(KEY_ESCAPE)
	key(KEY_HOME)
	key(KEY_ENTER)
	check(flight.running and not flight.circling,"regular hive glide remains available")
	key(KEY_F3)
	flight.t=flight.flight.DURATION-.001
	flight.advance(.016)
	check(not flight.running and view.is_garden() and view.eye.distance_to(begin_point)<.001,"return to hive at the end of the circuit")
	view.free_look=last_free
	key(KEY_HOME)

func test_saved_options():
	# Round trip an isolated in-memory configuration. Never touch the player's file.
	var original=root.settings
	root.settings=ConfigFile.new()
	root.gather_options()
	var encoded=root.settings.encode_to_text()
	view.sensitivity=1.
	view.manual_speed=1.
	root.settings=ConfigFile.new()
	var result=root.settings.parse(encoded)
	root.apply_options()
	check(result==OK and absf(view.manual_speed-2.)<.001 and absf(view.sensitivity-.5)<.001,"saved camera settings round-trip")
	root.settings.erase_section("camera")
	root.apply_options()
	check(view.manual_speed==1. and view.sensitivity==1.,"version 1.0 settings receive new defaults")
	root.settings.set_value("camera","speed",32.)
	root.settings.set_value("camera","sensitivity",0.)
	root.apply_options()
	check(view.manual_speed==4. and view.sensitivity==.25,"out-of-range settings bounded")
	root.settings=ConfigFile.new()
	root.settings.parse(encoded)
	root.apply_options()
	root.settings=original

func test_fast_bounds():
	view.select(1)
	view.manual_speed=4.
	view.eye=Vector3(0.,14.,150.)
	view.look(Vector3(0.,14.,10.))
	simulate_key(KEY_W,true)
	simulate_key(KEY_SHIFT,true)
	for j in 17:view.tick(.055,true)
	check(view.is_garden() and view.eye.z>=25.25 and view.eye.z<26.4,"maximum speed respects front panel")
	view.release()
	view.eye=Vector3(0.,.57,140.)
	view.look(Vector3(0.,.57,10.))
	for j in 39:view.tick(.055,true)
	check(view.realm==view.AISLE and view.eye.z>=-23.21 and view.eye.z<0.,"fast approach enters only through slot")
	view.select(6)
	view.look(view.eye+Vector3(0.,0.,-3.))
	for j in 25:view.tick(.055,true)
	check(view.eye.z>=-23.21 and view.eye.z< -21. and absf(view.eye.x)<.22,"maximum speed respects back wall")
	simulate_key(KEY_W,false)
	simulate_key(KEY_SHIFT,false)
	view.manual_speed=1.
	view.select(1)

func check_keys():
	var outer=0.
	for k in [KEY_W,KEY_UP,KEY_A,KEY_LEFT,KEY_S,KEY_DOWN,KEY_D,KEY_RIGHT,KEY_E,KEY_Q]:
		view.select(1)
		var initial=view.eye
		var expected=view.direction()
		if k in [KEY_S,KEY_DOWN]:expected=-expected
		elif k in [KEY_D,KEY_RIGHT]:expected=view.camera.global_basis.x
		elif k in [KEY_A,KEY_LEFT]:expected=-view.camera.global_basis.x
		elif k==KEY_E:expected=Vector3.UP
		elif k==KEY_Q:expected=Vector3.DOWN
		simulate_key(k,true)
		for j in 6:view.tick(1./60.,true)
		simulate_key(k,false)
		var d=view.eye-initial
		if k==KEY_W:outer=d.length()
		check(d.length()>12. and d.normalized().dot(expected)>.999,"fast direction "+OS.get_keycode_string(k))
		for j in 18:view.tick(1./60.,true)
		check(view.velocity.length()<.05,"responsive stop "+OS.get_keycode_string(k))
		# Complete a tap between two draws. It has to move once, at a
		# bounded pace, without a held movement on the following frame.
		view.select(1)
		simulate_key(k,true)
		simulate_key(k,false)
		view.tick(.052,true)
		var pulse=view.eye-initial
		check(pulse.length()>.01 and pulse.length()<d.length()*.32 and pulse.normalized().dot(expected)>.999 and not view.has_direction(),"short tap "+OS.get_keycode_string(k))
		# A fresh OS repeat after focus returns can arrive with the polled
		# state still empty. A release must stop the fallback immediately.
		view.select(1)
		var repeat_event=InputEventKey.new()
		repeat_event.keycode=k
		repeat_event.echo=true
		repeat_event.pressed=true
		root._unhandled_input(repeat_event)
		view.tick(.025,true)
		check(view.has_direction() and (view.eye-initial).normalized().dot(expected)>.999,"resume hold "+OS.get_keycode_string(k))
		simulate_key(k,false)
		check(not view.has_direction(),"release repeat "+OS.get_keycode_string(k))
	view.select(1)
	var old_speed=view.radius*.569
	var normal=view.travel_speed(false,false)
	check(absf(normal/old_speed-2.4)<.001 and normal>220.,"meadow pace x2.4")
	check(absf(view.travel_speed(true,false)/normal-3.1)<.001,"shift faster")
	check(absf(view.travel_speed(false,true)/old_speed-.17)<.001,"alt retains original precise control")
	view.select(4)
	check(absf(view.travel_speed(false,false)/(view.radius*.569)-2.4)<.001,"section pace x2.4")
	view.select(6)
	check(absf(view.travel_speed(false,false)-5.62)<.001,"alley pace x2")
	print("Camera test meadow %.2f cm/s, %.2f cm first 0.1 s, alley %.2f cm/s"%[normal,outer,view.travel_speed(false,false)])
	view.select(1)
	var start=view.eye
	simulate_key(KEY_W,true)
	simulate_key(KEY_D,true)
	for j in 6:view.tick(1./60.,true)
	simulate_key(KEY_D,false)
	simulate_key(KEY_W,false)
	check(view.eye.distance_to(start)<outer*1.04,"diagonals normalized")
	view.select(6)
	var inside=view.eye
	simulate_key(KEY_W,true)
	for j in 30:view.tick(1./30.,true)
	var endpoint=view.eye
	view.select(6)
	for j in 120:view.tick(1./120.,true)
	simulate_key(KEY_W,false)
	check(endpoint.distance_to(inside)>5. and endpoint.distance_to(view.eye)<.001,"alley speed at 30 and 120 fps")
	view.select(1)

func save(name:String):
	await RenderingServer.frame_post_draw
	var img=root.get_viewport().get_texture().get_image()
	var result=img.save_png(folder.path_join("check-"+name+".png"))
	check(result==OK,"scene "+name)

func move_virtual(pos:Vector3,each:Vector3,times:int):
	view.eye=pos
	for i in times:
		view.eye=view.bounds(view.eye+each)
	view.look(view.eye+Vector3(0.,0.,-4.))
	view.changed=true

func simulate_key(k:int,down:bool):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func step(frame:int):
	var center=root.get_viewport().get_visible_rect().size*.5
	match frame:
		5:
			check(root.bees.generated>15,"workers active")
			check(ui.gallery.size()==12 and ui.gallery[0]!=null,"thumbnail resources")
			key(KEY_TAB)
		9:
			check(ui.panel=="views" and ui.zones.has("view4"),"open gallery")
			click("view4")
		13:
			check(view.index==4 and view.is_cut() and ui.panel=="","select queen by pointer")
			check(root.bees.counters.queen2==1,"one queen near camera")
			check(root.colony.faces[0].visible and not root.colony.faces[1].visible,"section culling")
			key(KEY_L)
			check(root.colony.lamp_level==0.,"light off")
			key(KEY_L)
			check(root.colony.lamp_level>0. and root.colony.lamp_level<1.,"light reduced")
			key(KEY_L)
			key(KEY_ESCAPE)
		16:
			check(ui.panel=="help" and ui.zones.has("lamp"),"settings panel")
			click("volume")
			check(absf(root.ambiance.master-.5)<.05,"volume slider")
			click("sound")
			check(root.ambiance.muted,"mute")
			click("sound")
			click("quality1")
		19:
			check(root.quality==1,"switch rendering scale")
			click("backbutton")
			check(ui.panel=="","close panel")
			key(KEY_6)
		23:
			check(view.realm==view.AISLE and root.colony.faces[1].visible,"opposing frames")
			key(KEY_PERIOD)
			check(view.gap==5 and absf(view.eye.x-3.5)<.27,"adjacent alley")
			key(KEY_COMMA)
			check(view.gap==4,"return to central alley")
			last_fov=view.fov
			mouse(center,4,true,false,true)
		30:
			check(view.fov<last_fov,"in-place optical magnification")
			key(KEY_HOME)
			check(view.index==1 and view.is_garden(),"return outdoors")
			last_position=view.eye
			mouse(center,1,true)
			slide(center+Vector2(103.,-27.),Vector2(103.,-27.))
			mouse(center,1,false)
			check(view.eye.distance_to(last_position)>4.,"mouse orbit")
			last_position=view.eye
			mouse(center,3+0,true)
			slide(center+Vector2(46.,0.),Vector2(46.,0.))
			mouse(center,3,false)
			check(view.eye.distance_to(last_position)>.12,"middle pan")
			last_dist=view.radius
			mouse(center,4,true)
		40:
			check(view.radius<last_dist,"wheel approach")
			key(KEY_R)
			last_dist=view.radius
			mouse(center,1,true,true)
			mouse(center,1,false)
			check(view.focus_tween>.0,"pick hive surface")
		44:
			for i in 48:view.tick(.01667,false)
			check(view.focus_tween==0. and view.radius<last_dist*.42 and view.eye.is_finite(),"double-click completes")
			key(KEY_2)
			last_position=view.eye
			simulate_key(KEY_W,true)
			for i in 20:view.tick(.01667,true)
			simulate_key(KEY_W,false)
			check(view.eye.distance_to(last_position)>.15,"W key advances")
			view.release()
			key(KEY_1)
			move_virtual(Vector3(0.,11.,42.),Vector3(0.,0.,-.084),315)
			check(view.is_garden() and view.eye.z>=25.22,"solid front panel")
			move_virtual(Vector3(.0,.648,33.),Vector3(0.,0.,-.067),125)
			check(view.realm==view.AISLE and view.eye.z<24.9,"enter through the actual opening")
			view.fov=65.
			view.wanted_fov=65.
		49:
			save("inside-entrance")
		51:
			move_virtual(view.eye,Vector3(0.,0.,-.12),113)
			move_virtual(view.eye,Vector3(0.,.11,0.),112)
			check(view.realm==view.AISLE and view.eye.y>11. and absf(view.eye.x)<.22,"climb through bee space")
			view.look(view.eye+Vector3(-.2,.23,-4.))
		56:
			save("passage")
		58:
			move_virtual(view.eye,Vector3(.035,0.,0.),92)
			check(view.eye.x<.24,"comb surfaces protect camera")
			move_virtual(view.eye,Vector3(0.,-.106,0.),116)
			move_virtual(view.eye,Vector3(0.,0.,.102),164)
			check(view.is_garden() and view.eye.z>25.4,"exit through opening")
			key(KEY_7)
			check(view.index==7 and view.anchor.length()>.1,"butterfly view")
			key(KEY_0)
			check(view.index==10 and view.anchor.length()>.1,"ladybird view")
			key(KEY_M)
			check(root.ambiance.muted,"keyboard volume")
			key(KEY_M)
			key(KEY_F11)
			check(not root.prefer_fullscreen,"fullscreen state")
			key(KEY_F11)
			key(KEY_B)
			check(not view.dof,"depth switch")
			key(KEY_B)
			key(KEY_H)
			check(ui.concealed,"hide interface")
			key(KEY_H)
			key(KEY_I)
			check(ui.info,"observation hints")
			key(KEY_I)
			key(KEY_8)
		63:
			save("whole-frame")
			check(root.bees.generated>280 and root.colony.gap==4,"populated section")
			key(KEY_P)
		70:
			check(not root.save_clean and ui.visible,"photo pipeline")
			for i in range(1,13):
				view.select(i)
				view.tick(.016,false)
				check(view.eye.is_finite() and view.focus.is_finite() and view.radius>.01 and root.camera.global_basis.determinant()>.99,"stable camera "+str(i))
			key(KEY_HOME)
		72:
			key(KEY_ENTER)
			check(root.passage.running and root.passage.inbound,"start incoming trip")
			var passable=true
			var in_alley=true
			for i in 541:
				root.passage.seek(i*.025)
				var eye=view.eye
				if eye.z>=23.26 and eye.z<=25.28:
					if absf(eye.x)>7.91 or eye.y<.05 or eye.y>1.21:passable=false
				if eye.z<22.6 and eye.y>=.775 and absf(eye.x)>.208:in_alley=false
			check(passable and in_alley,"continuous path through frame gap")
			check(view.realm==view.AISLE and view.eye.y>10.9,"cruise ends in colony")
			key(KEY_ENTER)
			check(not root.passage.running,"interrupt glide")
			key(KEY_TAB)
		76:
			click("travel")
			check(ui.panel=="" and root.passage.running and not root.passage.inbound,"outgoing trip via panel")
			for i in 140:root.passage.advance(.1)
			check(view.index==1 and view.is_garden() and not root.passage.running,"reverse cruise lands in meadow")
			key(KEY_ENTER)
			key(KEY_ESCAPE)
			check(not root.passage.running and ui.panel=="","escape stops flight")
			key(KEY_ENTER)
			key(KEY_4)
			check(not root.passage.running and view.index==4,"switch during flight")
		80:
			key(KEY_T)
			check(view.is_cut() and view.index==11,"waggle dance scene")
			var c=root.colony
			var base=c.dance_position(0.)
			var top=c.dance_position(.8)
			check(is_equal_approx(c.dance_position(4.56).distance_to(base),0.) and base.distance_to(top)>1.21,"alternating return loop")
			var d=top-base
			check(d.cross(c.dance_position(1.54)-base).x*d.cross(c.dance_position(3.82)-base).x<0.,"opposing return arcs")
			key(KEY_V)
			check(view.index==12 and view.is_garden() and view.anchor==root.visitors.bumble,"bumblebee tracking")
			key(KEY_HOME)
		82:
			key(KEY_8)
			for index in 10:
				view.slide_gap(index-view.gap)
				view.tick(.016,false)
				var pattern="stores" if index in [0,1,8,9] else ("pollen" if index in [2,7] else "deep")
				var panel=root.colony.faces[0].get_child(0)
				var correct=panel.get_child_count()==root.colony.cell_models[pattern].size()
				for j in panel.get_child_count():
					correct=correct and panel.get_child(j).mesh==root.colony.cell_models[pattern][j]
				var middle=index==4
				check(view.gap==index and correct and view.eye.is_finite() and (root.colony.gap==4)==middle,"frame pattern "+str(index+1))
			check(root.colony.cell_models.size()==5,"five cell distributions")
			key(KEY_6)
			for alley in range(-1,10):
				view.slide_gap(alley-view.gap)
				view.tick(.016,false)
				var x_legal=absf(view.eye.x-root.colony.gap_x)<.236
				var left=root.colony.faces[0].visible==(alley>=0)
				var right=root.colony.faces[1].visible==(alley<9)
				check(x_legal and left and right,"visit alley "+str(alley+2))
			view.slide_gap(1)
			check(view.gap==9,"solid end wall")
			key(KEY_L)
		85:
			check(root.colony.lamp.light_energy<.0001 and not root.day.sun.visible,"inside in the dark")
			key(KEY_L)
			key(KEY_L)
			key(KEY_F1)
		88:
			click("fps")
			check(ui.show_fps,"fps option")
			click("quality0")
			check(root.quality==0 and not root.day.environment.ssao_enabled,"low mode")
			click("quality2")
			check(root.quality==2 and root.day.environment.ssil_enabled,"high mode")
			click("backbutton")
			key(KEY_HOME)
		92:
			check(ui.fps_tag.visible,"fps readout")
			key(KEY_H)
		95:
			check(not ui.fps_tag.visible and ui.concealed,"no fps while hidden")
			key(KEY_ENTER)
			check(ui.concealed and root.passage.running,"camera transfer respects hidden controls")
			key(KEY_ENTER)
			key(KEY_H)
			key(KEY_HOME)
		98:
			key(KEY_P)
			check(not ui.fps_tag.visible and root.save_clean,"hide counter in photos")
		102:
			check(ui.fps_tag.visible and not root.save_clean,"restore counter after photo")
			key(KEY_TAB)
		106:
			click("view12")
			check(view.index==12 and ui.panel=="","last thumbnail")
		109:
			key(KEY_PAGEDOWN)
			check(view.index==1,"forward wrap")
			key(KEY_PAGEUP)
			check(view.index==12,"backward wrap")
			key(KEY_HOME)
		112:
			check_look(center)
		113:
			check_menus(center)
		115:
			set_fraction("speed",.75)
			set_fraction("sensitivity",.25)
			check(absf(view.manual_speed-2.)<.001 and absf(view.sensitivity-.5)<.001,"camera sliders independently adjustable")
			test_saved_options()
			click("backbutton")
			key(KEY_2)
			check(view.looking() and absf(view.manual_speed-2.)<.001 and absf(view.sensitivity-.5)<.001,"speed and sensitivity survive view changes")
			key(KEY_TAB)
			check(view.pointer_mode(true)==Input.MOUSE_MODE_VISIBLE,"gallery unlocks pointer")
		118:
			click("view1")
			check(view.pointer_mode(true)==Input.MOUSE_MODE_CAPTURED,"return to captured mouse")
			key(KEY_F1)
		121:
			set_fraction("speed",0.)
			set_fraction("sensitivity",1.)
			check(view.manual_speed==.25 and view.sensitivity==4.,"adjustment limits")
			set_fraction("speed",.5)
			set_fraction("sensitivity",.5)
			check(view.manual_speed==1. and view.sensitivity==1.,"restore defaults at center")
			key(KEY_ESCAPE)
			check_travel(center)
		124:
			check_keys()
			test_fast_bounds()
		127:
			key(KEY_4)
			key(KEY_X)
			check(view.eye_macro and view.index==3 and view.is_garden(),"eye from the queen's frame")
			check(not root.colony.active and not root.passage.running,"macro clears indoor lights")
			check(view.focus.distance_to(root.bees.eye_pose(view.camera_time).origin)<.00025,"centre on living eye")
			last_position=view.eye
			last_dist=view.radius
		130:
			check(root.bees.detailed_eyes>0 and root.bees.corneas.visible_instance_count==root.bees.detailed_eyes,"near field cornea geometry")
			check(view.eye.distance_to(last_position)>.00001,"eye follows head movement")
			check(view.focus.distance_to(root.bees.eye_pose(view.camera_time).origin)<.00025,"focus follows during breathing")
			mouse(center,4,true)
		134:
			check(view.radius<last_dist and not view.changed,"wheel moves closer, keeps tracking")
			check(view.focus.distance_to(root.bees.eye_pose(view.camera_time).origin)<.00025,"eye stays centred after approach")
			last_fov=view.fov
			mouse(center,4,true,false,true)
		138:
			check(view.fov<last_fov and not view.changed,"optical zoom while following")
			save("facet")
			var angle=view.yaw
			slide(center,Vector2(22.,-7.))
			check(view.changed and absf(angle-view.yaw)>.001,"mouse releases eye tracking")
			last_position=view.eye
		141:
			check(last_position.distance_to(view.eye)<.0001,"manual camera after macro")
			key(KEY_R)
			check(view.eye_macro and not view.changed and absf(view.radius-last_dist)<.001 and absf(view.fov-last_fov)<.001,"reset magnified view")
			key(KEY_X)
			check(not view.eye_macro and view.index==3 and view.radius>2.,"back to the worker")
			key(KEY_X)
			key(KEY_HOME)
			check(not view.eye_macro and view.index==1,"home clears the eye")
			key(KEY_7)
			mouse(center,4,true)
		144:
			check(not view.changed and view.anchor.length()>.1 and view.anchor_last.length()>.0001,"wheel retains flower target")
			key(KEY_X)
			key(KEY_ENTER)
			check(root.passage.running and not view.eye_macro,"start glide from eye view")
			key(KEY_X)
			check(not root.passage.running and view.eye_macro,"inspect eye during glide")
			key(KEY_HOME)
		147:
			check(root.bees.detailed_eyes==0,"no hidden lens surfaces in wide shot")
			key(KEY_TAB)
		149:
			click("flower_walk")
			check(view.bloom_view==0 and view.is_garden() and ui.panel=="","flower view from gallery")
			check(view.anchor.distance_to(root.bees.naturalist_target.target)<.001,"same host flower as worker")
			last_dist=view.radius
			mouse(center,4,true)
		153:
			check(view.radius<last_dist and not view.changed,"zoom on flower")
			var axis_eye=root.bees.collecting_eye(view.camera_time,view.eye)
			var depth=(axis_eye-view.eye).dot(view.direction())
			check(depth>.18 and absf(view.last_focal-depth)<.00014,"forager autofocus follows the nearer eye")
			var mature_count=0
			var count:=0
			var simplified:=0
			for host in root.meadow.heads:
				var patch:MultiMesh=host.multimesh
				if patch.mesh==root.geo.shape("daisy"):simplified+=1
				if patch.mesh==root.geo.shape("daisy_mature"):
					mature_count+=1
					var head_center=patch.get_instance_transform(0)*Vector3(.071,37.58,.161)
					check(head_center.distance_to(view.anchor)<.05,"nectar at the visible mature head")
			check(mature_count==1,"one visible mature head")
			check(simplified>0,"lighter models outside the macro shot")
			# Move the camera close to every test flower. Each must still load
			# its detailed petals when it becomes the subject of the shot.
			for host in root.meadow.heads:
				var patch:MultiMesh=host.multimesh
				var head_center=patch.get_instance_transform(0)*Vector3(.071,37.58,.161)
				root.meadow.flower_resolution(head_center+Vector3.UP*5.,32.,Vector3.DOWN,5.)
				if patch.instance_count==1 and patch.mesh in [root.geo.shape("daisy_detail"),root.geo.shape("daisy_mature")]:
					count+=1
			check(count==15,"full detail on approach to each of the 15 daisies")
			root.meadow.flower_resolution(view.eye,view.fov,view.direction(),view.last_focal)
			var tracker=root.bees.harvest
			var stamp=1.82
			var local=tracker.pose(stamp)
			var goal=tracker.goal(stamp,local)
			var aperture=tracker.apertures[tracker.current]
			var tip=local*(goal*tracker.station.size)-preload("blossom.gd").sway(aperture,stamp)
			var wanted=aperture-tracker.insertion*tracker.axes[tracker.current]
			check(tip.distance_to(wanted)<.00012 and tracker.insertion>.01,"feeding in a moving floret")
			check(tracker.goal(stamp,local).is_equal_approx(goal),"repeatable close-up")
			check(view.anchor_last.distance_to(preload("blossom.gd").sway(view.anchor,view.camera_time))<.001,"shared wind")
			slide(center,Vector2(38.,12.))
			check(view.changed,"look away from flower")
			key(KEY_R)
			check(view.bloom_view==0 and not view.changed and absf(view.radius-last_dist)<.001,"reset flower closeup")
			key(KEY_J)
			check(view.bloom_view==1 and view.anchor==root.visitors.meadow.poppy3,"poppy after daisy")
		155:
			key(KEY_J)
			check(view.bloom_view==2 and view.anchor==root.visitors.meadow.sage0,"salvia macro")
			key(KEY_J)
			check(view.bloom_view==3 and view.anchor.is_zero_approx(),"low meadow")
			key(KEY_J)
			check(view.bloom_view==4 and view.anchor==root.visitors.meadow.dew,"water on leaf")
			key(KEY_J)
			check(view.bloom_view==0,"cycle back to worker")
			key(KEY_N)
			check(view.bloom_view==5 and view.anchor==root.visitors.meadow.cornflower0,"blue cornflower anchor")
			key(KEY_N)
			check(view.bloom_view==6 and view.anchor==root.visitors.meadow.clover0,"red clover anchor")
			key(KEY_N)
			check(view.bloom_view==7 and view.anchor==root.visitors.meadow.umbel0,"carrot umbel anchor")
			key(KEY_R)
			check(view.bloom_view==7 and not view.changed,"return to a wildflower")
			key(KEY_N)
			check(view.bloom_view==8 and view.anchor==root.visitors.meadow.buttercup1,"meadow buttercup")
			key(KEY_N)
			check(view.bloom_view==9 and view.anchor==root.visitors.meadow.syrphid,"marmalade hoverfly")
			key(KEY_N)
			check(view.bloom_view==10 and view.anchor.is_zero_approx() and view.is_garden(),"meadow panorama")
			key(KEY_N)
			check(view.bloom_view==5,"wildflower loop")
			key(KEY_J)
			check(view.bloom_view==0,"original flowers from new views")
			key(KEY_TAB)
		157:
			click("field_walk")
			check(view.bloom_view==5 and ui.panel=="","wildflowers from gallery")
			key(KEY_TAB)
		158:
			click("eye_macro")
			check(view.bloom_view==-1 and view.eye_macro and ui.panel=="","macro from gallery")
			key(KEY_F1)
		159:
			check(ui.zones.has("field_book")==(not ui.field_book.is_empty()),"album button follows local files")
			click("credits")
			check(ui.panel=="credits" and ui.SOURCES.size()==8 and ui.SOURCES.has("insects360"),"credits from help")
		161:
			check(ui.zones.has("insects360") and ui.SOURCES["insects360"].contains("3d-scans"),"named source for the three scans")
			check(ui.zones.has("references")==(not ui.sources_file.is_empty()),"local credits file in portable builds")
			check(ui.zones.has("dorsal") and ui.zones.has("ventral") and ui.zones.has("commons"),"wing source attribution")
			key(KEY_ESCAPE)
			check(ui.panel=="help","close credits")
			key(KEY_J)
			check(view.bloom_view==0 and not view.eye_macro and ui.panel=="","flower keyboard from settings")
			key(KEY_ENTER)
			check(root.passage.running and view.bloom_view==-1,"enter from daisy")
			key(KEY_J)
			check(not root.passage.running and view.bloom_view==0,"flowers from glide")
			key(KEY_4)
			check(view.bloom_view==-1 and view.is_cut(),"indoor clears meadow mode")
			key(KEY_HOME)
		163:
			view.dof=true
			key(KEY_X)
			var origin=view.eye
			var distance=view.radius
			var angle=view.fov
			var far=view.day.lens.dof_blur_far_distance
			var centre=root.get_viewport().get_visible_rect().get_center()
			mouse(centre,MOUSE_BUTTON_WHEEL_UP,true,false,false,true)
			check(view.locked_focus>0. and view.locked_focus<view.last_focal,"focus ring moves towards user")
			var prev=view.locked_focus
			view.update_lens(1.)
			check(view.day.lens.dof_blur_far_distance<far,"optical focal plane shifted")
			check(view.eye.is_equal_approx(origin) and view.radius==distance and view.fov==angle and view.zoom_left==0.,"no translation or zoom during focus pull")
			check(view.eye_macro and not view.changed,"manual focus retains tracking")
			check(view.focus_readout().ends_with("mm"),"millimetre readout for small subjects")
			mouse(centre,MOUSE_BUTTON_WHEEL_DOWN,true,false,false,true)
			check(view.locked_focus>prev,"reverse focus direction")
			key(KEY_C)
			view.update_lens(1.)
			check(view.locked_focus<0. and is_equal_approx(view.day.lens.dof_blur_far_distance,far),"C restores autofocus in place")
			mouse(centre,MOUSE_BUTTON_WHEEL_DOWN,true,false,true,true)
			check(view.wanted_fov>angle and view.locked_focus<0.,"Ctrl keeps priority for lens zoom")
			mouse(centre,MOUSE_BUTTON_WHEEL_UP,true,false,false,true)
			key(KEY_J)
			check(view.locked_focus<0. and view.bloom_view==0,"reset focus with new subject")
			view.pull_focus(-4.)
			var locked=view.locked_focus
			view.tick(.028,false)
			check(view.locked_focus==locked and view.pull_distance>0.,"focus holds on a moving flower")
			key(KEY_B)
			view.pull_focus(4.)
			check(not view.dof and view.locked_focus<0.,"focus ring inactive without blur")
			key(KEY_B)
			key(KEY_6)
			view.pull_focus(2.)
			key(KEY_PERIOD)
			check(view.locked_focus<0. and view.gap==5,"focus reset for next aisle")
			key(KEY_1)
			view.pull_focus(1200.)
			check(is_equal_approx(view.locked_focus,.09),"minimum focus distance")
			for i in 12:view.pull_focus(-1800.)
			check(is_equal_approx(view.locked_focus,710.),"maximum focus distance")
			key(KEY_HOME)
		165:
			key(KEY_X)
			key(KEY_P,true)
			check(root.exposing!=null and root.save_clean and not ui.fps_tag.visible,"Ctrl+P starts the lens exposure")
			check(root.exposing.film_size(Vector2i(1280,720))==Vector2i(3840,2160),"native 4K for a widescreen view")
			var dim=root.exposing.film_size(Vector2i(1024,768))
			check(absf(float(dim.x)/dim.y-4./3.)<.001,"photo keeps a 4:3 window shape")
			key(KEY_2)
			check(view.eye_macro and view.index==3,"camera stays put during exposure")
			key(KEY_ESCAPE)
			check(root.exposing.cancelled,"escape cancels sampling")
		166:
			check(root.exposing==null and not root.save_clean and root.last_photo=="" and ui.panel=="","clean return after cancellation")
			key(KEY_J)
			view.pull_focus(2.)
			last_fov=view.fov
			last_dist=view.locked_focus
		167:
			key(KEY_P,true)
			var original=root.exposing
			key(KEY_P,true)
			check(root.exposing==original,"prevent a second lens exposure")
		168:
			var ok=not root.last_photo.is_empty() and FileAccess.file_exists(root.last_photo)
			check(ok and not root.save_clean and root.exposing==null and root.lens_writer==null,"lens photo completed")
			if ok:
				var img=Image.load_from_file(root.last_photo)
				check(img and img.get_size()==Vector2i(640,360) and root.last_lens_samples==16,"saved the multi-sample photograph")
				check(root.last_lens_drift<.04,"off-axis pupil projections meet at the focal plane")
			check(view.bloom_view==0 and is_equal_approx(last_fov,view.fov) and is_equal_approx(last_dist,view.locked_focus),"resume the observed flower at the same focus")
			key(KEY_HOME)
		169:
			if not view.free_look:view.toggle_pointer()
			root.set_quality(2)
			key(KEY_TAB)
		170:
			check(ui.panel=="views" and ui.zones.has("detail_walk"),"macro button on camera sheet")
			click("detail_walk")
			check(view.detail_view==0 and not view.changed and view.bloom_view==-1 and ui.panel=="","switch from album to macro")
			check(view.index==7 and view.is_garden() and view.radius>2.6,"forager camera distance")
			check(view.anchor.is_zero_approx(),"no extra butterfly-flower sway on the four precision views")
			var drift:float=0.
			for k in 4:
				if k>0:key(KEY_K)
				var aim=view.STUDIES[k]
				for t in [.18,.546,1.82,4.1,8.52,10.03,13.07,29.3]:
					view.camera_time=t
					view.tick(1.,false)
					drift=maxf(drift,absf(view.radius-(aim[1]-aim[0]).length()))
					if k==0:
						var target=root.bees.collecting_eye(t,view.eye)
						drift=maxf(drift,absf((target-view.eye).dot(view.direction())-view.last_focal))
				check(view.detail_view==k and not view.changed and view.eye.is_finite() and is_equal_approx(view.fov,aim[2]),"stable macro preset "+str(k))
			check(drift<.0001,"tracking accuracy on 32 moving positions")
			key(KEY_K)
			check(view.detail_view==0,"four magnifications wrap")
			key(KEY_K)
			last_dist=view.radius
			mouse(center,4,true)
		172:
			check(view.radius<last_dist and not view.changed and view.detail_scale<1.,"zoom while tracking a hind leg")
			var previous=view.eye
			slide(center,Vector2(74.,16.))
			check(view.changed and view.eye.distance_to(previous)<.0001,"release tracking without jumping")
			key(KEY_R)
			check(not view.changed and view.detail_view==1 and is_equal_approx(view.detail_scale,1.),"R restores leg tracking")
			key(KEY_N)
			check(view.detail_view==-1 and view.bloom_view==5,"N resets macro")
			key(KEY_X)
			key(KEY_K)
			check(not view.eye_macro and view.detail_view==0,"K replaces eye view")
			key(KEY_K)
			key(KEY_SPACE)
			check(root.still.frozen and root.exposing==null,"space leaves input enabled")
			stopped_at=root.elapsed
			last_position=view.eye
		175:
			check(is_equal_approx(root.elapsed,stopped_at) and is_equal_approx(view.camera_time,stopped_at),"simulation time really stops")
			check(last_position.distance_to(view.eye)<.0001,"freeze holds the worker position")
			check(root.bees.shutter_closed and root.bees.sample_count==0,"one wing position per frozen bee")
			var wings_now=root.visitors.veil.visible_instance_count+root.visitors.far_veil.visible_instance_count
			check(wings_now==root.visitors.wild.touches+root.visitors.wild.outlying,"no wing trail on a frozen bumblebee")
			mouse(center,4,true,false,true)
			last_fov=view.fov
		177:
			check(view.fov<last_fov and is_equal_approx(stopped_at,root.elapsed),"optical zoom while frozen")
			key(KEY_R)
		219:
			check(root.still.ready and root.still.last_samples==8 and root.still.finished>0,"refined preview completed")
			check(root.still.plate and root.still.plate.visible and root.still.plate.texture!=null,"visible still texture")
			check(root.get_viewport().disable_3d,"no live rendering behind a completed photograph")
			save("freeze")
			last_position=view.eye
		220:
			simulate_key(KEY_A,true)
			view.tick(.024,true)
			simulate_key(KEY_A,false)
		221:
			check(last_position.distance_to(view.eye)>.0001 and view.changed,"move freely around a frozen subject")
			check(not root.still.ready and not root.get_viewport().disable_3d,"discard plate on motion")
			check(is_equal_approx(stopped_at,root.elapsed),"walking does not restart time")
			key(KEY_K)
			check(view.detail_view==2 and root.still.frozen,"wing view within the same still")
		228:
			if root.still.lens:
				key(KEY_SPACE)
				check(root.still.lens.cancelled,"space interrupts unfinished preview")
			elif root.still.frozen:
				key(KEY_SPACE)
				check(root.still.interrupted>0 or root.still.finished>=1,"no still stuck after release")
			check(not root.still.frozen and not root.get_viewport().disable_3d,"moving image restored")
		230:
			check(root.elapsed>stopped_at and not root.still.ready and not root.still.lens,"clock resumes without waiting for a still")
			check(not root.bees.shutter_closed,"normal moving wing sampling restored")
			key(KEY_6)
			key(KEY_SPACE)
			root.set_quality(0)
		240:
			check(root.still.frozen and not root.still.lens and not root.still.ready,"economy can freeze without lens sampling")
			key(KEY_P,true)
			check(root.exposing!=null,"save a high quality image during still mode")
			key(KEY_ESCAPE)
		241:
			check(root.still.frozen and root.exposing==null and not root.get_viewport().disable_3d,"return from cancel with frozen hive")
			key(KEY_SPACE)
			root.set_quality(2)
			key(KEY_HOME)
		244:
			for r in root.bees.routes:
				var take=root.bees.station_pose(r,0.,1.2)
				var leave=root.bees.station_pose(r,1.,1.2)
				check(take.origin.distance_to(leave.origin)<.00001 and take.basis.is_equal_approx(leave.basis),"continuous pose on "+root.bees.STATIONS[r.id])
				for departing in [true,false]:
					var anchor=r.from if departing else r.to
					var start=root.bees.path_position(0.,anchor,r.mid,take.origin,r.seed,departing)
					var finish=root.bees.path_position(1.,anchor,r.mid,take.origin,r.seed,departing)
					check(start.distance_to(anchor)<.0001 and finish.distance_to(take.origin)<.0001,"smooth flight endpoints "+str(r.id))
			key(KEY_TAB)
		247:
			check(ui.panel=="views" and ui.zones.has("underground") and ui.zones.has("prairie"),"gallery shortcuts to two parts of the meadow")
			click("underground")
			check(root.nest.active and root.nest.station==0 and ui.panel=="","enter underground from Tab")
			check(not root.day.sun.visible and not root.meadow.visible and root.day.env_node.environment==root.nest.world,"separate observation lights")
			check(root.nest.life.flock.size()>120 and root.nest.life.egg_sites.size()>=8,"colony population and nursery")
			for i in root.nest.VIEWS.size():
				check(root.nest.station==i and root.nest.clearance(view.eye)>.115 and view.fov>10.,"camera in air U"+str(i+1))
				key(KEY_U)
			check(root.nest.station==0,"underground wrap")
			key(KEY_PAGEUP)
			check(root.nest.station==6,"previous chamber")
			key(KEY_U)
			key(KEY_ENTER)
			root.nest.joining=0.
			check(root.nest.touring,"begin continuous descent")
			var before_tour=view.free_look
			view.free_look=true
			var heading0=view.yaw
			var dx=Vector2(45.,0.)
			slide(center,dx)
			var moved=view.mouse_angle(dx).x
			check(absf(wrapf(view.yaw-heading0-moved,-PI,PI))<.00001 and root.nest.touring,"turn on the guided descent")
			root.nest.advance(.021)
			check(absf(root.nest.look_offset.x-moved)<.00001 and root.nest.touring,"retain tunnel heading while moving")
			slide(center,-dx)
			view.free_look=before_tour
			var nearest=INF
			var when=-1.
			for i in range(-816,2761):
				root.nest.seek(float(i)/60.)
				var space=root.nest.clearance(view.eye)
				if space<nearest:
					when=float(i)/60.
					nearest=space
			print("Passage clearance ",nearest," cm at ",when)
			check(nearest>.115 and not root.nest.touring,"all 3577 guided poses have clearance")
			key(KEY_ENTER)
			key(KEY_ENTER)
			check(not root.nest.touring and root.nest.active,"can stop and explore")
			var ray=view.bounds(view.eye+Vector3.DOWN*7.)
			check(root.nest.clearance(ray)>.1 and ray.y<view.eye.y,"camera cannot cross the tunnel floor")
			key(KEY_SPACE)
			stopped_at=root.elapsed
		250:
			check(root.still.frozen and stopped_at==root.elapsed,"termite shutter")
			key(KEY_SPACE)
			key(KEY_U)
			key(KEY_L)
			key(KEY_L)
			key(KEY_L)
			key(KEY_HOME)
			check(not root.nest.active and root.meadow.visible and root.hive.visible and root.day.sun.visible and root.camera.far==6000.,"return from below ground")
			check(root.day.env_node.environment==root.day.environment and view.index==1,"daylight restored")
			key(KEY_TAB)
		253:
			click("prairie")
			check(view.field_view==0 and ui.panel=="","mammals from Tab")
			check(root.prairie.mouse.mesh and root.prairie.hedgehog.mesh,"both mammal models present")
			for i in 7:
				var p=Vector2(view.eye.x,view.eye.z)
				check(view.field_view==i and p.length()<root.prairie.RANGE and view.eye.y>root.prairie.soil(p)+.25,"camera above meadow G"+str(i+1))
				key(KEY_G)
			key(KEY_PAGEDOWN)
			check(view.field_view==1,"advance to hedgehog")
			key(KEY_R)
			check(view.field_view==1,"reset to hedgehog")
			key(KEY_PAGEUP)
			check(view.field_view==0,"previous meadow observation")
			key(KEY_U)
			check(not root.nest.active and root.nest.near_gate() and view.field_view<0,"mouse to actual surface entrance")
			key(KEY_U)
			check(root.nest.active and view.field_view<0,"entrance to termites")
			key(KEY_4)
			check(not root.nest.active and view.index==4 and view.is_cut(),"royal cell back to queen bee")
			key(KEY_G)
			key(KEY_N)
			check(view.field_view<0 and view.bloom_view==5,"old flower cycle intact")
			key(KEY_HOME)
			var remembered:Vector3=view.eye
			# Test a direct approach to the orchard separately. A long ray
			# from the hive westward can now hit the forest on the way.
			view.eye=Vector3(-180.,21.,61.)
			var hit=view.cast(view.eye,Vector3.LEFT,false)
			var stop:Vector3=view.bounds(Vector3(-282.,21.,61.))
			check(hit.distance>24. and hit.distance<42. and hit.size>1.,"focus on the measured trunk")
			check(stop.x< -198. and stop.x> -230.,"tree blocks a long dive")
			view.eye=Vector3(-2220.,20.,.0)
			var far=view.bounds(Vector3(-2280.,20.,0.))
			view.eye=remembered
			check(absf(far.x+root.prairie.RANGE)<.1 and root.prairie.RANGE>=2000.,"meadow and forest boundary")
		256:
			check(root.bees.generated>15 and not root.nest.visible,"bee simulation resumed")
			key(KEY_F2)
		259:
			var atlas=ui.atlas
			check(atlas.thumbnails.size()==42 and atlas.AERIAL.get_width()==2048,"field photographs and top view")
			check(atlas.points[0].is_zero_approx() and atlas.points[1].distance_to(Vector2(-523,-470))<.001,"map registered to the hive")
			click("bugs_a")
		262:
			markers(0,"insects-a")
			click("pin_25")
			check(ui.panel=="" and view.field_view==24 and not root.prairie.insects.portrait,"map selects hawkmoth from first page")
			key(KEY_F2)
		265:
			check(ui.atlas.page==0,"atlas stays at hawkmoth")
			key(KEY_RIGHT)
		268:
			markers(1,"insects-b")
			click("mark_29")
			check(ui.panel=="" and view.field_view==28,"map selects mantis")
			key(KEY_F2)
		271:
			click("bugs_c")
		274:
			markers(2,"insects-c")
			click("site_41")
			check(root.nest.active and view.field_view==40,"map selects soldier")
			key(KEY_F2)
		277:
			check(ui.atlas.page==2,"return to soldier page")
			click("site_40")
			check(not root.nest.active and view.field_view==39 and root.meadow.visible,"map returns to bee")
			key(KEY_F2)
		280:
			click("animals")
		283:
			markers(5,"mammals")
			click("pin_2")
			check(ui.panel=="" and root.prairie.fauna.close_id==0 and view.field_view==7,"squirrel portrait")
			key(KEY_Z)
			check(view.field_view==7 and root.prairie.fauna.close_id==-1,"full body")
			key(KEY_Z)
			check(root.prairie.fauna.close_id==0,"return to animal portrait")
			key(KEY_HOME)
			for i in 3:
				key(KEY_O)
				check(view.field_view==[7,0,1][i] and view.eye.y>root.prairie.soil(Vector2(view.eye.x,view.eye.z)),"wildlife shot "+str(i))
				key(KEY_Z)
				check(root.prairie.fauna.close_id==0 if i==0 else view.small_portrait,"portrait "+str(i))
				check_portrait(i)
				key(KEY_R)
				check(root.prairie.fauna.close_id==0 if i==0 else view.small_portrait,"portrait reset "+str(i))
			key(KEY_O)
			check(view.field_view==7,"three-member mammal loop")
			key(KEY_HOME)
			for i in 2:
				key(KEY_G)
				var full:Vector3=view.eye
				check(view.field_view==i and not view.small_portrait,"small animal "+str(i))
				key(KEY_Z)
				var close_eye:Vector3=view.eye
				check(view.field_view==i and view.small_portrait and close_eye.distance_to(full)>1.,"small close-up "+str(i))
				check(view.photo_plane()>2. and view.photo_plane()<23.,"small cornea "+str(i))
				check_portrait(i+1)
				key(KEY_R)
				check(view.small_portrait and view.eye.is_equal_approx(close_eye),"small reset "+str(i))
				key(KEY_Z)
				check(not view.small_portrait and view.eye.is_equal_approx(full),"small body "+str(i))
			key(KEY_F2)
		286:
			click("plants")
		289:
			markers(3,"early")
			click("site_9")
			check(view.field_view==8 and ui.panel=="","map selects flax")
			for i in root.prairie.HERBS.size():
				key(KEY_Y)
				check(view.field_view==8+(i+1)%root.prairie.HERBS.size(),"wildflower "+str(i))
			key(KEY_F2)
		292:
			check(ui.atlas.page==3 and ui.panel=="atlas","atlas at a wildflower")
			key(KEY_LEFT)
			key(KEY_DOWN)
			key(KEY_DOWN)
			key(KEY_ENTER)
			check(root.nest.near_gate() and not root.nest.active,"move to the surface on the atlas")
			key(KEY_ENTER)
			check(root.nest.touring,"starts guided descent at the actual entrance")
			key(KEY_ENTER)
			key(KEY_HOME)
			key(KEY_TAB)
		295:
			click("atlas")
		298:
			check(ui.panel=="atlas","gallery links to map")
			click("site_0")
			check(view.index==1 and view.is_garden() and ui.panel=="","map returns to hive")
			key(KEY_F2)
			key(KEY_F2)
			check(ui.panel=="","second F2 closes map")
			key(KEY_HOME)
			key(KEY_F2)
		301:
			click("june")
		304:
			markers(4,"june")
			click("pin_20")
			check(view.field_view==19 and ui.panel=="","map selects white campion")
			key(KEY_F2)
		307:
			check(ui.atlas.page==4,"preserve the second flower page")
			key(KEY_RIGHT)
			key(KEY_RIGHT)
			check(ui.atlas.page==0,"wrap right from last page")
			key(KEY_LEFT)
			check(ui.atlas.page==5,"wrap left from first page")
			key(KEY_LEFT)
			key(KEY_UP)
			key(KEY_ENTER)
			check(view.field_view==20 and ui.panel=="","last flower from the keyboard")
			key(KEY_F2)
		310:
			click("site_14")
			check(view.field_view==13 and ui.panel=="","chicory row")
			key(KEY_HOME)
		313:
			check_insects()
		316:
			check_circuit()
			key(KEY_HOME)
			key(KEY_F5)
		319:
			check(ui.panel=="display" and ui.zones.has("quality0") and ui.zones.has("lang_en"),"F5 panel and language controls")
			click("lang_en")
			check(root.graphics.locale=="en" and ui.display.profiles()[1]=="Balanced","English menu")
			click("quality0")
			check(root.quality==0 and root.graphics.pixels(Vector2i(3840,2160))==Vector2i(1920,1080),"automatic performance resolution")
			click("pick_lines_list")
		322:
			check(ui.display.menu=="lines" and ui.display.expanded.has("pick_lines_2"),"open resolution list")
			if ui.display.expanded.has("pick_lines_2"):
				var cell=ui.display.expanded["pick_lines_2"].get_center()
				mouse(cell,MOUSE_BUTTON_LEFT,true)
				mouse(cell,MOUSE_BUTTON_LEFT,false)
			check(root.graphics.resolution==720 and ui.display.menu=="","mouse selects 720p")
			click("quality1")
			check(root.graphics.resolution==720 and root.graphics.pixels(Vector2i(3840,2160))==Vector2i(1280,720),"preset preserves manual resolution")
			check(is_equal_approx(root.get_viewport().scaling_3d_scale,root.graphics.scale_for(root.get_window().size.y)),"actual viewport render scale")
			click("pick_limit_list")
		325:
			key(KEY_DOWN)
			key(KEY_ENTER)
			check(root.graphics.limit==75 and ui.display.menu=="","75 FPS from keyboard")
			click("pick_mode_0")
			click("pick_vsync_flip")
			click("pick_fps_flip")
			click("pick_foliage_2")
			click("pick_edges_0")
			click("pick_shadows_0")
			click("pick_ao_0")
			click("pick_glow_flip")
			click("pick_indirect_flip")
			click("pick_dof_flip")
		328:
			var g=root.graphics
			check(g.custom() and g.values==[0,2,0,0,1,0],"independent custom graphics")
			check(not root.day.sun.shadow_enabled and not root.colony.lamp.shadow_enabled,"indoor and outdoor shadow override")
			check(not root.get_viewport().use_taa and root.get_viewport().msaa_3d==Viewport.MSAA_DISABLED,"AA off")
			check(not root.day.environment.ssao_enabled and not root.day.environment.glow_enabled and root.day.environment.ssil_enabled,"custom post-processing")
			check(root.meadow.stands.quality==2 and root.meadow.coppice.materials["oakwood"].get_shader_parameter("relief_quality")==2,"grass and tree detail")
			check(not root.prefer_fullscreen and not g.vsync and ui.show_fps!=ui.display.snapshot.fps and view.dof!=ui.display.snapshot.dof,"custom display toggles")
			var config=ConfigFile.new()
			g.save(config)
			var from_disk=ConfigFile.new()
			var decoded=from_disk.parse(config.encode_to_text())
			var reading=preload("graphics.gd").new()
			reading.restore(from_disk,root.quality)
			check(decoded==OK and reading.values==g.values and reading.locale=="en" and reading.fps==g.fps and not reading.vsync and reading.limit==75 and reading.resolution==720,"graphics options round trip")
			var size=reading.window_size(Vector2i(1334,700),2160)
			check(size==Vector2i(1244,700) and reading.window_size(Vector2i(1900,900),720)==Vector2i(1280,720),"window fits smaller display")
			reading.restore(ConfigFile.new(),1)
			check(reading.locale=="hu" and reading.limit==60 and reading.pixels(Vector2i(3840,2160))==Vector2i(2560,1440),"legacy file and automatic balanced resolution")
			click("revert")
		331:
			check(root.graphics.resolution== -1 and not root.graphics.custom() and root.graphics.limit==60 and root.graphics.locale=="hu" and root.prefer_fullscreen,"revert changes")
			check(root.graphics.pixels(Vector2i(3840,2160))==Vector2i(3840,2160),"native 4K preset")
			key(KEY_DOWN)
			key(KEY_LEFT)
			check(root.quality==1,"keyboard moves between presets")
			key(KEY_RIGHT)
			key(KEY_ESCAPE)
			check(ui.panel=="" and root.quality==2,"leave display panel")
			print("RESULT passed=",passed," failed=",errors.size()," ",errors)
			root.get_tree().quit(0 if errors.is_empty() else 1)
