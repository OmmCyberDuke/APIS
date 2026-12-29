extends RefCounted
# Small field notes share the same species and coordinates as the atlas.
# Opening a note never changes the current lens, time or simulation position.
const HONEY=Color("#ffd681")
const PAPER=Color("#fffdf4")
const DIM=Color("#cedbd2")
const DARK=Color(.037,.069,.061,.9)
const EDGE=Color(.92,.97,.83,.183)
var ui
var app
var rig
var atlas
var entry:=-1
var source:=""
var group:=0
var page:=0
var card:=Rect2()
var title_override:=""
var text_override:=""
var image_override:Texture2D
var saved_selection:=-1

func setup(owner):
	ui=owner
	app=ui.app
	rig=app.observer
	atlas=ui.atlas

func show(i:int,item=null):
	if i<0 or i>=atlas.IDS.size():return
	source=ui.panel
	if source=="species":source=""
	page=ui.book.page if source=="views" else atlas.page
	group=ui.book.section
	saved_selection=ui.book.focus if source=="views" else atlas.selected
	entry=i
	title_override=""
	text_override=""
	image_override=null
	if source=="" and i==1 and app.nest.active and app.nest.station>=0:
		var current=app.nest.VIEWS[app.nest.station]
		title_override=current[3]
		text_override=current[4]
		image_override=ui.book.art["n"+str(app.nest.station)]
	if item and not item.id.begins_with("field_"):
		text_override=item.text
		image_override=item.pic
		if i<2 or item.id.begins_with("tunnel_"):title_override=item.title
	ui.set_panel("species")

func back():
	ui.set_panel(source)
	if source=="views":
		ui.book.section=group
		ui.book.page=page
		ui.book.focus=saved_selection
	elif source=="atlas":
		atlas.page=page
		atlas.selected=saved_selection
	ui.queue_redraw()

func select(i:int):
	if i==entry:return
	entry=i
	title_override=""
	text_override=""
	image_override=null
	ui.hot=""
	ui.queue_redraw()

func cycle(inc:int):
	var start=22 if entry>=22 else (5 if entry>=5 else (2 if entry>=2 else 0))
	var finish=atlas.IDS.size() if start==22 else (22 if start==5 else (5 if start==2 else 2))
	select(wrapi(entry+inc,start,finish))

func visit(close:bool):
	ui.finder.set_course(-1)
	ui.set_panel("")
	if entry>=22 and close:app.prairie.insects.show_site(entry-22,true)
	elif entry in [2,3,4] and not close:app.prairie.observe(app,atlas.IDS[entry])
	else:atlas.go(entry)

func key(code:int)->bool:
	match code:
		KEY_ESCAPE,KEY_BACKSPACE,KEY_I:back()
		KEY_LEFT,KEY_UP:cycle(-1)
		KEY_RIGHT,KEY_DOWN:cycle(1)
		KEY_ENTER,KEY_KP_ENTER:visit(false)
		KEY_Z:
			if entry>=22 or entry in [2,3,4]:visit(true)
			else:return false
		_:return false
	return true

func activate(id:String)->bool:
	if id.begins_with("bio_") or id.begins_with("note_"):
		var i=int(id.get_slice("_",1))
		var item
		if ui.panel=="views" and id.count("_")==2:item=ui.book.items[ui.book.section][ui.book.page*12+int(id.get_slice("_",2))]
		show(i,item)
		return true
	if ui.panel!="species":return false
	match id:
		"return":back()
		"older":cycle(-1)
		"newer":cycle(1)
		"on_foot":
			var chosen=-1 if ui.finder.track==entry else entry
			ui.set_panel("")
			ui.finder.set_course(chosen)
		"go_observe":visit(false)
		"go_macro":visit(true)
		"locate":
			ui.set_panel("atlas")
			atlas.page=2 if entry>=36 else (1 if entry>=29 else (0 if entry>=22 else (4 if entry>=14 else (3 if entry>=5 else (5 if entry>=2 else 0)))))
			atlas.selected=entry
		_:return false
	return true

func draw():
	if entry<0:return
	var is_bug=entry>=22
	var mammal=entry in [2,3,4]
	var kind=ui.either("ROVAROK","INSECTS") if is_bug else (ui.either("VADVIRÁGOK","WILDFLOWERS") if entry>=5 else (ui.either("EMLŐSÖK","MAMMALS") if mammal else ui.either("ÉLŐHELY","HABITAT")))
	var height=856.
	var x=ui.size.x-629.
	var y=(ui.size.y-height)*.5
	card=Rect2(x,y,554.,height)
	ui.box(card,Color(.028,.073,.064,.974),22,EDGE,1)
	ui.label(kind,x+33.,y+53.,17,HONEY,ui.bold)
	ui.circle_button("return",Vector2(x+505.,y+45.),"close")
	var photo=image_override if image_override!=null else atlas.thumbnails[entry]
	ui.draw_texture_rect(photo,Rect2(x+14.,y+88.,526.,296.),false)
	var title=title_override if title_override!="" else atlas.names[entry]
	var desc=text_override
	if desc=="":
		if entry==0:desc=rig.INFO[0][1]
		elif entry==1:desc="A rétbe épített bemutató egy afrikai termeszfaj fészkét idézi meg. A faj nem honos a hazai réteken."
		else:desc=app.prairie.guide[atlas.IDS[entry]][5]
	ui.fit_label(title,x+31.,y+438.,492.,35,PAPER,ui.title)
	ui.label(atlas.latin[entry],x+33.,y+474.,20,HONEY,ui.bold)
	ui.paragraph(app.word(desc),Vector2(x+33.,y+521.),488.,21,30.,DIM,ui.common,5)
	ui.stroke(Vector2(x+31.,y+672.),Vector2(x+523.,y+672.),EDGE,1.3)
	var cy=y+730.
	ui.circle_button("older",Vector2(x+55.,cy),"prev")
	ui.circle_button("newer",Vector2(x+117.,cy),"next")
	ui.circle_button("locate",Vector2(x+182.,cy),"atlas")
	var close=is_bug or mammal
	ui.text_button("go_observe",Rect2(x+223.,cy-26.,141. if close else 298.,52.),ui.either("Mutasd","Visit"),not close)
	if close:ui.text_button("go_macro",Rect2(x+376.,cy-26.,147.,52.),ui.either("Makró","Macro") if is_bug else ui.either("Portré","Portrait"),true)
	var pinned=ui.finder.track==entry
	var text=ui.either("Céljelző kikapcsolása","Stop tracking") if pinned else ui.either("Mutasd az irányt a réten","Point the way in the meadow")
	var button=Rect2(x+31.,cy+41.,492.,54.)
	ui.text_button("on_foot",button,text,pinned)
	ui.glyph("markers",button.position+Vector2(35.,27.),ui.INK if pinned or ui.hot=="on_foot" else HONEY,.924)
