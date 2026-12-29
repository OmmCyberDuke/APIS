extends Control
# Screen labels are derived from the animated, rendered insects. Scene units
# are centimetres. The field guide and the map use the same integer keys.
const GOLD=Color("#ffd681")
const IVORY=Color("#fffdf4")
const DARK=Color("#10241f")
const EDGE=Color("#c4d2bf")
const MINT=Color("#9be8ce")
const SPECIES_START=22
const MOUND=1
const SOLDIER=41
const RADIUS=514.
const REACH=684.
const CAP=3
var ui
var app
var rig
var field
var atlas
var track:=-1
var pins:={}
var hits:={}
var compass:={}
var seen:=[]
var period:=0.
var steady:=0.
var point_last:=Vector3.INF
var turn_last:=Vector3.ZERO
var view_last:=0.
var interest:=-1
var drawing:=false
var previous_policy:=true
var depth_scale:=1.
var screen_size=Vector2.ZERO

func build(owner):
	ui=owner
	app=ui.app
	rig=app.observer
	field=app.prairie
	atlas=ui.atlas
	name="FieldLabels"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	show_behind_parent=true
	visible=false

func place(i:int)->Vector3:
	if i==0:return Vector3(0.,.71,29.3)
	if i==MOUND or (i==SOLDIER and not app.nest.active):
		return app.nest.ORIGIN+app.nest.Hill.axis(42.)
	if i==SOLDIER:
		var s=field.insects.stations[-1]
		return field.insects.frame(19,rig.camera_time)*s.aim
	if i>=SPECIES_START:
		return field.subjects[field.insects.subject_base+(i-SPECIES_START)*2][0]
	if i==2:return field.fauna.animals[0][0].global_position+Vector3.UP*2.7
	if i in [3,4]:
		var animal:Node3D=field.mouse if i==3 else field.hedgehog
		return animal.global_position+Vector3.UP*(2.06 if i==3 else 4.2)
	return field.guide[atlas.IDS[i]][1]

func named()->int:
	if rig.changed and not app.nest.active:
		# Keep a nearby subject identifiable while the visitor orbits it.
		# Once the animal has left the frame the overlay switches to roaming.
		if rig.field_view>=0:
			var id=atlas.IDS.find(rig.field_view)
			if id>1:
				var line=place(id)-rig.eye
				if line.length()<maxf(13.,rig.portrait_radius*2.7) and line.normalized().dot(rig.direction())>.71:return id
		return -1
	if rig.field_view>=0:return atlas.IDS.find(rig.field_view)
	if app.nest.active:return SOLDIER if app.nest.station==1 else MOUND
	if app.nest.at_gate:return MOUND
	if rig.bloom_view>=0:
		match rig.bloom_view:
			0,4:return 40
			9:return 38
		return -1
	if rig.detail_view>=0 or rig.eye_macro:return 40
	if rig.index in [2,3,4,5,6,9,11]:return 40
	if rig.index==10:return 36
	if rig.index==7:return 37
	if rig.index==12:return 39
	return -1

func set_course(i:int):
	track=i
	pins.clear()
	hits.clear()
	compass.clear()
	period=0.
	if i>=0:
		app.still.discard()
		app.nest.touring=false
		ui.wake(4.5)
	else:ui.wake(2.8)
	ui.hot=""
	ui.queue_redraw()
	queue_redraw()

func escape()->bool:
	if track<0:return false
	set_course(-1)
	return true

func out_of_sight(subject:Vector3,i:int)->bool:
	var v=subject-rig.eye
	var dist=v.length()
	if dist<2.87:return false
	var direction=v/dist
	if app.nest.active:
		# The soldier sits in the first tunnel and should never point
		# through an adjoining underground wall.
		if i!=SOLDIER:return true
		if dist>19.:return true
		for j in range(1,11):
			var a=rig.eye+v*(j*.09)-app.nest.ORIGIN
			if app.nest.space(a)<-.01:return true
		return false
	if i==SOLDIER:return true
	for wall in rig.pick_list:
		var struck=wall.intersects_ray(rig.eye,direction)
		if struck is Vector3:
			var d=rig.eye.distance_to(struck)
			if d>.025 and d+(.74 if i==40 else .19)<dist:return true
	if i!=MOUND and app.nest.intersects(rig.eye,subject):
		var hit=app.nest.hillside(rig.eye,direction,dist)
		if hit+.27<dist:return true
	# Clip terrain crests before accepting low animals or stems.
	if dist>47. and minf(subject.y,rig.eye.y)<2.:
		var steps=clampi(ceili(dist/17.),3,46)
		for j in range(1,steps):
			var pt=rig.eye+v*(float(j)/float(steps))
			if pt.y+.41<field.soil(Vector2(pt.x,pt.z)):return true
	return false

func coords(world:Vector3)->Vector3:
	var d=world-rig.eye
	var pt:Vector3=app.camera.global_basis.transposed()*d
	var factor=depth_scale/maxf(.008,-pt.z)
	return Vector3(size.x*.5+pt.x*factor,size.y*.5-pt.y*factor,-pt.z)

func dist_text(distance:float)->String:
	var value=("%.1f m"%(distance*.01)) if distance>=100. else (("%d cm"%roundi(distance)) if distance>=1. else ("%.1f mm"%(10.*distance)))
	return value if app.graphics.locale=="en" else value.replace(".",",")

func pointer_code(id:String)->int:
	if id.begins_with("note_"):return int(id.get_slice("_",1))
	return -1

func zone(pt:Vector2)->String:
	if not visible or ui.panel!="" or not drawing or ui.concealed:return ""
	for id in hits:
		if hits[id].has_point(pt):return id
	return ""

func register_hover(id:String):
	var i=pointer_code(id)
	if interest!=i:
		interest=i
		queue_redraw()

func allowed()->bool:
	return not ui.concealed and ui.panel=="" and not app.exposing and not app.save_clean and not app.passage.running and not app.nest.touring and not app.still.frozen

func better(a:Array,b:Array)->bool:
	if a[0]==b[0]:return a[1]<b[1]
	return a[0]<b[0]

func survey():
	seen.clear()
	if not app.graphics.markers and track<0:return
	var flight=(rig.is_garden() and not rig.framed_window and not rig.shaded_by_frame)
	var inside=app.nest.active
	if not flight and not inside:return
	var list=[]
	var locked=track>=0
	var labelled=named()
	if not locked and labelled!=-1 and not app.nest.at_gate:
		# The close-up already has a clickable field note beside its title.
		# Keep the middle of the photograph completely free.
		if inside or rig.radius*tan(deg_to_rad(rig.fov*.5))<17.:return
	if close_up() and not locked:return
	var ids=[track] if locked else ([SOLDIER] if inside else range(SPECIES_START,SOLDIER))
	if not locked and not inside:ids.append(MOUND)
	for i in ids:
		if i==labelled and not locked and not rig.changed:continue
		var point:Vector3=place(i)
		var d=rig.eye.distance_to(point)
		var retained=pins.has(i)
		var reach=REACH if i==MOUND else RADIUS
		if not locked and d>reach*(1.09 if retained else 1.):continue
		var projected=coords(point)
		if projected.z<=.01:continue
		var px=Vector2(projected.x,projected.y)
		var visible_rect=Rect2(64.,155.,size.x-128.,size.y-371.)
		if not visible_rect.has_point(px):continue
		if out_of_sight(point,i if i!=SOLDIER or inside else MOUND):continue
		var radius_px=depth_scale*(1.25 if i!=MOUND else 4.)/projected.z
		if radius_px>221. and not locked and labelled==i:continue
		if not locked and d>49. and rig.last_focal<9. and rig.last_focal>0. and rig.fov<39.:continue
		var weight=d*.54+px.distance_to(size*.5)*.198
		if retained:weight*=.735
		if i==interest:weight-=450.
		list.append([weight,i,px,d,radius_px])
	if list.size()>1:list.sort_custom(better)
	var boxes=[]
	var safe:Rect2=ui.limits if ui.limits.has_area() else Rect2(Vector2.ZERO,size)
	for rec in list:
		var i:int=rec[1]
		var point:Vector2=rec[2]
		var blocked=false
		for prev in seen:
			if point.distance_to(pins[prev].spot)<87.:blocked=true
		if blocked:continue
		var label=app.word(atlas.NAMES[i])
		var width=ceilf(ui.bold.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)+69.
		var rect=Rect2()
		var old=pins.get(i,{})
		if i==interest and not old.is_empty() and old.area.get_center().distance_to(point)<327.:
			rect=old.area
		else:
			var side=1. if point.x<size.x*.5 else -1.
			if not old.is_empty():side=signf(old.area.get_center().x-old.spot.x)
			var radius=clampf(rec[4],6.,185.)
			var offset=Vector2(36.+radius*.57,45.+radius*.46)
			for k in 6:
				var xsign:float=side if k%2==0 else -side
				var ysign=-1. if k<2 else 1.
				var start=point+offset*Vector2(xsign,ysign)
				if k>=4:start=point+Vector2(xsign*59.,-150.)
				var xy=start-Vector2(width if xsign<0 else 0.,21.5)
				var trial=Rect2(xy.round(),Vector2(width,43.))
				if trial.position.x<safe.position.x+7. or trial.position.y<safe.position.y+110. or trial.end.x>safe.end.x-7. or trial.end.y>safe.end.y-207.:continue
				var clear=true
				for other in boxes:
					if trial.grow(11.).intersects(other):clear=false;break
				if clear:
					rect=trial
					break
		if rect.size.x<=0:continue
		boxes.append(rect)
		seen.append(i)
		var status={"area":rect,"spot":point,"name":label,"opacity":float(old.get("opacity",.0)),"near":rec[4]>156.}
		pins[i]=status
		if seen.size()>=CAP:break

func close_up()->bool:
	# With no bookmark selected, a field of view only a few cm wide is
	# still a macro photograph. Reject remote insects far beyond focus.
	return rig.realm==rig.AISLE or rig.realm==rig.CUT or (rig.last_focal<9. and rig.fov<38. and rig.last_focal>0. and not rig.changed)

func compass_update():
	compass.clear()
	if track<0:return
	var target=place(track)
	var local:Vector3=app.camera.global_basis.transposed()*(target-rig.eye)
	var distance=local.length()
	# Horizontal and vertical angular errors remain meaningful behind the viewer.
	var x=atan2(local.x,-local.z)
	var y=atan2(-local.y,Vector2(local.x,local.z).length())
	var aim=Vector2(x,y)
	var fixed=aim.length()<.046 or distance<.15
	var caption=app.word(atlas.NAMES[track])
	if track==SOLDIER and not app.nest.active:caption=ui.either("A termeszvár bejárata","Mound entrance")
	var dist=dist_text(distance)
	var width=ceilf(ui.bold.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x)+216.
	var box=Rect2(roundf((size.x-width)*.5),ui.limits.position.y+97. if size.x<1440. else ui.limits.position.y+13.,width,58.)
	compass={"area":box,"caption":caption,"distance":dist,"aim":aim.normalized(),"centered":fixed}
	hits["stop_course"]=Rect2(box.end-Vector2(57.,58.),Vector2(57.,58.))
	hits["note_"+str(track)+"_pin"]=Rect2(box.position,box.size-Vector2(57.,0.))

func refresh(dt:float):
	if not allowed() or (track<0 and not app.graphics.markers):
		if drawing:
			steady=.0
			drawing=false
			visible=false
			pins.clear()
			hits.clear()
			period=0.
		return
	drawing=true
	var reopened=previous_policy!=app.graphics.markers
	previous_policy=app.graphics.markers
	period-=dt
	depth_scale=size.y*.5/tan(deg_to_rad(maxf(rig.fov,1.)*.5))
	var now=rig.direction()
	var different=rig.eye.distance_squared_to(point_last)>.14 or turn_last.dot(now)<.999987 or absf(rig.fov-view_last)>.041 or screen_size!=size or reopened
	if different or track>=0 or not rig.free_look or ui.idle<.2 or not app.focused:
		steady=.0
	else:steady+=dt
	self_modulate.a=1.-smoothstep(6.6,7.53,steady)
	if self_modulate.a<.004:
		visible=false
		hits.clear()
		return
	if period<=.0 or different:
		if different and (screen_size!=size or turn_last.dot(now)<.825 or rig.eye.distance_squared_to(point_last)>324.):
			pins.clear()
		period=.066
		screen_size=size
		turn_last=now
		view_last=rig.fov
		point_last=rig.eye
		survey()
	hits.clear()
	compass_update()
	for i in pins.keys():
		var rec=pins[i]
		var live=i in seen
		if live:
			rec.opacity=minf(1.,rec.opacity+dt*6.35)
			if rec.opacity>.28:hits["note_"+str(i)]=rec.area.grow_individual(8.,13.,8.,13.)
		else:
			rec.opacity-=dt*7.7
			if rec.opacity<=0.:pins.erase(i)
	visible=not (pins.is_empty() and compass.is_empty())
	if visible:queue_redraw()

func panel(rect:Rect2,r:int,tone:Color,border:Color):
	var style=StyleBoxFlat.new()
	style.bg_color=tone
	style.set_corner_radius_all(r)
	style.set_border_width_all(1)
	style.border_color=border
	style.anti_aliasing=true
	draw_style_box(style,rect)
func write(text:String,pos:Vector2,px:int,c:Color,head:=true):
	draw_string(ui.bold if head else ui.common,pos.round(),text,HORIZONTAL_ALIGNMENT_LEFT,-1.,px,c)
func draw_badge(i:int):
	var tag=pins[i]
	var p:Vector2=tag.spot
	var box:Rect2=tag.area
	var alpha:float=tag.opacity
	var high=i==interest or i==track
	var color=MINT if i==track else GOLD
	var center=box.get_center()
	var joint=center+Vector2(-1. if center.x>p.x else 1.,.0)*(box.size.x*.5-6.)
	if not tag.near:
		draw_line(p,joint,Color(DARK,alpha*.67),3.7,true)
		draw_line(p,joint,Color(color,alpha*.91),1.51,true)
		draw_circle(p,7.4,Color(DARK,alpha*.85),true,-1.,true)
		draw_circle(p,4.2,Color(color,alpha),true,-1.,true)
	var ink=Color(DARK if high else IVORY,alpha)
	panel(box,22,Color(color if high else DARK,alpha*(.98 if high else .894)),Color(color,alpha*.75))
	write(tag.name,box.position+Vector2(17.,28.),18,ink)
	var at=box.position+Vector2(box.size.x-25.,21.5)
	draw_arc(at,10.43,0.,TAU,32,Color(DARK if high else color,alpha),1.64,true)
	draw_circle(at+Vector2(.0,-4.5),1.35,Color(DARK if high else color,alpha),true,-1.,true)
	draw_line(at-Vector2(.0,1.3),at+Vector2(.0,5.),Color(DARK if high else color,alpha),2.,true)

func _draw():
	for i in pins:draw_badge(i)
	if compass.is_empty():return
	var box:Rect2=compass.area
	var b=box.position
	panel(box,29,Color(DARK,.946),Color(MINT,.664))
	var at=b+Vector2(32.,29.)
	draw_circle(at,18.,Color(MINT,.15),true,-1.,true)
	if compass.centered:
		draw_circle(at,5.3,MINT,true,-1.,true)
		draw_arc(at,11.,.0,TAU,32,MINT,1.66,true)
	else:
		var arm:Vector2=compass.aim
		var point=at+arm*12.
		var back=at-arm*10.
		var glyph=PackedVector2Array([point,back+arm.orthogonal()*7.,at-arm*4.,back-arm.orthogonal()*7.])
		draw_colored_polygon(glyph,MINT)
	write(compass.caption,b+Vector2(64.,36.),20,IVORY)
	write(compass.distance,b+Vector2(box.size.x-134.,36.),18,MINT)
	var cross=b+Vector2(box.size.x-28.,29.)
	var c=GOLD if ui.hot=="stop_course" else IVORY
	draw_line(cross-Vector2(6.6,6.6),cross+Vector2(6.6,6.6),c,2.,true)
	draw_line(cross-Vector2(-6.6,6.6),cross+Vector2(-6.6,6.6),c,2.,true)
