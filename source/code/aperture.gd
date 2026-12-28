extends RefCounted
# One simulation instant, multiple sample positions in a circular virtual pupil.
# Each projection intersects the same plane. Camera and subject stay steady,
# whereas defocused foreground and background have real parallax.
var preview:=false
var cancelled:=false
var progress:=0
var completed:=0
var target:=0
var max_drift:=0.
var writing:=false
var lens_radius:=0.
var focus_distance:=0.
var shutter_s:=.00064

func canvas(parent:Node,sz:Vector2i,is_hdr:bool)->SubViewport:
	var vp=SubViewport.new()
	vp.size=sz
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	vp.use_hdr_2d=is_hdr
	vp.transparent_bg=true
	vp.disable_3d=true
	vp.gui_disable_input=true
	parent.add_child(vp)
	return vp

func full_rect(parent:SubViewport,material:ShaderMaterial):
	var plane=ColorRect.new()
	plane.position=Vector2.ZERO
	plane.size=Vector2(parent.size)
	plane.mouse_filter=Control.MOUSE_FILTER_IGNORE
	plane.material=material
	parent.add_child(plane)

func draw_plane(parent:SubViewport,source:SubViewport,shader_file:Shader)->ShaderMaterial:
	var material=ShaderMaterial.new()
	material.shader=shader_file
	material.set_shader_parameter("picture",source.get_texture())
	full_rect(parent,material)
	return material

func film_size(bounds:Vector2i)->Vector2i:
	var s=Vector2(maxi(1,bounds.x),maxi(1,bounds.y))
	var scale=minf(sqrt(8294400./(s.x*s.y)),5120./maxf(s.x,s.y))
	return Vector2i(maxi(2,roundi(s.x*scale)),maxi(2,roundi(s.y*scale)))
func stop():
	cancelled=true

func offset(i:int,n:int)->Vector2:
	var s=sqrt((float(i)+.5)/float(n))
	var t=float(i)*2.399963229728653
	# Break the spiral in defocused textures without bunching rays at the rim.
	var u=fposmod(sin(i*139.1348+3.1472)*19571.337,1.)
	var v=fposmod(sin(i*73.844-.1878)*29357.619,1.)
	var p=Vector2.from_angle(t)*s+Vector2.from_angle(TAU*v)*sqrt(u)*.607/sqrt(float(n))
	if p.length()>1.:p=p.normalized()*(2.-p.length())
	return p

func jitter(i:int)->Vector2:
	# Two incommensurate sub-pixel steps, independent of the pupil spiral.
	return Vector2(fposmod(.754877666*i+.5,1.)-.5,fposmod(.569840291*i+.5,1.)-.5)

func expose(app:Node3D,sz:Vector2i,samples:int,strength:=1.)->Image:
	var master:Camera3D=app.camera
	var basis=master.global_basis
	var origin=master.global_position
	var focus:float=app.observer.photo_plane()
	focus=maxf(master.near*1.1,focus)
	var pupil=tan(deg_to_rad(master.fov*.5))*focus
	var spread=lerpf(.035,.052,smoothstep(1.05,3.54,focus))
	spread=lerpf(spread,.0157,smoothstep(9.,124.,focus))
	var aperture=pupil*spread*strength if app.observer.dof else 0.
	# Avoid pushing a sampling position through the walls of a narrow aisle.
	# A long manual focus setting should not widen the virtual lens past
	# the free space surrounding the original viewpoint.
	var room=clampf(app.observer.lens_distance*.022,.006,1.08)
	if not app.observer.is_garden():room=minf(room,.078 if app.observer.is_cut() else .036)
	elif absf(origin.x)<10.3 and origin.y<1.6 and origin.z<30.:room=minf(room,.067)
	aperture=minf(aperture,room)
	var subject=origin-basis.z*focus
	var near_h=2.*master.near*tan(deg_to_rad(master.fov*.5))
	var output=canvas(app,sz,false)
	var sum=canvas(output,sz,true)
	var photo=canvas(sum,sz,true)
	photo.world_3d=app.get_world_3d()
	photo.disable_3d=false
	photo.transparent_bg=false
	photo.msaa_3d=Viewport.MSAA_DISABLED
	photo.use_taa=false
	var cam=Camera3D.new()
	cam.cull_mask=master.cull_mask
	photo.add_child(cam)
	cam.current=true
	var combine=draw_plane(sum,photo,preload("res://shaders/accumulate.gdshader"))
	combine.set_shader_parameter("weight",1./float(samples))
	var resolve=draw_plane(output,sum,preload("res://shaders/resolve.gdshader"))
	resolve.set_shader_parameter("scattering",1. if aperture>0. else 0.)
	full_rect(output,app.day.photo_filter)
	sum.render_target_clear_mode=SubViewport.CLEAR_MODE_ONCE
	var warm=3
	target=samples
	lens_radius=aperture
	focus_distance=focus
	var shutter=shutter_s>0. and not app.still.frozen and app.prairie.insects.stations.size()>3 and origin.distance_squared_to(app.prairie.insects.location(3))<1400.
	for i in range(-warm,samples):
		if cancelled:break
		if shutter:app.prairie.insects.shutter((fposmod(maxi(0,i)*.569840291+.41,1.)-.5)*shutter_s)
		var point=offset(maxi(0,i),samples)*aperture
		var shift=jitter(maxi(0,i))*near_h/float(sz.y)
		cam.global_transform=Transform3D(basis,origin+basis.x*point.x+basis.y*point.y)
		var centre=-point*master.near/focus+shift
		cam.set_frustum(near_h,centre,master.near,master.far)
		var residual=cam.unproject_position(subject)-Vector2(sz)*.5
		residual+=jitter(maxi(0,i))*Vector2(1.,-1.)
		# At a fraction of a millimetre the translation of a 32 bit camera
		# out in the meadow can round by a significant fraction of a pixel.
		# Compensate on the projection plane while preserving ray jitter.
		if residual.length_squared()>.000144:
			centre+=residual*Vector2(1.,-1.)*near_h/float(sz.y)
			cam.set_frustum(near_h,centre,master.near,master.far)
			residual=cam.unproject_position(subject)-Vector2(sz)*.5
			residual+=jitter(maxi(0,i))*Vector2(1.,-1.)
		max_drift=maxf(max_drift,residual.length())
		photo.render_target_update_mode=SubViewport.UPDATE_ONCE
		if i>=0:sum.render_target_update_mode=SubViewport.UPDATE_ONCE
		if i==samples-1:output.render_target_update_mode=SubViewport.UPDATE_ONCE
		await app.get_tree().process_frame
		await RenderingServer.frame_post_draw
		if i>=0:
			completed=i+1
			progress=roundi(completed*100./samples)
			if app.ui:app.ui.queue_redraw()
			if app.checks and not preview and completed==8:app.checks.save("exposure")
	if shutter:app.prairie.insects.shutter(0.)
	var image:Image
	if not cancelled:
		image=output.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
	output.queue_free()
	return image
