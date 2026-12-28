extends RefCounted
# Photographic index of the single meadow. Every picture leads to an existing
# camera bookmark in that world. The small information control never moves it.
const PAPER=Color("#fffdf4")
const DIM=Color("#cddacf")
const HONEY=Color("#ffd681")
const INK=Color("#0e211e")
const LINE=Color(.875,.941,.847,.156)
const FILL=Color(.92,.98,.89,.074)
const HOVER=Color(.92,.98,.89,.139)
const SHADOW=Color(.027,.061,.048,.883)
const SIDES_HU=["Kaptár és rét","Rovarok","Vadvirágok","Emlősök","Termeszvár","Makrók"]
const SIDES_EN=["Hive and meadow","Insects","Wildflowers","Mammals","Termite mound","Macro views"]
const TITLES_HU=["A kaptár körül és belül","A rovarok közelről","A rét virágai","Az erdőszél lakói","A termeszvár mélyén","A makrolencse alatt"]
const TITLES_EN=["Around and inside the hive","Insects up close","Meadow flowers","At the woodland edge","Inside the termite mound","Through a macro lens"]
const KEYS=["1","2","3","4","5","6","7","8","9","0","T","V"]
const EXTRAS=[0,1,2,5,6,7,8]
const TABS=["hive","insects","wildflowers","mammals","mound","lens"]
var ui
var app
var rig
var atlas
var section:=0
var page:=0
var focus:=-1
var items=[[],[],[],[],[],[]]
var art={}

func setup(owner):
	ui=owner
	app=ui.app
	rig=app.observer
	atlas=ui.atlas
	for n in ["n0","n1","n2","n3","n4","n5","n6","facets","meadow","k0","k1","k2","k3"]:
		art[n]=load("res://ui/field/"+n+".jpg")
	for i in 11:art["p"+str(i)]=load("res://ui/field/p%02d.jpg"%i)
	for i in rig.SHOTS.size():
		var topic=[-1,40,40,40,40,40,37,-1,40,36,40,39][i]
		add(0,"view"+str(i+1),rig.NAMES[i],ui.gallery[i],KEYS[i],topic,rig.INFO[i][1])
	for i in range(22,atlas.IDS.size()):
		add(1,"field_"+str(i),atlas.names[i],atlas.thumbnails[i],"",i,bio(i))
	for i in range(5,22):
		add(2,"field_"+str(i),atlas.names[i],atlas.thumbnails[i],"",i,bio(i))
	for i in EXTRAS:
		add(2,"bud_"+str(i),"Margaréta" if i==0 else rig.BLOOMS[i][4],art["p"+str(i)],"", -1,rig.BLOOMS[i][5])
	for i in range(2,5):
		add(3,"field_"+str(i),atlas.names[i],atlas.thumbnails[i],"",i,bio(i))
	add(4,"gate","A termeszvár bejárata",atlas.thumbnails[1],"U",1,"A rétbe épített bemutató egy afrikai termeszfaj fészkét idézi meg. A faj nem honos a hazai réteken.")
	for i in app.nest.VIEWS.size():
		var view=app.nest.VIEWS[i]
		add(4,"tunnel_"+str(i),view[3],art["n"+str(i)],"",-1,view[4])
	add(5,"lens_eye","Az összetett szem",art.facets,"X",40,"A dolgozó szemén több ezer apró lencse töri meg a fényt. Közöttük vékony szőrszálak állnak.")
	for i in rig.STUDIES.size():
		add(5,"study_"+str(i),rig.STUDIES[i][3],art["k"+str(i)],"",40,rig.STUDIES[i][4])
	for i in [4,9]:
		add(5,"bud_"+str(i),rig.BLOOMS[i][4],art["p"+str(i)],"",40 if i==4 else (38 if i==9 else -1),rig.BLOOMS[i][5])
	for i in [0,1,7,14,19]:
		var pic=load("res://ui/field/x%d.jpg"%i)
		var who=22+i
		add(5,"eye_"+str(i),atlas.names[who],pic,"",who,bio(who))

func add(group:int,id:String,name:String,photo:Texture2D,shortcut:String,who:int,description:String):
	items[group].append({"id":id,"title":name,"pic":photo,"key":shortcut,"species":who,"text":description})
func bio(i:int)->String:return app.prairie.guide[atlas.IDS[i]][5]
func en()->bool:return app.graphics.locale=="en"
func label_title(v)->String:
	if v.id=="bud_0":return ui.either("Margaréta","Oxeye daisy")
	return app.word(v.title)
func begin():
	section=0
	page=0
	focus=-1
	ui.hot=""

func pages()->int:return ceili(items[section].size()/12.)
func columns()->int:return 3 if section==3 else 4
func amount()->int:return mini(12,items[section].size()-page*12)
func select_tab(value:int):
	section=wrapi(value,0,TABS.size())
	page=0
	restart()
func turn(delta:int):
	page=wrapi(page+delta,0,pages())
	restart()
func restart():
	focus=-1
	ui.hot=""
	ui.zones.clear()
	ui.queue_redraw()
func reveal(section_id:int,number:int):
	section=section_id
	page=number/12
	restart()
	focus=number%12

func relevant(item)->bool:
	var id:String=item.id
	if id.begins_with("view"):
		return not app.nest.active and rig.field_view<0 and rig.index==int(id.substr(4)) and not rig.eye_macro and rig.bloom_view<0 and rig.detail_view<0
	if id.begins_with("field_"):return rig.field_view==atlas.IDS[int(id.get_slice("_",1))]
	if id.begins_with("eye_"):return rig.field_view==app.prairie.insects.first+int(id.get_slice("_",1)) and app.prairie.insects.portrait
	if id.begins_with("tunnel_"):return app.nest.active and app.nest.station==int(id.get_slice("_",1))
	if id.begins_with("bud_"):return rig.bloom_view==int(id.get_slice("_",1))
	if id.begins_with("study_"):return rig.detail_view==int(id.get_slice("_",1))
	if id=="lens_eye":return rig.eye_macro
	if id=="gate":return app.nest.at_gate
	return false

func key(code:int)->bool:
	if code in [KEY_PAGEUP,KEY_PAGEDOWN]:
		var move=1 if code==KEY_PAGEDOWN else -1
		if pages()>1:turn(move)
		else:select_tab(section+move)
		return true
	if code in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]:
		var move=1 if code in [KEY_RIGHT,KEY_DOWN] else -1
		if focus<0:focus=0 if move>0 else amount()-1
		else:
			var next=focus+move*(columns() if code in [KEY_DOWN,KEY_UP] else 1)
			if next>=amount() or next<0:
				if pages()>1:turn(move)
				focus=0 if move>0 else amount()-1
			else:focus=next
		ui.hot=""
		ui.queue_redraw()
		return true
	if code in [KEY_ENTER,KEY_KP_ENTER] and focus>=0:
		ui.activate(items[section][page*12+focus].id)
		return true
	return false

func activate(id:String)->bool:
	if id.begins_with("index_"):
		select_tab(int(id.get_slice("_",1)))
	elif id=="all_insects":select_tab(1)
	elif id=="first_set":turn(-1)
	elif id=="second_set":turn(1)
	elif id=="tour":
		ui.set_panel("")
		app.passage.through_meadow()
	elif id=="gate":
		ui.set_panel("")
		app.nest.approach()
	elif id=="lens_eye":app.eye_close()
	elif id.begins_with("field_") and id!="field_walk" and id!="field_book":atlas.go(int(id.get_slice("_",1)))
	elif id.begins_with("tunnel_"):app.nest.enter(app,int(id.get_slice("_",1)))
	elif id.begins_with("bud_"):app.flowers(int(id.get_slice("_",1)))
	elif id.begins_with("study_"):app.details(int(id.get_slice("_",1)))
	elif id.begins_with("eye_") and id!="eye_macro":
		app.prairie.insects.show_site(int(id.get_slice("_",1)),true)
	else:return false
	return true

func mark(index:int,p:Vector2,c:Color):
	match index:
		0:
			ui.path(p,[-11,-5,-11,11,11,11,11,-5,-11,-5,-14,-5,0,-13,14,-5,11,-5],c,1.94)
			ui.path(p,[-11,2,11,2],c,1.8)
			ui.path(p,[-4,7,4,7],c,2.1)
		1:
			ui.path(p,[-6,-12,0,-7,6,-12],c,1.67)
			ui.path(p,[0,-6,0,9],c,2.5)
			for s in [-1,1]:
				ui.path(p,[s*1,-3,s*10,-10,s*14,-8,s*13,1,s*5,3,s*10,5,s*9,11,s*5,12,0,5],c,1.79)
		2:
			for j in 6:
				var point=p+Vector2.RIGHT.rotated(j*PI/3.)*9.
				ui.draw_arc(point,4.27,0.,TAU,21,c,1.65,true)
			ui.draw_circle(p,2.6,c,true,-1.,true)
		3:
			for j in 4:
				var dot=p+Vector2(j*7.9-11.85,-3. if j in [0,3] else -9.)
				ui.draw_circle(dot,3.05,c,true,-1.,true)
			ui.path(p,[-5,0,0,-2,5,0,10,7,9,11,5,12,0,10,-5,12,-9,11,-10,7,-5,0],c,1.91)
		4:
			ui.path(p,[-15,11,-11,4,-8,2,-6,-6,-3,-12,1,-13,5,-8,7,-2,10,0,13,9,15,11,-15,11],c,1.88)
			ui.path(p,[-5,10,-4,5,0,3,4,5,5,10],c,1.8)
		5:
			ui.draw_arc(p+Vector2(-3.,-3.),9.42,.0,TAU,36,c,2.,true)
			ui.path(p,[4,4,12,12],c,2.15)
			ui.path(p,[-3,-7,-3,1],c,1.6)
			ui.path(p,[-7,-3,1,-3],c,1.6)

func rail(p:Vector2):
	ui.box(Rect2(p,Vector2(314.,940.)),Color(.031,.084,.071,.896),22,LINE)
	ui.brand(p+Vector2(33.,30.))
	ui.stroke(p+Vector2(28.,111.),p+Vector2(286.,111.),LINE,1.3)
	ui.label(ui.either("FELFEDEZÉS","EXPLORE"),p.x+33.,p.y+153.,16,HONEY,ui.bold)
	for i in TABS.size():
		var tab=Rect2(p+Vector2(16.,172.+i*62.),Vector2(282.,57.))
		var over=ui.region("index_"+str(i),tab)
		var active=section==i
		var c=INK if active else (HONEY if over else PAPER)
		if over or active:ui.box(tab,HONEY if active else HOVER,12)
		var at=tab.position
		mark(i,at+Vector2(28.,28.),c)
		var name=(SIDES_EN if en() else SIDES_HU)[i]
		ui.fit_label(name,at.x+57.,at.y+36.,178.,21,c,ui.bold)
		ui.label(str(items[i].size()),at.x+263.,at.y+36.,17,Color(c,.77),ui.common,2)
	ui.stroke(p+Vector2(28.,568.),p+Vector2(286.,568.),LINE,1.3)
	for i in 4:
		var b=p+Vector2(16.,590.+i*56.)
		var id=["atlas","tour","display","help"][i]
		var over=ui.region(id,Rect2(b,Vector2(282.,54.)))
		var c=HONEY if over else DIM
		if over:ui.box(Rect2(b,Vector2(282.,54.)),HOVER,11)
		var pos=b+Vector2(28.,26.)
		if id=="tour":
			ui.path(pos,[-8,-11,11,0,-8,11,-8,-11],c,2.)
		else:ui.glyph(id,pos,c,.923)
		var list=["Map","Meadow tour","Display","Controls"] if en() else ["Térkép","Réti körút","Kijelző","Súgó"]
		ui.label(list[i],b.x+57.,b.y+34.,20,c,ui.bold)
		ui.keycap(["F2","F3","F5","F1"][i],b.x+215.,b.y+12.,47.)
	ui.stroke(p+Vector2(28.,832.),p+Vector2(286.,832.),LINE,1.3)
	ui.display.language_bar(p+Vector2(38.,864.))

func tiny_tag(i:int,p:Vector2,num:int):
	var id="bio_"+str(i)+"_"+str(num)
	var hot=ui.region(id,Rect2(p-Vector2(23.,23.),Vector2(46.,46.)))
	ui.draw_circle(p,19.,HONEY if hot else SHADOW,true,-1.,true)
	ui.glyph("info",p,INK if hot else PAPER,.89)

func photo_of(item,rect:Rect2,hover:bool):
	# A slight crop, identical except for the hover framing. Never stretch a photo.
	var original:Vector2=item.pic.get_size()
	var factor=maxf(rect.size.x/original.x,rect.size.y/original.y)
	var crop=rect.size/(factor*(1.027 if hover else 1.))
	ui.draw_texture_rect_region(item.pic,rect,Rect2(.5*(original-crop),crop),PAPER if hover else Color.WHITE)
func draw_card(num:int,box:Rect2):
	var item=items[section][page*12+num]
	var now=relevant(item)
	var hover=ui.hot==item.id or focus==num
	var outline=HONEY if hover or now else LINE
	var main=section==0
	var mammal=section==3
	var enlarged=amount()<=8 and not mammal
	var hint=item.species>=0 and (not main or num in [2,3,6,9,11])
	var base=box.position
	var w=box.size.x
	var h=box.size.y
	ui.box(box,Color(.093,.172,.145,.92) if hover else Color(.034,.091,.076,.853),17,outline,3 if hover or now else 1)
	var image=box.grow(-6.)
	image.size.y=h-58.
	if enlarged:image.size.y=h-122.
	if mammal:image.size.y=297.
	photo_of(item,image,hover)
	if hint:tiny_tag(item.species,image.position+Vector2(image.size.x-28.,27.),num)
	ui.region(item.id,box)
	var text=label_title(item)
	if main:
		var k=base+Vector2(16.,h-42.)
		ui.box(Rect2(k,Vector2(35.,33.)),HONEY if hover or now else FILL,8,LINE)
		ui.label(item.key,k.x+17.5,k.y+23.,18,INK if hover or now else PAPER,ui.bold,1)
		ui.fit_label(text,k.x+49.,k.y+24.,w-93.,23,HONEY if hover or now else PAPER,ui.bold)
		if now:ui.glyph("check",base+Vector2(w-31.,h-25.),HONEY,.89)
	elif mammal:
		ui.fit_label(text,base.x+25.,base.y+368.,w-50.,31,PAPER,ui.title)
		ui.label(atlas.latin[item.species],base.x+26.,base.y+403.,19,HONEY,ui.bold)
		ui.paragraph(app.word(item.text),base+Vector2(26.,460.),w-52.,20,30.,DIM,ui.common,5)
		ui.stroke(base+Vector2(24.,h-77.),base+Vector2(w-24.,h-77.),LINE)
		ui.label(ui.either("Megfigyelés","Observe"),base.x+25.,base.y+h-32.,21,HONEY,ui.bold)
		ui.glyph("next",base+Vector2(w-37.,h-38.),HONEY)
	elif enlarged:
		ui.fit_label(text,base.x+17.,image.end.y+38.,w-34.,23,HONEY if hover or now else PAPER,ui.bold)
		if section==4:
			ui.paragraph(app.word(item.text),Vector2(base.x+17.,image.end.y+66.),w-34.,16,21.,DIM,ui.common,3)
		else:
			ui.fit_label(atlas.latin[item.species],base.x+17.,image.end.y+70.,w-32.,18,DIM,ui.common)
			ui.label(ui.either("Fajlap","Field note"),base.x+17.,image.end.y+99.,16,PAPER if ui.hot=="note_"+str(item.species) else HONEY,ui.bold)
			ui.glyph("info",Vector2(box.end.x-31.,image.end.y+93.),HONEY,.83)
			ui.region("note_"+str(item.species),Rect2(base.x+7.,image.end.y+74.,w-14.,39.))
	else:
		ui.fit_label(text,base.x+16.,box.end.y-18.,w-31.,22,HONEY if hover or now else PAPER,ui.bold)
	if now and not main:
		var pin=base+Vector2(32.,32.)
		ui.draw_circle(pin,17.,HONEY,true,-1.,true)
		ui.glyph("check",pin,INK,.94)

func fast_links(p:Vector2):
	var a=(["Bee eye   X","Macros   K","Meadow   J","Flowers   N","Field edge   G","Tunnels   U"] if en() else ["Méhszem   X","Makrók   K","A rét   J","Vadvirágok   N","Rétszél   G","Járatok   U"])
	var actions=["eye_macro","detail_walk","flower_walk","field_walk","prairie","underground"]
	for i in actions.size():
		ui.text_button(actions[i],Rect2(p+Vector2(i*185.,0),Vector2(174.,55.)),a[i])
	var text=ui.either("Bejárás   Enter","Tour   Enter") if app.nest.active or app.nest.at_gate else (ui.either("Berepülés   Enter","Fly in   Enter") if rig.is_garden() else ui.either("Kirepülés   Enter","Fly out   Enter"))
	ui.text_button("travel",Rect2(p+Vector2(1110.,0.),Vector2(240.,55.)),text,true)
func draw():
	var pos=ui.size*.5-Vector2(854.,470.)
	rail(pos)
	var p=pos+Vector2(358.,0.)
	var title=(TITLES_EN if en() else TITLES_HU)[section]
	ui.label(title,p.x,p.y+65.,48,PAPER,ui.title)
	ui.circle_button("back",p+Vector2(1325.,43.),"close")
	if pages()>1:
		ui.circle_button("first_set",p+Vector2(1045.,44.),"prev")
		ui.label("%d    /    %d"%[page+1,pages()],p.x+1143.,p.y+52.,23,PAPER,ui.bold,1)
		ui.circle_button("second_set",p+Vector2(1241.,44.),"next")
	elif section==0:
		ui.label(ui.either("ROVARKALAUZ","INSECT GUIDE"),p.x+1163.,p.y+52.,17,DIM,ui.bold,2)
		mark(1,p+Vector2(1199.,45.),HONEY)
		if ui.region("all_insects",Rect2(p.x+1000.,p.y+16.,234.,59.)):ui.stroke(p+Vector2(1054.,71.),p+Vector2(1210.,71.),HONEY,2.)
	var rows=ceili(float(amount())/columns())
	var step=1367./columns()
	var dy=738./rows
	for i in amount():
		var card=Rect2(p+Vector2(step*(i%columns()),108.+floori(float(i)/columns())*dy),Vector2(step-17.,dy-16.))
		draw_card(i,card)
	if section==0:fast_links(p+Vector2(0.,875.))
	else:
		ui.stroke(p+Vector2(.0,853.),p+Vector2(1350.,853.),LINE,1.3)
		ui.glyph("info",p+Vector2(15.,903.),HONEY)
		var message=ui.either("Kattints a képre a megfigyeléshez, az i jelre a rövid leíráshoz.","Select a picture to visit, or its info icon for a short field note.")
		if section==4:message=ui.either("A rét felől is besétálhatsz a járatba. Az Enter elindítja a vezetett bejárást.","You can walk in from the meadow. Press Enter at the entrance for a guided tour.")
		if section==5:message=ui.either("A görgővel közelíthetsz, a Shift és a görgő együtt az élességet állítja.","Use the wheel to zoom or hold Shift while scrolling to adjust focus.")
		ui.fit_label(message,p.x+44.,p.y+911.,975.,20,DIM,ui.common)
		ui.text_button("open_map",Rect2(p.x+1067.,p.y+875.,283.,55.),ui.either("A rét térképe    F2","Meadow map    F2"))
