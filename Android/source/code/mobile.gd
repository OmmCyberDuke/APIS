extends "res://code/overlay.gd"

# Phone and tablet edition. Each pointer owns one gesture until release.
const MOSS=Color("#142620")
const MINT=Color("#b1ddc2")
const GLASS=Color(.037,.087,.067,.83)
const EDGE=Color(.84,.9,.81,.19)
const PLATE=Color(.039,.088,.07,.967)
const ACTIVE=Color(.96,.77,.38,.158)
const ICON_INK=Color("#22372b")
const DEAD=.105
const LEGAL=["Forrasok.txt","licenses/Godot-LICENSE.txt","licenses/Godot-COPYRIGHT.txt","licenses/Lora-OFL.txt","licenses/Manrope-OFL.txt"]
var fingers:Dictionary={}
var base:=Vector2.ZERO
var stick:=Vector2.ZERO
var offset:=Vector2.ZERO
var limits:=Rect2()
var sheet:=Rect2()
var deck:=Rect2()
var choice:Dictionary={}
var origin:=""
var category:=0
var leaf:=0
var options_tab:=0
var article:=-1
var paper:=[]
var scroll:=0.
var endscroll:=0.
var viewport_paper:=Rect2()
var point_id:=0
var pages_map:=0
var compass_points:Dictionary={}
var map_sheet:=Rect2()
var map_zoom:=1.
var map_focus:=Vector2.ZERO
var map_span:=1.
var last_stamp:=-1000
var last_point:=Vector2.ZERO
var showing_tour:=false
var first_hint:=true
var revision:=""
var marker:=-1
var cached_title:=""
var safari:=false
var guide_marks:={}
var safe_changed:=0
var back_msec:=-1000

func build(main):
	super.build(main)
	revision=ProjectSettings.get_setting("application/config/version","")
	for entries in book.items:
		for entry in entries:guide_marks[entry.id]=entry
	first_hint=not app.settings.get_value("interface","introduced",false)
	layout_changed()
	if first_hint and not app.is_qa:
		tip=either("Húzd a képet a körülnézéshez. Két ujjal nagyíthatsz.","Drag to look around. Pinch to zoom.")
		tip_left=6.75
		app.settings.set_value("interface","introduced",true)
		app.store_options()
	# The frame counter is drawn at display resolution, separate from the 3D view.
	fps_tag.add_theme_font_size_override("font_size",19)

func layout_changed():
	safe_changed=3
	zones.clear()
	queue_redraw()

func safe_area()->Rect2:
	var visible_rect=Rect2(Vector2.ZERO,size)
	if OS.has_feature("android"):
		var bounds=DisplayServer.get_display_safe_area()
		var win=Vector2(get_window().size)
		if win.x>0. and win.y>0. and bounds.has_area():
			var ratio=size/win
			var cut=Rect2(Vector2(bounds.position)*ratio,Vector2(bounds.size)*ratio)
			if cut.size.x>size.x*.62 and cut.size.y>size.y*.65:
				visible_rect=visible_rect.intersection(cut)
	if app.graphics.ultra_phone and size.x>size.y:
		# Protect both orientations also during the first Android inset callback.
		visible_rect=visible_rect.intersection(Rect2(54.,0.,size.x-108.,size.y))
	return visible_rect.grow_individual(-23.,-17.,-23.,-19.)

func is_touring()->bool:
	return app.passage.running or app.nest.touring

func stop_tour(stay:=true):
	if app.passage.running:app.passage.halt(stay)
	if app.nest.touring:app.nest.touring=false
	showing_tour=false
	wake(5.5)

func play():
	if is_touring():
		stop_tour()
		return
	cancel_touches()
	finder.set_course(-1)
	if panel!="":set_panel("")
	if app.nest.active or app.nest.near_gate():app.travel()
	else:app.passage.through_meadow()
	wake(2.6)

func view_changed(first:=false):
	cancel_touches()
	super.view_changed(first)
	concealed=false
	current_gap=rig.gap
	marker=-1
	cached_title=""
	last_stamp=-1000
	first_hint=false

func set_panel(name:String):
	cancel_touches()
	last_stamp=-1000
	if name=="atlas" and panel!="subject":
		point_id=maxi(0,finder.named())
		pages_map=map_page(point_id)
		map_zoom=1.
		map_focus=Vector2.ZERO
	if name=="display" and panel!="display":options_tab=0
	if name=="views" and panel=="":
		var selected=now_id()
		for c in book.items.size():
			var items=book.items[c]
			for i in items.size():
				if items[i].id==selected:
					category=c
					leaf=int(i/6.)
					break
	super.set_panel(name)
	shade.visible=false
	tip_left=0.
	self_modulate.a=1.
	if name!="":fps_tag.hide()
	if name=="":wake(5.85)
	hot=""
	zones.clear()
	queue_redraw()

func system_back():
	# Some phones report both the native Back notification and a key event.
	var at=Time.get_ticks_msec()
	if at-back_msec<260:return
	back_msec=at
	back()

func back():
	if panel=="article":set_panel("credits")
	elif panel=="credits":set_panel("display");options_tab=2
	elif panel=="help":set_panel("display");options_tab=2
	elif panel=="subject":set_panel(origin)
	elif panel!="":set_panel("")
	elif concealed or alpha<.12:visible_hud()
	elif is_touring():stop_tour()
	elif finder.track>=0:finder.set_course(-1)
	elif rig.index!=1 or rig.changed or app.nest.active or app.nest.at_gate or rig.field_view>=0 or rig.bloom_view>=0 or rig.detail_view>=0 or rig.eye_macro:home()
	else:set_panel("exit")

func home():
	stop_tour(false)
	finder.set_course(-1)
	app.change_view(1)
	wake(6.)

func visible_hud():
	alpha=1.
	concealed=false
	self_modulate.a=1.
	wake(5.75)

func refresh(dt:float):
	if safe_changed>0:
		safe_changed-=1
		queue_redraw()
	var old=tip_left
	tip_left=maxf(0.,tip_left-dt)
	if old>0. and tip_left==0.:queue_redraw()
	var travelling=is_touring()
	var named=finder.named()
	var title_now=now_id()
	if rig.index!=current_view or current_gap!=rig.gap or marker!=named or title_now!=cached_title or travelling!=showing_tour:
		current_view=rig.index
		current_gap=rig.gap
		marker=named
		cached_title=title_now
		showing_tour=travelling
		queue_redraw()
	if panel!="" or not fingers.is_empty() or app.is_qa:idle=0.
	else:idle+=dt
	var target=0. if concealed else (1. if panel!="" or tip_left>0. else 1.-smoothstep(delay,delay+.56,idle))
	alpha=move_toward(alpha,target,dt*4.85)
	self_modulate.a=alpha
	finder.refresh(dt)
	finder.modulate.a=alpha
	fps_tag.visible=show_fps and not concealed and panel=="" and not app.save_clean
	if fps_tag.visible and app.frame>3 and app.focused:
		var reading=meter.tick(Time.get_ticks_usec(),rig.eye,rig.has_direction())
		if reading!="":
			if app.graphics.locale=="en":reading=reading.replace(",",".").replace(" ms szünet"," ms gap")
			fps_tag.text=reading
			fps_tag.reset_size()
	elif meter.last_us!=0:reset_meter()

func now_id()->String:
	if rig.changed and rig.is_garden() and not rig.framed_insect():
		if app.nest.active:return "tunnel_"+str(clampi(app.nest.station,0,app.nest.VIEWS.size()-1))
		if app.nest.at_gate:return "gate"
		return "meadow"
	if rig.field_view>=0:
		var i=atlas.IDS.find(rig.field_view)
		if i>=2:return "field_"+str(i)
	if app.nest.active:return "tunnel_"+str(clampi(app.nest.station,0,app.nest.VIEWS.size()-1))
	if app.nest.at_gate:return "gate"
	if rig.bloom_view>=0:return "bud_"+str(rig.bloom_view)
	if rig.detail_view>=0:return "study_"+str(rig.detail_view)
	if rig.eye_macro:return "lens_eye"
	if rig.changed and rig.is_garden():return "meadow"
	return "view"+str(rig.index)

func item_of(id:String)->Dictionary:
	if guide_marks.has(id):return guide_marks[id]
	if id=="field_0":return guide_marks["view1"]
	if id=="field_1":return guide_marks["gate"]
	return {"id":"view1","title":either("A rét","Meadow"),"text":either("A kaptár, a vadvirágok és a termeszvár egyetlen bejárható tájon találhatók. A térképen útirányt is kérhetsz a megfigyeléshez.","The hive, wildflowers and termite mound share one continuous landscape. Choose a destination on the map for directions."),"species":-1,"pic":book.art.meadow}

func open_item(id:String):
	choice=item_of(id)
	origin=panel
	set_panel("subject")

func visit(id:String):
	stop_tour(false)
	finder.set_course(-1)
	set_panel("")
	if id.begins_with("view"):app.change_view(int(id.substr(4)))
	elif id=="field_0":app.change_view(1)
	elif id=="field_1":app.nest.approach()
	else:book.activate(id)
	wake(4.5)

func cancel_touches():
	fingers.clear()
	stick=Vector2.ZERO
	offset=Vector2.ZERO
	hot=""
	slider=""
	last_stamp=-1000
	if rig:rig.release()
	queue_redraw()

func zone(p:Vector2)->String:
	var keys=zones.keys()
	keys.reverse()
	for k in keys:
		if zones[k].has_point(p):return k
	if panel!="":return ""
	var hit=finder.zone(p)
	if hit!="":return hit
	if not showing_tour and p.distance_to(base)<122.:return "joystick"
	return ""

func sync_axes():
	var lift=0.
	for finger in fingers.values():
		if finger.role=="up" and not finger.cancel:lift+=1.
		if finger.role=="down" and not finger.cancel:lift-=1.
	rig.touch_axis=Vector3(stick.x,lift,-stick.y).limit_length(1.)
	queue_redraw()

func move_stick(p:Vector2):
	offset=(p-base).limit_length(70.)
	var strength=clampf((offset.length()/70.-DEAD)/(1.-DEAD),0.,1.)
	stick=offset.normalized()*pow(strength,1.3)
	if absf(stick.x)<.083:stick.x=0.
	if absf(stick.y)<.083:stick.y=0.
	sync_axes()

func look_pair(idx:int)->int:
	for k in fingers:
		if k!=idx and fingers[k].role=="look":return k
	return -999

func press(idx:int,p:Vector2,twice:=false):
	if fingers.has(idx):release_touch(idx,p,true)
	var hidden=concealed or alpha<.18
	var who="" if hidden else zone(p)
	if panel=="" and look_pair(idx)!=-999 and who.begins_with("note_"):who=""
	if hidden and not concealed:visible_hud()
	if not hidden:
		wake(5.7 if not showing_tour else 3.)
		if tip_left>0.:tip_left=0.;queue_redraw()
	var role="button"
	if who=="":
		if panel=="":role="look"
		elif panel=="article" and viewport_paper.has_point(p):role="paper"
		elif panel=="atlas" and map_sheet.has_point(p):role="map"
	elif who in ["joystick","up","down"]:role=who
	if role=="joystick":
		for f in fingers.values():
			if f.role=="joystick":return
	fingers[idx]={"start":p,"pt":p,"role":role,"action":who,"moved":false,"cancel":false,"pinched":false,"twice":twice,"hidden":hidden,"time":Time.get_ticks_msec()}
	if role=="look":
		var other=look_pair(idx)
		if other!=-999:
			fingers[idx].pinched=true
			fingers[other].pinched=true
			last_stamp=-1000
	elif role=="joystick":move_stick(p)
	elif role in ["up","down"]:sync_axes()
	elif who!="":
		hot=who
		finder.register_hover(who)
		queue_redraw()

func motion(idx:int,p:Vector2):
	if not fingers.has(idx):return
	var f=fingers[idx]
	var old:Vector2=f.pt
	f.pt=p
	var diff=p-old
	if not f.moved and p.distance_to(f.start)>7.:
		# Use the threshold only to distinguish a tap. Once look starts,
		# count the entire first stroke, even if it arrived in small steps.
		if f.role=="look" and look_pair(idx)==-999:diff=p-f.start
		f.moved=true
	# A marker can move under a finger as the camera turns. Continue a drag
	# through that label instead of reserving the entire gesture for a tap.
	if f.role=="button" and panel=="" and f.action.begins_with("note_") and p.distance_to(f.start)>13.:
		f.role="look"
		f.action=""
		hot=""
		finder.register_hover("")
		diff=p-f.start
	match f.role:
		"joystick":move_stick(p)
		"up","down":
			f.cancel=not zones.get(f.role,Rect2()).grow(29.).has_point(p)
			sync_axes()
		"paper":
			scroll=clampf(scroll-diff.y,0.,endscroll)
			queue_redraw()
		"map":
			if f.moved and map_zoom>1.:
				map_focus-=diff*map_span/maxf(1.,map_sheet.size.x)
				clamp_map()
				queue_redraw()
		"look":
			var other=look_pair(idx)
			if other!=-999:
				var peer:Vector2=fingers[other].pt
				var previous=maxf(25.,old.distance_to(peer))
				var next=maxf(25.,p.distance_to(peer))
				if absf(previous-next)>.05:
					if is_touring():
						var keep=fingers.duplicate(true)
						stop_tour()
						fingers=keep
					rig.zoom(clampf(log(next/previous),-.69,.69)/.135,true)
			elif f.moved and not diff.is_zero_approx():
				var e=InputEventMouseMotion.new()
				e.relative=Vector2(diff.x,-diff.y if app.graphics.invert_look_y else diff.y)*1.14
				rig.look_around(e)
		"button":
			if f.moved and p.distance_to(f.start)>24.:
				hot=""
				queue_redraw()

func release_touch(idx:int,p:Vector2,cancelled:=false):
	if not fingers.has(idx):return
	var f=fingers[idx]
	fingers.erase(idx)
	var dx:Vector2=p-f.start
	hot=""
	finder.register_hover("")
	if f.role=="joystick":
		stick=Vector2.ZERO
		offset=Vector2.ZERO
	sync_axes()
	if cancelled or f.cancel:return
	if f.role=="look":
		var other=look_pair(idx)
		if other!=-999:
			fingers[other].start=fingers[other].pt
			fingers[other].moved=false
			return
		if f.pinched or f.moved or dx.length()>12.:return
		if f.hidden:
			visible_hud()
			return
		var clock=Time.get_ticks_msec()
		if f.twice or (clock-last_stamp<335 and last_point.distance_to(p)<48.) or clock-f.time>440:
			last_stamp=-1000
			if is_touring():stop_tour()
			if app.day.depth_supported:rig.try_focus(p)
		else:
			last_stamp=clock
			last_point=p
	elif f.role=="map" and not f.moved:choose_pin(p)
	elif f.role=="button":
		if panel=="views" and absf(dx.x)>85. and absf(dx.x)>1.5*absf(dx.y):
			paginate(1 if dx.x<0. else -1)
		elif dx.length()<28. and f.action!="" and (zone(p)==f.action or f.action.begins_with("note_")):
			act(f.action)

func handle(event:InputEvent)->bool:
	if event is InputEventScreenTouch:
		# A long press can replay the original DOWN after drag samples.
		# Keep the current finger, its role and all motion already applied.
		# Tap duration is handled on release, including a stationary hold.
		if event.pressed and event.long_press and not event.canceled:return true
		if event.pressed and not event.canceled:press(event.index,event.position,event.double_tap)
		else:release_touch(event.index,event.position,event.canceled)
		return true
	if event is InputEventScreenDrag:
		motion(event.index,event.position)
		return true
	if event is InputEventMouse:
		if event.device==InputEvent.DEVICE_ID_EMULATION:return true
		if event is InputEventMouseButton:
			if event.button_index==MOUSE_BUTTON_LEFT:
				if event.pressed:press(-2,event.position,event.double_click)
				else:release_touch(-2,event.position)
				return true
			if event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
				back()
				return true
			if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and panel=="article":
				scroll=clampf(scroll+(-77. if event.button_index==MOUSE_BUTTON_WHEEL_UP else 77.),0.,endscroll)
				queue_redraw()
		elif event is InputEventMouseMotion and fingers.has(-2):
			motion(-2,event.position)
			return true
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ESCAPE,KEY_BACK]:
			system_back()
			return true
		if event.keycode==KEY_F1:set_panel("help");return true
		if event.keycode==KEY_F2:set_panel("atlas");return true
	return panel!=""

func act(id:String):
	var k=int(id.get_slice("_",1))
	match id:
		"close":set_panel("")
		"back":back()
		"quit":
			if not app.is_qa:
				app.store_options()
				get_tree().quit()
		"home":home()
		"subject":open_item(now_id())
		"hide":
			cancel_touches()
			concealed=true
			tip_left=0.
		"views","atlas","display","help","credits":set_panel(id)
		"tour":play()
		"outside":
			set_panel("")
			app.travel(true)
		"overview":
			stop_tour(false)
			finder.set_course(-1)
			set_panel("")
			app.passage.through_meadow(true)
			wake(2.4)
		"stop_course":finder.set_course(-1)
		"pageprev":paginate(-1)
		"pagenext":paginate(1)
		"leftgap","rightgap":
			rig.slide_gap(1 if id=="rightgap" else -1)
			wake(4.)
		"visit":visit(choice.id)
		"macro":
			var i=int(choice.species)
			if i==40:visit("lens_eye")
			elif i>=22:visit("eye_"+str(i-22))
			else:visit(choice.id)
		"showroute","locate":
			var track=point_id if id=="locate" else choice.species
			stop_tour(false)
			set_panel("")
			if app.nest.active or not rig.is_garden():app.change_view(1)
			finder.set_course(track)
		"mapinfo":open_item("field_"+str(point_id))
		"mapgo":visit("field_"+str(point_id))
		"mapprev","mapnext":
			pages_map=wrapi(pages_map+(1 if id=="mapnext" else -1),0,map_groups().size())
			point_id=map_groups()[pages_map][0]
			map_focus=atlas.points[point_id] if map_zoom>1. else Vector2.ZERO
			clamp_map()
		"plus","minus":
			map_zoom=clampf(map_zoom*(2. if id=="plus" else .5),1.,8.)
			if id=="plus":map_focus=atlas.points[point_id]
			clamp_map()
		_:
			if id.begins_with("note_"):open_item("field_"+str(k))
			elif id.begins_with("section_"):
				category=k
				leaf=0
			elif id.begins_with("go_"):visit(id.substr(3))
			elif id.begins_with("about_"):open_item(id.substr(6))
			elif id.begins_with("tab_"):options_tab=k
			elif id.begins_with("legal_"):open_article(k)
			elif id.begins_with("pick_"):
				point_id=k
				if map_zoom>1.:map_focus=atlas.points[k];clamp_map()
			else:setting(id)
	queue_redraw()

func paginate(delta:int):
	var pages=ceili(book.items[category].size()/6.)
	leaf=wrapi(leaf+delta,0,pages)

func setting(id:String):
	var g=app.graphics
	var target=int(id.get_slice("_",1))
	var dir=1 if id.ends_with("_more") else -1
	match id.get_slice("_",0):
		"quality":
			app.set_quality(target)
			return
		"insects":
			if target not in [0,1] or g.portable_insects==(target==1):return
			g.portable_insects=target==1
			g.setup(app)
		"fpscap":
			g.limit=target
			g.pace(app)
			g.clear_adaptation()
		"resolution":
			var list=g.sizes(app)
			g.resolution=list[wrapi(list.find(g.resolution)+dir,0,list.size())]
			g.clear_adaptation()
			g.apply_scale(app)
		"lang":g.locale="en" if target==1 else "hu"
		"volume":
			app.ambiance.master=clampf(snappedf(app.ambiance.master+dir*.1,.1),0.,1.)
			app.ambiance.muted=app.ambiance.master<=0.
		"mute":app.ambiance.muted=not app.ambiance.muted
		"edges":
			if g.portable_insects:return
			g.edge_aa=not g.edge_aa
			g.setup(app)
		"focus":
			rig.dof=not rig.dof
			rig.auto_focus()
		"fps":
			show_fps=not show_fps
			g.fps=show_fps
			reset_meter()
		"markers":
			g.markers=not g.markers
			if not g.markers:finder.set_course(-1)
		"invert":g.invert_look_y=not g.invert_look_y
		"hand":g.handed=not g.handed
		"speed":rig.manual_speed=clampf(snappedf(rig.manual_speed+dir*.25,.25),.25,4.)
		"sense":rig.sensitivity=clampf(snappedf(rig.sensitivity+dir*.1,.1),.3,3.)
		"lamp":app.colony.lamp_level=clampf(snappedf(app.colony.lamp_level+dir*.1,.1),.1,1.4)
		"defaults":
			app.quality=2 if g.ultra_phone else 1
			g.limit=30
			g.resolution=0 if g.ultra_phone else -1
			g.portable_insects=false
			g.edge_aa=false
			rig.manual_speed=rig.DEFAULT_SPEED
			g.invert_look_y=true
			g.pace(app)
			app.set_quality(app.quality)
			rig.dof=true
		_:return
	app.store_options()

func symbol(id:String,p:Vector2,c:Color,scale_factor:=1.):
	var u=scale_factor
	match id:
		"up","down":
			var d=-1. if id=="up" else 1.
			path(p,[-11,-2*d,0,9*d,11,-2*d],c,3.,u)
			path(p,[0,9*d,0,-12*d],c,3.,u)
		"play":
			draw_colored_polygon(PackedVector2Array([p+Vector2(-7,-11)*u,p+Vector2(11,0)*u,p+Vector2(-7,11)*u]),c)
		"pause":
			for x in [-5.,5.]:box(Rect2(p+Vector2(x-2.45,-10.)*u,Vector2(4.9,20.)*u),c,2)
		"hide":
			path(p,[-14,0,-9,-5,-4,-7,0,-7.7,4,-7,9,-5,14,0,9,5,4,7,0,7.7,-4,7,-9,5,-14,0],c,2.,u)
			draw_arc(p,4.1*u,0.,TAU,32,c,2.,true)
			path(p,[-11,-11,11,11],c,2.4,u)
		"adjust":
			for i in 3:
				var y=(i-1)*8.
				var x=[-5.,6.,-2.][i]
				path(p,[-12,y,x-3.8,y],c,2.,u)
				path(p,[x+3.8,y,12,y],c,2.,u)
				draw_arc(p+Vector2(x,y)*u,3.3*u,0.,TAU,22,c,2.2,true)
		"plus","minus":
			path(p,[-9,0,9,0],c,2.6,u)
			if id=="plus":path(p,[0,-9,0,9],c,2.6,u)
		"target":
			draw_arc(p,9.*u,0.,TAU,32,c,2.4,true)
			for i in 4:
				var ray=Vector2.RIGHT.rotated(PI*.5*i)*u
				draw_line(p+ray*6.,p+ray*13.,c,2.,true)
			draw_circle(p,1.8*u,c)
		"book":
			path(p,[0,-8,-6,-11,-13,-11,-13,8,-6,8,0,11,6,8,13,8,13,-11,6,-11,0,-8,0,11],c,2.08,u)
		"bee":draw_texture_rect(ICON,Rect2(p-Vector2.ONE*21.*u,Vector2.ONE*42.*u),false)
		_:glyph(id,p,c,u)

func tap(id:String,r:Rect2):
	if id=="":return
	zones[id]=r.grow_individual(maxf(2.,(78.-r.size.x)*.5),maxf(2.,(76.-r.size.y)*.5),maxf(2.,(78.-r.size.x)*.5),maxf(2.,(76.-r.size.y)*.5))

func disc(id:String,g:String,p:Vector2,rad:=34.,on:=false):
	var high=on or id==hot or (id=="up" and rig.touch_axis.y>0.) or (id=="down" and rig.touch_axis.y<0.)
	var r=Rect2(p-Vector2.ONE*rad,Vector2.ONE*rad*2.)
	draw_circle(p,rad,GOLD if high else GLASS,true,-1.,true)
	draw_arc(p,rad-.8,0,TAU,60,Color(GOLD,.96) if high else Color(IVORY,.32),1.6,true)
	symbol(g,p,INK if high else IVORY,1.35 if rad>=34. else 1.16)
	tap(id,r)

func pill(id:String,txt:String,r:Rect2,g:="",high:=false,px:=23):
	var active=high or hot==id
	var accent=INK if active else IVORY
	box(r,GOLD if active else (GLASS if panel=="" else SOFT),mini(26,roundi(r.size.y*.42)),Color(IVORY,.18) if not active else Color(GOLD,.4))
	var middle=r.get_center()
	var x=0.
	if g!="":
		var width=minf(bold.get_string_size(app.word(txt),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x,r.size.x-72.)
		symbol(g,middle-Vector2(width*.5+10.,0.),INK if active else GOLD,1.04)
		x=20.
	fit_label(txt,middle.x+x,middle.y+px*.35,r.size.x-30.-x*2.,px,accent,bold,1)
	tap(id,r)

func photo(tex:Texture2D,r:Rect2):
	if not tex or not r.has_area():return
	var dimensions=tex.get_size()
	var crop=r.size/maxf(r.size.x/dimensions.x,r.size.y/dimensions.y)
	draw_texture_rect_region(tex,r,Rect2((dimensions-crop)*.5,crop))

func _draw():
	if not app or not title or size.x<=50. or size.y<=50. or not guide_marks:return
	zones.clear()
	limits=safe_area()
	var bounds=limits.size.min(Vector2(1436.,948.))
	sheet=Rect2((limits.get_center()-bounds*.5).round(),bounds.round())
	deck=sheet.grow_individual(-27.,-100.,-27.,-23.)
	if panel=="":
		draw_walk()
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color(.014,.036,.027,.605))
	if panel=="exit":
		draw_exit()
		return
	if panel=="subject":
		draw_subject()
		return
	box(sheet,PLATE,31,EDGE,2)
	match panel:
		"views":draw_library()
		"display":draw_options()
		"atlas":draw_map()
		"help":draw_instructions()
		"credits":draw_sources()
		"article":draw_article()

func draw_walk():
	var a=limits.position
	var end=limits.end
	var m=limits.get_center()
	fps_tag.position=Vector2(a.x+2,a.y+92)
	var tour=is_touring()
	var item=item_of(now_id())
	var caption=book.label_title(item)
	if tour:caption=either("A termeszvárban","Inside the mound") if app.nest.touring else either("A rét bejárása","Meadow tour")
	var width=clampf(bold.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x+181.,278.,minf(468.,limits.size.x*.37))
	var bar=Rect2(a+Vector2(4,4),Vector2(width,75))
	box(bar,GLASS,29,EDGE,1)
	var p=bar.position+Vector2(37.,37.5)
	symbol("bee",p,IVORY,1.27)
	tap("home",Rect2(bar.position,Vector2(74,75)))
	label("A P I S",p.x+40,p.y-7,16,GOLD,bold)
	fit_label(caption,p.x+40,p.y+22,width-151.,24,IVORY,bold)
	symbol("info",Vector2(bar.end.x-36.,p.y),GOLD,1.16)
	tap("subject",Rect2(bar.position+Vector2(79.,0.),bar.size-Vector2(79.,0.)))
	disc("display","adjust",Vector2(end.x-42.,p.y))
	disc("atlas","atlas",Vector2(end.x-129.,p.y))
	disc("hide","hide",Vector2(end.x-216.,p.y))
	var y=end.y-52.
	var left=app.graphics.handed
	base=Vector2(end.x-132. if left else a.x+132.,end.y-123.)
	if not tour:
		draw_circle(base,98.,Color(.027,.06,.044,.36),true,-1.,true)
		draw_arc(base,97.,0,TAU,84,Color(IVORY,.5),2.2,true)
		for j in 4:
			var d=Vector2.UP.rotated(j*PI*.5)
			var n=d.orthogonal()
			var c=base+d*81.
			draw_polyline(PackedVector2Array([c-d*8.+n*9.,c,c-d*8.-n*9.]),Color(GOLD if j==0 else IVORY,.85),2.86,true)
		var focus=base+offset
		draw_circle(focus,41.,Color(.035,.075,.05,.38),true,-1.,true)
		draw_circle(focus,37.,Color(GOLD,1.) if offset.length()>4. else Color(IVORY,.82),true,-1.,true)
		draw_circle(focus,30.,Color(INK,.25),false,1.7,true)
		var x=a.x+69. if left else end.x-69.
		disc("up","up",Vector2(x,end.y-166.),43.)
		disc("down","down",Vector2(x,end.y-61.),43.)
		var bx=m.x-176.
		pill("views",either("Felfedezés","Explore"),Rect2(bx,y-36.,249.,72.),"views",true,25)
		disc("tour","play",Vector2(bx+311.,y),36.)
		if not rig.is_garden():
			disc("leftgap","prev",Vector2(m.x-90.,a.y+41.),33.)
			disc("rightgap","next",Vector2(m.x+90.,a.y+41.),33.)
			box(Rect2(m.x-48.,a.y+12.,96.,58.),GLASS,24)
			label("%02d"%(rig.gap+2),m.x,a.y+50.,25,GOLD,bold,1)
		elif app.nest.active:
			pill("outside",either("Kijárat","Way out"),Rect2(m.x+204.,y-36.,176.,72.),"next",false)
		elif app.passage.can_continue():
			pill("overview",either("Elölről","Restart"),Rect2(m.x+204.,y-36.,164.,72.))
	else:
		pill("tour",either("Szünet","Pause"),Rect2(m.x-117.,y-36.,234.,72.),"pause",true)
	if tip_left>0.:
		var w=minf(limits.size.x-496.,bold.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+64.)
		var r=Rect2(m.x-w*.5,end.y-184.,w,61.)
		box(r,GLASS,26,EDGE)
		fit_label(tip,m.x,r.position.y+39.,w-30.,22,IVORY,bold,1)

func top_line(txt:String,bread:="",child:=false):
	var p=sheet.position+Vector2(32.,50.)
	if child:
		disc("back","prev",p+Vector2(16,0),31.)
		p.x+=71.
	else:
		symbol("bee",p+Vector2(21.,0.),GOLD,1.22)
		p.x+=64.
	var w=fit_label(txt,p.x,p.y+12.,sheet.size.x-410.,37,IVORY,title)
	if bread!="":fit_label(bread,p.x+w+29.,p.y+8.,sheet.size.x-w-258.,21,MINT,bold)
	disc("close","close",Vector2(sheet.end.x-51.,p.y),32.)
	draw_line(Vector2(sheet.position.x+27.,p.y+38.),Vector2(sheet.end.x-27.,p.y+38.),EDGE,1.3,true)

func draw_library():
	top_line(either("Felfedezés","Explore"))
	var a=deck.position
	var h=deck.size.y
	var side=clampf(deck.size.x*.21,236.,282.)
	var lines=book.SIDES_EN if app.graphics.locale=="en" else book.SIDES_HU
	for i in 6:
		var r=Rect2(a+Vector2(0.,i*h/6.+4.),Vector2(side,h/6.-8.))
		var m=r.get_center()
		var id="section_"+str(i)
		if category==i or id==hot:box(r,ACTIVE,19,Color(GOLD,.47))
		var c=GOLD if category==i else IVORY
		fit_label(lines[i],r.position.x+17.,m.y+8.,side-63.,23,c,bold)
		label(str(book.items[i].size()),r.end.x-17.,m.y+7.,19,GOLD if category==i else Color(MINT,.88),common,2)
		tap(id,r)
	var entries=book.items[category]
	var pages=ceili(entries.size()/6.)
	var bar=sheet.position+Vector2(sheet.size.x-295.,50.)
	if pages>1:
		disc("pageprev","prev",bar,31.)
		label("%d / %d"%[leaf+1,pages],bar.x+77.,bar.y+7.,23,GOLD,bold,1)
		disc("pagenext","next",bar+Vector2(154.,0.),31.)
	pill("overview",either("Körséta","Take a tour"),Rect2(sheet.end.x-555. if pages>1 else sheet.end.x-314.,bar.y-30.,199.,60.),"play",false,21)
	var gap=14.
	var dim=Vector2(floorf((deck.size.x-side-23.-gap*2.)/3.),floorf((h-gap-6.)/2.))
	var start=a+Vector2(side+23.,4.)
	for i in 6:
		var idx=6*leaf+i
		if idx>=entries.size():break
		var rec=entries[idx]
		var at=start+Vector2(i%3,floori(i/3.))*(dim+Vector2.ONE*gap)
		var r=Rect2(at,dim)
		var highlight=hot=="go_"+rec.id or now_id()==rec.id
		box(r,ACTIVE if highlight else SOFT,18,GOLD if highlight else EDGE,2 if highlight else 1)
		var img=Rect2(at+Vector2(4,4),Vector2(dim.x-8.,dim.y-73.))
		photo(rec.pic,img)
		var mid=Vector2(r.end.x-36.,r.end.y-34.)
		fit_label(book.label_title(rec),at.x+15.,mid.y+8.,dim.x-85.,23,IVORY,bold)
		symbol("info",mid,GOLD if hot!="about_"+rec.id else MINT,1.12)
		tap("go_"+rec.id,r)
		tap("about_"+rec.id,Rect2(r.end-Vector2(73.,71.),Vector2(73.,71.)))

func draw_subject():
	var sz=limits.size.min(Vector2(1168.,563.))
	var r=Rect2(limits.get_center()-sz*.5,sz)
	var start=r.position
	var picw=roundf(sz.x*.438)
	var pic=Rect2(start+Vector2(22.,22.),Vector2(picw-23.,sz.y-44.))
	var b=start+Vector2(picw+31.,0.)
	var w=r.end.x-b.x-30.
	var who=int(choice.species)
	box(r,PLATE,31,EDGE,2)
	photo(choice.pic,pic)
	draw_texture_rect(lower,Rect2(pic.position+Vector2(0.,pic.size.y*.61),Vector2(pic.size.x,pic.size.y*.39)),false)
	if origin!="":disc("back","prev",pic.position+Vector2(43.,43.),31.)
	disc("close","close",r.end-Vector2(51.,sz.y-51.),31.)
	var legend=either("MEGFIGYELÉS","OBSERVATION")
	if who>=0:legend=either("FAJLAP","FIELD NOTE")
	label(legend,b.x,b.y+57.,18,GOLD,bold)
	fit_label(book.label_title(choice),b.x,b.y+119.,w-6.,40,IVORY,title)
	var pos=b.y+165.
	if who>=0:
		fit_label(atlas.latin[who],b.x,b.y+160.,w,23,MINT,common)
		pos+=40.
	var route=who>=0 and who!=41
	var eye=who>=22 and not choice.id.begins_with("eye_") and choice.id!="lens_eye"
	var extra=route or eye
	var ys=r.end.y-(180. if extra else 99.)
	paragraph(app.word(choice.text),Vector2(b.x,pos),w-14.,24,31.,IVORY,common,maxi(3,floori((ys-pos+17.)/31.)))
	if extra:
		var bw=(w-12.)*.5 if eye and route else w
		if eye:pill("macro",either("Makró","Macro"),Rect2(b.x,ys,bw,67.),"target")
		if route:pill("showroute",either("Mutasd az irányt","Show directions"),Rect2(b.x+w-bw,ys,bw,67.),"markers",false,21)
	pill("visit",either("Megnézem","Visit"),Rect2(b.x,r.end.y-98.,w,70.),"next",true,24)

func draw_exit():
	var r=Rect2(limits.get_center()-Vector2(294.,137.),Vector2(588.,274.))
	box(r,PLATE,32,EDGE,2)
	label(either("Kilépsz a rétről?","Leave the meadow?"),r.get_center().x,r.position.y+88.,38,IVORY,title,1)
	pill("close",either("Maradok","Stay"),Rect2(r.position+Vector2(26.,157.),Vector2(258.,82.)),"",true)
	pill("quit",either("Kilépés","Exit"),Rect2(r.position+Vector2(304.,157.),Vector2(258.,82.)))

func draw_options():
	var g=app.graphics
	var en=g.locale=="en"
	var header=either("Beállítások","Settings")
	var graphics_api="Vulkan" if app.day.depth_supported else "OpenGL ES"
	top_line(header,("Galaxy S26 Ultra" if g.ultra_phone else "Android")+"    ·    "+revision+"    ·    "+graphics_api)
	var a=deck.position
	var w=deck.size.x
	var tabs=["Display","Controls","Sound & language"] if en else ["Kijelző","Irányítás","Hang és nyelv"]
	for k in 3:
		pill("tab_"+str(k),tabs[k],Rect2(a+Vector2(k*(w+12.)/3.,4.),Vector2((w-24.)/3.,67.)),"",k==options_tab,23)
	var rows=[]
	if options_tab==0:
		var res=g.resolution
		var actual=g.last_resolution
		var rendered="%d × %d"%[actual.x,actual.y]
		var resname=(either("Automatikus","Auto")+"   ·   "+rendered) if res<0 else (either("Natív","Native")+"   ·   "+rendered if res==0 else rendered)
		var profile_names=["Eco","Balanced","High","Ultra"] if en else ["Takarékos","Normál","Magas","Ultra"]
		rows=[
			["quality",either("Grafikai minőség","Graphics quality"),profile_names,app.quality],
			["resolution",either("3D felbontás","3D resolution"),resname],
			["fpscap",either("Képkockakorlát","Frame rate limit"),["30 FPS","40 FPS","60 FPS"],g.LIMITS.find(g.limit)],
			["insects",either("Rovarok megjelenítése","Insect rendering"),["Detailed","Compatible"] if en else ["Részletes","Kompatibilis"],int(g.portable_insects)],
			["focus",either("Mélységélesség","Depth of field"),rig.dof] if app.day.depth_supported else ["edges",either("Élsimítás (2×)","Anti-aliasing (2×)"),g.edge_aa and not g.portable_insects],
			["fps",either("FPS kijelzése","Show frame rate"),show_fps]]
	elif options_tab==1:
		rows=[
			["speed",either("Mozgás sebessége","Movement speed"),"%d %%"%roundi(rig.manual_speed*100.)],
			["sense",either("Körülnézés érzékenysége","Look sensitivity"),"%d %%"%roundi(rig.sensitivity*100.)],
			["invert",either("Fordított függőleges nézet","Invert vertical look"),g.invert_look_y],
			["hand",either("Irányítókar a jobb oldalon","Joystick on the right"),g.handed],
			["markers",either("Fajok jelölése a réten","Field labels"),g.markers],
			["lamp",either("Fény a kaptárban","Hive light"),"%d %%"%roundi(app.colony.lamp_level*100.)]]
	else:
		rows=[
			["lang","Nyelv  /  Language",["Magyar","English"],1 if en else 0],
			["mute",either("A rét hangjai","Meadow sounds"),not app.ambiance.muted],
			["volume",either("Hangerő","Volume"),"%d %%"%roundi(app.ambiance.master*100.)],
			["help",either("Használati útmutató","How to explore"),"link"],
			["credits",either("Források és licencek","Sources and licences"),"link"]]
	var h=(deck.size.y-85.)/float(rows.size())
	for i in rows.size():
		var r=rows[i]
		var kind=r[0]
		var y=a.y+85.+(i+.5)*h
		if i>0:draw_line(Vector2(a.x+10.,y-.5*h),Vector2(a.x+w-10.,y-.5*h),Color(IVORY,.118),1.)
		var label_w=clampf(w*.323,310.,446.)
		fit_label(r[1],a.x+16.,y+8.,label_w-33.,24,IVORY,bold)
		var right=a.x+w-8.
		var length=w-label_w-18.
		if kind=="edges" and g.portable_insects:
			fit_label(either("Kompatibilis módban kikapcsolva","Off in Compatible mode"),right-12.,y+8.,length-36.,21,DIM,common,2)
		elif r[2] is Array:
			var step=(length+10.)/float(r[2].size())
			for j in r[2].size():
				var n=g.LIMITS[j] if kind=="fpscap" else j
				pill(kind+"_"+str(n),r[2][j],Rect2(right-length+step*j,y-30.,step-10.,60.),"",r[3]==j,22)
		elif r[2] is bool:
			var rr=Rect2(right-115.,y-28.,108.,56.)
			box(rr,GOLD if r[2] else Color(.2,.3,.26),28,EDGE)
			var dot=rr.get_center()+Vector2(25. if r[2] else -25.,0.)
			draw_circle(dot,21.,ICON_INK if r[2] else IVORY,true,-1.,true)
			if r[2]:symbol("check",dot,GOLD,.86)
			tap(kind,Rect2(a.x,y-h*.5+4.,w,h-8.))
		elif r[2]=="link":
			symbol("next",Vector2(right-48.,y),GOLD,1.4)
			tap(kind,Rect2(a.x,y-h*.5+4.,w,h-8.))
		else:
			var space=minf(length,564.)
			disc(kind+"_less","minus" if kind!="resolution" else "prev",Vector2(right-space+38.,y),29.)
			fit_label(r[2],right-space*.5,y+8.,space-169.,23,GOLD,bold,1)
			disc(kind+"_more","plus" if kind!="resolution" else "next",Vector2(right-38.,y),29.)

func map_groups()->Array:
	var g=[[0,1,2,3,4]]
	for start in [22,5]:
		var count=atlas.IDS.size() if start==22 else 22
		for i in range(start,count,5):g.append(range(i,mini(i+5,count)))
	return g

func map_page(i:int)->int:
	var groups=map_groups()
	for k in groups.size():
		if i in groups[k]:return k
	return 0

func clamp_map():
	map_span=atlas.CM/map_zoom
	var radius=Vector2.ONE*(atlas.CM-map_span)*.5
	map_focus=map_focus.clamp(-radius,radius)

func marker_at(point:Vector2)->Vector2:
	return map_sheet.get_center()+(point-map_focus)*(map_sheet.size.x/map_span)

func choose_pin(p:Vector2):
	var best=53.
	var mark=-1
	for i in compass_points:
		var distance=p.distance_to(compass_points[i])
		if distance<best:
			best=distance
			mark=i
	if mark>=0:
		if point_id==mark:open_item("field_"+str(mark))
		else:point_id=mark
		queue_redraw()

func draw_map():
	top_line(either("A rét térképe","Meadow map"))
	atlas.live_points()
	clamp_map()
	var a=deck.position
	var side=minf(deck.size.y-6.,deck.size.x*.485)
	map_sheet=Rect2(a+Vector2(0.,3.),Vector2.ONE*side)
	var focus=map_focus/atlas.CM+Vector2.ONE*.5
	var im=atlas.AERIAL
	var src=Rect2((focus-Vector2.ONE*(.5/map_zoom))*im.get_size(),im.get_size()/map_zoom)
	draw_texture_rect_region(im,map_sheet,src)
	var edge=map_sheet.grow(-24.)
	var groups=map_groups()
	var entries=groups[pages_map]
	compass_points.clear()
	for i in entries:
		var at=marker_at(atlas.points[i]).clamp(edge.position,edge.end)
		# Separate only printed numbers. Keep the leader grounded on the exact point.
		var pt=at
		for n in 29:
			var free=true
			for c in compass_points.values():
				if c.distance_to(pt)<52.:free=false;break
			if free:break
			pt=(at+Vector2.UP.rotated(n*2.4)*(56.+27.*floorf(n/6.))).clamp(edge.position,edge.end)
		compass_points[i]=pt
		if pt.distance_to(at)>1.:
			draw_line(at,pt,Color(INK,.7),5.,true)
			draw_line(at,pt,GOLD,2.,true)
			draw_circle(at,4.,GOLD)
	var you=marker_at(atlas.here())
	if edge.has_point(you):
		draw_circle(you,17.,Color(INK,.76),true,-1.,true)
		draw_arc(you,13.,0.,TAU,32,MINT,2.,true)
		var heading=Vector2(sin(rig.yaw),-cos(rig.yaw))
		draw_colored_polygon(PackedVector2Array([you+heading*13.,you-heading.rotated(.83)*9.5,you-heading.rotated(-.83)*9.5]),MINT)
	for i in entries:
		var p=compass_points[i]
		var live=i==point_id
		draw_circle(p,23.,GOLD if live else GLASS,true,-1.,true)
		draw_arc(p,22.,0.,TAU,47,GOLD,1.9,true)
		label(str(entries.find(i)+1),p.x,p.y+8.,22,INK if live else IVORY,bold,1)
	var m=Vector2(sheet.end.x-356.,sheet.position.y+50.)
	disc("minus","minus",m,30.)
	label("×%d"%int(map_zoom),m.x+78.,m.y+9.,23,GOLD,bold,1)
	disc("plus","plus",m+Vector2(156.,0.),30.)
	var x=map_sheet.end.x+28.
	var w=deck.end.x-x
	var y=a.y+37.
	disc("mapprev","prev",Vector2(x+36.,y),31.)
	disc("mapnext","next",Vector2(x+w-36.,y),31.)
	var group_label=either("Helyszínek és emlősök","Sites and mammals")
	if pages_map>0:group_label=either("Rovarok","Insects") if entries[0]>=22 else either("Vadvirágok","Wildflowers")
	fit_label(group_label+"    ·    %d / %d"%[pages_map+1,groups.size()],x+w*.5,y+9.,w-174.,24,IVORY,bold,1)
	var dy=(deck.size.y-162.)/5.
	for j in entries.size():
		var i=entries[j]
		var row=Rect2(x,a.y+79.+dy*j,w,dy-5.)
		var selected=i==point_id
		var c=GOLD if selected else IVORY
		var line=row.get_center().y
		if selected:box(row,ACTIVE,14,Color(GOLD,.47))
		label(str(j+1),x+27.,line+7.,19,MINT,bold,1)
		photo(atlas.thumbnails[i],Rect2(x+53.,line-24.,74.,48.))
		fit_label(atlas.names[i],x+142.,line+8.,w-267.,22,c,bold)
		var cm=atlas.here().distance_to(atlas.points[i])
		label(atlas.metric(cm),x+w-15.,line+7.,20,c,common,2)
		tap("pick_"+str(i),row)
	var pos=deck.end.y-70.
	disc("mapinfo","info",Vector2(x+35.,pos+34.),32.)
	var route_width=roundf((w-94.)*.526)
	pill("locate",either("Irányjelző","Directions"),Rect2(x+83.,pos,route_width,69.),"markers",false,21)
	pill("mapgo",either("Odaugrom","Go there"),Rect2(x+94.+route_width,pos,w-94.-route_width,69.),"next",true,21)

func draw_instructions():
	top_line(either("Barangolás","How to explore"),"",true)
	var stories=[
		["up",either("Mozgás","Moving"),either("A kar mozgat, a nyilak a magasságot állítják. Felfelé húzva %s nézel. Az Irányítás lapon válthatsz."%("lefelé" if app.graphics.invert_look_y else "felfelé"),"Move with the stick. The arrows change height. Swipe up to look %s. Change this in Controls."%("down" if app.graphics.invert_look_y else "up"))],
		["target",either("Körülnézés és makró","Look around and zoom"),either("Húzd a képet egy ujjal. Két ujj széthúzásával nagyíthatsz. Koppints kétszer egy közeli részletre a fókuszáláshoz.","Drag the scene with one finger. Spread two fingers to zoom in. Double-tap a nearby detail to focus.")],
		["book",either("Felfedezés","Explore"),either("Válassz fotót a nézetváltáshoz. A képek melletti i jel és a rét feliratai rövid ismertetőket nyitnak meg.","Choose a photo to visit the subject. Tap an info icon or field label to open a short description.")],
		["atlas",either("Útkeresés","Finding your way"),either("A térképen válassz célt. Az irányjelző mutatja az utat, az Odaugrom gomb rögtön odavisz. A méh emblémával hazatérhetsz.","Select a place on the map. Directions point the way, while Go there moves you to the subject. Tap the bee emblem to return home.")],
		["play",either("Körséta","Guided tour"),either("A lejátszás gomb körbevezet a réten. A termeszvárnál a járatokat mutatja be. A szünet gombbal bárhol megállhatsz.","Tap play to tour the meadow or explore the tunnels at the mound. Pause to stay and look around.")],
		["hide",either("Zavartalan megfigyelés","An unobstructed view"),either("A szem ikonnal elrejtheted a gombokat. Egy koppintás visszahozza őket. A vissza gomb bezárja a megnyitott lapot.","Hide the controls with the eye icon. Tap the scene to bring them back. Use Back to close the current page.")]]
	if not app.day.depth_supported:
		stories[1][2]=either("Húzd a képet egy ujjal. Két ujj széthúzásával nagyíthatsz. A Felfedezés menü Makrók lapja közeli nézeteket kínál.","Drag the scene with one finger. Spread two fingers to zoom in. For close-ups, open Explore and select Macro.")
	var span=Vector2(deck.size.x*.5,deck.size.y/3.)
	for i in stories.size():
		var row=stories[i]
		var p=deck.position+Vector2(i%2,floori(i/2.))*span+Vector2(14.,9.)
		symbol(row[0],p+Vector2(22.,25.),GOLD,1.16)
		fit_label(row[1],p.x+56.,p.y+35.,span.x-84.,24,IVORY,bold)
		paragraph(row[2],p+Vector2(56.,70.),span.x-96.,20,25.,DIM,common,4)

func draw_sources():
	top_line(either("Források és licencek","Sources and licences"),"",true)
	var data=[either("Természetrajzi források és alkotói jegyzetek","Natural history sources and credits"),"Godot Engine   ·   MIT","Godot Engine   ·   Third-party licences","Lora   ·   SIL Open Font License","Manrope   ·   SIL Open Font License"]
	var h=deck.size.y/5.
	for i in data.size():
		var r=Rect2(deck.position+Vector2(0.,h*i+5.),Vector2(deck.size.x,h-10.))
		var y=r.get_center().y
		box(r,SOFT,17,EDGE)
		symbol("book",Vector2(r.position.x+43.,y),GOLD,1.13)
		label(data[i],r.position.x+86.,y+8.,24,IVORY,bold)
		symbol("next",Vector2(r.end.x-48.,y),GOLD,1.12)
		tap("legal_"+str(i),r)

func open_article(i:int):
	article=i
	scroll=0.
	paper.clear()
	var body=FileAccess.get_file_as_string("res://"+LEGAL[i]).replace("\r","")
	var width=deck.size.x-82.
	var chunk=maxi(24,int(width/15.))
	for line in body.split("\n"):
		var words=[]
		for token in line.replace("\t"," ").split(" ",false):
			while token.length()>chunk:
				words.append(token.left(chunk))
				token=token.substr(chunk)
			words.append(token)
		if words.is_empty():paper.append("")
		else:paper.append_array(wrapped(" ".join(words),width,21,common))
	set_panel("article")

func draw_article():
	top_line(LEGAL[article].get_file(),"",true)
	viewport_paper=deck
	var n=maxi(1,floori(deck.size.y/30.))
	endscroll=maxf(0.,float(paper.size()-n)*30.)
	scroll=clampf(scroll,.0,endscroll)
	var start=roundi(scroll/30.)
	for i in mini(n,paper.size()-start):
		draw_string(common,deck.position+Vector2(19.,26.+i*30.),paper[start+i],HORIZONTAL_ALIGNMENT_LEFT,deck.size.x-48.,21,IVORY)
	if endscroll>0.:
		var h=maxf(48.,deck.size.y*n/maxi(paper.size(),1))
		box(Rect2(deck.end.x-17.,deck.position.y+(deck.size.y-h)*scroll/endscroll,7.,h),GOLD,4)
