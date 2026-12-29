extends Control

# A quiet viewfinder. All controls fade while the observer watches the hive.
const GOLD=Color("#ffd681")
const IVORY=Color("#fffdf4")
const DIM=Color("#d2d7cd")
const INK=Color("#101d19")
const SOFT=Color(1.,.992,.92,.11)
const DARK=Color(.037,.069,.061,.78)
const SERIF=preload("res://fonts/Lora.ttf")
const SANS=preload("res://fonts/Manrope.ttf")
const ICON=preload("res://ui/icon.svg")
var title:FontVariation
var common:FontVariation
var bold:FontVariation
var gallery:Array[Texture2D]=[]
var finder=preload("beacons.gd").new()
var tag_anchor:=-1
var roaming:=false
var book=preload("field_guide.gd").new()
var notes=preload("species.gd").new()
var display=preload("display_menu.gd").new()
var atlas=preload("atlas.gd").new()
var app
var rig
var shade:ColorRect
var lower:GradientTexture2D
var upper:GradientTexture2D
var panel:=""
var concealed:=false
var info:=false
var show_fps:=false
var zones:Dictionary={}
var hot:=""
var mouse=Vector2(-1.,-1.)
var idle:=0.
var delay:=7.
var alpha:=1.
var tip:=""
var tip_left:=0.0
var slider:=""
var current_view:=1
var current_gap:=4
var meter=preload("motion_meter.gd").new()
var fps_tag:Label

func font(base:Font,weight:float)->FontVariation:
	var f=FontVariation.new()
	f.base_font=base
	f.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("weight"):weight}
	return f

func fade_texture(top:bool)->GradientTexture2D:
	var texture=GradientTexture2D.new()
	var grad=Gradient.new()
	grad.offsets=PackedFloat32Array([0.,.39,1.])
	grad.colors=PackedColorArray([Color(.012,.036,.027,.69 if not top else .375),Color(.012,.032,.022,.34 if not top else .13),Color(0,0,0,0)])
	texture.gradient=grad
	texture.width=4
	texture.height=256
	texture.fill_from=Vector2(.5,.0 if top else 1.)
	texture.fill_to=Vector2(.5,1. if top else 0.)
	return texture

func build(main):
	app=main
	rig=main.observer
	show_fps=app.graphics.fps
	title=font(SERIF,500.)
	common=font(SANS,525.)
	bold=font(SANS,709.)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	for i in range(1,rig.SHOTS.size()+1):gallery.append(load("res://ui/views/%02d.jpg"%i))
	display.build(self)
	atlas.build(self)
	book.setup(self)
	notes.setup(self)
	add_child(finder)
	finder.build(self)
	lower=fade_texture(false)
	upper=fade_texture(true)
	fps_tag=Label.new()
	fps_tag.name="FrameRate"
	fps_tag.visible=false
	fps_tag.position=Vector2(50,114)
	fps_tag.mouse_filter=Control.MOUSE_FILTER_IGNORE
	fps_tag.add_theme_font_override("font",bold)
	fps_tag.add_theme_font_size_override("font_size",17)
	fps_tag.add_theme_color_override("font_color",GOLD)
	var fill=StyleBoxFlat.new()
	fill.bg_color=DARK
	fill.set_corner_radius_all(10)
	fill.content_margin_left=12.
	fill.content_margin_right=12.
	fill.content_margin_top=6.
	fill.content_margin_bottom=6.
	fps_tag.add_theme_stylebox_override("normal",fill)
	get_parent().add_child(fps_tag)
	shade=ColorRect.new()
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade.material=ShaderMaterial.new()
	shade.material.shader=load("res://shaders/shade.gdshader")
	shade.show_behind_parent=true
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.visible=false
	view_changed(true)

func view_changed(first:=false):
	current_view=rig.index
	wake(7.5 if first else 4.35)
	panel=""
	shade.visible=false
	tip_left=0.
	zones.clear()
	hot=""
	rig.sync_pointer()
	queue_redraw()

func wake(seconds:=3.62):
	delay=seconds
	idle=0.
	queue_redraw()

func notice(text:String):
	tip=app.word(text)
	tip_left=2.59
	wake(3.1)
	queue_redraw()

func set_panel(name:String):
	if name=="display" and panel==name:return
	rig.release()
	finder.register_hover("")
	concealed=false
	panel=name
	if panel=="atlas":atlas.panel_start()
	if panel=="display":display.begin()
	if panel=="views":book.begin()
	hot=""
	slider=""
	zones.clear()
	shade.visible=panel!="" and panel!="species"
	alpha=1.
	rig.sync_pointer()
	wake(3.17)
	queue_redraw()

func reset_meter():
	meter.reset()
	fps_tag.text=""

func refresh(dt:float):
	if app.is_qa:idle=0.
	else:idle+=dt
	if panel!="" or hot!="":idle=0.
	if tip_left>0.:
		tip_left-=dt
		queue_redraw()
	fps_tag.visible=show_fps and not concealed and panel=="" and not app.save_clean
	if fps_tag.visible and app.frame>3 and app.focused:
		var reading=meter.tick(Time.get_ticks_usec(),rig.eye,rig.has_direction())
		if reading!="":
			if app.graphics.locale=="en":reading=reading.replace(",",".").replace(" ms szünet"," ms gap")
			fps_tag.text=reading
			fps_tag.reset_size()
	elif meter.last_us!=0:
		reset_meter()
	var target=0. if concealed or app.passage.running else (1. if panel!="" or info else 1.-smoothstep(delay,delay+.61,idle))
	alpha=lerpf(alpha,target,1.-exp(-dt*17.))
	if alpha<.005:alpha=0.
	if absf(alpha-1.)<.003:alpha=1.
	self_modulate.a=alpha
	finder.refresh(dt)
	var name_key=finder.named()
	var free=rig.changed and rig.is_garden() and not app.nest.active and not app.nest.at_gate and name_key<0
	if tag_anchor!=name_key or free!=roaming:
		tag_anchor=name_key
		roaming=free
		queue_redraw()
	if panel=="" and hot.begins_with("note_") and not zones.has(hot) and not finder.hits.has(hot):
		hot=""
		finder.register_hover(hot)
	rig.sync_pointer()
	if rig.index!=current_view:
		if panel=="" and not app.passage.running:view_changed()
		else:
			current_view=rig.index
			queue_redraw()
	if rig.gap!=current_gap:
		current_gap=rig.gap
		queue_redraw()

func region(id:String,rect:Rect2):
	zones[id]=rect
	return id==hot

func zone_at(point:Vector2):
	for key in zones:
		if (key.begins_with("bio_") or key.begins_with("note_")) and zones[key].has_point(point):return key
	if panel=="":
		var floating=finder.zone(point)
		if floating!="":return floating
	if panel=="atlas":
		var best=""
		var gap=16.
		for id in zones:
			if id.begins_with("mark_"):
				var distance=zones[id].get_center().distance_to(point)
				if distance<gap:
					gap=distance
					best=id
		if not best.is_empty():return best
	for key in zones:
		if zones[key].has_point(point):return key
	return ""

func box(rect:Rect2,c:Color,r:int=12,outline:=Color(0,0,0,0),thick:=1):
	var style=StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(r)
	if outline.a>0:
		style.set_border_width_all(thick)
		style.border_color=outline
	style.anti_aliasing=true
	draw_style_box(style,rect)

func label(text:String,x:float,y:float,px:int=20,c:=IVORY,f:Font=null,align:=0):
	if not f:f=common
	text=app.word(text)
	var w=f.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var point=Vector2(roundf(x-(.5*w if align==1 else w if align==2 else 0.)),roundf(y))
	draw_string(f,point,text,HORIZONTAL_ALIGNMENT_LEFT,-1.,px,c)
	return w

func fit_label(s:String,x:float,y:float,width:float,px:int=20,c:=IVORY,f:Font=null,align:=0):
	if not f:f=common
	s=app.word(s)
	while px>13 and f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width:px-=1
	return label(s,x,y,px,c,f,align)
func either(hu:String,en:String)->String:return en if app.graphics.locale=="en" else hu

func wrapped(s:String,width:float,px:int,f:Font)->Array:
	var lines=[]
	var line=""
	for token in s.split(" ",false):
		var next=token if line=="" else line+" "+token
		if line!="" and f.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width:
			lines.append(line)
			line=token
		else:line=next
	if line!="":lines.append(line)
	return lines
func paragraph(s:String,p:Vector2,width:float,px:int,leading:float,c:Color,f:Font,maxlines:=4):
	var lines=wrapped(s,width,px,f)
	while lines.size()>maxlines and px>13:
		px-=1
		lines=wrapped(s,width,px,f)
	for i in lines.size():label(lines[i],p.x,p.y+i*leading,px,c,f)
	return lines.size()

func stroke(a:Vector2,b:Vector2,c:=IVORY,w:=2.):
	draw_line(a,b,c,w,true)

func path(p:Vector2,nodes:Array,c:Color,t:=2.1,s:=1.):
	var pts=PackedVector2Array()
	for i in range(0,nodes.size(),2):pts.append(p+Vector2(nodes[i],nodes[i+1])*s)
	draw_polyline(pts,c,t,true)

func glyph(name:String,p:Vector2,c:=IVORY,s:=1.0):
	match name:
		"atlas":
			path(p,[-12,-8,-4,-12,4,-8,12,-12,12,8,4,12,-4,8,-12,12,-12,-8],c,1.87,s)
			path(p,[-4,-12,-4,8],c,1.54,s)
			path(p,[4,-8,4,12],c,1.54,s)
		"sound","muted":
			path(p,[-12,-4,-7,-4,-1,-10,-1,10,-7,4,-12,4,-12,-4],c,2.,s)
			if name=="sound":
				for r in [7.,12.]:draw_arc(p,r*s,-.87,.87,22,c,2.,true)
			else:
				path(p,[4,-5,13,5],c,2.,s)
				path(p,[4,5,13,-5],c,2.,s)
		"close":
			path(p,[-8,-8,8,8],c,2.4,s)
			path(p,[8,-8,-8,8],c,2.4,s)
		"markers":
			draw_arc(p+Vector2(0.,-3.)*s,9.3*s,PI*.183,PI*2.817,41,c,1.98,true)
			path(p,[-7.85,2.,0,13.,7.85,2.],c,1.98,s)
			draw_circle(p+Vector2(0.,-3.)*s,3.2*s,c,true,-1.,true)
		"display":
			path(p,[-13,-10,13,-10,13,7,-13,7,-13,-10],c,1.94,s)
			path(p,[0,8,0,12],c,2.,s)
			path(p,[-6,12,6,12],c,2.,s)
		"help":
			draw_arc(p,11.8*s,0.,TAU,48,c,1.9,true)
			label("?",p.x,p.y+6.6*s,int(19.*s),c,bold,1)
		"full":
			for x in [-1,1]:
				for y in [-1,1]:path(p,[x*4,y*10,x*11,y*10,x*11,y*3],c,2.,s)
		"photo":
			path(p,[-13,-7,-6,-7,-4,-10,4,-10,6,-7,13,-7,13,9,-13,9,-13,-7],c,2.,s)
			draw_arc(p+Vector2(0,1),5.*s,0.,TAU,27,c,2.,true)
		"views":
			for x in [-1,1]:
				for y in [-1,1]:
					var q=p+Vector2(x*6.3,y*6.3)*s
					draw_rect(Rect2(q-Vector2(4,4)*s,Vector2(8,8)*s),c,false,1.8,true)
		"prev","next":
			var d=1 if name=="next" else -1
			path(p,[-d*4,-8,d*4,0,-d*4,8],c,2.5,s)
		"info":
			draw_arc(p,11.8*s,0.,TAU,46,c,1.86,true)
			draw_circle(p-Vector2(0.,5.)*s,1.45*s,c,true,-1,true)
			path(p,[0,-1.,0,6.],c,2.55,s)
		"check":path(p,[-7,1,-2,6,8,-6],c,2.33,s)

func circle_button(key:String,p:Vector2,icon:String,selected:=false):
	var over=region(key,Rect2(p-Vector2(26.,26.),Vector2(52.,52.)))
	var accent=over or selected
	box(Rect2(p-Vector2(25.,25.),Vector2(50.,50.)),GOLD if accent else DARK,25,Color(1.,1.,.91,.146))
	glyph(icon,p,INK if accent else IVORY,.896)

func text_button(key:String,area:Rect2,text:String,accent:=false):
	var hover=region(key,area)
	var high=hover or accent
	box(area,GOLD if high else SOFT,10,Color(1.,1.,1.,.14))
	label(text,area.get_center().x,area.get_center().y+7.,19,INK if high else IVORY,bold,1)

func keycap(text:String,x:float,y:float,w:float=48.,dark:=false):
	box(Rect2(x,y,w,30),Color(1,1,1,.073) if not dark else Color(0,0,0,.142),6,Color(1.,1.,1.,.27) if not dark else Color(0,0,0,.37))
	label(text,x+w*.5,y+21,15,IVORY if not dark else INK,bold,1)

func brand(pos:Vector2):
	draw_texture_rect(ICON,Rect2(pos,Vector2(56.,56.)),false)
	label("A P I S",pos.x+72.,pos.y+39,30,IVORY,title)

func _draw():
	zones.clear()
	if app.exposing:
		draw_exposure()
		return
	if panel=="atlas":
		atlas.draw()
	elif panel=="views":
		book.draw()
	elif panel=="species":
		notes.draw()
	elif panel=="help":
		draw_settings()
	elif panel=="display":
		display.draw()
	elif panel=="credits":
		draw_credits()
	else:
		draw_finder()
	if tip_left>0. and panel=="":
		var w=common.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1.,19).x+58.
		box(Rect2((size.x-w)*.5,53.,w,51.),Color(.023,.055,.043,.89),26)
		label(tip,size.x*.5,85.,19,IVORY,common,1)

func draw_exposure():
	var p=Vector2(size.x*.5-265.,size.y-154.)
	var job=app.exposing
	var ready=job.writing
	box(Rect2(p,Vector2(530.,102.)),Color(.019,.046,.039,.93),22,Color(1.,.945,.84,.14))
	var caption="A kép mentése…" if ready else "Makrófotó készül"
	label(caption,p.x+29.,p.y+39.,22,IVORY,bold)
	if not ready:label("Esc   Megszakítás",p.x+500.,p.y+38.,17,DIM,common,2)
	box(Rect2(p.x+29.,p.y+66.,396.,6.),Color(1.,1.,1.,.13),3)
	if job.progress>0:box(Rect2(p.x+29.,p.y+66.,maxf(6.,3.96*job.progress),6.),GOLD,3)
	label("%d%%"%job.progress,p.x+500.,p.y+76.,18,GOLD,bold,2)

func draw_finder():
	var w=size.x
	var h=size.y
	draw_texture_rect(upper,Rect2(0,0,w,185.),false)
	draw_texture_rect(lower,Rect2(0,h-267.,w,267.),false)
	brand(Vector2(50.,41.))
	var controls=["atlas","markers","info","photo","sound","full","display","help"]
	for j in controls.size():
		var id=controls[j]
		var icon="muted" if id=="sound" and app.ambiance.muted else id
		circle_button(id,Vector2(w-76.-(controls.size()-1-j)*63,69.),icon,(id=="info" and info) or (id=="markers" and app.graphics.markers))
	if hot in controls:
		var hint={"markers":either("Fajjelölők   ·   "+("Be" if app.graphics.markers else "Ki"),"Species labels   ·   "+("On" if app.graphics.markers else "Off")),"display":either("Kijelző és grafika   F5","Display and graphics   F5"),"atlas":"A rét térképe   F2","sound":"Hang   M","full":"Teljes képernyő   F11","help":"Súgó és beállítások   F1","photo":"Fotó   P     ·     Makrófotó   Ctrl + P","info":"Tudnivalók   I"}[hot]
		hint=app.word(hint)
		var width=bold.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+32
		var left=minf(w-width-43.,zones[hot].get_center().x-width*.5)
		box(Rect2(left,111.,width,39.),DARK,11)
		label(hint,left+width*.5,136.,16,IVORY,bold,1)
	var seq="%02d"%rig.index
	var field:bool=rig.bloom_view>=rig.WILDFLOWERS
	if field:seq="N%d"%(rig.bloom_view+1-rig.WILDFLOWERS)
	elif rig.bloom_view>=0:seq="J%d"%(rig.bloom_view+1)
	elif rig.detail_view>=0:seq="K%d"%(rig.detail_view+1)
	elif rig.eye_macro:seq="X"
	var x=55.
	var is_herb:bool=app.prairie.herb_view(rig.field_view)
	var is_mammal:bool=rig.field_view==app.prairie.fauna.first or rig.field_view in [0,1]
	var is_insect:bool=app.prairie.insects.has(rig.field_view)
	if is_insect:seq="%02d"%(rig.field_view-app.prairie.insects.first+1)
	elif is_herb:seq="Y%d"%(rig.field_view-app.prairie.herb_first+1)
	elif is_mammal:seq="O%d"%(1 if rig.field_view==app.prairie.fauna.first else rig.field_view+2)
	elif rig.field_view>=0:seq="G%d"%(rig.field_view+1)
	if app.nest.at_gate:seq="U"
	if app.nest.active and not is_insect:seq="U%d"%(app.nest.station+1)
	if roaming:seq="+" 
	label(seq,x,h-147.,19,GOLD,bold)
	stroke(Vector2(x+35.,h-153.),Vector2(x+82.,h-153.),Color(GOLD,.79),1.6)
	var subtitle=app.word("KÜLSŐ NÉZET")
	if rig.is_cut():subtitle=app.word("METSZET")
	elif not rig.is_garden():subtitle=app.word("BELSŐ NÉZET")
	if rig.index in [3,7,10,12] and rig.is_garden():subtitle=app.word("MAKRÓ")
	if not rig.is_garden() and rig.gap!=4:subtitle+=either("    /    %d. LÉPUTCA","    /    PASSAGE %d")%(rig.gap+2)
	if rig.field_view>=0:
		subtitle=app.word("ROVARMAKRÓ" if is_insect else "RÉTSZÉL")+"    /    "+app.word(app.prairie.guide[rig.field_view][4])
	if app.nest.at_gate:subtitle=app.word("A RÉT FELŐL")+"    /    Macrotermes michaelseni"
	if app.nest.active and not is_insect:
		subtitle=app.word("TERMESZVÁR")+"    /    Macrotermes michaelseni"
		if app.nest.touring:subtitle+="    /    "+app.word("BEJÁRÁS")
	if roaming:subtitle=either("SZABAD BARANGOLÁS","FREE EXPLORATION")
	if app.still.frozen:
		subtitle+="    /    "+app.word("FOTÓSZÜNET")
		if app.still.ready:subtitle+="    ·    "+app.word("ELŐNÉZET KÉSZ")
		elif app.still.lens:subtitle+="    ·    "+str(app.still.lens.progress)+"%"
		subtitle+="    ·    "+app.word("SZÓKÖZ   FOLYTATÁS")
	label(subtitle,x+96.,h-147.,16,GOLD,bold)
	var entry=7 if rig.index in [4,11] and rig.gap!=4 else rig.index-1
	var title_text=rig.INFO[entry][0]
	var description=rig.INFO[entry][1]
	if rig.gap!=4 and rig.is_cut() and rig.index!=5:
		match app.colony.lower_pattern(rig.gap):
			"stores":
				title_text="Szélső keret"
				description="A külső keretben méz és virágpor látható. A világosabb fedél alatt érett méz van."
			"pollen":
				title_text="Virágpor és méz"
				description="A különböző árnyalatú virágpor a fiasítás peremén látható."
	if rig.bloom_view>=0:
		title_text=rig.BLOOMS[rig.bloom_view][4]
		description=rig.BLOOMS[rig.bloom_view][5]
	if rig.detail_view>=0:
		title_text=rig.STUDIES[rig.detail_view][3]
		description=rig.STUDIES[rig.detail_view][4]
	if rig.eye_macro:
		title_text="Az összetett szem"
		description="A dolgozó szemén több ezer apró lencse töri meg a fényt. Közöttük vékony szőrszálak állnak."
	if rig.field_view>=0:
		var wild=app.prairie.guide[rig.field_view]
		title_text=wild[3]
		description=wild[5]
	if app.nest.at_gate:
		title_text="A termeszvár bejárata"
		description="A rétbe épített bemutató egy afrikai termeszfaj fészkét idézi meg. A faj nem honos a hazai réteken."
	if app.nest.active and not is_insect:
		var site=app.nest.VIEWS[app.nest.station]
		title_text=site[3]
		description=site[4]
	if roaming:
		title_text="Nyári rét"
		description=either("A nevek melletti i jelre kattintva rövid fajlapot nyithatsz. A kaptár jobb oldalán a lépekhez is beléphetsz.","Click the info icon beside a name for a short field note. Approach the right side of the hive to see inside.")
	var title_width=fit_label(title_text,x,h-86.,w-767.,47,IVORY,title)
	var subject=finder.named()
	if subject>=0:
		var at=Vector2(x+title_width+26.,h-129.)
		var key="note_"+str(subject)+"_title"
		var area=Rect2(at,Vector2(154.,50.))
		var over=region(key,area)
		box(area,GOLD if over else Color(.019,.059,.044,.85),26,Color(GOLD,.61))
		glyph("info",at+Vector2(26.,25.),INK if over else GOLD,.98)
		label(either("Fajlap","Field note") if subject>1 else either("Ismertető","About"),at.x+47.,at.y+32.,19,INK if over else IVORY,bold)
	var mouse_hint=either("Jobb kattintás   Kurzor","Right-click   Pointer") if rig.free_look else either("Jobb kattintás   Körülnézés","Right-click   Free look")
	var caption=mouse_hint+either("     ·     WASD   Mozgás     ·     Shift   Gyorsítás     ·     Görgő   Közelítés     ·     Enter   Berepülés","     ·     WASD   Move     ·     Shift   Speed up     ·     Wheel   Zoom     ·     Enter   Fly in")
	if rig.realm==rig.AISLE:caption=mouse_hint+either("     ·     W / S   Előre és hátra     ·     Q / E   Le és fel     ·     Alt   Lassítás     ·     L   Fény","     ·     W / S   Forward and back     ·     Q / E   Down and up     ·     Alt   Slow down     ·     L   Light")
	elif rig.realm==rig.CUT:caption=mouse_hint+either("     ·     Görgő   Közelítés     ·     , / .   Keretváltás     ·     L   Fény     ·     S   Vissza a rétre","     ·     Wheel   Zoom     ·     , / .   Change frame     ·     L   Light     ·     S   Back to meadow")
	if rig.index==3:
		caption=mouse_hint+"     ·     X   "+(either("Vissza a dolgozóhoz","Back to worker") if rig.eye_macro else app.word("Az összetett szem"))+either("     ·     Görgő   Közelítés","     ·     Wheel   Zoom")
	if rig.bloom_view>=0 or rig.eye_macro:
		var action=either("X   Dolgozó","X   Worker") if rig.eye_macro else ("N" if field else "J")+either("   Következő","   Next")
		caption=mouse_hint+either("     ·     Görgő   Közelítés","     ·     Wheel   Zoom")
		if rig.dof:caption+=either("     ·     Shift + görgő   Fókusz","     ·     Shift + wheel   Focus")
		caption+="     ·     "+action
	if rig.detail_view>=0:
		caption=either("K   Következő makró     ·     Szóköz   Fotószünet     ·     Görgő   Közelítés     ·     Shift + görgő   Fókusz     ·     R   Visszaállítás","K   Next macro     ·     Space   Photo pause     ·     Wheel   Zoom     ·     Shift + wheel   Focus     ·     R   Reset")
	if rig.index==1 and rig.bloom_view<0:
		caption=mouse_hint+either("     ·     Nyilak / WASD   Mozgás     ·     F2   Térkép     ·     F3   Körút     ·     F4   Rovarok     ·     F5   Kijelző","     ·     Arrows / WASD   Move     ·     F2   Map     ·     F3   Tour     ·     F4   Insects     ·     F5   Display")
	if rig.field_view>=0:
		caption=mouse_hint+either("     ·     G   Következő nézet     ·     WASD   Mozgás     ·     Q / E   Le / fel     ·     Görgő   Közelítés","     ·     G   Next view     ·     WASD   Move     ·     Q / E   Down and up     ·     Wheel   Zoom")
	if is_mammal:
		caption=mouse_hint+either("     ·     O   Következő emlős     ·     Z   Portré     ·     Görgő   Közelítés     ·     I   Tudnivalók","     ·     O   Next mammal     ·     Z   Portrait     ·     Wheel   Zoom     ·     I   Information")
	if rig.portrait_radius>0. and not rig.changed:
		caption=either("Görgő   Közelítés a szemhez     ·     Z   Teljes alak     ·     R   Visszaállítás     ·     Ctrl + P   Fotó     ·     F2   Térkép","Wheel   Zoom to eye     ·     Z   Full body     ·     R   Reset     ·     Ctrl + P   Photo     ·     F2   Map")
	if is_herb:
		caption=mouse_hint+either("     ·     Y   Következő virág     ·     Nyilak   Mozgás     ·     Görgő   Közelítés     ·     I   Tudnivalók","     ·     Y   Next flower     ·     Arrows   Move     ·     Wheel   Zoom     ·     I   Information")
	if is_insect:
		var focus=either("Teljes alak","Full body") if app.prairie.insects.portrait else (either("Rágók","Jaws") if app.prairie.insects.SENTINEL==rig.field_view-app.prairie.insects.first else either("Szemközel","Eye detail"))
		caption=mouse_hint+either("    ·    F4   Következő rovar    ·    Shift + F4   Előző    ·    Z   ","    ·    F4   Next insect    ·    Shift + F4   Previous    ·    Z   ")+focus+either("    ·    Görgő   Közelítés","    ·    Wheel   Zoom")
	if app.nest.at_gate:
		caption=either("↑   Előre a járatban     ·     Enter   Vezetett bejárás     ·     U   Belső nézet     ·     F2   Térkép     ·     1   Kaptár","↑   Walk in     ·     Enter   Guided tour     ·     U   Inside     ·     F2   Map     ·     1   Hive")
	if app.nest.active and not is_insect:
		caption=either("U   Következő nézet     ·     Enter   ","U   Next view     ·     Enter   ")+(either("Megállás","Stop") if app.nest.touring else either("Bejárás","Tour"))+either("     ·     Shift + Enter   Kifelé     ·     L   Fény     ·     I   Tudnivalók     ·     F2   Térkép","     ·     Shift + Enter   Exit tunnel     ·     L   Light     ·     I   Information     ·     F2   Map")
	if app.passage.can_continue():
		caption=either("F3   Körút folytatása    ·    Shift + F3   Újrakezdés    ·    Nyilak   Szabad repülés    ·    F2   Térkép","F3   Resume tour    ·    Shift + F3   Restart    ·    Arrows   Free flight    ·    F2   Map")
	if roaming:caption=mouse_hint+either("     ·     Nyilak   Mozgás     ·     Q / E   Le és fel     ·     Görgő   Közelítés     ·     F2   Térkép","     ·     Arrows   Move     ·     Q / E   Descend and climb     ·     Wheel   Zoom     ·     F2   Map")
	if rig.dof and rig.locked_focus>0.:
		caption=either("Kézi fókusz   ","Manual focus   ")+rig.focus_readout()+either("     ·     Shift + görgő   Élesség     ·     C   Automatikus fókusz     ·     Görgő   Közelítés","     ·     Shift + wheel   Focus     ·     C   Autofocus     ·     Wheel   Zoom")
	if app.still.frozen and rig.locked_focus<0.:
		caption=either("WASD   Mozgás     ·     Görgő   Közelítés     ·     Shift + görgő   Fókusz     ·     P   Fotó     ·     Ctrl + P   Makrófotó","WASD   Move     ·     Wheel   Zoom     ·     Shift + wheel   Focus     ·     P   Photo     ·     Ctrl + P   Macro photo")
	if info:caption=app.word(description)
	fit_label(caption,x,h-44.,w-529.,21,IVORY,common)
	circle_button("prev",Vector2(w-406.,h-77.),"prev")
	circle_button("next",Vector2(w-340.,h-77.),"next")
	var rect=Rect2(w-288.,h-106.,235.,58.)
	var is_hover=region("views",rect)
	box(rect,IVORY if is_hover else GOLD,29)
	glyph("views",rect.position+Vector2(34.,29.),INK,.87)
	label("Nézetek",rect.position.x+59.,h-70.,21,INK,bold)
	keycap("Tab",w-124.,h-92.,50.,true)

func range_control(id:String,y:float,x:float,title_string:String,amount:float):
	label(title_string,x,y,19,IVORY,bold)
	label(str(roundi(100.*amount))+"%",x+531.,y,19,GOLD,bold,2)
	if id in ["speed","sensitivity"]:amount=.5+.25*log(amount)/log(2.)
	var rect=Rect2(x,y+9.,531.,36.)
	var selected=region(id,rect)
	box(Rect2(x,y+24.,531.,5.),Color(1.,1.,1.,.145),3)
	box(Rect2(x,y+24.,531.*amount,5.),GOLD,3)
	draw_circle(Vector2(x+531.*amount,y+26.),9. if selected or slider==id else 7.,IVORY,true,-1.,true)

# Only an explicit click opens one of the public source or licence links.
const SOURCES={
	"dorsal":"https://commons.wikimedia.org/wiki/File:Vanessa_cardui_MHNT_CUT_2013_3_14_Pontfaverger-Moronvilliers_Dos.jpg",
	"ventral":"https://commons.wikimedia.org/wiki/File:Vanessa_cardui_MHNT_CUT_2013_3_14_Pontfaverger-Moronvilliers_Ventre.jpg",
	"commons":"https://creativecommons.org/licenses/by-sa/4.0/",
	"atlas":"https://www.ars.usda.gov/ARSUserFiles/20220500/AtlasoftheHoneybee.pdf",
	"cornea":"https://cbid.gatech.edu/wp-content/uploads/2018/05/Amador_2017_Bioinspir._Biomim._12_026015.pdf",
	"hosting":"https://polyhaven.com/license",
	"insects360":"https://biocommunication.org/en/insects360/3d-scans/",
	"license":"https://godotengine.org/license/"
}

func draw_credits():
	var p=size*.5-Vector2(695,416)
	box(Rect2(p,Vector2(1390.,832.)),Color(.05,.088,.074,.96),26,Color(1.,.954,.83,.183))
	var x=p.x+58.
	var y=p.y+83.
	label("Apis",x,y,44,IVORY,title)
	label(ProjectSettings.get_setting("application/config/version","1.6.3.0")+either("    /    KAPTÁR A RÉTEN","    /    HIVE IN THE MEADOW"),x+132.,y-6.,17,GOLD,bold)
	circle_button("back",p+Vector2(1321.,63.),"close")
	stroke(p+Vector2(56.,124.),p+Vector2(1332.,124.),SOFT,1.3)
	label("A méh és a kaptár",x,y+101.,28,IVORY,title)
	label("A térbeli modellek és a mozdulatok egy nyári méhcsalád életéből mutatnak részleteket.",x,y+145.,21,DIM)
	label("A megfigyelőfény, a metszet és a lassabban bejárható repülési útvonalak segítik a közeli megfigyelést.",x,y+178.,21,DIM)
	text_button("atlas",Rect2(x,y+212.,369.,48.),"Anatómiai atlasz   ·   USDA")
	text_button("cornea",Rect2(x+389.,y+212.,392.,48.),"Szemszőrök   ·   Amador és mtsai")
	label("Húsz rovarfaj a mezőtől a termeszvárig",x,y+326.,28,IVORY,title)
	label("Bogáncslepke · Fotók © Didier Descouens, Muséum de Toulouse, MHNT CUT 2013 3 14 · Wikimedia Commons",x,y+369.,21,DIM)
	label("Szender, imádkozó sáska és pajzsospoloska · Insects360, ETH Zürich · Átdolgozott modellek, CC BY-SA 4.0.",x,y+402.,21,DIM)
	text_button("dorsal",Rect2(x,y+433.,230.,48.),"A felső oldal")
	text_button("ventral",Rect2(x+250.,y+433.,230.,48.),"A fonák")
	text_button("commons",Rect2(x+500.,y+433.,247.,48.),"CC BY-SA 4.0")
	text_button("insects360",Rect2(x+767.,y+433.,318.,48.),"Insects360    ·    ETH Zürich")
	label("Környezet és megjelenítés",x,y+543.,28,IVORY,title)
	label("A panoráma, a növényfelmérések és a felületi minták a Poly Haven CC0 gyűjteményéből származnak.",x,y+586.,21,DIM)
	stroke(p+Vector2(56.,719.),p+Vector2(1332.,719.),SOFT,1.4)
	text_button("hosting",Rect2(x,p.y+751.,248.,52.),"Poly Haven   ·   CC0")
	text_button("license",Rect2(x+268.,p.y+751.,258.,52.),"Godot Engine   ·   MIT")
	if not sources_file.is_empty():text_button("references",Rect2(x+546.,p.y+751.,327.,52.),"Teljes forrásjegyzék")
	text_button("help",Rect2(p.x+1023.,p.y+751.,300.,52.),"Vissza a súgóhoz",true)

func draw_settings():
	var p=size*.5-Vector2(786.,466.)
	display.screen_top(p,false)
	var x=p.x+51.
	var y=p.y+187.
	var u=p.x+902.
	stroke(p+Vector2(803.,175.),p+Vector2(803.,771.),display.LINE,1.3)
	var lines=[
		["Egérmozgás","Szabad körülnézés gombnyomás nélkül"],
		["Jobb kattintás","Kurzor / szabad körülnézés"],
		["Bal gomb","Körbejárás húzással"],
		["Középső gomb","A kamera eltolása"],
		["Görgő","Közelítés és távolítás"],
		["Ctrl + görgő","Nagyítás helyben"],
		["Shift + görgő  /  C","Kézi fókusz / automatikus élesség"],
		["Dupla kattintás","Közelkép a kép közepén vagy a kurzornál"],
		["W A S D  /  Nyilak","Előre, hátra és oldalra"],
		["Q  /  E","Süllyedés és emelkedés"],
		["Shift  /  Alt","Gyorsítás / finom mozgás"],
		["Enter","Bejárás indítása / megállás"],
		["R  /  Home","Nézet visszaállítása / a kaptárhoz"],
		[",  /  .","Váltás a léputcák között"],
		["P  /  Ctrl + P","Fotó / részletes makrófotó"],
		["H  /  I","Kezelősáv / tudnivalók"],
		["X  /  J  /  N","Méhszem / rét / vadvirágok"],
		["K  /  Szóköz","Négy makrónézet / fotószünet"],
		["U  /  G","Termeszvár / rétszél"],
		["O  /  Z  /  Y","Emlősök / portré / virágok"],
		["Shift + Enter","Kifelé a termeszjáratból"],
		["F2  /  F3  /  F4","Térkép / körút / rovarok"]]
	for i in lines.size():
		var at=y+i*27.68
		label(lines[i][0],x,at,18,GOLD,bold)
		fit_label(app.word(lines[i][1]),x+212.,at,515.,19,DIM)
	label(either("KAMERA ÉS HANG","CAMERA AND SOUND"),u,y,17,GOLD,bold)
	range_control("speed",y+47.,u,"Haladási sebesség",rig.manual_speed)
	range_control("sensitivity",y+116.,u,"Egérérzékenység",rig.sensitivity)
	range_control("volume",y+185.,u,"Hangerő",app.ambiance.master)
	range_control("lamp",y+254.,u,"Belső megvilágítás",app.colony.lamp_level)
	var active=[not app.ambiance.muted,app.graphics.markers,show_fps]
	for i in active.size():
		var pos=Vector2(u,y+340.+49.*i)
		var id=["sound","markers","fps"][i]
		var over=region(id,Rect2(pos-Vector2(0,29),Vector2(532,45)))
		var name=["Hangok     M",either("Fajjelölők a réten","Species labels in the meadow"),"Képkockaszám kijelzése"][i]
		label(name,u,pos.y,20,GOLD if over else IVORY,common)
		box(Rect2(pos.x+476.,pos.y-22.,56.,29.),GOLD if active[i] else Color(.32,.35,.32),15)
		draw_circle(Vector2(pos.x+490.+27.*int(active[i]),pos.y-7.5),10.,INK if active[i] else IVORY,true,-1.,true)
	stroke(Vector2(u,y+479.),Vector2(u+531.,y+479.),display.LINE,1.2)
	label(either("GRAFIKAI MINŐSÉG","GRAPHICS PRESET"),u,y+519.,17,GOLD,bold)
	if app.graphics.custom():label(either("Egyéni","Custom"),u+531.,y+519.,17,DIM,bold,2)
	for i in 3:
		text_button("quality"+str(i),Rect2(u+i*181.,y+539.,169.,49.),display.profiles()[i],i==app.quality and not app.graphics.custom())
	stroke(p+Vector2(49.,809.),p+Vector2(1523.,809.),display.LINE,1.4)
	text_button("exit",Rect2(x,p.y+840.,171.,56.),"Kilépés")
	text_button("credits",Rect2(x+188.,p.y+840.,268.,56.),"Névjegy és források")
	if not field_book.is_empty():text_button("field_book",Rect2(x+475.,p.y+840.,236.,56.),"Rovaralbum   ·   4K")
	if not herb_book.is_empty():text_button("herb_book",Rect2(x+730.,p.y+840.,229.,56.),either("Virágok   ·   4K","Flowers   ·   4K"))
	text_button("views",Rect2(p.x+1055.,p.y+840.,219.,56.),"Nézetek     Tab")
	text_button("backbutton",Rect2(p.x+1293.,p.y+840.,230.,56.),"Vissza     Esc",true)

func adjust(id:String,point:Vector2):
	if not zones.has(id):return
	var rect=zones[id]
	var amount=clampf((point.x-rect.position.x)/rect.size.x,0.,1.)
	if id in ["speed","sensitivity"]:
		var value=1. if absf(amount-.5)<.017 else pow(2.,amount*4.-2.)
		if id=="speed":rig.manual_speed=value
		else:rig.sensitivity=value
	if id=="volume":
		app.ambiance.master=amount
		app.ambiance.muted=false
	if id=="lamp":app.colony.lamp_level=amount
	queue_redraw()

# Optional parts of the portable edition. A detached executable keeps
# its in-game atlas even if the photo album has not been copied.
func companion(filename:String)->String:
	var file=OS.get_executable_path().get_base_dir().path_join(filename)
	return file if FileAccess.file_exists(file) else ""
var herb_book=companion("Viragok.html")
var field_book=companion("Rovarok.html")
var sources_file=companion("Licencek/Forrasok.txt")
func activate(id:String):
	if notes.activate(id):return
	if panel=="views" and book.activate(id):return
	if id.begins_with("lang_"):
		app.graphics.locale=id.get_slice("_",1)
		tip_left=0.
		hot=""
		app.store_options()
		queue_redraw()
		return
	if panel=="display" and display.activate(id):return
	if panel=="atlas":
		if id in atlas.TABS:
			atlas.select_tab(atlas.TABS.find(id))
			return
		if id.begins_with("pin_") or id.begins_with("site_") or id.begins_with("mark_"):
			atlas.go(int(id.get_slice("_",1)))
			return
	if panel=="credits" and SOURCES.has(id):
		OS.shell_open(SOURCES[id])
		return
	match id:
		"stop_course":finder.set_course(-1)
		"markers":
			app.graphics.markers=not app.graphics.markers
			if not app.graphics.markers and finder.track>=0:finder.set_course(-1)
			app.store_options()
		"herb_book":
			if not herb_book.is_empty() and not app.is_qa:OS.shell_open(herb_book)
		"field_book":
			if not field_book.is_empty() and not app.is_qa:OS.shell_open(field_book)
		"references":
			if not sources_file.is_empty() and not app.is_qa:OS.shell_open(sources_file)
		"credits":set_panel("credits")
		"atlas","open_map":set_panel("atlas")
		"underground":app.nest.enter(app,app.nest.station+1)
		"prairie":app.prairie.observe(app,rig.field_view+1)
		"prev":app.step_view(-1)
		"next":app.step_view(1)
		"back","backbutton":set_panel("")
		"views":set_panel("views")
		"help":set_panel("help")
		"display":set_panel("display")
		"travel":app.travel()
		"eye_macro":app.eye_close()
		"flower_walk":app.flowers(rig.next_bloom())
		"field_walk":app.flowers(rig.next_bloom(true))
		"detail_walk":app.details(rig.detail_view+1)
		"sound":
			app.ambiance.muted=not app.ambiance.muted
			app.store_options()
		"info":
			info=not info
			wake()
		"photo":
			if Input.is_key_pressed(KEY_CTRL):app.detailed_photo()
			else:app.photo()
		"full":app.toggle_fullscreen()
		"fps":
			show_fps=not show_fps
			app.graphics.fps=show_fps
			app.store_options()
			reset_meter()
		"blur":
			rig.auto_focus()
			rig.dof=not rig.dof
			app.store_options()
		"exit":
			app.store_options()
			app.get_tree().quit()
		_:
			if id.begins_with("view"):app.change_view(int(id.substr(4)))
			if id.begins_with("quality"):app.set_quality(int(id.right(1)))
	queue_redraw()

func handle(event:InputEvent)->bool:
	if event is InputEventKey and event.pressed and not event.echo:
		if panel=="species" and notes.key(event.keycode):return true
		if panel=="views" and book.key(event.keycode):return true
		if panel=="atlas" and atlas.input(event.keycode):return true
		if panel=="display" and display.key(event.keycode):return true
		match event.keycode:
			KEY_F5:
				set_panel("" if panel=="display" else "display")
				return true
			KEY_F2:
				set_panel("" if panel=="atlas" else "atlas")
				return true
			KEY_TAB:
				set_panel("" if panel=="views" else "views")
				return true
			KEY_F1:
				set_panel("" if panel=="help" else "help")
				return true
			KEY_ESCAPE:
				if rig.drag:rig.release()
				elif panel=="credits":set_panel("help")
				elif panel=="" and finder.escape():return true
				elif concealed:
					concealed=false
					wake()
				else:set_panel("" if panel!="" else "help")
				return true
			KEY_H:
				if panel!="":set_panel("")
				concealed=not concealed
				wake()
				return true
			KEY_I:
				concealed=false
				info=not info
				if panel!="":set_panel("")
				wake()
				return true
			KEY_ENTER:
				if panel!="":
					set_panel("")
					return true
		if (event.keycode>=KEY_0 and event.keycode<=KEY_9) or event.keycode in [KEY_T,KEY_V,KEY_X,KEY_J,KEY_N,KEY_K,KEY_U,KEY_G,KEY_Y,KEY_Z,KEY_O,KEY_F3,KEY_F4,KEY_HOME]:
			if panel!="":set_panel("")
			return false
		if event.keycode in [KEY_M,KEY_B,KEY_F11,KEY_F,KEY_L,KEY_P,KEY_F12,KEY_COMMA,KEY_PERIOD,KEY_BRACKETLEFT,KEY_BRACKETRIGHT]:
			wake()
			return false
		if panel!="":return true
		if event.keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_Q,KEY_E,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
			idle=delay+.1
	if event is InputEventMouseMotion:
		mouse=event.position
		if panel=="display":
			display.pointer(mouse)
			if display.menu!="":return true
		if panel=="views" and book.focus>=0:
			book.focus=-1
			queue_redraw()
		if panel=="atlas" and atlas.selected>=0:
			atlas.selected=-1
			queue_redraw()
		if slider!="":
			adjust(slider,mouse)
			return true
		if rig.looking() and rig.drag==0:
			finder.register_hover("")
			hot=""
			return false
		if rig.drag!=0:
			idle=delay+.195
			hot=""
			return false
		if not concealed:
			var id=zone_at(mouse)
			if hot!=id:
				finder.register_hover(id)
				hot=id
				queue_redraw()
			if panel!="" or mouse.y<136. or mouse.y>size.y-154. or alpha<.02:wake()
		return panel!=""
	if event is InputEventMouseButton:
		mouse=event.position
		if panel=="" and event.pressed and not rig.looking() and event.button_index==MOUSE_BUTTON_LEFT and not concealed:
			var id=finder.zone(mouse)
			if id!="":
				activate(id)
				return true
		if panel=="species" and event.pressed:
			if event.button_index==MOUSE_BUTTON_RIGHT or (event.button_index==MOUSE_BUTTON_LEFT and not notes.card.has_point(mouse)):
				notes.back()
				return true
		if panel=="views" and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var inc=1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
			if book.pages()>1:book.turn(inc)
			else:book.select_tab(book.section+inc)
			return true
		if panel=="display" and event.pressed and display.menu!="":
			if event.button_index==MOUSE_BUTTON_LEFT:display.press(mouse)
			elif event.button_index==MOUSE_BUTTON_RIGHT:display.key(KEY_ESCAPE)
			elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:display.key(KEY_UP if event.button_index==MOUSE_BUTTON_WHEEL_UP else KEY_DOWN)
			return true
		if event.button_index==MOUSE_BUTTON_LEFT and not event.pressed and slider!="":
			slider=""
			app.store_options()
			return true
		if event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not rig.looking() and not concealed and alpha>.14:
			var id=zone_at(mouse)
			if id!="":
				if id in ["volume","lamp","speed","sensitivity"]:
					slider=id
					adjust(id,mouse)
				else:activate(id)
				return true
		if panel!="":return true
		if event.pressed:idle=delay+.13
	return panel!=""
