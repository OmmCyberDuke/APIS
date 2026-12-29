extends Node3D
const Stream=preload("instance_data.gd")
# One draw per visible caste, resolution and membrane. Static geometry is shared.
var geo
var steps=preload("footwork.gd").new()
var duty=preload("bee_tasks.gd").new()
var swarms := {}
var counters := {}
var pool_limits := {"worker0":1350,"worker1":280,"worker2":22,"queen1":1,"queen2":1,"drone1":64,"drone2":4}
var view: Camera3D
var eye: Vector3
var dir: Vector3
var lens: float
var across:Vector3
var altitude:Vector3
var horiz_tan:float
var tick := 0.0
var guards := []
const Bloom=preload("blossom.gd")
var blossoms := []
const STATIONS=["daisy1","daisy2","daisy3","daisy5","poppy9","daisy12","daisy13","poppy0","poppy1","poppy2","poppy3","poppy4","poppy5","poppy7","poppy8"]
var routes := []
var naturalist_target:Dictionary
var harvest=preload("nectar.gd").new()
var focus_targets: Array[Vector3] = []
var air_positions: Array[Vector3] = []
var inner = null
var wide := true
var shadow: MultiMeshInstance3D
var corneas:MultiMesh
var grains:MultiMesh
var detailed_eyes:=0
var shutter_closed:=false
var wing_samples:MultiMesh
var sample_count:=0
var contact_count := 0
var generated := 0
var mobile_quality:=1
var close_bodies := []
var shadow_casts := []
var use_solar_cast := true

# GLES stores per-instance components at half precision. A large combined
# value drops the tint and even the pollen flag during a transition.
# One exact negative integer selects a pair of small, independent values.
# 2 * (74 medium workers + 6 fine workers + 4 drones + 1 queen)
# plus 5 sets of corneal lenses and a pollen load fit in 176 entries.
const LAYER_SLOTS:=256
var layers_image:=Image.create(LAYER_SLOTS,1,false,Image.FORMAT_RGBAH)
var layers_texture:ImageTexture
var layer_count:=0

func build(geometry,cam):
	geo=geometry
	view=cam
	var cuticle=geo.material("bee")
	steps.setup(cuticle)
	cuticle.set_shader_parameter("horizon_map",load("res://art/meadow_2_8k.hdr"))
	var membrane=geo.material("wings")
	layers_texture=ImageTexture.create_from_image(layers_image)
	for surface in [cuticle,membrane,geo.material("venation")]:
		surface.set_shader_parameter("apis_layers",layers_texture)
	var markings=FileAccess.get_file_as_bytes("res://geo/membrane.bin")
	if markings.size()==2048*1024*4:
		var ribs=Image.create_from_data(2048,1024,false,Image.FORMAT_RGBA8,markings)
		ribs.generate_mipmaps()
		membrane.set_shader_parameter("pattern",ImageTexture.create_from_image(ribs))
	else:push_error("Incomplete forewing and hindwing data.")
	for caste in pool_limits:
		var quantity=pool_limits[caste]
		var body=geo.batch(self,caste,cuticle,quantity)
		var wing=geo.batch(self,"wings"+caste.right(1),membrane,quantity,false)
		wing.extra_cull_margin=1.4
		body.extra_cull_margin=.75
		body.multimesh.visible_instance_count=0
		wing.multimesh.visible_instance_count=0
		swarms[caste]=[body.multimesh,wing.multimesh]
		if caste.ends_with("2"):
			# For the broad interior lamp, the medium mesh preserves the moving
			# silhouette. Full hair shadows remain on the sunlit flight board.
			var proxy=geo.batch(self,caste.left(-1)+"1",cuticle,quantity)
			proxy.extra_cull_margin=.75
			proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			proxy.visible=false
			proxy.multimesh.visible_instance_count=0
			swarms[caste].append(proxy.multimesh)
			close_bodies.append(body)
			shadow_casts.append(proxy)
			var series="venation" if caste=="worker2" else "venation_"+caste.trim_suffix("2")
			var raised=geo.batch(self,series,geo.material("venation"),quantity,false)
			raised.extra_cull_margin=1.4
			raised.multimesh.visible_instance_count=0
			swarms[caste].append(raised.multimesh)
		counters[caste]=0
	# Individual corneal lenses are resolved in a macro view. A filtered version
	# of the same pattern remains on the eye when the facets fall below a pixel.
	var detail=geo.batch(self,"cornea",cuticle,5,false)
	detail.extra_cull_margin=.46
	corneas=detail.multimesh
	corneas.visible_instance_count=0
	var pollen=geo.batch(self,"harvest",cuticle,1,false)
	pollen.extra_cull_margin=.41
	grains=pollen.multimesh
	grains.visible_instance_count=0
	# Additional phases cover the travel of fast wings over an exposure.
	var traces=geo.batch(self,"wings1",membrane,340,false)
	traces.extra_cull_margin=1.89
	wing_samples=traces.multimesh
	wing_samples.visible_instance_count=0
	# Fixed sentries and ventilators, between the walking lanes.
	guards=[
		[-.14,29.89,.31,.0,1.],[-2.538,26.42,1.56,.566,0.],
		[-7.85,27.23,-.88,.0,0.],[7.87,26.43,-1.84,.85,0.],
		[5.13,27.73,-1.78,.66,0.],[-5.21,26.52,-1.46,.76,0.],
		[-2.65,28.14,.28,.0,0.],[2.53,27.35,-1.83,.0,0.],
		[-9.65,29.62,1.13,.0,0.],[9.83,28.68,2.38,.0,0.],
		[-13.65,27.21,.66,.0,0.],[14.13,31.29,2.81,.0,0.],
		[-7.89,31.06,.07,.0,0.],[8.46,30.23,.84,.0,1.],
		[-2.60,31.18,-.67,.0,0.],[2.49,32.01,2.56,.0,0.],
		[-12.28,30.21,.04,.0,0.],[12.68,27.52,-2.62,.0,0.]]
	create_routes()
	make_shadows()
	for draw in get_children():
		if draw is GeometryInstance3D:draw.layers=2

func create_routes():
	var places=JSON.parse_string(FileAccess.get_file_as_string("res://geo/blooms.json"))
	var rng=RandomNumberGenerator.new()
	rng.seed=12371
	for label in STATIONS:
		var b=places[label]
		blossoms.append(Vector3(b[0],b[1],b[2])+geo.verge_shift(label))
	for lane in 3:
		for slot in 5:
			var i=lane*5+slot
			var target:Vector3=blossoms[i]
			var label=STATIONS[i]
			var station=places[label]
			var left=-1.48-2.419*lane
			var right=1.587+2.395*lane
			var side=signf(target.x)
			var phase=slot*4.12+lane*1.35+rng.randf_range(-.24,.24)
			var r={"target":target,"from":Vector3(left,0.,30.6+rng.randf_range(-.7,1.1)),
				"to":Vector3(right,0.,30.8+rng.randf_range(-.6,.95)),"phase":phase,
				"mid":Vector3(side*rng.randf_range(24.,41.),rng.randf_range(10.,21.),rng.randf_range(43.,61.)),
				"tint":rng.randf_range(.04,.93),"size":rng.randf_range(.89,1.058),"lane":lane,
				"angle":rng.randf_range(-PI,PI),"pollen":1.0 if i%3!=1 else 0.0}
			var traverse=63.72+PI*(right-left)*.5
			r.step=traverse/(2.*roundf(traverse/(.332*r.size)))
			r.plane=Bloom.plane(station)
			r.floret=label.begins_with("daisy")
			r.span=station[4]
			r.seed=floorf(phase*6.35)+(float(r.span)-.5)*.8
			r.id=i
			if target.z<11.:r.mid.x=side*maxf(57.,absf(r.mid.x))
			routes.append(r)
	var station=places.daisy9
	naturalist_target={"target":Vector3(station[0],station[1],station[2]), "plane":Bloom.plane(station),
		"floret":true,"span":station[4],"angle":-.088,"size":.984,"seed":5.+.8*(float(station[4])-.5)}
	harvest.setup(naturalist_target,float(station[3]))

func make_shadows():
	var plane:=PlaneMesh.new()
	plane.size=Vector2(2.06,1.02)
	shadow=MultiMeshInstance3D.new()
	var multi=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=plane
	Stream.configure(multi,180)
	multi.visible_instance_count=0
	shadow.multimesh=multi
	shadow.material_override=geo.material("contact")
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)

func contact(p:Vector3,mat:Basis,opacity:float):
	if contact_count>=180: return
	var t=Transform3D(mat,p+mat.y*.008)
	shadow.multimesh.set_instance_transform(contact_count,t)
	shadow.multimesh.set_instance_custom_data(contact_count,Color(opacity,0.,0.,0.))
	contact_count+=1

func show_bee(pos:Vector3,att:Basis,data:Color,caste:="worker",size:=1.0,cast_contact:=false,travel:=Vector4.ZERO,span:=-1):
	var dif=pos-eye
	var dist=dif.length()
	var projected=dist*lens
	var depth=dif.dot(dir)
	if projected>315. or depth<-1.65:return
	# A narrow macro field of view must not promote the entire colony.
	# Keep a fringe outside the frame for shadows and intersecting wings.
	var margin=maxf(absf(dif.dot(across))-horiz_tan*depth,absf(dif.dot(altitude))-lens*depth)
	if margin>2.81+projected*.19:return
	# Estimate the size of this individual, not a population-wide switch
	# at a single distance. The frame edge has a gentler falloff than the
	# off-screen shadow fringe. This keeps the subject of a zoom detailed.
	var size_on_axis=projected/size
	var lateral=absf(dif.dot(across))/maxf(.42,horiz_tan*depth)
	var vertical=absf(dif.dot(altitude))/maxf(.42,lens*depth)
	var eccentricity=minf(2.4,maxf(lateral,vertical))
	var fringe=maxf(0.,margin-.46)
	var score=size_on_axis*(1.+.117*eccentricity*eccentricity)+4.7*fringe*fringe/(fringe+.36)
	if caste=="queen":score*=.74
	elif caste=="drone":score*=.91
	var xf=Transform3D(att.scaled(Vector3.ONE*size),pos)
	# Avoid constructing and sorting entries for distant workers.
	if caste=="worker" and score>=mid_end:
		if not draw_mesh("worker0",xf,data):return
	else:
		var head=dif+(att.x*.373+att.y*.29)*size
		var depth_of_head=head.dot(dir)
		var head_in_frame=depth_of_head>-.19 and absf(head.dot(across))<horiz_tan*depth_of_head+.31 and absf(head.dot(altitude))<lens*depth_of_head+.262
		# Only use the centre bias to rank competing bees. With spare slots
		# the edge of the frame receives the same distance range.
		var priority=score*(1.+.53*smoothstep(.16,1.06,eccentricity))
		queue[caste].append([priority,xf,data,head_in_frame,head.length()*lens/size,travel,span,score])
	if not shutter_closed and absf(data.b)>.16 and sample_count+10<=wing_samples.instance_count:
		for sample in 10:
			var meta=data
			meta.g=-3.-sample
			wing_samples.set_instance_transform(sample_count,xf)
			wing_samples.set_instance_custom_data(sample_count,meta)
			sample_count+=1
	generated+=1
	if projected<80.: focus_targets.append(pos+att.y*.29-att.x*.126)
	if cast_contact and projected<70.: contact(pos,att,.53)

# Resolution bands in projected centimetres. Reserve both meshes in each
# blend region and give them complementary screen-space samples; the wing
# membrane, plates, pollen and hairs must all change resolution together.
var queue:={"worker":[],"drone":[],"queen":[]}
var full_end:=7.4
var mid_end:=30.

func draw_mesh(key:String,xf:Transform3D,data:Color)->bool:
	var index:int=counters[key]
	if index>=pool_limits[key]:return false
	for mm:MultiMesh in swarms[key]:
		mm.set_instance_transform(index,xf)
		mm.set_instance_custom_data(index,data)
	counters[key]=index+1
	return true

func layer(data:Color,amount:int,lower:=false)->Color:
	assert(layer_count<LAYER_SLOTS)
	if layer_count>=LAYER_SLOTS:return data
	layers_image.set_pixel(layer_count,0,Color(data.a,float(amount+(128 if lower else 0)),0.,1.))
	layer_count+=1
	data.a=-float(layer_count)
	return data

func closest(a:Array,b:Array)->bool:
	return a[0]<b[0]

func resolve_bodies():
	layer_count=0
	for caste:String in queue:
		var list:Array=queue[caste]
		if list.is_empty():continue
		var fine=caste+"2"
		var middle=caste+"1"
		var cap:int=mini(pool_limits[fine],[2,3,4,6][mobile_quality])
		var medium_cap:int=mini(pool_limits[middle],[25,32,48,74][mobile_quality])
		# The distance to the first excluded individual continuously limits
		# the transition in a crowded frame. Population order cannot demote
		# the worker at the focal point when another enters at the edge.
		if list.size()>1:list.sort_custom(closest)
		var hi=2.*full_end
		var mid=2.*mid_end
		if list.size()>cap:hi=minf(hi,list[cap][0])
		if list.size()>medium_cap and caste=="worker":mid=minf(mid,list[medium_cap][0])
		hi=minf(hi,mid*.70)
		for rec in list:
			var priority:float=rec[0]
			var score:float=rec[7]
			var xf:Transform3D=rec[1]
			var data:Color=rec[2]
			if score<full_end*.964 and priority<hi*.964:
				var factor=1.-maxf(smoothstep(.41*full_end,.964*full_end,score),smoothstep(.41*hi,.964*hi,priority))
				data=steps.bind(xf,data,caste,rec[5],rec[6],factor)
			# Keep the distance curve fixed. A crowded view only attenuates
			# workers close to the budget cutoff, so a change at the edge
			# can't retime the entire coat transition at the centre.
			# hi <= .70 * mid and full_end <= .60 * mid_end keep the
			# two transitions disjoint even when the frame is crowded.
			var coat_fade=smoothstep(.566*full_end,full_end,score)
			var limit_fade=smoothstep(.72*hi,hi,priority)
			var detail=roundi(127.*(1.-maxf(coat_fade,limit_fade)))
			var body=127
			if caste=="worker":
				var distant=smoothstep(.60*mid_end,mid_end,score)
				body=roundi(127.*(1.-maxf(distant,smoothstep(.70*mid,mid,priority))))
			if detail>0:
				if not draw_mesh(fine,xf,layer(data,detail) if detail<127 else data):detail=0
			if detail<127 and body>0:
				var meta=layer(data,detail,true) if detail>0 else (layer(data,body) if body<127 else data)
				if not draw_mesh(middle,xf,meta):body=0
			if body<127:
				draw_mesh("worker0",xf,layer(data,body,true) if body>0 else data)
			if not rec[3] or detail==0:continue
			if caste!="drone" and detailed_eyes<corneas.instance_count:
				var facets=mini(detail,roundi(127.*(1.-smoothstep(1.82,3.16,rec[4]))))
				if facets>0:
					corneas.set_instance_transform(detailed_eyes,xf)
					corneas.set_instance_custom_data(detailed_eyes,layer(data,facets) if facets<127 else data)
					detailed_eyes+=1
			if data.g>17.9 and caste=="worker" and (int(data.a)&32)>0:
				grains.set_instance_transform(0,xf)
				grains.set_instance_custom_data(0,layer(data,detail) if detail<127 else data)
				grains.visible_instance_count=1
		list.clear()
	if layer_count>0:layers_texture.update(layers_image)

func horizontal(angle:float)->Basis:
	return Basis(Vector3.UP,-angle)

func sentry_angle(now:float)->float:
	duty.board_guard(Vector2(guards[0][0],guards[0][1]),guards[0][2],now,0.,1.,true)
	return duty.theta

func collecting_eye(now:float,observer_pos:Vector3)->Vector3:
	# The body travels across the disk, and the head tips down independently.
	# Follow the camera-side cornea, matching the pivots in bee.gdshader.
	var r=naturalist_target
	var xf=harvest.pose(now)
	var seed:float=r.seed
	var settle=.844+.137*cos(now*1.266+seed)
	var examine=settle*.339*(.857+.128*cos(7.26*now+seed)+.347*sin(now*3.23+seed))
	var nod=Basis(Vector3.BACK,-sin(now*2.63+seed)*.062-examine)
	var scan=Basis(Vector3.UP,-.08*sin(now*2.11+seed))
	var centre=Vector3(.39712,.32685,0.)
	var axis=Vector3(.215,.309,0.)
	centre=axis+nod*(centre-axis)
	axis=Vector3(.203,0.,0.)
	centre=axis+scan*(centre-axis)
	centre.y+=.0048*sin(3.63*now+seed)
	var face:Vector3=xf*(centre*r.size)
	var side:Vector3=xf.basis*scan.z*.18711*r.size
	return face+side if (observer_pos-face).dot(side)>=0. else face-side

func eye_pose(now:float)->Transform3D:
	# Follow the exact thorax and head rotations used in bee.gdshader.
	var pose=horizontal(sentry_angle(now))
	var nod=Basis(Vector3.BACK,-sin(now*2.63)*.062)
	var scanning=Basis(Vector3.UP,-.08*sin(now*2.11))
	var p=Vector3(.39712,.32685,.18711)
	var pivot=Vector3(.215,.309,0.)
	p=pivot+nod*(p-pivot)
	pivot=Vector3(.203,0.,0.)
	p=pivot+scanning*(p-pivot)
	p.y+=.0048*sin(3.63*now)
	var anchor=Vector3(guards[0][0],.001,guards[0][1])
	return Transform3D(pose*scanning*nod,anchor+pose*p)

func update(time:float,exterior:bool,stopped:=false):
	shutter_closed=stopped
	tick=time
	steps.reset(inner)
	# The full coat and all its lenses remain in the camera pass. Outside
	# the extreme macro range each strand projects to a fraction of a
	# shadow texel: submit the skinned silhouette to the cascades instead.
	var hair_cast=mobile_quality==3 and exterior and view.global_position.distance_squared_to(Vector3(.0,.32,30.))<4.96 and view.fov<34. and view.get_viewport().scaling_3d_scale>.91
	if use_solar_cast!=hair_cast:
		use_solar_cast=hair_cast
		for i in close_bodies.size():
			shadow_casts[i].visible=not hair_cast
			close_bodies[i].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if hair_cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eye=view.global_position
	dir=-view.global_basis.z
	lens=tan(deg_to_rad(view.fov)*.5)
	across=view.global_basis.x
	altitude=view.global_basis.y
	horiz_tan=lens*view.get_viewport().get_visible_rect().size.aspect()
	wide=lens>.266
	var render_scale=view.get_viewport().scaling_3d_scale
	full_end=[2.59,3.21,3.89,4.90][mobile_quality]*clampf(.7+.3*render_scale,.85,1.)
	mid_end=[12.1,14.9,19.92,23.2][mobile_quality]
	contact_count=0
	sample_count=0
	detailed_eyes=0
	grains.visible_instance_count=0
	generated=0
	air_positions.clear()
	focus_targets.clear()
	for k in counters:counters[k]=0
	if exterior:
		for i in guards.size():
			var g=guards[i]
			var seed=i*7.319
			var p=Vector2(g[0],g[1])
			var size=1.+.075*sin(seed*4.)
			if i in [3,9,10,11,13,16,17]:
				duty.patrol(p,g[2],.823+absf(sin(seed))*.406,time,seed,size,1.,true)
			else:
				duty.board_guard(p,g[2],time,seed,size,i==0)
			var pos=Vector3(duty.point.x,.001,duty.point.y)
			var data=Color(seed,duty.phase,-g[3]*(.72+.28*sin(seed+time*.87)),g[4]+.52+.28*sin(seed))
			show_bee(pos,horizontal(duty.theta),data,"worker",size,true,duty.stroke,duty.count)
		collect(time)
		var fresh=Bloom.WATER+Bloom.sway(Bloom.WATER,time)
		show_bee(fresh,Bloom.WATER_PLANE,Color(5.237,-1.,0.,128.42))
		for r in routes:forage(r)
		passers()
	# Continue the same return traffic through the doorway. A low view
	# of the floor from outside must also see workers on the inside.
	var sees_floor=inner and ((inner.active and (eye.y<7.6 or dir.y<-.205)) or (exterior and eye.y<2.8 and eye.z>21. and eye.z<46.))
	if sees_floor:
		inner.at_floor(self,time)
		for r in routes:lower_board(r)
		# Workers in the very short entrance tunnel remain visible from
		# underneath the frames, even after the exterior is culled.
		if not exterior:
			for r in routes:
				var clock=fposmod(tick+r.phase,20.60)
				if clock<2.48 or (clock>16.37 and clock<=18.91):forage(r)
	if inner:inner.populate(self,time)
	resolve_bodies()
	steps.publish()
	for k in swarms:
		for mm in swarms[k]:mm.visible_instance_count=counters[k]
	shadow.multimesh.visible_instance_count=contact_count
	corneas.visible_instance_count=detailed_eyes
	wing_samples.visible_instance_count=sample_count

func collect(now:float):
	var r=naturalist_target
	var xf=harvest.pose(now)
	var data=Color(r.seed,18.42+harvest.step(now)*4.,0.,33.526)
	show_bee(xf.origin,xf.basis,data,"worker",r.size)
	RenderingServer.global_shader_parameter_set("apis_gather",xf.origin-Bloom.sway(r.target,now)-xf.basis.x*.084)
	RenderingServer.global_shader_parameter_set("apis_nectar",harvest.goal(now,xf))
func station_pose(r:Dictionary,u:float,now:float)->Transform3D:
	# A slight uphill stance on the convex disc. Move around the florets
	# while probing. Both ends of the arc have zero angular velocity.
	var arc=sin(TAU*u)*sin(PI*u)
	var pause=sin(PI*u)
	var angle=r.angle+.719*arc+.093*sin(16.22*u+r.seed)*pause*pause
	var tangent:Basis=r.plane*horizontal(angle)
	var scale:float=r.size
	var slope=.221 if r.floret else .027
	var place:Vector3=r.target+Bloom.sway(r.target,now)
	var reach=.279*scale if r.floret else .641*r.span
	var height=-.038*scale if r.floret else .067*r.span
	var mat=tangent*Basis(Vector3.BACK,slope)
	return Transform3D(mat,place-tangent.x*reach+tangent.y*height)

func forage(r:Dictionary):
	var t=fposmod(tick+r.phase,20.60)
	if t>18.91:return
	var seed:float=r.seed
	var data=Color(seed,-1.,0.,r.tint)
	# The corbicular loads grow while this collector visits the flower.
	if t>6.49 and r.pollen>0.:data.a+=1.
	var pos:Vector3
	var mat:Basis
	if t<2.48 or t>16.37:
		var out=t<2.48
		var u=t/2.48 if out else (18.91-t)/2.54
		pos=r.from if out else r.to
		pos.z=lerpf(22.28,pos.z,u)
		pos.y=.001*(1.-u)
		var z_advance=1. if out else -1.
		var slow=sin(PI*u)*sin(PI*u)
		var drift=seed+u*5.
		pos.x+=.097*sin(drift)*slow
		var distance=(r.from.z if out else r.to.z)-22.28
		var rate=.097*(5.*cos(drift)*slow+PI*sin(TAU*u)*sin(drift))/distance
		mat=horizontal(atan2(z_advance,rate*z_advance))
		data.g=fposmod(z_advance*(pos.z-22.28)/r.step+.5,2.)
		data.b=smoothstep(.868,1.,u)*.419
		show_bee(pos,mat,data,"worker",r.size,true,Vector4(r.step/r.size,0.,0.,0.),0)
		return
	if t>=6.49 and t<=11.13:
		var u=(t-6.49)/4.64
		var pose=station_pose(r,u,tick)
		pos=pose.origin
		mat=pose.basis
		data.g=16.+u
		data.a+=32. if r.floret else 64.
		data.b=0.
	else:
		var out=t<6.49
		var v=clampf((t-2.48)/4.01 if out else (16.37-t)/5.24,0.,1.)
		var b:Vector3=r.from if out else r.to
		var reach=station_pose(r,0.,tick)
		var p:Vector3=reach.origin
		pos=path_position(v,b,r.mid,p,seed,out)
		var pa=path_position(maxf(.0,v-.004),b,r.mid,p,seed,out)
		var pb=path_position(minf(1.,v+.004),b,r.mid,p,seed,out)
		var forward=(pb-pa)*(1. if out else -1.)
		var heading=PI*.5 if out else -PI*.5
		var ang=lerp_angle(heading,atan2(forward.z,forward.x),smoothstep(.024,.218,v))
		var bank=sin(seed+v*13.)*.224
		var pitch=clampf(forward.normalized().y*.412,-.274,.317)
		var flying=smoothstep(.0,.049,v)
		var settling=smoothstep(.799,.991,v)
		var travel=horizontal(ang)*Basis(Vector3.BACK,pitch*flying)*Basis(Vector3.RIGHT,bank*flying)
		mat=travel.slerp(reach.basis,settling)
		data.b=lerpf(.419,1.,flying)*(1.-smoothstep(.944,1.,v))
		if v<.049:data.g=fposmod((1. if out else -1.)*(pos.z-22.28)/r.step+.5,2.)
		if v>.896:
			if r.floret:data.a+=32.
			else:data.a+=64.
			if v>.944:data.g=0.
		if data.b>.69:air_positions.append(pos)
		if pos.y<1.3 and pos.z<33.2 and pos.z>25.:
			contact(Vector3(pos.x,0.,pos.z),horizontal(ang),.50*clampf(1.-pos.y/1.3,0.,1.))
	show_bee(pos,mat,data,"worker",r.size,false,Vector4(r.step/r.size,0.,0.,0.),0)

func path_position(t:float,board:Vector3,knot:Vector3,bloom:Vector3,seed:float,out:bool)->Vector3:
	# Two cubic arcs with the same world-time derivative at the knot.
	# Near the endpoints the air currents subside and the legs can settle.
	var split=.27
	var approach=board+Vector3(sin(seed)*2.34,4.76+cos(seed)*1.23,9.33+sin(seed*2.)*3.1)
	# Spread the two innermost streams around the guards on the board.
	if absf(board.x)<2.:
		approach.x=signf(board.x)*(3.89+.83*cos(seed))
	var via=knot if out else knot+Vector3(3.2,5.6,-4.9)
	var d=(via-approach).normalized()
	var back=approach-d*minf(4.23,(via-approach).length()*.241)
	var arrive=bloom+Vector3(cos(seed)*.83,6.53,sin(seed)*.82)
	var p:Vector3
	if t<=split:
		var leap=board+Vector3(signf(board.x)*.886 if absf(board.x)<2. else .0,.97,1.31 if out else 1.58)
		p=board.bezier_interpolate(leap,back,approach,t/split)
	else:
		var exit_tangent=approach+(approach-back)*((1.-split)/split)
		var u=(t-split)/(1.-split)
		var a=exit_tangent
		var b=arrive
		# Carry the bee to the side of the wooden box before turning back.
		var arc=sin(PI*u)
		p=approach.bezier_interpolate(a,b,bloom,u)
		p+=(via-(a+b)*.5)*(.482*arc*arc)
	var wind=sin(PI*t)
	p+=Vector3(sin(seed+t*26.),sin(seed*3.+t*21.),cos(seed*2.+t*24.))*wind*wind*1.12
	# Leave the air around the occupied butterfly flower clear of other bodies.
	var cluster=Vector3(-48.93,9.50,41.16)
	var across=(p-cluster).dot(Vector3(.934,0.,-.357))
	var sideways=1.-smoothstep(3.,11.,absf(across))
	var near_head=(1.-smoothstep(5.,21.,absf(p.z-cluster.z)))*sideways
	p.y+=near_head*(1.-smoothstep(1.,9.,absf(p.y-11.7)))*6.81*smoothstep(.0,.123,1.-t)
	return p
# Continue each forager along the bottom board between the visible flights.
# The return path and the next outbound path overlap for 1.69 s. A second
# worker is already leaving when the next one from the same lane arrives.
func lower_board(r:Dictionary):
	var t=fposmod(tick+r.phase,20.60)
	if t>18.91:undercroft(r,t-18.91)
	undercroft(r,t+1.69)

func undercroft(r:Dictionary,dt:float):
	var right:float=r.to.x
	var left:float=r.from.x
	var width=(right-left)*.5
	var mid=(right+left)*.5
	var straight=31.86
	var near_edge=22.28
	var speed=(2.*straight+PI*width)/22.29
	var d=clampf(dt*speed,0.,speed*22.29)
	var turn=clampf((d-straight)/width,0.,PI)
	var z=near_edge-minf(d,straight)-width*sin(turn)+maxf(0.,d-straight-width*PI)
	var seed:float=r.seed
	var p=Vector3(mid+cos(turn)*width,.001,z)
	var shell=smoothstep(.04,1.98,near_edge-z)
	var drift=seed+d*.681
	p.x+=shell*.072*sin(drift)
	var angle=atan2(-cos(turn),-sin(turn)+shell*.04903*cos(drift))
	var pollen=0. if d>straight+PI*width*.43 else r.pollen
	var load_tint:float=r.tint+pollen
	var phase=fposmod(d/r.step+.5,2.)
	var arc=smoothstep(-.171,.171,d-straight)*(1.-smoothstep(-.171,.171,d-straight-PI*width))
	var stroke=Vector4(r.step/r.size,-arc*r.step/width,0.,0.)
	show_bee(p,horizontal(angle),Color(seed,phase,0.,load_tint),"worker",r.size,true,stroke,0)

func meadow_path(i:int,now:float,seed:float,left:float,a:float)->Vector3:
	var p=Vector3(left*(37.+31.*cos(a)),9.1+10.*sin(a*3.+seed)+3.6*cos(a*8.),56.+15.*sin(a*2.)+11.*cos(a))
	p.x+=3.1*sin(now*2.7+seed)
	p.y+=1.2*sin(4.32*now+seed)
	# Keep clear of the landing approach and the occupied blooms.
	var apron=1.-smoothstep(5.1,14.4,Vector2(p.x-8.8,p.z-44.3).length())
	var grove=1.-smoothstep(5.34,16.9,Vector2(p.x+44.6,p.z-52.1).length())
	p.y+=apron*maxf(.0,7.63-p.y)
	# Follow one continuous height band through the overlapping patches
	# of clover and the leaves covered in dew. This prevents a sharp
	# dive from one patch to the next when the clearances overlap.
	if left<0.:
		var over=1.-smoothstep(6.88,17.4,Vector2(p.x+31.53,p.z-59.49).length())
		var cover=1.-(1.-grove)*(1.-over)
		var upper=i==2 or i==8 or i==10
		var sway=sin(a*3.1+seed)+.48*cos(seed+now*3.4)
		var lift=20.96+1.42*sway-p.y if upper else p.y-6.96-.511*sway
		var rise=cover*.5*(lift+sqrt(lift*lift+1.76))
		p.y+=rise if upper else -rise
	return p

func passers():
	for i in 12:
		var seed=i*1.374
		var rate=.20+.048*sin(i*3.1)
		var a=tick*rate+seed
		var left=-1. if i%2==0 else 1.
		var p=meadow_path(i,tick,seed,left,a)
		# Follow the climb. Smooth out sideways hovering rather than snapping
		# around when the instantaneous velocity changes sign.
		var before=meadow_path(i,tick-.12,seed,left,a-.12*rate)
		var after=meadow_path(i,tick+.12,seed,left,a+.12*rate)
		var vel=(after-before)/.24
		var ang=atan2(30.*cos(a*2.)-11.*sin(a),-left*31.*sin(a))
		var side=vel.z*cos(ang)-vel.x*sin(ang)
		ang+=.251*tanh(side*.165)
		var pitch=.263*atan2(vel.y,sqrt(42.+vel.x*vel.x+vel.z*vel.z))
		var travel=horizontal(ang)*Basis(Vector3.BACK,pitch)*Basis(Vector3.RIGHT,.24*cos(seed+a*8.))
		show_bee(p,travel,Color(seed,-1.,1.,.51),"worker",.94)
		air_positions.append(p)
