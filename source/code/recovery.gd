extends Control

# This panel is independent of the 3D world and works before its first frame.
signal chosen(economy:bool)
const Startup=preload("startup.gd")
const SANS=preload("res://fonts/Manrope.ttf")
const SERIF=preload("res://fonts/Lora.ttf")
const ICON=preload("res://ui/icon.svg")
const FIELD=preload("res://ui/morning.jpg")
const CREAM=Color("#fffdf4")
const HONEY=Color("#ffda89")
const LEAF=Color("#cedecc")
const DARK=Color("#10241c")
# Match the 1920 × 1080 UI canvas. Lay out text at the real UI size to
# keep glyphs sharp on high-DPI screens instead of scaling a bitmap label.
const UNIT=1.5
const CARD=Vector2(942,548)*UNIT
var en:=false
var detail:=""
var selected:=false
var card:Control
var economy:Button
var resume:Button
var close:Button

func tr2(hu:String,eng:String)->String:
	return eng if en else hu

func configure(options:ConfigFile):
	en=options.get_value("interface","language","hu")=="en"
	var gfx=Startup.Graphics.new()
	gfx.restore(options,options.get_value("display","quality",Startup.Graphics.DEFAULT_PROFILE))
	var labels=["Performance","Balanced","Maximum"] if en else ["Takarékos","Egyenletes","Maximális"]
	var preset=tr2("Egyéni","Custom") if gfx.custom() else labels[gfx.profile]
	var pixels=tr2("Automatikus","Automatic")
	if gfx.resolution==0:pixels=tr2("Natív","Native")
	if gfx.resolution>0:pixels=str(gfx.resolution)+"p"
	detail=pixels+"   ·   "+preset

func face(font:Font,weight:float)->FontVariation:
	var f=FontVariation.new()
	f.base_font=font
	f.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("weight"):weight}
	return f

func surface(fill:Color,edge:Color,radius:int,width:int=1)->StyleBoxFlat:
	var style=StyleBoxFlat.new()
	style.bg_color=fill
	style.set_corner_radius_all(roundi(radius*UNIT))
	style.border_color=edge
	style.set_border_width_all(roundi(width*UNIT))
	return style

func label_at(parent:Control,words:String,x:int,y:int,width:int,height:int,font:Font,px:int,ink:Color)->Label:
	var label=Label.new()
	label.text=words
	label.position=(Vector2(x,y)*UNIT).round()
	label.size=(Vector2(width,height)*UNIT).round()
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font",font)
	label.add_theme_font_size_override("font_size",roundi(px*UNIT))
	label.add_theme_color_override("font_color",ink)
	parent.add_child(label)
	return label

func action(primary:bool,caption:String,subtitle:String)->Button:
	var button=Button.new()
	button.name="Economy" if primary else "Resume"
	button.accessibility_name=caption+", "+subtitle
	button.position=(Vector2(60 if primary else 481,294)*UNIT).round()
	button.size=(Vector2(401,116)*UNIT).round()
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	var ink=DARK if primary else CREAM
	var normal=surface(HONEY if primary else Color("#223e35"),HONEY if primary else Color("#668577"),19,2)
	var hot=surface(Color("#ffe7ae") if primary else Color("#325447"),CREAM if primary else HONEY,19,2)
	var focus=surface(Color.TRANSPARENT,Color("#fff8db"),24,3)
	focus.set_expand_margin_all(6.*UNIT)
	button.add_theme_stylebox_override("normal",normal)
	button.add_theme_stylebox_override("hover",hot)
	button.add_theme_stylebox_override("pressed",surface(Color("#ecbb61") if primary else Color("#395d50"),HONEY,19,2))
	button.add_theme_stylebox_override("focus",focus)
	card.add_child(button)
	label_at(button,caption,28,17,332,44,face(SANS,752.),27,ink)
	label_at(button,subtitle,28,60,332,37,face(SANS,605.),20,Color("#455034") if primary else LEAF)
	button.draw.connect(func():
		button.draw_polyline(PackedVector2Array([Vector2(358,49)*UNIT,Vector2(367,58)*UNIT,Vector2(358,67)*UNIT]),ink,3.*UNIT,true))
	button.pressed.connect(accept.bind(primary))
	return button

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(layout)
	var panel=Panel.new()
	card=panel
	panel.name="Recovery"
	var sheet=surface(Color("#10261ffb"),Color(1.,.96,.79,.25),32,2)
	sheet.shadow_size=42
	sheet.shadow_offset=Vector2(0,14)
	sheet.shadow_color=Color(0,0,0,.32)
	panel.add_theme_stylebox_override("panel",sheet)
	add_child(card)
	card.size=CARD
	var mark=TextureRect.new()
	mark.texture=ICON
	mark.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	mark.position=Vector2(60,40)*UNIT
	mark.size=Vector2(50,50)*UNIT
	mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
	card.add_child(mark)
	var bold=face(SANS,720.)
	var plain=face(SANS,535.)
	label_at(card,"A P I S",126,39,127,52,face(SERIF,555.),30,CREAM)
	label_at(card,tr2("INDÍTÁSI MÓD","STARTUP OPTIONS"),271,41,390,50,bold,17,HONEY)
	var rule=ColorRect.new()
	rule.position=(Vector2(60,113)*UNIT).round()
	rule.size=Vector2(822*UNIT,2)
	rule.color=Color(LEAF,.23)
	card.add_child(rule)
	label_at(card,tr2("Az APIS váratlanul leállt","APIS closed unexpectedly"),58,140,833,75,face(SERIF,524.),52,CREAM)
	label_at(card,tr2("A Takarékos mód csökkenti a videokártya terhelését.","Performance mode reduces the load on your graphics card."),60,216,825,43,plain,24,LEAF)
	economy=action(true,tr2("Takarékos mód","Performance mode"),"%dp   ·   %d FPS"%[Startup.SAFE_LINES,Startup.SAFE_LIMIT])
	resume=action(false,tr2("Mentett beállítások","Saved settings"),detail)
	var hint=label_at(card,tr2("Sikeres indítás után az APIS megjegyzi a választást. Az F5 menüben módosíthatod.","Your choice is saved after startup. Press F5 to change it later."),60,437,822,67,plain,20,LEAF)
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	close=Button.new()
	close.name="Close"
	close.position=Vector2(724,38)*UNIT
	close.size=(Vector2(158,55)*UNIT).round()
	close.text=tr2("Kilépés   Esc","Exit   Esc")
	close.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	close.add_theme_font_override("font",bold)
	close.add_theme_font_size_override("font_size",roundi(18*UNIT))
	close.add_theme_color_override("font_color",LEAF)
	close.add_theme_color_override("font_hover_color",CREAM)
	close.add_theme_stylebox_override("normal",surface(Color.TRANSPARENT,Color(LEAF,.3),28))
	for mode in ["focus","pressed","hover"]:
		close.add_theme_stylebox_override(mode,surface(Color("#213e33"),HONEY,28,2))
	close.pressed.connect(exit_prompt)
	card.add_child(close)
	economy.focus_neighbor_right=resume.get_path()
	resume.focus_neighbor_left=economy.get_path()
	layout()
	economy.grab_focus()

func layout():
	if not card:return
	var z=minf(1.,minf(size.x/(CARD.x+80.),size.y/(CARD.y+80.)))
	card.scale=Vector2.ONE*z
	card.position=((size-CARD*z)*.5).round()
	queue_redraw()

func _draw():
	var image=FIELD.get_size()
	var span=image*maxf(size.x/image.x,size.y/image.y)
	draw_texture_rect(FIELD,Rect2((size-span)*.5,span),false)
	draw_rect(Rect2(Vector2.ZERO,size),Color(.025,.075,.05,.51))

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		exit_prompt()

func exit_prompt():
	if selected:return
	selected=true
	get_tree().quit()

func accept(economy_mode:bool):
	if selected:return
	selected=true
	chosen.emit(economy_mode)
