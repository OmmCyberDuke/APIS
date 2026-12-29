extends RefCounted

# A square orthographic projection of 43.40 metres. Every marker is measured
# from the corresponding live animal, plant or entrance, not a second map.
const AERIAL=preload("res://ui/atlas/terrain.jpg")
const GOLD=Color("#ffd681")
const IVORY=Color("#fffdf4")
const SOFT=Color(1.,.992,.92,.11)
const DARK=Color(.037,.069,.061,.9)
const CYAN=Color("#89fff1")
const BACK=Color("#101e1a")
const PAPER=Color("#d2d7cd")
const WIDTH=910.
const CM=4340.
const IDS=[-2,-1,7,0,1,2,3,4,5,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40]
const NAMES=["Kaptár","Termeszvár","Mókus","Törpeegér","Keleti sün","Harangvirág","Réti szegfű","Orbáncfű","Habszegfű","Évelő len","Szarvaskerep","Varfű","Cickafark","Kígyószisz","Katáng","Mályva","Imola","Lednek","Ökörfarkkóró","Pipitér","Mécsvirág","Baltacim","Fecskefarkú","Pávaszem","Boglárka","Szender","Fadongó","Rózsabogár","Pajzsospoloska","Imádkozó sáska","Lombszöcske","Katona-szitakötő","Sávos szitakötő","Lódarázs","Bodobács","Szarvasbogár","Katica","Bogáncslepke","Zengőlégy","Poszméh","Háziméh","Termeszkatona"]
const ART=[0,1,7,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48]
const LABELS=[Vector2(31,-35),Vector2(-67,-52),Vector2(-33,-84),Vector2(-72,-2),Vector2(29,78),Vector2(-127,41),Vector2(24,151),Vector2(77,-92),Vector2(-31,-188),Vector2(-115,-16),Vector2(99,64),Vector2(116,-13),Vector2(42,-126),Vector2(-114,132),Vector2(56,76),Vector2(-71,51),Vector2(65,36),Vector2(-174,11),Vector2(54,-65),Vector2(-41,83),Vector2(-27,-116),Vector2(134,22),Vector2(50,-119),Vector2(105,-38),Vector2(125,50),Vector2(30,115),Vector2(-86,93),Vector2(-176,12),Vector2(-90,-98),Vector2(50,-119),Vector2(105,-38),Vector2(125,50),Vector2(30,115),Vector2(-86,93),Vector2(-176,12),Vector2(-90,-98),Vector2(102,-63),Vector2(-164,-117),Vector2(-157,44),Vector2(127,34),Vector2(15,129),Vector2(101,-67)]
const SECTIONS=["Rovarok I","Rovarok II","Rovarok III","Virágok I","Virágok II","Emlősök"]
const TABS=["bugs_a","bugs_b","bugs_c","plants","june","animals"]
var page:=0
var selected:=-1
var points:PackedVector2Array
var thumbnails:Array[Texture2D]=[]
var world
var ui
var names:PackedStringArray
var latin:PackedStringArray

func build(owner):
	ui=owner
	world=ui.app
	var prairie=world.prairie
	for i in IDS.size():
		var art_path="res://ui/atlas/site%02d.jpg"%ART[i]
		thumbnails.append(load(art_path) if ResourceLoader.exists(art_path) else AERIAL)
		if i<2:
			names.append(NAMES[i])
			latin.append("Apis mellifera" if i==0 else "Macrotermes michaelseni")
			points.append(Vector2.ZERO if i==0 else Vector2(world.nest.ORIGIN.x,world.nest.ORIGIN.z))
		else:
			var site=prairie.guide[IDS[i]]
			names.append(site[3])
			latin.append(site[4])
			var place:Vector3=site[1]
			if i==2:place=prairie.fauna.gallery[0].origin
			points.append(Vector2(place.x,place.z))

func group()->Array:
	match page:
		0:return range(22,29)
		1:return range(29,36)
		2:return range(36,IDS.size())
		3:return range(5,14)
		4:return range(14,22)
	return range(2,5)

func panel_start():
	selected=-1
	if world.observer.field_view>=0:
		var i=IDS.find(world.observer.field_view)
		if i>=36:page=2
		elif i>=29:page=1
		elif i>=22:page=0
		elif i>=14:page=4
		elif i>=5:page=3
		elif i>=2:page=5

func select_tab(id:int):
	page=wrapi(id,0,TABS.size())
	selected=-1
	ui.hot=""
	ui.zones.clear()
	ui.queue_redraw()

func go(i:int):
	if i<0 or i>=IDS.size():return
	ui.set_panel("")
	world.nest.touring=false
	if i==0:world.change_view(1)
	elif i==1:world.nest.approach()
	elif i in range(2,5):world.prairie.portrait(i-2)
	else:world.prairie.observe(world,IDS[i])

func input(key:int)->bool:
	if key in [KEY_LEFT,KEY_RIGHT]:
		select_tab(page+(1 if key==KEY_RIGHT else -1))
	elif key in [KEY_DOWN,KEY_UP]:
		var options=[0,1]+group()
		var step=1 if key==KEY_DOWN else -1
		var idx=options.find(selected)
		selected=options[wrapi(idx+step if idx>=0 else (0 if step==1 else options.size()-1),0,options.size())]
		ui.hot=""
		ui.queue_redraw()
	elif key in [KEY_ENTER,KEY_KP_ENTER] and selected>=0:go(selected)
	else:return false
	return true

func target()->int:
	if ui.hot.begins_with("pin_") or ui.hot.begins_with("site_") or ui.hot.begins_with("mark_"):
		return int(ui.hot.get_slice("_",1))
	return selected

func metric(cm:float)->String:
	var value=cm*.01
	if value<1.:return "%d cm"%roundi(cm)
	var display_text="%.1f m"%value
	return display_text if world.graphics.locale=="en" else display_text.replace(".",",")

func here()->Vector2:
	var eye=world.observer.eye
	return Vector2(eye.x,eye.z)

# Pin positions are geographic. Resolve label collisions in screen space.
# labels inside the map while keeping each leader on its true coordinate.
var boxes:Dictionary={}
var markers:Dictionary={}
func spread(point:Vector2,i:int):
	# Nearby sites can be less than one pixel apart at this scale. Anchor
	# a short lead at the real coordinate, and leave the full hit area free.
	var delta:Vector2=LABELS[i]
	for k in range(79):
		var radius=0. if k==0 else 31.+floorf((k-1)/18.)*21.
		var n=(k-1)%18 if k else 0
		var dir=delta.normalized().rotated((1. if n%2==0 else -1.)*ceilf(float(n)*.5)*TAU/18.)
		var candidate=point+radius*dir
		var ok=true
		for other in markers.values():
			if candidate.distance_squared_to(other)<30.25*30.25:
				ok=false
				break
		if ok:return candidate
	return point

func arrange(at:Vector2,ids:Array):
	boxes.clear()
	markers.clear()
	var area=Rect2(at-Vector2.ONE*(WIDTH*.5-10.),Vector2.ONE*(WIDTH-20.))
	var stops=[Rect2(area.position,Vector2(92.,106.)),
		Rect2(area.position+Vector2(0.,area.size.y-93.),Vector2(175.,93.)),
		Rect2(area.end-Vector2(179.,79.),Vector2(179.,79.))]
	var pins:Array=[]
	for i in ids:
		var spot=spread(at+points[i]*(WIDTH/CM),i)
		markers[i]=spot
		pins.append(Rect2(spot-Vector2(13.,13.),Vector2(26.,26.)))
	for i in ids:
		var point:Vector2=markers[i]
		var offset=Vector2(-13.,-49.) if i==0 and page!=5 else LABELS[i]
		if i==0 and page==0:offset=Vector2(-102.,42.)
		var width=ui.bold.get_string_size(world.word(NAMES[i]),HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+32.
		var size=Vector2(width,38.)
		for k in 64:
			var delta:Vector2=offset
			if k>0:
				var phase=floorf((k-1.)/8.)
				var seq=(k-1)%8
				delta=Vector2([1.,-1.,1.,-1.,1.,-1.,1.,-1.][seq]*(28.+phase*19.),
						[-39.,-39.,39.,39.,.0,.0,-86.,86.][seq]*(1.+phase*.189))
			var bg=Rect2(point+delta-Vector2(width if delta.x<0. else .0,19.),size)
			bg.position=bg.position.clamp(area.position,area.end-size)
			var bad=false
			for avoid in pins:
				if bg.intersects(avoid):
					bad=true
					break
			if bad:continue
			for other in stops:
				if bg.intersects(other):
					bad=true
					break
			if not bad:
				boxes[i]=bg
				break
		if not boxes.has(i):
			for row in 19:
				for side in 2:
					var trial=Rect2(area.position+Vector2(4.+(area.size.x-8.-width)*side,4.+row*45.),size)
					var free=true
					for block in stops+pins:
						if trial.intersects(block):
							free=false
							break
					if free:
						boxes[i]=trial
						break
				if boxes.has(i):break
		if not boxes.has(i):boxes[i]=Rect2(point,size)
		stops.append(boxes[i].grow(6.))

func leader(at:Vector2,i:int):
	var ground=at+points[i]*(WIDTH/CM)
	var spot:Vector2=markers[i]
	var focus=target()==i
	var bg:Rect2=boxes[i]
	var ink=GOLD if i<2 else IVORY
	var linen=GOLD if focus else ink
	var cap=spot.clamp(bg.position+Vector2(9.,6.),bg.end-Vector2(9.,6.))
	if ground.distance_to(spot)>1.:
		ui.stroke(ground,spot,Color(0,0,0,.59),3.7)
		ui.stroke(ground,spot,Color(linen,.87),1.35)
		ui.draw_circle(ground,2.4,linen,true,-1.,true)
	ui.stroke(spot,cap,Color(0,0,0,.49),4.4)
	ui.stroke(spot,cap,linen,2.1 if focus else 1.53)

func draw_pin(_at:Vector2,i:int):
	var spot:Vector2=markers[i]
	var text=world.word(NAMES[i])
	var focus=target()==i
	var bg:Rect2=boxes[i]
	var start=bg.get_center()
	var is_gold=focus or i<2
	var linen=GOLD if is_gold else IVORY
	ui.draw_circle(spot,9.1 if not focus else 12.6,DARK,true,-1.,true)
	ui.draw_circle(spot,5.7 if not focus else 8.6,linen,true,-1.,true)
	ui.region("mark_"+str(i),Rect2(spot-Vector2(14.,14.),Vector2(28.,28.)))
	ui.region("pin_"+str(i),bg.grow(2.))
	ui.box(bg,linen if is_gold else DARK,20,Color(linen,.71 if focus else .238))
	ui.label(text,bg.get_center().x,start.y+6.6,18,BACK if is_gold else IVORY,ui.bold,1)

func locator(middle:Vector2):
	var p=middle+here()*(WIDTH/CM)
	var vec=world.observer.direction()
	var direction=Vector2(vec.x,vec.z).normalized()
	var upright=Vector2(direction.y,-direction.x)
	if direction.length()>.0:
		var ray=PackedVector2Array([p,p+direction*54.-upright*27.,p+direction*54.+upright*27.])
		ui.draw_colored_polygon(ray,Color(CYAN,.158))
		var arrow=PackedVector2Array([p+27.*direction,p+7.*direction+10.*upright,p+11.*direction,p+7.*direction-10.*upright])
		ui.draw_colored_polygon(arrow,CYAN)
	ui.draw_circle(p,13.,DARK,true,-1.,true)
	ui.draw_circle(p,8.5,CYAN,true,-1.,true)
	ui.draw_circle(p,4.1,Color("#117b77"),true,-1.,true)
	ui.draw_arc(p,16.,.0,TAU,32,Color(CYAN,.769),1.6,true)

func photo_button(i:int,rect:Rect2):
	ui.region("site_"+str(i),rect)
	var hover=target()==i
	ui.box(rect.grow(3.),GOLD if hover else SOFT,6)
	ui.draw_texture_rect(thumbnails[i],rect,false)
	ui.draw_texture_rect(ui.lower,rect,false)
	ui.box(Rect2(rect.position+Vector2(12.,rect.size.y-50.),Vector2(155. if i==1 else 112.,38.)),GOLD if hover else DARK,8)
	ui.label(NAMES[i],rect.position.x+25.,rect.end.y-23.,21,BACK if hover else IVORY,ui.bold)
	ui.box(Rect2(rect.end.x-48.,rect.end.y-47.,35.,34.),DARK,9,Color(IVORY,.246))
	ui.label("1" if i==0 else "U",rect.end.x-30.5,rect.end.y-24.5,17,IVORY,ui.bold,1)

func marker_row(i:int,rect:Rect2):
	var over=target()==i
	var spot=rect.position
	var active=world.observer.field_view==IDS[i]
	ui.region("site_"+str(i),rect)
	if over:ui.box(rect,Color(.99,.88,.62,.148),9)
	elif active:ui.box(rect,Color(.99,.88,.62,.071),9)
	var center=spot+Vector2(0,rect.size.y*.5)
	var th=clampf(rect.size.y-16.,43.5,118.)
	var thumb=Rect2(center+Vector2(7.,-.5*th),Vector2(th*16./9.,th))
	ui.draw_texture_rect(thumbnails[i],thumb,false)
	if active or over:ui.draw_rect(thumb,GOLD,false,1.5,true)
	ui.fit_label(names[i],thumb.end.x+19.,center.y-1.,rect.end.x-125.-thumb.end.x,19,GOLD if over or active else IVORY,ui.bold)
	ui.fit_label(latin[i],thumb.end.x+19.,center.y+18.,rect.end.x-122.-thumb.end.x,15,Color("#b7c8bb"),ui.common)
	ui.label(metric(here().distance_to(points[i])),rect.end.x-38.,center.y+6.,17,GOLD if over else PAPER,ui.common,2)
	var at=Vector2(rect.end.x-14.,center.y)
	var tip=ui.region("bio_"+str(i),Rect2(at-Vector2(19.,23.),Vector2(38.,46.)))
	ui.glyph("info",at,GOLD if over or tip else Color(PAPER,.89),.94)

func live_points():
	for i in range(2,5):
		var who:Node3D=world.prairie.fauna.animals[0][0] if i==2 else (world.prairie.mouse if i==3 else world.prairie.hedgehog)
		points[i]=Vector2(who.position.x,who.position.z)
	for i in range(22,IDS.size()):
		var point:Vector3=world.prairie.insects.frame(i-22,world.observer.camera_time).origin
		points[i]=Vector2(point.x,point.z)

func draw():
	live_points()
	var p=ui.size*.5-Vector2(798.,469.)
	var pic=p+Vector2(14.,14.)
	var centre=pic+Vector2.ONE*WIDTH*.5
	var map=Rect2(pic,Vector2.ONE*WIDTH)
	ui.box(Rect2(p,Vector2(1596.,938.)),Color("#0d1b18"),23,Color(1.,.98,.792,.161))
	ui.draw_texture_rect(AERIAL,map,false,Color(.874,.914,.896))
	ui.draw_texture_rect(ui.lower,Rect2(pic+Vector2(0.,WIDTH-143.),Vector2(WIDTH,143.)),false)
	ui.draw_texture_rect(ui.upper,Rect2(pic,Vector2(WIDTH,154.)),false)
	ui.draw_rect(map,Color(1.,1.,.94,.206),false,1.4)
	var north=pic+Vector2(53.,56.)
	ui.box(Rect2(north-Vector2(28.,32.),Vector2(56.,76.)),DARK,26)
	ui.label("É",north.x,north.y-5,16,GOLD,ui.bold,1)
	ui.draw_colored_polygon(PackedVector2Array([north+Vector2(-10,30),north+Vector2(0,3),north+Vector2(10,30),north+Vector2(0,24)]),IVORY)
	var bar=pic+Vector2(40.,WIDTH-42.)
	var len5=500.*WIDTH/CM
	ui.stroke(bar,bar+Vector2(len5,0.),IVORY,2.5)
	for k in range(3):
		var b=bar+Vector2(len5*.5*k,0)
		ui.stroke(b-Vector2(0.,9. if k!=1 else 5.),b,IVORY,2.5)
	ui.label("5 m",bar.x+len5*.5,bar.y-13.,15,IVORY,ui.bold,1)
	var legend=pic+Vector2(WIDTH-147.,WIDTH-51.)
	ui.box(Rect2(legend-Vector2(21.,21.),Vector2(140.,42.)),DARK,23)
	ui.draw_circle(legend+Vector2(3,0),6.,CYAN,true,-1.,true)
	ui.label("Itt vagy",legend.x+21.,legend.y+6.,17,IVORY,ui.bold)
	var mark=target()
	var ids=[0,1]+group()
	arrange(centre,ids)
	for i in ids:leader(centre,i)
	for i in ids:
		if i!=mark:draw_pin(centre,i)
	if ids.has(mark):draw_pin(centre,mark)
	locator(centre)
	var left=p.x+964.
	var w=589.
	ui.label("A rét térképe",left,p.y+74,46,IVORY,ui.title)
	ui.circle_button("back",p+Vector2(1529.,59.),"close")
	photo_button(0,Rect2(left,p.y+107.,282.,119.))
	photo_button(1,Rect2(left+306.,p.y+107.,282.,119.))
	var choose=p.y+247.
	for i in TABS.size():
		var cell=Rect2(left+i*99.,choose,94.,48.)
		ui.region(TABS[i],cell)
		var active=page==i
		ui.box(cell,GOLD if active else (Color(1.,.94,.76,.176) if ui.hot==TABS[i] else SOFT),9)
		ui.label(SECTIONS[i],cell.get_center().x,cell.get_center().y+5.,15,BACK if active else IVORY,ui.bold,1)
	var dh=clampf(557./group().size(),55.,178.)
	var row=0
	for i in group():
		marker_row(i,Rect2(left,p.y+309.+row*dh,w,dh-1.))
		row+=1
	ui.stroke(Vector2(left,p.y+880.),Vector2(left+w,p.y+880.),SOFT,1.2)
	ui.label("Kattints egy névre    ·    ←  →  Lapozás",left,p.y+914.,17,PAPER,ui.common)
	ui.keycap("F2",left+w-47.,p.y+892.,47.)
