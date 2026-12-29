extends RefCounted

enum Realm { GARDEN, CUT, AISLE }
const GARDEN=Realm.GARDEN
const CUT=Realm.CUT
const AISLE=Realm.AISLE
const UP=Vector3.UP
const INFO=[
	["Kaptár a réten","Két fiók, tíz-tíz keret. A gyűjtők a röpdeszkán szállnak le."],
	["A kijáró","A visszatérő gyűjtők mellett néhány dolgozó szárnyával szellőztet."],
	["Virágpor","A sárga csomókat a dolgozó a hátsó lábán lévő kosárkában viszi haza."],
	["A méhanya","A hosszú potrohú méhanyát az őt gondozó dolgozók veszik körül."],
	["Méztér","A nyitott sejtekben megcsillan a készlet. A világos viaszfedelek alatt érett méz van."],
	["A lépek között","Ebben a keskeny léputcában két szomszédos lép felszíne között jársz."],
	["Bogáncslepke","A lepke hosszú pödörnyelvével gyűjt nektárt a virágokból."],
	["A kaptár metszete","Felül a méztér, alul a fiasítás. A pollenkészlet a fiasítás szélén alkot sávot."],
	["Fiasítás","Egy sejtben egy pete vagy fejlődő méh van. Az álcák eleinte C alakban fekszenek."],
	["Hétpettyes katica","A két szárnyfedő találkozásánál egy közös folt látszik."],
	["Rezgőtánc","A rezgő szakasz iránya a Naphoz viszonyított irányt, hossza a távoli táplálékforrás távolságát jelzi."],
	["Földi poszméh","A virágon a poszméh is nektárt és virágport keres. Teste zömökebb és szőrösebb a háziméhénél."]
]
const NAMES=["A kaptár","Kijáró","Dolgozó","Méhanya","Méztér","Léputca","Lepke","Metszet","Fiasítás","Katica","Rezgőtánc","Poszméh"]
const SHOTS=[
	[Vector3(77,38,163),Vector3(-11.4,15,6),26.2,GARDEN],
	[Vector3(8.65,5.08,44.4),Vector3(-.72,.45,28.6),28.3,GARDEN],
	[Vector3(.96,1.98,33.11),Vector3(-.22,.30,29.91),20.1,GARDEN],
	[Vector3(6.11,12.56,2.37),Vector3(-.143,12.849,1.045),25.84,CUT],
	[Vector3(5.89,34.49,-6.44),Vector3(-.385,34.19,-4.73),28.79,CUT],
	[Vector3(.026,10.22,20.53),Vector3(-.34,10.41,16.9),73.,AISLE],
	[Vector3(6.3,9.3,6.1),Vector3(0.,.52,0.),31.9,GARDEN],
	[Vector3(40.65,22.94,.3),Vector3(0.,21.78,.0),53.5,CUT],
	[Vector3(4.393,13.42,5.317),Vector3(-.914,12.795,5.431),24.62,CUT],
	[Vector3(1.37,2.1,3.8),Vector3(0.,.16,0.),27.6,GARDEN],
	[Vector3(8.82,7.76,9.83),Vector3(-.355,6.60,11.82),30.7,CUT],
	[Vector3(1.47,2.38,4.76),Vector3(-.35,.49,0.),27.2,GARDEN]
]

var app
var camera:Camera3D
var day
var hive
var apiary
var colony
var meadow
var visitors
var index:=1
var field_view:=-1
var small_portrait:=false
var realm:=GARDEN
var eye:=Vector3.ZERO
var yaw:=0.0
var pitch:=0.0
var radius:=1.0
var fov:=35.0
var wanted_fov:=35.0
var zoom_left:=0.0
var velocity:=Vector3.ZERO
var advance_time:=0.
var previous_input:=Vector3.ZERO
var steering:=false
var lens_distance:=10.0
var last_focal:=10.0
var locked_focus:=-1.
var pull_distance:=-1.
var focus:=Vector3.ZERO
var dof:=true
var box_list:Array[AABB]=[]
var pick_list:Array[AABB]=[]
var open_boxes:Array[AABB]=[]
var visible_frame:=-2
var changed:=false
var drag:=0
var free_look:=false
var sensitivity:=1.0
var ignore_motion_frame:=-1
var warp_expected:=Vector2.ZERO
var need_focus:=false
const DEFAULT_SPEED:=.5
var manual_speed:=DEFAULT_SPEED
var touch_axis:=Vector3.ZERO
const OUTSIDE_PACE:=2.4
const AISLE_PACE:=2.0
const FINE_PACE:=.17
const SPRINT:=3.1
var gap:=4
var eye_macro:=false
var eye_magnification:=1.0
const EYE_OFFSET=Vector3(.357,.257,1.041)
var anchor:=Vector3.ZERO
var anchor_last:=Vector3.ZERO
var focus_tween:=0.0
var focus_goal:=Vector3.ZERO
var focus_end:=Vector3.ZERO
var focus_start:=Vector3.ZERO
var eye_start:=Vector3.ZERO
var camera_time:=0.

func setup(world):
	app=world
	day=app.day
	camera=day.camera
	hive=app.hive
	apiary=app.bees
	colony=app.colony
	meadow=app.meadow
	visitors=app.visitors
	box_list=[
		block(-20.67,1.268,-25.265,20.67,42.85,25.265),
		block(-22.64,42.49,-27.21,22.64,48.2,27.21),
		block(-20.67,-3.65,-25.3,20.67,.008,25.25),
		block(-18.78,-1.79,25.18,18.78,.008,33.88),
		block(-20.67,.008,-25.28,-7.98,1.28,25.28),
		block(7.98,.008,-25.28,20.67,1.28,25.28),
		block(-20.67,.008,-25.28,20.67,1.28,-23.28),
		block(-2.51,7.66,25.25,2.51,12.72,25.97)]
	for v in [-1,1]:
		for y in [20.45,37.9]:
			var depth=6.6 if y<25. else 5.86
			box_list.append(AABB(Vector3(-depth,y-1.26,v*26.2-1.17),Vector3(depth*2.,2.52,2.34)))
			box_list.append(AABB(Vector3(v*21.57-1.18,y-1.26,-depth),Vector3(2.36,2.52,depth*2.)))
		for w in [-1,1]:box_list.append(AABB(Vector3(17.22*v-2.67,-30.,20.6*w-2.67),Vector3(5.34,26.8,5.34)))
		box_list.append(AABB(Vector3(17.22*v-2.88,-9.22,-26.23),Vector3(5.76,5.78,52.46)))
		box_list.append(AABB(Vector3(-17.28,-15.08,v*21.-1.65),Vector3(34.56,4.87,3.30)))
	pick_list=box_list.duplicate()
	# The same hive has an observation window on its east side. Replace the
	# solid core with the stack up to the displayed frame and two jambs.
	for i in box_list.size():
		if i>0 and box_list[i].position.x>20.:continue # east handles
		open_boxes.append(box_list[i])
	open_boxes.append(block(-20.67,1.26,-25.265,20.67,42.85,-23.105))
	open_boxes.append(block(-20.67,1.26,23.105,20.67,42.85,25.265))
	open_boxes.append(block(-20.67,1.24,-23.11,20.67,1.412,23.11))
	select(1)

func block(x:float,y:float,z:float,u:float,v:float,w:float)->AABB:
	return AABB(Vector3(x,y,z),Vector3(u-x,v-y,w-z))

# Start with the guide's entire portrait. Increasing optical or physical
# magnification blends the centre of composition over to the nearer eye.
# Mouse turns, free travel, orbit, pan and a point picked by hand release it.
var portrait_radius:=0.
var portrait_span:=0.
var portrait_home:=Vector3.ZERO
var portrait_zoom:=false
func start_portrait():
	portrait_radius=radius
	portrait_span=radius*tan(deg_to_rad(fov*.5))
	portrait_home=eye+direction()*radius-anchor_last
	portrait_zoom=false

func align_portrait():
	if changed or not portrait_zoom or portrait_radius<=0. or field_view<0:return
	var w=radius*tan(deg_to_rad(fov*.5))
	var ratio=portrait_span/maxf(.0001,w)
	var pull=smoothstep(.016,.874,log(maxf(.01,ratio)))
	var subject:Vector3=app.prairie.near_eye(field_view,camera_time)
	if subject==Vector3.ZERO or not subject.is_finite():return
	var target=(portrait_home+anchor_last).lerp(subject,pull)
	if app.prairie.insects.has(field_view):
		var insects=app.prairie.insects
		insects.bearing(self,insects.frame(field_view-insects.first,camera_time),ratio)
	var aligned=target-direction()*radius
	# At the edge of the meadow, release without jumping past the boundary.
	var clipped=bounds(aligned)
	if clipped.distance_squared_to(aligned)>.0001:
		changed=true
		portrait_zoom=false
		return
	eye=clipped
	focus=target
	update_lens(0.)

# The virtual aperture needs axial depth. A freely composed photograph or
# manually set focus always takes precedence over preset eye tracking.
func photo_plane()->float:
	if locked_focus>0.:return pull_distance
	if changed or not dof or realm!=GARDEN or field_view<0 or app.nest.active:return last_focal
	if field_view>1 and field_view!=app.prairie.fauna.first and portrait_radius<=0.:return last_focal
	var target:Vector3=app.prairie.near_eye(field_view,camera_time)
	var distance=(target-eye).dot(direction())
	return distance if distance>.58*last_focal and distance<1.38*last_focal else last_focal

func direction()->Vector3:
	var d=cos(pitch)
	return Vector3(sin(yaw)*d,sin(pitch),-cos(yaw)*d)

func look(point:Vector3):
	var delta=point-eye
	if delta.length_squared()<.00001:return
	radius=delta.length()
	delta/=radius
	yaw=atan2(delta.x,-delta.z)
	pitch=clampf(asin(clampf(delta.y,-1.,1.)),-1.551,1.551)
	focus=eye+direction()*radius

func release():
	touch_axis=Vector3.ZERO
	pending.clear()
	repeat_until.clear()
	drag=0
	velocity=Vector3.ZERO
	previous_input=Vector3.ZERO
	advance_time=0.
	steering=false

func looking()->bool:
	return free_look and (not app.ui or app.ui.panel=="")

# A menu or another window always gets a normal pointer. Never grab the
# desktop mouse for a capture, a movie render or a test.
func pointer_mode(active:bool)->int:
	if not active or (app.ui and app.ui.panel!=""):return Input.MOUSE_MODE_VISIBLE
	if free_look:return Input.MOUSE_MODE_CAPTURED
	if app.ui and app.ui.alpha<=.01 and drag==0 and not app.ui.finder.visible:return Input.MOUSE_MODE_HIDDEN
	return Input.MOUSE_MODE_VISIBLE

func sync_pointer():
	if app.is_qa or OS.has_feature("android"):return
	var desired=pointer_mode(app.focused and app.get_window().has_focus())
	if Input.mouse_mode==desired:return
	if desired==Input.MOUSE_MODE_CAPTURED:
		# Match a possible Windows recenter to the pointer position before
		# capture. Ordinary movements within the same frame are still real.
		var port:Viewport=app.get_viewport()
		warp_expected=port.get_visible_rect().get_center()-port.get_mouse_position()
		ignore_motion_frame=app.frame
	else:ignore_motion_frame=-1
	Input.mouse_mode=desired

func toggle_pointer():
	drag=0
	free_look=not free_look
	if app.ui:
		app.ui.hot=""
		app.ui.notice("Szabad körülnézés   ·   Jobb kattintás a kurzorhoz" if free_look else "Kurzor   ·   Jobb kattintás a körülnézéshez")
	sync_pointer()

func mouse_angle(delta:Vector2)->Vector2:
	# Use physical pixels. Magnified views should allow much smaller corrections.
	var rate=.00245*sensitivity*clampf(tan(deg_to_rad(fov*.5))/tan(deg_to_rad(17.5)),.13,1.22)
	return Vector2(delta.x,-delta.y)*rate

func turn(angle:Vector2):
	yaw=wrapf(yaw+angle.x,-PI,PI)
	pitch=clampf(pitch+angle.y,-1.551,1.551)
	focus=eye+direction()*radius

func look_around(event:InputEventMouseMotion):
	if app.frame==ignore_motion_frame:
		ignore_motion_frame=-1
		if warp_expected.length_squared()>9. and event.relative.distance_squared_to(warp_expected)<2.26:return
	var motion=event.screen_relative
	if motion.is_zero_approx():motion=event.relative
	if motion.is_zero_approx():return
	if (eye_macro or detail_view>=0 or portrait_zoom) and not changed:zoom_left=0.
	changed=true
	focus_tween=0.
	var angle=mouse_angle(motion)
	if app.passage.running:
		app.passage.turn(angle)
	elif app.nest.touring:
		app.nest.turn(angle)
	else:
		turn(angle)
		need_focus=true

func select(number:int):
	tour_focus=-1.
	if app.nest.app:app.nest.leave()
	field_view=-1
	small_portrait=false
	portrait_radius=0.
	portrait_zoom=false
	release()
	auto_focus()
	eye_macro=false
	detail_view=-1
	bloom_view=-1
	index=wrapi(number-1,0,SHOTS.size())+1
	var shot=SHOTS[index-1]
	var offset=Vector3.ZERO
	if index==7:offset=visitors.flower
	if index==10:offset=visitors.resting
	if index==12:offset=visitors.bumble
	eye=shot[0]+offset
	fov=shot[2]
	wanted_fov=fov
	look(shot[1]+offset)
	lens_distance=radius
	zoom_left=0.
	changed=false
	focus_tween=0.
	need_focus=false
	gap=4
	anchor=offset
	anchor_last=Vector3.ZERO
	set_realm(shot[3])
	update_lens(1.)

# Bonus observations share the existing free camera. Releasing the subject
# via mouse, orbit or translation leaves the observer at that exact position.
const BLOOMS=[
	["daisy9",Vector3(1.512,2.053,4.007),Vector3(-.273,.284,.063),25.7,
	"Gyűjtés a margarétán","A sárga középen sok apró csöves virág nyílik. A dolgozó egyikről a másikra lép."],
	["poppy3",Vector3(8.773,8.781,5.607),Vector3(.007,-.235,.183),35.5,
	"A pipacs","A sötét porzókat négy leheletvékony, gyűrött szirom öleli körül."],
	["sage0",Vector3(3.783,-8.664,5.614),Vector3(1.621,-9.699,.239),25.313,
	"Mezei zsálya","A kékeslila, kétajkú virágokon több szinten is megpihenhetnek a beporzók."],
	["",Vector3(25.,21.,69.),Vector3(-48.,9.,41.),35.,
	"A fű között","A szél egymás után hajlítja meg a fűszálakat és a rét magasabb virágait."],
	["dew",Vector3(-3.64,.877,1.548),Vector3(-.041,.264,.063),19.57,
	"Vízgyűjtés","A dolgozó a levélen megült vízcseppből iszik. A család a nagy melegben vízzel is hűti a fészket."],
	["cornflower0",Vector3(3.648,5.61,7.672),Vector3(-.201,.067,.25),26.8,
	"Búzavirág","A hosszú kék tölcsérek a rovarokat csalogatják. A virágport a középen nyíló apró virágok kínálják."],
	["clover0",Vector3(3.717,5.874,2.669),Vector3(.011,.096,-.131),30.1,
	"Réti here","A gömbölyű fejet sok apró, pillangó alakú virág alkotja. A nektár a hosszú cső mélyén rejtőzik."],
	["umbel0",Vector3(3.451,11.541,5.263),Vector3(.421,.035,-.173),32.856,
	"Vadmurok","A nagy ernyőt sok kisebb ernyőcske alkotja. Néha egyetlen sötét virág nyílik a közepén."],
	["buttercup1",Vector3(1.63,3.54,4.62),Vector3(.06,-.03,.04),31.7,
	"Réti boglárka","A sárga szirmok felszíne úgy veri vissza a napfényt, mint egy apró tükör."],
	["syrphid",Vector3(-.143,1.241,2.082),Vector3(-.117,.289,.039),27.14,
	"Zengőlégy a vadmurkon","A potrohán kettős fekete sávok húzódnak. Egyetlen pár szárnyával egy helyben is tud lebegni."],
	["",Vector3(45.,55.,-44.),Vector3(-16.02,42.57,-191.465),21.21,
	"Nyári rét","A virágok fölött könnyű fűbugák hajladoznak a szélben."]]
const WILDFLOWERS=5

func next_bloom(wild:bool=false)->int:
	var lo:=WILDFLOWERS if wild else 0
	var hi:=BLOOMS.size() if wild else WILDFLOWERS
	if bloom_view<lo or bloom_view>=hi-1:return lo
	return bloom_view+1
var bloom_view:=-1

func enter_bloom(number:int):
	var j=wrapi(number,0,BLOOMS.size())
	var photo=BLOOMS[j]
	select(1 if photo[0]=="" else 7)
	bloom_view=j
	anchor=visitors.meadow.get(photo[0],Vector3.ZERO)
	anchor_last=Vector3.ZERO
	eye=anchor+photo[1]
	look(anchor+photo[2])
	fov=photo[3]
	wanted_fov=fov
	lens_distance=radius
	update_lens(1.)

# Follow the worker, including its movement relative to the flower. The
# reference offsets were measured from the 4K photographs in tools/exposures.
# The step lifting the proboscis is deliberately left free of camera jitter.
const STUDIES=[
	[Vector3(1.58,.981,2.1),Vector3(.063,.193,.023),19.5,
	"Virágpor a fejen","A dolgozó szájszervével egyenként keresi fel a margaréta apró csöves virágait."],
	[Vector3(-.352,.684,1.97),Vector3(-.402,.204,.389),18.62,
	"A gyűjtőkosár","A hátsó lábszáron meggörbült hosszú szőrök tartják a virágporcsomót."],
	[Vector3(-.096,2.414,-1.2),Vector3(-.48,.482,-.221),18.79,
	"A szárny erezete","Repüléskor apró kampók kapcsolják a hátulsó szárnyat az elülsőhöz."],
	[Vector3(-1.648,.697,1.181),Vector3(-.037,.198,.545),21.7,
	"A csepp peremén","Figyeld a méh finom szőrökkel borított nyelvét a vízcsepp szélén."]]
var detail_view:=-1
var local_eye:=Vector3.ZERO
var local_target:=Vector3.ZERO
var detail_basis:=Basis.IDENTITY
var detail_scale:=1.

func enter_detail(id:int):
	select(7)
	anchor=Vector3.ZERO
	detail_view=wrapi(id,0,STUDIES.size())
	var data=STUDIES[detail_view]
	fov=data[2]
	wanted_fov=fov
	detail_scale=1.
	if detail_view<3:
		var rest:Transform3D=apiary.harvest.pose(1.82)
		var flower:Vector3=apiary.naturalist_target.target
		var disc=flower+preload("blossom.gd").sway(flower,1.82)
		local_eye=rest.affine_inverse()*(disc+data[0])
		local_target=rest.affine_inverse()*(disc+data[1])
		detail_basis=rest.basis
	else:
		local_eye=data[0]
		local_target=data[1]
	track_detail()
	lens_distance=radius
	update_lens(1.)

func track_detail():
	var mount:Transform3D
	if detail_view==3:
		var dew:Vector3=visitors.meadow.dew
		mount=Transform3D(Basis.IDENTITY,dew+preload("blossom.gd").sway(dew,app.passage.face_clock(camera_time)))
	else:
		mount=apiary.harvest.pose(app.passage.face_clock(camera_time))
	var axis:Vector3=local_eye-local_target
	var centre:Vector3=mount*local_target
	# A touch of pan keeps the background steady during the smaller motions.
	var offset:Vector3=axis if detail_view==3 else (detail_basis*axis).slerp(mount.basis*axis,.61)
	eye=centre+offset*detail_scale
	look(centre)

func enter_eye():
	select(3)
	eye_macro=true
	eye_magnification=1.
	fov=19.25
	wanted_fov=fov
	track_eye()
	lens_distance=radius
	update_lens(1.)

func track_eye():
	var pose=apiary.eye_pose(app.passage.face_clock(camera_time))
	eye=pose*(EYE_OFFSET*eye_magnification)
	look(pose.origin)

func set_realm(next:int):
	realm=next
	colony.set_view(realm!=GARDEN,realm==CUT,gap)
	visitors.visible=realm!=AISLE
	meadow.visible=realm!=AISLE
	if realm==CUT:update_window()

func update_window():
	if visible_frame==gap:return
	visible_frame=gap
	open_boxes[0]=block(-20.67,1.26,-23.11,3.5*(gap-4.)+.076,42.85,23.11)

func opening(p:Vector3)->float:
	# Absolute position (not the direction of gaze or frame time) controls
	# both shutters. One can pause, reverse, or look back out at the meadow.
	if p.x>=3.5*(gap-4.)+.075 and p.x<20.671 and absf(p.z)<23.11 and p.y>=1.408 and p.y<=42.49:return 1.
	if p.x<10. or p.x>114. or absf(p.z)>82. or absf(p.y-22.)>85.:return 0.
	var d=Vector3(maxf(.0,p.x-54.),maxf(.0,absf(p.y-22.)-25.),maxf(.0,absf(p.z)-22.))
	var wide=absf(p.z)-maxf(p.x-27.,0.)*.6
	return (1.-smoothstep(12.,60.,d.length()))*smoothstep(10.,19.5,p.x)*(1.-smoothstep(39.,63.,wide))

func cross_window(p:Vector3):
	# A transition changes controls and focus information, never the pose.
	# In particular, backing through the window keeps the zoom impulse.
	if realm==AISLE:return
	var open=opening(p)
	if realm==GARDEN and open>.9999 and p.x<20.67 and absf(p.z)<23.11 and p.y>1.405 and p.y<42.49:
		index=8
		field_view=-1
		bloom_view=-1
		detail_view=-1
		eye_macro=false
		anchor=Vector3.ZERO
		small_portrait=false
		portrait_radius=0.
		portrait_zoom=false
		set_realm(CUT)
		if app.ui:app.ui.view_changed()
	elif realm==CUT and (open<.972 or p.x>63. or absf(p.z)>28.5 or p.y>45. or p.y<0.):
		# Keep the selected frame displayed as the observer takes a step back.
		realm=GARDEN
		index=1
		if app.ui:app.ui.view_changed()

func slide_gap(direction_int:int):
	if realm==GARDEN:return
	var n=clampi(gap+direction_int,0 if realm==CUT else -1,9)
	if n==gap:return
	auto_focus()
	eye.x+=(n-gap)*3.5
	gap=n
	set_realm(realm)
	changed=true
	focus=eye+direction()*radius
	zoom_left=0.
	focus_tween=0.

func is_garden()->bool:return realm==GARDEN
func is_cut()->bool:return realm==CUT

func bounds(p:Vector3)->Vector3:
	if app.nest.active:return app.nest.bounds(eye,p)
	if realm==AISLE:
		if p.z>=24.96 and p.y<1.23 and absf(p.x)<7.96:
			set_realm(GARDEN)
			index=2
			p.z=maxf(p.z,25.36)
			return p
		p.y=clampf(p.y,.057,42.38)
		if p.z>23.26:
			if p.y<1.205 and absf(p.x)<7.88:
				p.y=minf(p.y,1.184)
			elif eye.z>23.265 and absf(p.x)<7.88:
				p.y=minf(p.y,1.184)
			else:p.z=23.26
		p.z=maxf(-23.207,p.z)
		if p.y<2.018:
			p.x=clampf(p.x,-18.48,18.48)
			if p.z>23.22:p.x=clampf(p.x,-7.84,7.84)
			var closest=clampi(roundi(p.x/3.5)+4,-1,9)
			if closest!=gap:
				gap=closest
				colony.set_view(true,false,gap)
		else:
			var margin=.202
			if absf(p.z)>21.403:
				margin=.218
				if (p.y>19.17 and p.y<24.22) or (p.y>36.02 and p.y<41.02):
					p.z=signf(p.z)*21.39
			p.x=clampf(p.x,colony.gap_x-margin,colony.gap_x+margin)
		return p
	var gate=eye.lerp(p,clampf((eye.z-24.95)/maxf(eye.z-p.z,.0001),0.,1.))
	if p.z<24.95 and eye.z>=24.95 and absf(p.x)<7.92 and p.y>.04 and p.y<1.21 and absf(gate.x)<7.93 and gate.y>.026 and gate.y<1.237:
		gap=roundi(p.x/3.5)+4
		bloom_view=-1
		detail_view=-1
		eye_macro=false
		index=6
		set_realm(AISLE)
		p.z=maxf(p.z,23.44)
		p.y=clampf(p.y,.057,1.17)
		return p
	# Axis-separated sliding with short substeps keeps thin hive walls solid.
	var l=Vector2(p.x,p.z)
	if l.length()>app.prairie.RANGE:
		l=l.normalized()*app.prairie.RANGE
		p.x=l.x
		p.z=l.y
	p.y=minf(p.y,526.)
	if app.nest.intersects(eye,p):return app.nest.bounds(eye,p)
	p.y=maxf(p.y,app.prairie.soil(l)+.28)
	var dr=p-eye
	var steps=clampi(ceili(dr.length()/1.05),1,96)
	if visible_frame!=gap:update_window()
	var current=eye
	var step=dr/steps
	var climb=steering and step.y>.00001 and step.y>absf(step.z)*1.58 and step.y>absf(step.x)*1.58 and not Input.is_key_pressed(KEY_ALT)
	for k in steps:
		# Guide an upward approach past the two handles and the roof lip.
		# Spread the outward motion over the last few centimetres of climb.
		# Never tunnel through the collision boxes or a hive wall.
		if climb and current.z>=25.264 and current.z<27.78 and current.y>=1.32 and current.y<48.21 and absf(current.x)<22.73:
			var top=current.y+step.y
			var shield=smoothstep(29.76,36.56,top)
			if absf(current.x)<6.92:
				shield=maxf(shield,smoothstep(12.96,19.11,top)*(1.-smoothstep(22.,28.,top)))
			if absf(current.x)<2.78 and top<13.:shield=maxf(shield,.351*smoothstep(3.,7.53,top))
			var needed=lerpf(25.265,27.56,shield)
			if shield>.0:
				var guide=current
				guide.z=maxf(current.z,minf(needed-step.z,current.z+step.y*1.1))
				var free=true
				for solid in box_list:
					if solid.has_point(guide):free=false;break
				if free:current=guide
		for axis in 3:
			var u=current
			u[axis]+=step[axis]
			# Test the open aperture also on the first substep crossing its
			# threshold, even if a large wheel impulse started outdoors.
			var window=(current.x>20.65 or realm==CUT or current.y>=1.409) and absf(current.z)<34. and current.y<50. and current.y>0. and current.x> -15. and current.x<67. and opening(current)>.999 and opening(u)>.999
			for rect in (open_boxes if window else box_list):
				if rect.has_point(u):
					u[axis]=current[axis]
					break
			current=u
	if realm==GARDEN and (current.length_squared()>5184. or eye.length_squared()>5184.):
		var slid:Vector3=meadow.coppice.slide(eye,current)
		if not slid.is_equal_approx(current):
			var base:=Vector2(slid.x,slid.z)
			if base.length()>app.prairie.RANGE:
				base=base.normalized()*app.prairie.RANGE
				slid.x=base.x
				slid.z=base.y
			slid.y=maxf(slid.y,app.prairie.soil(base)+.28)
			current=slid
	cross_window(current)
	return current

# A focus pull never changes the orbit centre, lens angle, or camera position.
func auto_focus():
	locked_focus=-1.
	pull_distance=-1.

func focus_readout()->String:
	if locked_focus<0.:return app.word("Automatikus fókusz")
	var amount="%.2f m"%(locked_focus*.01)
	if locked_focus<10.:amount="%.1f mm"%(locked_focus*10.)
	elif locked_focus<100.:amount="%.1f cm"%locked_focus
	return amount if app.graphics.locale=="en" else amount.replace(".",",")

func pull_focus(amount:float):
	if not dof:
		if app.ui:app.ui.notice("A kézi fókuszhoz kapcsold be a mélységélességet a B gombbal.")
		return
	if is_zero_approx(amount):return
	if locked_focus<0.:
		locked_focus=last_focal
		pull_distance=last_focal
	var gain=lerpf(.021,.119,smoothstep(2.,61.,locked_focus))
	locked_focus=clampf(locked_focus*exp(-gain*amount),.09,710.)
	if app.ui:app.ui.notice(app.ui.either("Kézi fókusz   ·   %s      C   Automatikus","Manual focus   ·   %s      C   Autofocus")%focus_readout())

func handle(event:InputEvent):
	if event is InputEventKey:
		var code=event.keycode if event.keycode in MOTION_KEYS else event.physical_keycode
		if code not in MOTION_KEYS:return
		if not event.pressed:
			repeat_until.erase(code)
			return
		if not app.focused or (app.ui and app.ui.panel!=""):return
		if not event.echo:
			repeat_until.erase(code)
			pending[code]=true
		elif not Input.is_key_pressed(code) and not Input.is_physical_key_pressed(code):
			# After focus returns Windows may resume a hold with repeat events
			# only. The engine does not put those back in the polled key set.
			# Require fresh repeats and limit drift if the device disconnects.
			repeat_until[code]=Time.get_ticks_msec()+500
		return
	if event is InputEventMouseButton:
		if event.pressed:
			match event.button_index:
				MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
					var v=event.factor*(1. if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1.)
					if event.shift_pressed and not event.ctrl_pressed:pull_focus(v)
					else:zoom(v,event.ctrl_pressed)
				MOUSE_BUTTON_RIGHT:
					toggle_pointer()
				MOUSE_BUTTON_LEFT,MOUSE_BUTTON_MIDDLE:
					if event.double_click and event.button_index==MOUSE_BUTTON_LEFT:
						release()
						var target=app.get_viewport().get_visible_rect().get_center() if looking() else event.position
						try_focus(target)
						return
					drag=event.button_index
		elif event.button_index==drag:
			drag=0
	elif event is InputEventMouseMotion:
		if drag==0 or (drag==MOUSE_BUTTON_LEFT and realm==AISLE):
			if looking() or drag!=0:look_around(event)
			return
		if eye_macro or detail_view>=0 or portrait_zoom:zoom_left=0.
		changed=true
		focus_tween=0.
		var delta:Vector2=event.relative
		var sz=app.get_viewport().get_visible_rect().size
		var k=2.*tan(deg_to_rad(fov*.5))/maxf(180.,sz.y)
		if drag==MOUSE_BUTTON_MIDDLE:
			var pan=(-camera.global_basis.x*delta.x+camera.global_basis.y*delta.y)*maxf(.42,radius)*k
			eye=bounds(eye+pan)
		elif drag==MOUSE_BUTTON_LEFT and realm!=AISLE:
			var center=eye+direction()*radius
			yaw+=delta.x*clampf(k*3.86,.00155,.00478)
			pitch=clampf(pitch+delta.y*clampf(k*3.86,.00155,.00478),-1.551,1.551)
			var desired=center-direction()*radius
			eye=bounds(desired)
			if eye.distance_to(desired)>.008:
				if eye.distance_to(center)>.20:look(center)
		focus=eye+direction()*radius

func zoom(amount:float,optical:bool):
	# A wheel input changes magnification only. Keep the eye or the windblown
	# flower centred until the observer steers away from it.
	if not changed and portrait_radius>0.:portrait_zoom=true
	elif not eye_macro and detail_view<0 and anchor==Vector3.ZERO:changed=true
	focus_tween=0.
	if optical or realm==AISLE:
		zoom_left=0.
		wanted_fov=clampf(wanted_fov*exp(-amount*.135),6.2,92.)
	else:
		zoom_left=clampf(zoom_left+amount*.182,-2.16,2.16)

func cast(from:Vector3,ray:Vector3,include_animals:=true)->Dictionary:
	if app.nest.active:return app.nest.cast(from,ray)
	var best=2000.
	var center=from+ray*radius
	var size=0.
	if realm!=AISLE:
		var through=opening(from)>.999
		if through:update_window()
		for rect in (open_boxes if through else pick_list):
			var hit=rect.intersects_ray(from,ray)
			if hit is Vector3:
				var dist=from.distance_to(hit)
				if dist<best and dist>.025:
					best=dist
					center=hit
					size=2.86
					if through and absf(hit.x-(3.5*(gap-4.)+.076))<.001 and ray.x<-.001 and absf(hit.z)<22.41 and hit.y>1.42 and hit.y<42.45:
						best=(3.5*(gap-4.)-.466-from.x)/ray.x
						center=from+ray*best
						size=.951
		if ray.y<-.01:
			var d=(-27.6-from.y)/ray.y
			if from.y< -26. or from.length()>165.:
				var lateral=Vector2(from.x,from.z)
				d=.06
				for k in 98:
					var h=from.y+ray.y*d-app.prairie.soil(lateral+Vector2(ray.x,ray.z)*d)
					if h<=.024 or d>890.:break
					d+=maxf(.08,h/(absf(ray.y)+.4))
			if d>0. and d<best:
				best=d
				center=from+ray*d
				size=6.
		var trunk:Dictionary=meadow.coppice.bark_hit(from,from+ray*best)
		if not trunk.is_empty() and trunk.distance>.025 and trunk.distance<best:
			best=trunk.distance
			center=trunk.where
			size=clampf(best*.142,1.35,5.67)
		var hill_hit=app.nest.hillside(from,ray,best)
		if hill_hit<best:
			best=hill_hit
			center=from+ray*best
			size=6.
		for subject in app.prairie.subjects:
			var v:Vector3=subject[0]-from
			var projected=v.dot(ray)
			if projected>.025 and projected<best and (v-ray*projected).length()<subject[1]:
				best=projected
				center=subject[0]
				size=subject[1]
		for place in visitors.meadow:
			var pt:Vector3=visitors.meadow[place]
			pt+=preload("blossom.gd").sway(pt,app.passage.face_clock(camera_time))
			if place=="daisy0":pt.y+=.62
			var to=pt-from
			var d=to.dot(ray)
			if d>0. and d<best and (to-d*ray).length()<2.64:
				center=pt
				best=d
				size=3.67
	else:
		for k in [1,-1]:
			if absf(ray.x)<.001:continue
			var t=(colony.gap_x-k*.466-from.x)/ray.x
			var hit=from+ray*t
			if t>.04 and t<best and absf(hit.z)<22.41 and hit.y<42.5 and hit.y>.96:
				best=t
				center=hit
				size=.951
	if include_animals:
		var min_offset=2.9
		for pos in apiary.focus_targets:
			var delta:Vector3=pos-from
			var t=delta.dot(ray)
			var off=(delta-ray*t).length()
			if t>.04 and t<best+.21 and off<.633 and (off<min_offset or t<best-.39):
				best=t
				min_offset=off
				center=pos
				size=.934
	return {"where":center,"size":size,"distance":best}

func try_focus(pixel:Vector2):
	var ray=camera.project_ray_normal(pixel)
	var aim=cast(eye,ray)
	if aim.size==0.:return
	auto_focus()
	focus_start=eye+direction()*radius
	eye_start=eye
	focus_goal=aim.where
	var distance=clampf((aim.size*.851)/tan(deg_to_rad(fov*.5)),.76,eye.distance_to(focus_goal)*.91)
	if realm==AISLE:
		focus_end=eye
		wanted_fov=minf(42.,wanted_fov*.76)
	else:focus_end=focus_goal+(eye-focus_goal).normalized()*distance
	focus_tween=1.
	zoom_left=0.
	need_focus=false
	changed=true

func key(keycode:int)->float:
	if Input.is_key_pressed(keycode) or Input.is_physical_key_pressed(keycode):return 1.
	if repeat_until.has(keycode):
		if Time.get_ticks_msec()<repeat_until[keycode]:return 1.
		repeat_until.erase(keycode)
	return 0.

func has_direction()->bool:
	if not touch_axis.is_zero_approx() or not pending.is_empty():return true
	for k in MOTION_KEYS:
		if key(k)>0.:return true
	return false

# Distances are centimetres. Keep magnified subjects easy to approach, even
# when the user has just been crossing the meadow at high speed.
func travel_speed(sprint:bool,fine:bool)->float:
	var tunnel=app.nest.speed_limit()
	if app.nest.active or (is_finite(tunnel) and app.nest.near_gate()):
		var pace=tunnel if is_finite(tunnel) else clampf(radius*.73,1.10,4.26)
		return pace*manual_speed*(.173 if fine else (2.96 if sprint else 1.))
	var pace=clampf(radius*.569,1.15,112.)
	if realm==GARDEN:
		pace=clampf(maxf(pace,(eye.length()-56.)*.43),1.7,147.)
		if eye.length()<39.:pace=minf(pace,10.8)
		# A close-up is a lens setting, never a permanent speed limit.
		# Keep short taps precise. Backing away with a sustained keypress
		# gradually leaves macro scale, even if a pupil is still in focus.
		if field_view>=0 and radius<62.:
			var distant=smoothstep(.22,1.36,advance_time)*smoothstep(8.,49.,radius)
			if previous_input.z<-.25 and not fine:distant=maxf(distant,smoothstep(.36,1.86,advance_time))
			pace=lerpf(clampf(radius*.65,2.1,50.),pace,distant if not fine else 0.)
		if changed and not fine and radius>12. and eye.length()>74.:
			pace=maxf(pace,103.*smoothstep(0.35,1.36,advance_time)*smoothstep(12.,69.,radius))
		# A sustained climb in front of the hive is clear of its doorway.
		# Let a vertical take-off from a guard bee reach flight speed too.
		# Keep taps and Alt at their normal inspection scale.
		if changed and not fine and (eye.z>25.264 or eye.y>48.2) and field_view>=0:
			var rise=previous_input.y+sin(pitch)*previous_input.z
			var open_sky=smoothstep(.57,.936,rise)*smoothstep(1.71,5.9,eye.y)
			pace=maxf(pace,118.*open_sky*smoothstep(.41,1.35,advance_time))
		if absf(eye.x)<9. and eye.y<1.54 and eye.y>0. and eye.z<29. and eye.z>22.:pace=minf(pace,3.82)
	elif realm==AISLE:pace=2.81
	else:pace=clampf(pace,.73,25.)
	var boost=AISLE_PACE if realm==AISLE else OUTSIDE_PACE
	pace*=manual_speed*(FINE_PACE if fine else boost)
	if sprint and not fine:pace*=SPRINT
	return minf(pace,815.)

# The OS may deliver a complete press and release between two rendered
# frames. In that case the polled state alone never contains the press.
# Give an unobserved short press a single 60 Hz impulse. Hold and brake
# still integrate at the actual frame rate. Opposite directions cancel.
const MOTION_KEYS=[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_A,KEY_D,KEY_S,KEY_W,KEY_Q,KEY_E]
var pending:Dictionary={}
var repeat_until:Dictionary={}

func poll(k:int,latched:bool)->float:
	return 1. if latched and pending.has(k) else key(k)

func axes(latched:bool)->Vector3:
	var x=poll(KEY_D,latched)-poll(KEY_A,latched)+poll(KEY_RIGHT,latched)-poll(KEY_LEFT,latched)
	var y=poll(KEY_E,latched)-poll(KEY_Q,latched)
	var z=poll(KEY_W,latched)-poll(KEY_S,latched)+poll(KEY_UP,latched)-poll(KEY_DOWN,latched)
	return (Vector3(x,y,z)+touch_axis).limit_length(1.)

func step_controls(dt:float,axis:Vector3):
	var forward=direction()
	var x=axis.x
	var y=axis.y
	var z=axis.z
	var right=Vector3(cos(yaw),0.,sin(yaw))
	var keys=Vector3(x,y,z).normalized()
	steering=not keys.is_zero_approx()
	if not steering or keys.dot(previous_input)<.25:advance_time=0.
	previous_input=keys
	if steering:advance_time=minf(5.,advance_time+dt)
	if realm==GARDEN and not app.nest.active and z*forward.y<-.01 and eye.y<app.prairie.soil(Vector2(eye.x,eye.z))+.39:
		# Slide along the ground even when looking straight down at an insect.
		forward=Vector3(sin(yaw),0.,-cos(yaw))
	var input=forward*z+right*x+UP*y
	if input.length_squared()>.0:
		changed=true
		focus_tween=0.
		zoom_left=0.
		need_focus=true
	var speed=travel_speed(Input.is_key_pressed(KEY_SHIFT),Input.is_key_pressed(KEY_ALT))
	if not Input.is_key_pressed(KEY_ALT) and is_zero_approx(x) and is_zero_approx(y) and not is_zero_approx(z):
		input=app.nest.guided(input.normalized())
	var goal=input.normalized()*speed*minf(1.,axis.length())
	# Analytic integration keeps acceleration and braking consistent across frame rates.
	var response=22. if not input.is_zero_approx() else 34.
	var weight=1.-exp(-dt*response)
	velocity=velocity.limit_length(speed)
	var shift=goal*dt+(velocity-goal)*(weight/response)
	velocity=velocity.lerp(goal,weight)
	if not shift.is_zero_approx():
		eye=bounds(eye+shift)
	if input.is_zero_approx() and velocity.length()<.006:velocity=Vector3.ZERO

func tick(dt:float,allow:bool):
	if not allow:
		pending.clear()
		repeat_until.clear()
	if allow:
		var live=axes(false)
		var pulse=axes(true) if not pending.is_empty() else live
		pending.clear()
		if pulse!=live:
			var short=minf(dt,1./60.)
			step_controls(short,pulse)
			if dt>short:step_controls(dt-short,live)
		else:step_controls(dt,live)
		if key(KEY_EQUAL)+key(KEY_KP_ADD)>0:zoom(dt*5.2,Input.is_key_pressed(KEY_CTRL))
		if key(KEY_MINUS)+key(KEY_KP_SUBTRACT)>0:zoom(-dt*5.2,Input.is_key_pressed(KEY_CTRL))
	if eye_macro and not changed:track_eye()
	if detail_view>=0 and not changed:track_detail()
	if not changed and field_view>=app.prairie.fauna.first and field_view>=0 and field_view<app.prairie.herb_first:
		app.prairie.fauna.follow(self)
	elif not changed and app.prairie.insects.has(field_view):
		app.prairie.insects.align(self)
	elif not changed and field_view in [0,1]:
		app.prairie.follow_small(self)
	elif not changed and anchor!=Vector3.ZERO:
		var off=preload("blossom.gd").sway(anchor,app.passage.face_clock(camera_time))
		if index==12:off+=visitors.bumble_offset(0,app.passage.face_clock(camera_time)*.74)
		eye+=off-anchor_last
		anchor_last=off
	if focus_tween>0.:
		focus_tween=maxf(0.,focus_tween-dt*1.93)
		var w=smoothstep(.0,1.,1.-focus_tween)
		eye=bounds(eye_start.lerp(focus_end,w))
		look(focus_start.lerp(focus_goal,w))
	elif absf(zoom_left)>.0005:
		var chunk=zoom_left*(1.-exp(-dt*14.))
		zoom_left-=chunk
		if portrait_zoom and not changed and absf(zoom_left)<.0005:
			chunk+=zoom_left
			zoom_left=0.
		var far_limit=app.prairie.RANGE*2.35 if realm!=AISLE and not app.nest.active else 470.
		var micro_insect=portrait_zoom and not changed and app.prairie.insects.has(field_view)
		var wish=clampf(radius*exp(-chunk),.084 if micro_insect else .22,far_limit)
		if portrait_zoom and not changed:wish=maxf(wish,app.prairie.insects.minimum(field_view) if app.prairie.insects.has(field_view) else portrait_radius*.027)
		if eye_macro and not changed:
			wish=clampf(wish,.337,4.963)
			eye_magnification=wish/EYE_OFFSET.length()
		elif detail_view>=0 and not changed:
			wish=clampf(wish,.269,13.2)
			detail_scale=wish/(local_eye-local_target).length()
		var prev=eye
		eye=bounds(eye+direction()*(radius-wish))
		var moved=(eye-prev).dot(direction())
		if portrait_zoom and not changed:
			# A final subpixel step at a small animal can be less than the
			# world coordinate precision. Never convert that step to lens zoom.
			radius=wish
		else:
			radius=clampf(radius-moved,.21,far_limit)
			if absf(moved)<.00015:
				wanted_fov=clampf(wanted_fov*exp(-chunk),6.2,92.)
	elif need_focus:
		var trace=cast(eye,direction(),false)
		var shaft=direction()
		if eye_macro:
			var delta=apiary.eye_pose(app.passage.face_clock(camera_time)).origin-eye
			var projection=delta.dot(shaft)
			if projection>.133 and (delta-projection*shaft).length()<.173:
				trace.distance=projection
		var settled=true
		var refocus:float=trace.distance
		if realm==GARDEN and not app.nest.active and refocus>=490.:
			# A cast into the sky used to leave a 1–5 cm flower focus indefinitely.
			# Preserve the gentle near range in front of the hive entrance.
			if eye.length()>42. or refocus<1999.:
				refocus=minf(refocus,lerpf(245.,920.,smoothstep(18.,260.,eye.y))) if refocus>=1999. else refocus
			else:refocus=minf(refocus,38.)
		if .06<refocus and refocus<app.prairie.RANGE*2.35:
			var response=5.1 if refocus>radius*3.4 else 12.
			radius=lerpf(radius,refocus,1.-exp(-dt*response))
			settled=absf(radius-refocus)<.008*refocus
		if velocity.length()<.05 and drag==0 and settled:need_focus=false
	fov=lerpf(fov,wanted_fov,1.-exp(-dt*15.))
	focus=eye+direction()*radius
	update_lens(dt)

# A convex aperture in front of the hive is fully blocked when each
# frustum corner hits the front boards or the landing platform. The
# entrance itself opens onto the enclosed bottom board and the back wall.
func over_board(horizontal:float)->bool:
	# Only skip the pasture above the physical landing board, never
	# while the lens can still pass a meadow visitor in front of it.
	if realm!=GARDEN or eye.z<=25.38 or eye.z>33.68 or eye.y<=.03 or eye.y>41.8 or absf(eye.x)>16.75:return false
	var rays=camera.global_basis
	var vertical=tan(deg_to_rad(fov*.5))
	for x in [-1.,1.]:
		for y in [-1.,1.]:
			var ray:Vector3=-rays.z+rays.x*(x*horizontal)+rays.y*(y*vertical)
			if ray.z>=-.05:return false
			var front=eye+ray*((25.245-eye.z)/ray.z)
			if absf(front.x)>17.25 or front.y>41.8:return false
			if front.y<.03:
				if ray.y>=-.008:return false
				var deck=eye-ray*(eye.y/ray.y)
				if deck.z>33.68 or absf(deck.x)>17.25:return false
	return true

var shaded_by_frame:=false
var framed_window:=false

func through_east_window(horizontal:float)->bool:
	# Seeing the hive through all four corners says nothing about the
	# space between the camera and its wall. In particular a bumblebee
	# portrait can have a comb filling the entire background. Cull only
	# once the lens is at the window, inside the clear reveal.
	if not colony.section or eye.x>21.12 or eye.x<20.:return false
	if absf(eye.z)>23.08 or eye.y<1.46 or eye.y>42.13:return false
	var axes=camera.global_basis
	var vertical=tan(deg_to_rad(fov*.5))
	for u in [-1.,1.]:
		for v in [-1.,1.]:
			var ray:Vector3=-axes.z+axes.x*(u*horizontal)+axes.y*(v*vertical)
			if ray.x>=-.04:return false
			var spot=eye+ray*((20.48-eye.x)/ray.x)
			if absf(spot.z)>23.08 or spot.y<1.46 or spot.y>42.13:return false
	return true

func facing_comb(horizontal:float)->bool:
	if not colony.section or eye.x>21.12 or eye.x<colony.gap_x+.044:return false
	# All four corners intersect the *same* opaque wax rectangle. Its
	# convexity guarantees the meadow is not visible anywhere in between.
	var axes=camera.global_basis
	var vertical=tan(deg_to_rad(fov*.5))
	for u in [-1.,1.]:
		for v in [-1.,1.]:
			var ray:Vector3=-axes.z+axes.x*(u*horizontal)+axes.y*(v*vertical)
			if ray.x>=-.033:return false
			var spot=eye+ray*((colony.gap_x-1.6-eye.x)/ray.x)
			if absf(spot.z)>21.69 or spot.y<2.64 or spot.y>41.8:return false
	return true

var tour_focus:=-1.
# A named macro station may still be selected after a finger leaves it.
# Retain the caption if the insect or its eye is in the viewfinder.
func framed_insect()->bool:
	var insects=app.prairie.insects
	if not insects.has(field_view):return false
	if not changed:return true
	var i=field_view-insects.first
	var s=insects.stations[i]
	var pose:Transform3D=insects.frame(i,camera_time)
	var forward=direction()
	var side=Vector3(cos(yaw),0.,sin(yaw))
	var up=side.cross(forward)
	var slope=tan(deg_to_rad(fov*.5))
	var extent=app.get_window().size
	var aspect=float(extent.x)/maxf(1.,extent.y)
	var beyond:float=maxf(1.6,s.aim.distance_to(s.camera)*tan(deg_to_rad(s.angle*.5))*4.2)
	for mark in [pose*s.aim,insects.eye_point(i,camera_time)]:
		var delta:Vector3=mark-eye
		var depth=forward.dot(delta)
		if depth<.003:continue
		var half=depth*slope
		if half>beyond:continue
		if absf(side.dot(delta))<half*aspect*1.1 and absf(up.dot(delta))<half*1.1:return true
	return false

# Native camera blur normally runs after all surfaces. With glass-like
# wings it reads the meadow depth through the membrane and smears the
# veins along with the background. In these close views, soften the
# opaque scene first. Keep the normal path for Compatibility and for
# drivers that fail the off-screen depth/colour test during loading.
var separated_focus:=not OS.has_feature("android")
var wing_plate:MeshInstance3D
const DELICATE=[0,2,3,4,5,6,9,10,11,14,16,17,18]

func make_veil(view:Camera3D)->MeshInstance3D:
	var plate=MeshInstance3D.new()
	plate.name="Macro optical background"
	plate.mesh=QuadMesh.new()
	plate.mesh.size=Vector2(2.,2.)
	plate.material_override=ShaderMaterial.new()
	plate.material_override.shader=load("res://shaders/field_optics.gdshader")
	plate.material_override.render_priority=-124
	plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	plate.position=Vector3(0.,0.,-.61)
	plate.extra_cull_margin=4.
	view.add_child(plate)
	return plate

func use_veil()->bool:
	if not separated_focus or app.graphics.portable_insects or locked_focus>0. or tour_focus>=0.:return false
	if realm!=GARDEN or field_view<0 or app.nest.active or app.nest.at_gate:return false
	return field_view-app.prairie.insects.first in DELICATE and free_aperture<.99

func apply_wing_focus(glass,enable:bool):
	if not enable:
		if wing_plate and wing_plate.visible:
			wing_plate.visible=false
			RenderingServer.global_shader_parameter_set("apis_wing_focus",Vector3.ZERO)
		return
	if not wing_plate:wing_plate=make_veil(camera)
	var shader=wing_plate.material_override
	shader.set_shader_parameter("depth_limits",Vector4(glass.dof_blur_near_distance,glass.dof_blur_near_transition,glass.dof_blur_far_distance,glass.dof_blur_far_transition))
	shader.set_shader_parameter("blur_size",glass.dof_blur_amount*.092)
	# Wings are transparent and are drawn after this optical pass. Taper
	# their contrast only beyond the focused subject. Otherwise the hive's
	# distant bees leave sharp wings on top of a very soft background.
	RenderingServer.global_shader_parameter_set("apis_wing_focus",Vector3(
		glass.dof_blur_far_distance,glass.dof_blur_far_transition,glass.dof_blur_amount))
	wing_plate.visible=true

var free_aperture:=0.

func update_lens(dt:float):
	camera.global_transform=Transform3D(Basis.looking_at(direction(),UP),eye)
	camera.near=clampf(radius*.00115,.004,.094)
	camera.fov=fov
	var dist=radius
	var entry_factor=0.
	if app.nest.active:entry_factor=0.
	elif realm==AISLE:entry_factor=1.
	elif realm==GARDEN and absf(eye.x)<9.7 and eye.z>24.9:
		entry_factor=(1.-smoothstep(24.93,29.,eye.z))*(1.-smoothstep(1.32,2.4,eye.y))
	dist=lerpf(dist,minf(1.67,radius),entry_factor)
	lens_distance=lerpf(lens_distance,dist,1.-exp(-dt*14.))
	var d=maxf(lens_distance,.12)
	var glass=day.lens
	var automatic_veil=dof and day.depth_supported and use_veil()
	glass.dof_blur_far_enabled=dof and day.depth_supported and not automatic_veil
	glass.dof_blur_near_enabled=glass.dof_blur_far_enabled
	var wide_focus=smoothstep(11.,138.,d)
	var macro=1.-smoothstep(5.5,26.,d)
	day.photo_filter.set_shader_parameter("proximity",macro)
	day.photo_filter.set_shader_parameter("interior",colony.inside_factor)
	day.photo_filter.set_shader_parameter("magnification",1.-smoothstep(.72,2.,d))
	var focal=d
	if not changed and realm==GARDEN:
		if (small_portrait or portrait_radius>0.) and field_view>=0 and locked_focus<0.:
			var face:Vector3=app.prairie.near_eye(field_view,camera_time)
			var depth=(face-eye).dot(direction())
			if depth>.58*d and depth<1.38*d:focal=depth
		if index==3 and not eye_macro:focal*=.94
		if index==12:focal*=.936
		if detail_view==1:focal=maxf(.116,d-.037)
		if bloom_view==0 or detail_view==0:
			# The focus ring can take over without moving the camera.
			var cornea:Vector3=apiary.collecting_eye(app.passage.face_clock(camera_time),eye)
			var plane=(cornea-eye).dot(direction())
			if plane>.146 and plane<d*1.31:focal=plane
	last_focal=focal
	if locked_focus>0. and dof:
		pull_distance=lerpf(pull_distance,locked_focus,1.-exp(-dt*22.))
		focal=pull_distance
	if realm==CUT:
		glass.dof_blur_far_distance=focal*lerpf(1.112,1.048,macro)
		glass.dof_blur_far_transition=focal*lerpf(.85,.396,macro)
		glass.dof_blur_near_distance=focal*lerpf(.885,.939,macro)
		glass.dof_blur_near_transition=focal*lerpf(.56,.488,macro)
		glass.dof_blur_amount=lerpf(.089,.207,macro)
		if index==9 and not changed:
			glass.dof_blur_near_distance=focal*.908
			glass.dof_blur_amount=.167
	else:
		glass.dof_blur_far_distance=focal*lerpf(1.09,1.044,macro)
		glass.dof_blur_far_transition=focal*lerpf(.525,1.59,wide_focus)
		glass.dof_blur_near_distance=focal*lerpf(.753,.928,macro)
		glass.dof_blur_near_transition=focal*lerpf(.439,.71,wide_focus)
		glass.dof_blur_amount=.077 if realm==AISLE else lerpf(.245,.196,wide_focus)
	if changed and realm==GARDEN:glass.dof_blur_amount*=.70
	if not changed and realm==GARDEN:
		# A shorter transition for macro subjects. Leave the eye and the
		# forager's pollen basket sharp at the same time in the worker shot.
		var close=1.-smoothstep(6.7,21.,focal)
		if eye_macro:
			glass.dof_blur_far_distance=focal*1.042
			glass.dof_blur_far_transition=focal*.245
			glass.dof_blur_near_distance=focal*.966
			glass.dof_blur_near_transition=focal*.247
			glass.dof_blur_amount=.351
		elif index in [3,7,10,12]:
			var garden=index==7
			var width=.311 if index==3 else (.285 if bloom_view==4 or detail_view==3 else .244)
			glass.dof_blur_far_distance=focal*(1.027 if not garden else 1.029)
			glass.dof_blur_far_transition=focal*width
			glass.dof_blur_near_distance=focal*(.953 if not garden else .946)
			glass.dof_blur_near_transition=focal*.291
			glass.dof_blur_amount=.336 if index==3 else lerpf(.317,.382,close)
		elif index==2:glass.dof_blur_amount=.317
		elif bloom_view==3:glass.dof_blur_amount=.256
	if realm==GARDEN:glass.dof_blur_amount=lerpf(glass.dof_blur_amount,.04,entry_factor)
	if locked_focus>0. and dof:
		glass.dof_blur_far_distance=focal*1.024
		glass.dof_blur_far_transition=focal*.31
		glass.dof_blur_near_distance=focal*.976
		glass.dof_blur_near_transition=focal*.29
		glass.dof_blur_amount=lerpf(.326,.211,smoothstep(8.,93.,focal))
	if field_view>=0 and locked_focus<0.:
		glass.dof_blur_far_distance=focal*1.092
		glass.dof_blur_far_transition=focal*.55
		glass.dof_blur_near_distance=focal*.811
		glass.dof_blur_near_transition=focal*.39
		glass.dof_blur_amount=.16 if field_view<2 else (.07 if field_view==6 else .215)
		if app.prairie.herb_view(field_view):
			glass.dof_blur_amount=.312
			glass.dof_blur_far_distance=focal*1.084
			glass.dof_blur_far_transition=focal*.441
			glass.dof_blur_near_distance=focal*.874
		elif app.prairie.insects.has(field_view):
			var scale_near=1.-smoothstep(.085,1.431,radius*tan(deg_to_rad(fov*.5)))
			glass.dof_blur_amount=lerpf(.291,.241,scale_near)
			glass.dof_blur_far_distance=focal*lerpf(1.111,1.072,scale_near)
			glass.dof_blur_far_transition=focal*.527
			glass.dof_blur_near_distance=focal*lerpf(.858,.887,scale_near)
			glass.dof_blur_near_transition=focal*.473
			# Keep the plane of a resting wing and its supporting flower sharp.
			# At eye magnification, return smoothly to the narrow focal range.
			var species=field_view-app.prairie.insects.first
			var open_span=radius*tan(deg_to_rad(fov*.5))
			var station=app.prairie.insects.stations[species]
			var width0=maxf(.01,station.camera.distance_to(station.aim)*tan(deg_to_rad(station.angle*.5)))
			var whole=smoothstep(.13,.65,open_span/width0)
			var clear=(species==9 or species==10)
			var flower=species in [0,2,4,5,6,16]
			var other=species in [3,11,14,15,17,18]
			if clear or flower or other:
				var blur=.13 if clear else (.181 if flower else .208)
				glass.dof_blur_amount=lerpf(glass.dof_blur_amount,blur,whole)
				glass.dof_blur_far_distance=lerpf(glass.dof_blur_far_distance,focal*(1.243 if clear else 1.174),whole)
				glass.dof_blur_far_transition=lerpf(glass.dof_blur_far_transition,focal*.843,whole)
				glass.dof_blur_near_distance=lerpf(glass.dof_blur_near_distance,focal*.813,whole)
		elif field_view>=app.prairie.fauna.first or small_portrait:
			# The flower beds remain present behind the animal. A shorter
			# focus transition separates the tips of the hairs from them.
			# Match the living eye used by the photographic aperture.
			var tight=portrait_radius>0. and not changed
			var width=radius*tan(deg_to_rad(fov*.5))
			var engage=smoothstep(.03,1.52,log(maxf(.01,portrait_span/maxf(.0001,width)))) if tight else 0.
			glass.dof_blur_amount=lerpf(.287,.341,engage) if tight else (.133 if changed else .233)
			glass.dof_blur_near_distance=focal*(lerpf(.862,.954,engage) if tight else .798)
			glass.dof_blur_far_distance=focal*(lerpf(1.071,1.036,engage) if tight else 1.114)
			glass.dof_blur_near_transition=focal*(lerpf(.438,.291,engage) if tight else .493)
			glass.dof_blur_far_transition=focal*(lerpf(.379,.229,engage) if tight else .529)
	if tour_focus>=0. and realm==GARDEN and locked_focus<0.:
		# A physical focus pull along a continuous route. The station
		# boundary itself must never change aperture in a single frame.
		var blend=clampf(tour_focus,.0,1.)
		var small=1.-smoothstep(17.,48.,focal)
		glass.dof_blur_amount=lerpf(lerpf(.196,.156,wide_focus),.274-.073*small,blend)
		glass.dof_blur_near_distance=focal*lerpf(.753,.847,blend)
		glass.dof_blur_far_distance=focal*lerpf(1.09,1.076,blend)
		glass.dof_blur_near_transition=focal*lerpf(.663,.42,blend)
		glass.dof_blur_far_transition=focal*lerpf(1.59,.41,blend)
	if app.nest.at_gate and locked_focus<0.:
		glass.dof_blur_amount=.026
		glass.dof_blur_near_distance=focal*.54
		glass.dof_blur_near_transition=focal*.4
		glass.dof_blur_far_distance=focal*1.52
		glass.dof_blur_far_transition=focal*1.17
	# Heading out into the meadow must not keep the thin focus plane of
	# the previous macro. Ease back to a deeper field for free navigation.
	var wander=changed and realm==GARDEN and locked_focus<0. and tour_focus<0. and not app.nest.active and not app.nest.at_gate and not framed_insect()
	if not changed or locked_focus>0. or app.nest.active or tour_focus>=0.:
		free_aperture=0.
	elif dt>0.:
		free_aperture=move_toward(free_aperture,1. if wander else 0.,dt*3.8)
	if free_aperture>0. and realm==GARDEN and not app.nest.at_gate:
		var settle=smoothstep(.0,1.,free_aperture)
		var walk=clampf(smoothstep(3.,48.,focal)+.19*minf(1.,velocity.length()/7.),.0,1.)
		glass.dof_blur_amount=lerpf(glass.dof_blur_amount,lerpf(.109,.033,walk),settle)
		glass.dof_blur_near_distance=lerpf(glass.dof_blur_near_distance,focal*lerpf(.739,.429,walk),settle)
		glass.dof_blur_near_transition=lerpf(glass.dof_blur_near_transition,focal*.684,settle)
		glass.dof_blur_far_distance=lerpf(glass.dof_blur_far_distance,focal*lerpf(1.26,1.67,walk),settle)
		glass.dof_blur_far_transition=lerpf(glass.dof_blur_far_transition,focal*lerpf(1.19,2.38,walk),settle)
	glass.dof_blur_amount*=.625 if app.graphics.profile<2 else .91
	apply_wing_focus(glass,automatic_veil)
	if app.nest.active:
		day.photo_filter.set_shader_parameter("interior",app.nest.depth)
		if locked_focus<0.:
			glass.dof_blur_far_distance=focal*1.092
			glass.dof_blur_far_transition=focal*.47
			glass.dof_blur_near_distance=focal*.87
			glass.dof_blur_near_transition=focal*.415
			glass.dof_blur_amount=lerpf(.113,.050,smoothstep(1.43,6.,focal))
		return
	var exterior=realm!=AISLE or (eye.z>13. and eye.y<4.2)
	meadow.visible=exterior
	# When the timber sides and the landing board fully occlude the meadow,
	# keep the canopy for its dappled shadows but skip the individual grasses.
	var facing=-direction().z
	var gate=realm!=CUT and absf(eye.x)<5.4 and eye.y<1.35 and eye.y>.025 and eye.z<=28.39 and eye.z>12.96
	var h_tan=tan(deg_to_rad(fov*.5))*camera.get_viewport().get_visible_rect().size.aspect()
	var shielded=(gate and facing>sqrt(1.-1./(1.+h_tan*h_tan))+.042) or over_board(h_tan)
	var window=opening(eye) if realm!=AISLE else .0
	if window>.00001:
		update_window()
		if not colony.section or colony.gap!=gap:colony.set_view(true,true,gap)
		colony.reveal(window)
	else:
		if realm==GARDEN and colony.section:gap=4
		var w=1.-smoothstep(20.3,28.42,eye.z)
		if realm==GARDEN:
			w*=(1.-smoothstep(7.82,9.78,absf(eye.x)))*(1.-smoothstep(1.32,2.4,eye.y))*smoothstep(-.4,.03,eye.y)*smoothstep(23.41,24.90,eye.z)
			if w>0.:
				var entry=clampi(roundi(eye.x/3.5)+4,-1,9)
				if not colony.active or colony.section or colony.gap!=entry:colony.set_view(true,false,entry)
			elif colony.active:colony.set_view(false,false,gap)
		if realm==AISLE:
			var facing_exit=smoothstep(-.12,.62,direction().z)*smoothstep(5.,20.,eye.z)*(1.-smoothstep(1.55,3.8,eye.y))
			w*=1.-facing_exit*.631
		colony.transition(w)
	shaded_by_frame=facing_comb(h_tan)
	framed_window=through_east_window(h_tan)
	meadow.pasture.visible=not (shielded or shaded_by_frame or framed_window)
	visitors.visible=exterior and not (shielded or shaded_by_frame or framed_window)
	if colony.active:colony.light_at(focus)
	if colony.section:day.sun.visible=not shaded_by_frame
	var daylight=clampf(d*2.35+40.,68.,565.) if app.graphics.shadows()==3 else clampf(d*1.77+34.,54.,418.)
	day.sun.directional_shadow_max_distance=daylight
	# Keep the subject inside the finest cascade at macro scales.
	var finest=clampf(d*1.453/day.sun.directional_shadow_max_distance,.027,.154)
	if app.graphics.shadows()==3:
		day.sun.directional_shadow_split_1=lerpf(finest,.062,smoothstep(8.7,21.2,d))
	else:
		day.sun.directional_shadow_split_1=lerpf(finest,.208,smoothstep(8.7,71.2,d))
	day.environment.ssao_radius=clampf(d*.012,.26,1.68)
	if realm==CUT:day.environment.ssao_radius=.47
