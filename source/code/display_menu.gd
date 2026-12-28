extends RefCounted
# In-game display preferences. All geometry is in the same 1920 × 1080
# logical canvas as the viewfinder, even on a scaled or ultrawide output.
const PAPER=Color("#fffdf4")
const MUTED=Color("#becec3")
const GOLD=Color("#ffd681")
const INK=Color("#11211e")
const LINE=Color(.84,.93,.87,.15)
const SHELL=Color(.035,.086,.075,.955)
const FILL=Color(.76,.87,.81,.079)
const HOVER=Color(.91,.97,.88,.153)
const FOCUS=Color(1.,.809,.439,.1)
const COL_WIDTH=689.
const ROWS=["profile","mode","lines","limit","vsync","fps","shadows","foliage","edges","ao","indirect","glow","dof"]
const LEFT=["mode","lines","limit","vsync","fps"]
const RIGHT=["shadows","foliage","edges","ao","indirect","glow","dof"]
const HU=["Grafikai minőség","Megjelenítés","3D felbontás","FPS-korlát","Függőleges szinkron","FPS kijelzése","Árnyékok","Növényzet","Élsimítás","Kontaktárnyékok","Közvetett fény","Fényudvar","Háttérelmosás"]
const EN=["Graphics preset","Window mode","3D resolution","Frame rate limit","Vertical sync","Show FPS","Shadows","Vegetation","Anti-aliasing","Ambient occlusion","Indirect light","Bloom","Depth of field"]
const TIP_HU=[
	"A profil egyszerre állítja át a grafikai részleteket. A kézzel kiválasztott felbontás megmarad.",
	"Az F11 billentyűvel barangolás közben is átválthatsz ablakos nézetre.",
	"Alacsonyabb felbontással több képkockát kaphatsz. A menü teljes felbontású marad.",
	"Egyenletesebb lehet a mozgás, ha olyan határt választasz, amit a gép tartani tud.",
	"A kijelző frissítéséhez igazítja a képet. Segít megelőzni a képtörést.",
	"A kép bal felső sarkában látható a másodpercenként kirajzolt képkockák száma.",
	"Az alacsonyabb beállítás kisebb felbontású árnyékokat rajzol.",
	"A fű sűrűségét és a fakéreg mélységhatását állítja. A virágok megmaradnak.",
	"A TAA több képkockát használ. A TAA + 2× MSAA a vékony éleket is finomítja.",
	"A sejtek peremén, a rovarok lábainál és az apró résekben mélyíti az árnyékot.",
	"A közeli felületekről visszaverődő fényt közelíti. Kikapcsolásával gyorsulhat a kép.",
	"Finom ragyogást ad a napfényben csillanó szárnyaknak és harmatcseppeknek.",
	"A fókuszsíkon kívül elmosódik a kép. A B billentyűvel is kapcsolható."]
const TIP_EN=[
	"A preset changes the detail settings together. Your manual resolution stays selected.",
	"Use F11 while exploring to switch between a window and full screen.",
	"Fewer pixels can improve frame rate. The interface stays at the full output resolution.",
	"Choose a frame rate your computer can sustain for smoother movement.",
	"Synchronises the image with the display refresh to help prevent tearing.",
	"Shows the number of frames drawn each second in the top left corner.",
	"Lower levels reduce the resolution and range of shadows.",
	"Adjusts grass density and bark relief. All flowers are retained.",
	"TAA combines several frames. TAA + 2× MSAA also smooths fine edges.",
	"Deepens small shadows around cell walls, insect feet and narrow crevices.",
	"Approximates light reflected from nearby surfaces. Disabling it can improve frame rate.",
	"Adds a soft glow to sunlit wings and glints on dewdrops.",
	"Softens areas outside the focus plane. Press B while exploring to toggle it."]
const LEVELS_HU=[["Ki","Alacsony","Közepes","Magas"],["Ritkább","Dús","Részletes"],["Ki","TAA","TAA + 2× MSAA"],["Ki","Normál","Magas"]]
const LEVELS_EN=[["Off","Low","Medium","High"],["Sparse","Lush","Detailed"],["Off","TAA","TAA + 2× MSAA"],["Off","Normal","High"]]
var ui
var app
var gfx
var cursor:=-1
var menu:=""
var selected:=-1
var origin:=Vector2.ZERO
var snapshot:={}
var list_rect:=Rect2()
var cells:={}
var expanded:={}
var last_size:=Vector2i.ZERO

func build(owner):
	ui=owner
	app=ui.app
	gfx=app.graphics

func begin():
	menu=""
	cursor=-1
	cells.clear()
	snapshot={"quality":app.quality,"values":gfx.values.duplicate(),"resolution":gfx.resolution,
		"prefer_fullscreen":app.prefer_fullscreen,"vsync":gfx.vsync,"limit":gfx.limit,
		"fps":ui.show_fps,"dof":app.observer.dof,"locale":gfx.locale,
		"window":app.get_window().mode,"size":app.get_window().size,"position":app.get_window().position}

func undo():
	if snapshot.is_empty():return
	var restore_mode=app.prefer_fullscreen!=snapshot.prefer_fullscreen
	var resize=restore_mode or gfx.resolution!=snapshot.resolution
	app.quality=snapshot.quality
	gfx.reset(app.quality)
	gfx.values=snapshot.values.duplicate()
	gfx.resolution=snapshot.resolution
	app.prefer_fullscreen=snapshot.prefer_fullscreen
	gfx.vsync=snapshot.vsync
	gfx.limit=snapshot.limit
	gfx.fps=snapshot.fps
	gfx.locale=snapshot.locale
	app.observer.dof=snapshot.dof
	if resize:
		gfx.reframe(app,restore_mode)
		if not app.is_qa and not snapshot.prefer_fullscreen:
			var win:Window=app.get_window()
			if snapshot.window==Window.MODE_MAXIMIZED:win.mode=Window.MODE_MAXIMIZED
			elif snapshot.window==Window.MODE_WINDOWED:
				var usable:=DisplayServer.screen_get_usable_rect(win.current_screen)
				var limit:=usable.size-Vector2i(24,62)
				win.size=snapshot.size.min(limit)
				var desired:Vector2i=snapshot.position
				win.position=desired.max(usable.position).min(usable.end-win.size)
	gfx.pace(app)
	gfx.setup(app)
	app.store_options()
	ui.queue_redraw()

func t(hu:String,en:String)->String:return en if gfx.locale=="en" else hu
func profiles()->Array:
	return ["Performance","Balanced","Maximum"] if gfx.locale=="en" else ["Takarékos","Egyenletes","Maximális"]

func numbers(size:Vector2i)->String:return "%d × %d"%[size.x,size.y]
func preset_caption(i:int)->String:
	var words=["Több képkocka","Részletek és sebesség","A legfinomabb részletek"]
	if gfx.locale=="en":words=["Higher frame rate","Detail and speed","Finest details"]
	return words[i]

func resolution_text(lines:int)->String:
	if lines<0:return t("Automatikus","Automatic")
	if lines==0:
		if app.prefer_fullscreen:return t("Natív","Native")+"   ·   "+numbers(gfx.window_extent(app))
		return t("Ablak felbontása","Window size")
	var ext:Vector2i=gfx.window_extent(app)
	var width=roundi(float(lines)*ext.aspect()) if app.prefer_fullscreen else roundi(lines*16./9.)
	return numbers(Vector2i(width,lines))

func choices(id:String)->Array:
	match id:
		"profile":return profiles()
		"lines":
			var sizes=[]
			for h in gfx.sizes(app):sizes.append(resolution_text(h))
			return sizes
		"limit":
			var rates=[]
			for n in gfx.LIMITS:rates.append("%d FPS"%n if n else t("Korlátlan","Unlimited"))
			return rates
		"mode":return ["Windowed","Full screen"] if gfx.locale=="en" else ["Ablakos","Teljes képernyő"]
	var i=gfx.NAMES.find(id)
	if i>=0 and i<4:return (LEVELS_EN if gfx.locale=="en" else LEVELS_HU)[i]
	return ["Off","On"] if gfx.locale=="en" else ["Ki","Be"]

func current(id:String)->int:
	match id:
		"profile":return app.quality
		"lines":return maxi(0,gfx.sizes(app).find(gfx.resolution))
		"limit":return maxi(0,gfx.LIMITS.find(gfx.limit))
		"mode":return int(app.prefer_fullscreen)
		"vsync":return int(gfx.vsync)
		"fps":return int(ui.show_fps)
		"dof":return int(app.observer.dof)
	return gfx.values[gfx.NAMES.find(id)]

func change(id:String,value:int):
	value=wrapi(value,0,choices(id).size())
	if current(id)!=value or id=="profile":
		match id:
			"profile":
				app.set_quality(value)
			"lines":
				gfx.resolution=gfx.sizes(app)[value]
				gfx.reframe(app)
			"mode":app.toggle_fullscreen()
			"limit":
				gfx.limit=gfx.LIMITS[value]
				gfx.pace(app)
			"vsync":
				gfx.vsync=value==1
				gfx.pace(app)
			"fps":
				ui.show_fps=value==1
				gfx.fps=ui.show_fps
				ui.reset_meter()
			"dof":
				app.observer.auto_focus()
				app.observer.dof=value==1
				app.still.discard()
			_:
				gfx.values[gfx.NAMES.find(id)]=value
				gfx.setup(app)
		app.store_options()
	menu=""
	ui.hot=""
	ui.queue_redraw()

func toggle_list(id:String):
	menu="" if menu==id else id
	selected=current(id)
	ui.hot=""
	ui.queue_redraw()

func activate(id:String)->bool:
	if id=="revert":
		undo()
		return true
	if id.begins_with("pick_"):
		var key=id.get_slice("_",1)
		var dest=id.get_slice("_",2)
		if dest=="list":toggle_list(key)
		elif dest=="flip":change(key,1-current(key))
		else:change(key,int(dest))
		return true
	return false

func key(code:int)->bool:
	if menu!="":
		if code in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]:
			selected=wrapi(selected+(1 if code in [KEY_RIGHT,KEY_DOWN] else -1),0,choices(menu).size())
		elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:change(menu,selected)
		elif code==KEY_ESCAPE:menu=""
		else:return false
	elif code in [KEY_UP,KEY_DOWN]:
		cursor=wrapi(cursor+(1 if code==KEY_DOWN else -1) if cursor>=0 else (0 if code==KEY_DOWN else ROWS.size()-1),0,ROWS.size())
	elif code in [KEY_LEFT,KEY_RIGHT,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		if cursor<0:
			if code in [KEY_ENTER,KEY_KP_ENTER]:return false
			cursor=0
		var field=ROWS[cursor]
		var first=code in [KEY_LEFT,KEY_RIGHT]
		if field in ["lines","limit"] and not first:toggle_list(field)
		elif field=="profile" and not first:change("profile",current("profile"))
		else:change(field,current(field)+(-1 if code==KEY_LEFT else 1))
	else:return false
	ui.hot=""
	ui.queue_redraw()
	return true

func point_id(mouse:Vector2)->String:
	for id in expanded:
		if expanded[id].has_point(mouse):return id
	return "dismiss"

func pointer(mouse:Vector2):
	if cursor>=0:
		cursor=-1
		ui.queue_redraw()
	if menu!="":
		var id=point_id(mouse)
		if id!="dismiss":selected=int(id.get_slice("_",2))
		if ui.hot!=id:
			ui.hot=id
			ui.queue_redraw()

func press(mouse:Vector2)->bool:
	if menu=="":return false
	var id=point_id(mouse)
	if id=="dismiss":
		menu=""
		ui.hot=""
		ui.queue_redraw()
	else:activate(id)
	return true

func hovered()->String:
	if menu!="":return menu
	if cursor>=0:return ROWS[cursor]
	if ui.hot.begins_with("quality"):return "profile"
	if ui.hot.begins_with("pick_"):return ui.hot.get_slice("_",1)
	return ""

func language_bar(p:Vector2):
	var languages=["Magyar","English"]
	for i in 2:
		var r=Rect2(p+Vector2(119.*i,0.),Vector2(116.,47.))
		var code="en" if i else "hu"
		var over=ui.region("lang_"+code,r)
		var active=gfx.locale==code
		ui.box(r,FOCUS if active else (HOVER if over else FILL),11,Color(GOLD,.47) if active else LINE)
		ui.label(languages[i],r.get_center().x,r.position.y+31.,20,GOLD if active else PAPER,ui.bold,1)

func screen_top(p:Vector2,display:bool):
	ui.box(Rect2(p,Vector2(1572.,932.)),SHELL,28,Color(.94,.99,.85,.23))
	ui.label(t("A P I S     /     B E Á L L Í T Á S O K","A P I S     /     S E T T I N G S"),p.x+50.,p.y+45.,15,GOLD,ui.bold)
	ui.label(t("Kijelző és grafika","Display and graphics") if display else t("Súgó és beállítások","Controls and settings"),p.x+48.,p.y+103.,46,PAPER,ui.title)
	for i in 2:
		var active=display==(i==1)
		var id="help" if i==0 else "display"
		var cell=Rect2(p+Vector2(691.+236.*i,47.),Vector2(224.,55.))
		var over=ui.region(id,cell)
		if over:ui.box(cell,HOVER,11)
		var name=t("Kezelés","Controls") if i==0 else t("Kijelző","Display")
		ui.label(name,cell.position.x+20.,cell.position.y+35.,22,GOLD if active else PAPER,ui.bold)
		ui.keycap("F1" if i==0 else "F5",cell.end.x-65.,cell.position.y+13.,45.)
		if active:ui.box(Rect2(cell.position.x+16.,p.y+116.,cell.size.x-32.,3.),GOLD,2)
	ui.stroke(p+Vector2(1181.,54.),p+Vector2(1181.,96.),LINE,1.4)
	language_bar(p+Vector2(1214.,51.))
	ui.circle_button("back",p+Vector2(1502.,73.),"close")
	ui.stroke(p+Vector2(47.,130.),p+Vector2(1525.,130.),LINE,1.4)

func preset_buttons(p:Vector2):
	var label=t("GRAFIKAI MINŐSÉG","GRAPHICS PRESET")
	ui.label(label,p.x+50.,p.y+178.,17,MUTED,ui.bold)
	var value=t("Egyéni","Custom") if gfx.custom() else profiles()[app.quality]
	ui.label(value,p.x+49.,p.y+220.,29,GOLD,ui.title)
	for i in 3:
		var b=p+Vector2(329.+402.*i,151.)
		var area=Rect2(b,Vector2(390.,91.))
		var over=ui.region("quality"+str(i),area)
		var active=i==app.quality and not gfx.custom()
		var focus=cursor==0 and i==app.quality
		ui.box(area,GOLD if active else (HOVER if over else FILL),16,GOLD if focus or over else LINE,2 if focus else 1)
		var c=INK if active else (GOLD if over else PAPER)
		var muted=Color("#3b4531") if active else MUTED
		for j in 3:
			var h=10.+8.*j
			ui.box(Rect2(b.x+24.+8.*j,b.y+57.-h,5.,h),c if j<=i else Color(c,.21),2)
		ui.label(profiles()[i],b.x+69.,b.y+40.,24,c,ui.bold)
		ui.label(preset_caption(i),b.x+69.,b.y+66.,17,muted,ui.common)
		if active:ui.glyph("check",b+Vector2(352.,44.),INK,1.07)

func row(id:String,p:Vector2):
	var choices_list=choices(id)
	var value=current(id)
	var high=hovered()==id
	var index=ROWS.find(id)
	var name=(EN if gfx.locale=="en" else HU)[index]
	var x=p.x
	var y=p.y
	ui.stroke(p+Vector2(.0,33.),p+Vector2(COL_WIDTH,33.),LINE,1.)
	if high:ui.box(Rect2(x-8.,y-28.,COL_WIDTH+16.,56.),Color(1.,.876,.612,.059),9)
	ui.label(name,x+1.,y+7.,21,GOLD if high else PAPER,ui.bold)
	if id in ["fps","vsync","indirect","glow","dof"]:
		var over=ui.region("pick_"+id+"_flip",Rect2(x-4.,y-29.,COL_WIDTH+8.,58.))
		var on=value==1
		var point=p+Vector2(COL_WIDTH-61.,-16.)
		ui.label(choices_list[value],point.x-17.,y+7.,19,GOLD if on else MUTED,ui.common,2)
		ui.box(Rect2(point,Vector2(60.,32.)),GOLD if on else Color("#4c625a"),16,Color(PAPER,.57) if over else LINE)
		ui.draw_circle(point+Vector2(44. if on else 16.,16.),11.,INK if on else PAPER,true,-1.,true)
		return
	var count=choices_list.size()
	var width=408. if id in ["shadows","edges"] else (344. if count==2 else 379.)
	if id in ["lines","limit"]:
		var rect=Rect2(x+COL_WIDTH-344.,y-22.,344.,44.)
		var hover=ui.region("pick_"+id+"_list",rect)
		cells[id]=rect
		ui.box(rect,HOVER if hover else FILL,10,GOLD if menu==id else LINE)
		ui.label(choices_list[value],rect.position.x+20.,y+7.,20,GOLD,ui.bold)
		ui.path(Vector2(rect.end.x-26.,y),[-7,-3,0,4,7,-3],GOLD,2.1,1.)
		return
	var w=width/count
	for i in count:
		var cell=Rect2(x+COL_WIDTH-width+i*w,y-22.,w-3.,44.)
		if id=="edges":
			var weights=[.17,.23,.6]
			cell.position.x=x+COL_WIDTH-width+[0.,.17,.4][i]*width
			cell.size.x=weights[i]*width-3.
		if id=="shadows":
			var weights=[.15,.297,.286,.267]
			cell.position.x=x+COL_WIDTH-width+[0.,.15,.447,.733][i]*width
			cell.size.x=weights[i]*width-3.
		var active=i==value
		var over=ui.region("pick_"+id+"_"+str(i),cell)
		ui.box(cell,FOCUS if active else (HOVER if over else FILL),9,Color(GOLD,.56) if active else LINE)
		ui.label(choices_list[i],cell.get_center().x,y+6.6,18,GOLD if active else PAPER,ui.bold if active else ui.common,1)

func dropdown():
	expanded.clear()
	if not cells.has(menu):return
	var anchor:Rect2=cells[menu]
	var data=choices(menu)
	var spacing=45.
	var h=spacing*data.size()+18.
	var x=anchor.position.x
	var y=clampf(anchor.end.y+5.,origin.y+153.,origin.y+795.-h)
	var w=anchor.size.x
	list_rect=Rect2(x,y,w,h)
	ui.draw_rect(Rect2(origin,Vector2(1572.,932.)).grow(-2.),Color(.013,.034,.027,.41))
	ui.box(Rect2(x+6.,y+7.,w,h).grow(4.),Color(.0,.0,.0,.21),14)
	ui.box(list_rect,Color("#162e29"),13,Color(GOLD,.49))
	for i in data.size():
		var rect=Rect2(x+9.,y+9.+spacing*i,w-18.,spacing-1.)
		var id="pick_"+menu+"_"+str(i)
		expanded[id]=rect
		var active=i==current(menu)
		if selected==i:ui.box(rect,HOVER,8)
		if active:ui.glyph("check",rect.position+Vector2(28.,22.),GOLD)
		ui.label(data[i],x+68.,rect.position.y+29.,20,GOLD if active else PAPER,ui.bold if active else ui.common)

func draw():
	var p:Vector2=ui.size*.5-Vector2(786.,466.)
	origin=p
	screen_top(p,true)
	preset_buttons(p)
	var left=p.x+50.
	var right=p.x+833.
	ui.stroke(p+Vector2(786.,284.),p+Vector2(786.,774.),LINE,1.4)
	ui.label(t("KÉPERNYŐ","SCREEN"),left,p.y+301.,17,GOLD,ui.bold)
	ui.label(t("RÉSZLETESSÉG","DETAIL"),right,p.y+301.,17,GOLD,ui.bold)
	var dims:Vector2i=gfx.window_extent(app)
	last_size=dims
	ui.label(numbers(dims)+t("   ·   kimenet","   ·   output"),left+COL_WIDTH,p.y+301.,17,MUTED,ui.common,2)
	for i in LEFT.size():row(LEFT[i],Vector2(left,p.y+346.+66.*i))
	for i in RIGHT.size():row(RIGHT[i],Vector2(right,p.y+346.+66.*i))
	var summary=Rect2(left,p.y+668.,COL_WIDTH,107.)
	ui.box(summary,Color(.81,.91,.75,.062),14,LINE)
	ui.glyph("display",summary.position+Vector2(44.,53.),GOLD,1.38)
	ui.label(t("Tényleges 3D felbontás","Actual 3D resolution"),left+86.,p.y+711.,20,PAPER,ui.bold)
	ui.label(numbers(gfx.pixels(dims)),left+COL_WIDTH-27.,p.y+714.,25,GOLD,ui.bold,2)
	ui.label(t("A kezelőfelület a kimenet teljes felbontását használja.","The interface uses the full output resolution."),left+86.,p.y+746.,17,MUTED,ui.common)
	ui.stroke(p+Vector2(49.,809.),p+Vector2(1523.,809.),LINE,1.4)
	var focus=ROWS.find(hovered())
	var message=t("A változások azonnal életbe lépnek. A program megjegyzi a választásodat.","Changes take effect immediately and are saved automatically.")
	if focus>=0:message=(TIP_EN if gfx.locale=="en" else TIP_HU)[focus]
	ui.glyph("info",p+Vector2(65.,868.),GOLD)
	ui.fit_label(message,left+46.,p.y+874.,921.,19,MUTED,ui.common)
	ui.text_button("revert",Rect2(p.x+1055.,p.y+840.,219.,57.),t("Visszavonás","Undo changes"))
	ui.text_button("backbutton",Rect2(p.x+1293.,p.y+840.,230.,57.),t("Kész     Esc","Done     Esc"),true)
	if menu!="":dropdown()
