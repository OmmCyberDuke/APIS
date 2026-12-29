extends RefCounted

# A frozen simulation is still a full 3D scene. Recompute the photograph
# only when the camera and focus have actually settled. No file is written.
var frozen:=false
var plate:TextureRect
var signature:Array=[]
var steady:=0.
var lens
var ready:=false
var last_samples:=0
var finished:=0
var interrupted:=0

func discard():
	if lens and not lens.cancelled:
		lens.stop()
		interrupted+=1
	if plate and ready:
		if plate.is_inside_tree():plate.get_viewport().disable_3d=false
		plate.hide()
		plate.texture=null
	ready=false
	steady=0.
	signature.clear()

func toggle(app):
	discard()
	frozen=not frozen
	RenderingServer.global_shader_parameter_set("apis_shutter",1. if frozen else 0.)
	if app.ui:
		app.ui.notice("Fotószünet   ·   Mozogj szabadon, a Szóközzel folytathatod" if frozen else "Folytatás")

func update(app,dt:float):
	if not frozen:return
	if app.passage.running or (not app.is_qa and not app.focused) or app.quality==0 or app.exposing:
		if not signature.is_empty():discard()
		return
	var rig=app.observer
	var cam=app.camera
	var focus:float=rig.pull_distance if rig.locked_focus>0. else rig.last_focal
	# Frame-relative thresholds: a small residual focus pull should settle even
	# at high magnification. Also catch field, lens and illumination changes.
	var size:Vector2i=app.get_window().size
	if size.x<2 or size.y<2:
		discard()
		return
	var state=[cam.global_transform,roundi(cam.fov*10000.),size,roundi(log(maxf(.01,focus))*10000.),
			roundi(rig.lens_distance*10000.),rig.dof,app.quality,app.colony.lamp_level,
			cam.cull_mask,rig.index,rig.realm,rig.gap,rig.detail_view,rig.bloom_view]
	if state!=signature:
		discard()
		signature=state
		if app.ui:app.ui.queue_redraw()
		return
	if app.ui and app.ui.panel!="" and not lens:return
	if ready:
		plate.modulate.a=minf(1.,plate.modulate.a+dt*4.7)
		# The still covers the entire 3D canvas. Restore live rendering
		# synchronously in discard() before the next animated frame.
		if plate.modulate.a>=1. and not app.get_viewport().disable_3d:
			app.get_viewport().disable_3d=true
		return
	steady+=minf(dt,.06)
	if not lens and not app.save_clean and steady>=(.045 if app.checks else .42):
		develop(app,size)

func develop(app,size:Vector2i):
	lens=preload("aperture.gd").new()
	lens.preview=true
	if size.x*size.y>8294400 or size.x>5120 or size.y>5120:
		size=lens.film_size(size)
	var rays=72 if app.quality==2 else 40
	if not app.observer.dof:rays=16
	if app.checks:
		rays=8
		size=Vector2i(640,360)
	var started=Time.get_ticks_msec()
	var image:Image=await lens.expose(app,size,rays)
	var show_picture:bool=app.is_inside_tree() and frozen and not lens.cancelled and image and not image.is_empty() and not app.exposing
	last_samples=lens.completed
	lens=null
	if not show_picture:return
	if not plate:
		plate=TextureRect.new()
		plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
		plate.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		plate.stretch_mode=TextureRect.STRETCH_SCALE
		app.day.print_layer.add_child(plate)
		plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plate.texture=ImageTexture.create_from_image(image)
	plate.modulate.a=0.
	plate.show()
	ready=true
	finished+=1
	if app.ui:app.ui.queue_redraw()
	if app.is_qa:print("Still preview ",size," ",last_samples," samples  ",Time.get_ticks_msec()-started," ms")
