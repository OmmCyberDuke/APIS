extends Node3D
# Plant origins and camera targets are expressed in the same cm frame as the hive.
const SITES=[
	["machaon","Fecskefarkú lepke","Papilio machaon","Az alsó szárny hegyes nyúlványa mellett vörös szemfolt ül. A szárnypikkelyek tetőcserépként fedik egymást.",126,162,73,-0.694],
	["io","Nappali pávaszem","Aglais io","Nyitott szárnnyal négy nagy szemfoltot mutat. Ha összecsukja a szárnyait, sötét fonákjuk száraz levélre emlékeztet.",198,99,62,-1.161],
	["icarus","Közönséges boglárka","Polyommatus icarus","A hím szárnyának kék fénye a pikkelyek finom szerkezetén keletkezik. A fonákon fehér karikás fekete pontok sorakoznak.",277,74,63,-1.419],
	["stellatarum","Kacsafarkú szender","Macroglossum stellatarum","A szárnyát sebesen rezgetve lebeg a virág előtt. Hosszú pödörnyelvével onnan is eléri a nektárt, ahová nem tud leszállni.",302,-34,73,-1.85],
	["violacea","Kék fadongó","Xylocopa violacea","Sötét szárnya kékeslilán villan. A nőstény száraz fába rágja a járatait, ott készíti el utódainak a bölcsőket.",264,-121,57,-1.282],
	["aurata","Aranyos rózsabogár","Cetonia aurata","A zöldes arany szín a fény irányával változik. A szárnyfedőkön apró fehéres harántvonások szakítják meg a fémes fényt.",207,-218,68,-1.34],
	["italicum","Csíkos pajzsospoloska","Graphosoma italicum","A háton hosszú fekete csíkok futnak, a hasoldalon pontok sorakoznak. Szúró-szívó szájszervével főleg ernyősök terméseiből táplálkozik.",117,-279,64.7,-2.47],
	["mantis","Imádkozó sáska","Mantis religiosa","A háromszögletű fej a nyakán szabadon fordul. Az első pár láb tüskés combja és lábszára fogóként záródik össze.",-58,-274,62,-1.438],
	["viridissima","Zöld lombszöcske","Tettigonia viridissima","A hajszálvékony csápja hosszabb a testénél. Az elülső lábszáron, a térd alatt találod a hallószerv apró réseit.",-144,-239,56,-1.471],
	["sanguineum","Vörös katona-szitakötő","Sympetrum sanguineum","Az érett hím potroha vörös és a vége felé kiszélesedik. Fekete lábaival kapaszkodik, két pár szárnyát nyugalomban is kiterjeszti.",-229,-159,57.4,-1.869],
	["splendens","Sávos szitakötő","Calopteryx splendens","A hím szárnyának közepén kék sáv húzódik. A két nagy összetett szem között széles rés látszik.",-267,-52,68.3,-2.083],
	["crabro","Európai lódarázs","Vespa crabro","Az erős rágóval farostokat fejt le. A nyállal összedolgozott rostokból könnyű, papírszerű fészekfal készül.",-276,31,34.4,-1.116],
	["apterus","Verőköltő bodobács","Pyrrhocoris apterus","A vörös alapon fekete pontok és háromszögek rajzolódnak ki. A legtöbb kifejlett bodobácsnak rövid a szárnya.",-224,138,4.2,0.49],
	["cervus","Nagy szarvasbogár","Lucanus cervus","A hím két ágas rágójával emeli fel vetélytársát. A könyökben megtört csáp végén fésűszerű lemezeket láthatsz.",-129,201,13,-1.62],
	["coccinella","Hétpettyes katicabogár","Coccinella septempunctata","Egy petty közös a két fedőszárnyon. Felszálláskor a fedőszárnyak szétnyílnak, alóluk a hártyás hátsó szárnyak bontakoznak ki."],
	["vanessa","Bogáncslepke","Vanessa cardui","A fonákon apró szemfoltok sorakoznak. A sűrű szőrű első pár lábat a torhoz húzza, négy lábbal támaszkodik a virágra."],
	["syrphid","Ékfoltos zengőlégy","Episyrphus balteatus","A nőstény összetett szemei között keskeny sáv húzódik. Az első pár szárnyával repül, a hátsó pár billérré módosult."],
	["bombus","Földi poszméh","Bombus terrestris","A sárga szalagok közül az egyik a toron fut, a másik a potrohon. A potrohvég szőrei fehér foltot alkotnak."],
	["worker","Háziméh","Apis mellifera","A röpdeszkán pihenő dolgozó hátsó lábán sárga virágporcsomót láthatsz. Az összetett szem apró lencséi között finom szőrszálak merednek kifelé."],
	["termite","Termeszkatona","Macrotermes michaelseni","Az őr a rágóival védi a járatot. Összetett szeme nincs, a környezetében történteket a csápjaival is érzékeli."]]
const SPECIALISTS=14
const SENTINEL=19
var watch:Array=[]
var view_axis:=Vector3.ZERO

const Stride=preload("res://code/stride.gd")
var walking=Stride.new()
const Membrane=preload("res://shaders/membrane.gdshader")
const Shell=preload("res://shaders/omma.gdshader")
var first:int=21
var world
var prairie
var stations=[]
var portrait:=false
var moth_stroke:=Vector4.ZERO
var subject_base:=0
var wind_time:=0.

static func xyz(a):
	return Vector3(float(a[0]),float(a[1]),float(a[2]))

func has(index:int)->bool:
	return index>=first and index<first+stations.size()

func location(i:int)->Vector3:
	return stations[i].base.origin

func attach(mesh:String,parent:Node3D,mat:ShaderMaterial):
	var body=world.geo.single(parent,mesh+"_l",mat)
	var full=world.geo.shape(mesh)
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	body.extra_cull_margin=6.7
	body.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	return [body,body.mesh,full]

func populate(root,field):
	world=root
	prairie=field
	name="A rét rovarai"
	first=field.guide.size()
	subject_base=field.subjects.size()
	for i in SPECIALISTS:
		var entry=SITES[i]
		var key:String=entry[0]
		var on_ground=field.location(Vector2(entry[4],entry[5]))
		var base=Transform3D(Basis(Vector3.UP,entry[7]),on_ground+Vector3.UP*entry[6])
		var cfg="res://geo/omma_"+key+".json"
		var data=JSON.parse_string(FileAccess.get_file_as_string(cfg))
		var group=Node3D.new()
		group.name=entry[2]
		add_child(group)
		group.transform=base
		var m=ShaderMaterial.new()
		m.shader=Shell
		m.set_shader_parameter("species",i)
		if i in [1,11,12,13]:
			m.set_shader_parameter("bark_map",load("res://art/bark_brown_01_diff_2k.jpg"))
			m.set_shader_parameter("bark_normal",load("res://art/bark_brown_01_nor_gl_2k.jpg"))
		m.set_shader_parameter("antenna",xyz(data.ax))
		if data.has("wing"):m.set_shader_parameter("wing",xyz(data.wing))
		if data.has("pivot"):m.set_shader_parameter("hinge",xyz(data.pivot))
		if data.has("left"):m.set_shader_parameter("left_ax",xyz(data.left))
		m.set_shader_parameter("panorama",load("res://art/meadow_2_8k.hdr"))
		m.set_shader_parameter("light_dir",world.day.sun.global_transform.basis.z)
		var table={"base":base,"group":group,"material":m,"eye":xyz(data.eye),"aim":xyz(data.aim),
			"macro":xyz(data.macro),"camera":xyz(data.camera),"angle":float(data.angle),
			"pivot":xyz(data.get("pivot",[0.,0.,0.])),"minimum":float(data.min_cm),"ready":true,"parts":[],"film":null}
		if data.has("legs"):walking.configure(data,m)
		for layer in [["p","pigment_map"],["n","cuticle_map"],["o","cavity_map"],["v","ventral_map"],["t","tissue_map"]]:
			var image="res://art/omma_"+key+"_"+layer[0]+".jpg"
			if ResourceLoader.exists(image):m.set_shader_parameter(layer[1],load(image))
		table.parts.append(attach("omma_"+key,group,m))
		var plant="perch_"+key
		table.parts.append(attach(plant,group,m))
		if data.get("film",false):
			var foil=ShaderMaterial.new()
			foil.shader=Membrane
			for id in ["species","left_ax","wing","panorama","light_dir"]:
				foil.set_shader_parameter(id,m.get_shader_parameter(id))
			var skin=attach("film_"+key,group,foil)
			skin[0].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			table.parts.append(skin)
			table.film=foil
		stations.append(table)
		field.guide.append([base*table.camera,base*table.aim,table.angle,entry[1],entry[2],entry[3],Vector3.ZERO])
		field.subjects.append([base*table.aim,table.aim.distance_to(table.camera)*.257])
		field.subjects.append([base*table.eye,table.minimum*.362])

# The final six entries use the living insects already in the scene.
# They follow the same wind, gait and pose as every other viewpoint.
func connect_colony():
	var visits=world.visitors
	for soldier in world.nest.life.flock:
		if soldier[3]=="sentry":
			watch=soldier
			break
	assert(not watch.is_empty())
	var bee={"eye":[.39712,.32685,.18711],"aim":[-.059,.277,.01],"macro":[.75412,.58385,1.22811],"camera":[1.749,1.91,2.669],"angle":25.27,"min_cm":.071}
	var bumble={"eye":[.4276,.2761,.1601],"aim":[-.056,.271,.011],"macro":[.883,.47,.731],"camera":[1.841,1.353,2.191],"angle":26.17,"min_cm":.071}
	# A soldier has no compound eye. The relief at the front of the head
	# and the mandible roots are the points of interest at high magnification.
	var termite={"eye":[.018,.153,-.468],"aim":[.0,.158,-.043],"macro":[.552,.429,-1.099],"camera":[1.647,.757,-1.47],"angle":28.24,"min_cm":.069}
	for data in [visits.lady.cfg,visits.cardui_info,visits.episyrphus,bumble,bee,termite]:
		var i=stations.size()
		var base=visitor_frame(i,0.)
		var entry=SITES[i]
		var item={"base":base,"eye":xyz(data.eye),"aim":xyz(data.aim),"macro":xyz(data.macro),"camera":xyz(data.camera),
			"angle":float(data.angle),"pivot":xyz(data.get("pivot",[0.,0.,0.])),"minimum":float(data.min_cm),"ready":true}
		stations.append(item)
		prairie.guide.append([base*item.camera,base*item.aim,item.angle,entry[1],entry[2],entry[3],Vector3.ZERO])
		prairie.subjects.append([base*item.aim,item.aim.distance_to(item.camera)*.257])
		prairie.subjects.append([base*item.eye,item.minimum*.362])
	assert(stations.size()==SITES.size())

func visitor_frame(i:int,t:float)->Transform3D:
	var visits=world.visitors
	match i:
		14:return visits.lady.path(0,t)
		15:return visits.vanessa_pose(t)
		16:return visits.syrphid_pose(false,t)
		17:return visits.bumble_pose(0,t)
		18:
			var api=world.bees
			var loc=Vector3(api.guards[0][0],.001,api.guards[0][1])
			return Transform3D(api.horizontal(api.sentry_angle(t)),loc)
		SENTINEL:
			var theta:float=watch[2]+.12*sin(2.*t+watch[4])+.055*cos(t*4.8+watch[4])
			var orientation=Basis(Vector3.UP,theta).scaled(watch[0].scale)
			return Transform3D(orientation,world.nest.ORIGIN+watch[1])
	return Transform3D.IDENTITY

func contact(i:int,t:float)->Vector3:
	var item=stations[i]
	var p:Vector3=item.eye
	match i:
		14,15:return p
		16:
			var hub:Vector3=item.pivot
			return hub+world.visitors.feeding_dip(t)*(p-hub)
		17:return p+Vector3.UP*(.0048*sin(3.63*t+2.42))
		18:return visitor_frame(18,t).affine_inverse()*world.bees.eye_pose(t).origin
		SENTINEL:
			var origin=Vector3(0.,.191,-.1355)
			var seed=watch[0].phase
			var horizontal=Basis(Vector3.UP,-.093*sin(2.17*t+seed+.54*cos(4.31*t)))
			var tilt=Basis(Vector3.RIGHT,.035*cos(4.46*t+seed))
			return origin+tilt*horizontal*(p-origin)+Vector3.UP*(.0011*1.6*sin(t*3.23+seed))
	return p


func sample(i:int,raw:float)->Vector3:
	var t=world.passage.face_clock(raw)
	var phase=2.793*i
	var offset=Vector3(sin(1.33*t+phase)+.295*sin(3.42*t+.73*phase),.006*sin(t*1.77+phase),.49*cos(t*1.7+phase)+.23*sin(2.97*t+phase))
	var power=smoothstep(12.,61.,float(SITES[i][6]))
	return offset*.153*power

# Between three open buddleia florets. Lift the tip clear before the
# next insertion. The body and tongue do not use the same path.
func hawk_flow(t:float)->Vector4:
	var cycle=fposmod(t*.576+0.125,4.)
	var phase=cycle-floorf(cycle)
	var n=int(cycle)
	var sequence=[0.,1.,0.,-1.,0.]
	var change=smoothstep(.633,.925,phase)
	var u=lerpf(sequence[n],sequence[n+1],change)
	var lift=sin(PI*smoothstep(.539,.989,phase))
	return Vector4(u*.726,-u*.081+.732*lift,u*.0139-.312*lift,lift)

func motion(i:int,t:float)->Vector3:
	if i==3:
		var s=hawk_flow(t)
		return Vector3(s.x+.115*sin(10.31*t+.187*sin(32.*t))+.044*sin(4.66*t),s.y*.59+.075*sin(11.13*t)+.051*cos(4.451*t),
			s.z+.092*sin(8.15*t+.417)+.064*cos(13.45*t))
	return Vector3.ZERO

func frame(i:int,raw:float)->Transform3D:
	if i>=SPECIALISTS:return visitor_frame(i,world.passage.face_clock(raw))
	var pos:Transform3D=stations[i].base
	var t=world.passage.face_clock(raw)
	pos.origin+=sample(i,raw)+pos.basis*motion(i,t)
	if i==12:pos=pos*Stride.route(walking.steps(t))
	return pos

func wings(i:int,t:float)->Vector4:
	# Feeding swallowtail, a basking peacock, and a blue opening after
	# a closed rest. Angular speed also controls the trailing-edge lag.
	var u=fposmod(t,9.371)
	var angle=.17
	var velocity=0.
	if i==0:
		var flutter=sin(t*22.672+.349*sin(t*4.231))
		var envelope=smoothstep(.916,1.33,u)*(1.-smoothstep(2.612,3.041,u))+.926*smoothstep(6.171,6.311,u)*(1.-smoothstep(6.822,7.194,u))
		var pulse=.816*(smoothstep(4.034,4.649,u)-smoothstep(5.115,5.779,u))
		angle=.194+envelope*(.474+.473*flutter)+pulse+.059*sin(t*3.64)
		velocity=envelope*cos(t*22.672+.349*sin(t*4.231))
	elif i==1:
		var shield=smoothstep(4.64,4.979,u)-smoothstep(6.342,7.217,u)
		angle=.092+.039*cos(t*3.547)+1.373*shield+.275*(smoothstep(1.58,1.924,u)-smoothstep(2.197,2.791,u))
	else:
		var close=smoothstep(2.416,3.117,u)-smoothstep(6.219,6.983,u)
		angle=.28+1.178*close+.092*sin(t*5.31)*(1.-close)+.052*sin(t*2.114)
	return Vector4(minf(1.487,angle),velocity,sin(2.13*t+.71*i),0.)

func tilt_head(t:float)->Vector4:
	# Saccades separated by long, slightly swaying holds.
	var a=fposmod(t,12.737)
	var yaw_angle=.064+.342*smoothstep(1.122,1.583,a)-.773*smoothstep(3.62,4.114,a)+.157*smoothstep(5.091,5.468,a)+.527*smoothstep(7.843,8.29,a)-.253*smoothstep(11.957,12.513,a)
	var pitch_angle=.092*sin(t*.718+.291*sin(6.11*t))+.046*cos(3.448*t)
	return Vector4(yaw_angle+.022*cos(4.861*t),pitch_angle,-yaw_angle*.228+.061*sin(t*1.573),.071*sin(3.347*t))

func odonata(i:int,t:float)->Vector4:
	# Two short lateral head sweeps and a longer visual fixation, with
	# independent roll as the supporting reed sways.
	var a=fposmod(t+(1.827 if i==10 else .0),9.916)
	var pan=.16*(smoothstep(1.622,1.861,a)-smoothstep(3.178,3.407,a))-.228*(smoothstep(5.017,5.186,a)-smoothstep(7.617,7.919,a))
	return Vector4(pan+.021*cos(5.34*t),.05*cos(t*2.813)-.035,.056*sin(t*4.324)-pan*.411,.0)

func perching(i:int,t:float)->Vector4:
	var u=fposmod(t,8.314)
	var v=sin(t*3.747+sin(t*.814))
	if i==9:
		var flutter=(smoothstep(3.649,3.861,u)-smoothstep(4.328,4.728,u))
		var balance=smoothstep(1.934,2.369,u)-smoothstep(4.87,5.842,u)
		var primary=flutter*(.174+.157*sin(t*37.7238))
		var hind=flutter*(.157+.153*sin(t*37.7238-1.446))
		return Vector4(-.096+.007*v+.271*balance+primary,-.157+.011*v+.249*balance+hind,flutter*cos(t*37.7238),balance)
	if i==10:
		var flare=smoothstep(3.819,4.417,u)-smoothstep(5.782,6.372,u)
		var hind=smoothstep(3.841,4.383,u)-smoothstep(5.717,6.378,u)
		var hint=smoothstep(1.138,1.236,u)-smoothstep(1.436,1.748,u)
		return Vector4(.019+flare*.924+.147*hint,.013+hind*.943+.081*hint,.16*v,.417*v-.789*hint)
	if i==4:
		var flutter=(smoothstep(.764,.967,u)-smoothstep(1.524,1.676,u))+(smoothstep(6.713,6.938,u)-smoothstep(7.16,7.387,u))
		var fan=.291*(smoothstep(2.146,2.526,u)-smoothstep(4.713,5.647,u))
		var angle=.407+.039*v+fan+flutter*(.38+.311*sin(36.17*t))
		return Vector4(angle,angle*.943-.056,.217*v+.37*flutter*cos(36.17*t),.748*v)
	if i==11:
		var fan=(smoothstep(3.917,4.223,u)-smoothstep(4.815,5.687,u))
		var angle=.213+.049*v+fan*.476
		return Vector4(angle,angle*.943-.016,.117*v-.16*fan,.611*v)
	return Vector4(.018+.019*v,.034+.017*v,.187*v,.0)

func face(i:int,t:float)->Vector4:
	if i==8:
		var cycle=fposmod(t,11.616)
		var scan=smoothstep(.79,1.417,cycle)-smoothstep(3.61,4.077,cycle)-.839*(smoothstep(6.44,6.971,cycle)-smoothstep(7.687,8.371,cycle))
		var sense=smoothstep(1.626,2.117,cycle)-smoothstep(3.813,4.417,cycle)
		var bite=smoothstep(7.14,7.86,cycle)-smoothstep(9.634,10.117,cycle)
		return Vector4(scan*.163+.021*cos(t*4.624),-.174*sense+.087*bite+.042*sin(2.677*t),.073*sin(t*2.832)-.037*scan,bite+.618*sense)
	if i==5:
		var cycle=fposmod(t,9.614)
		var dip=smoothstep(.771,1.162,cycle)-smoothstep(3.681,4.102,cycle)
		var lift=smoothstep(4.312,4.747,cycle)-smoothstep(5.752,6.643,cycle)
		var tap=.426+.481*sin(5.131*t+.61*sin(8.131*t))
		return Vector4(.103*sin(2.193*t)+.079*dip,.096*dip-.229*lift+.079*tap,.071*cos(2.781*t),.0)
	if i==13:
		var cycle=fposmod(t,13.314)
		var rear=smoothstep(.63,1.973,cycle)-smoothstep(4.382,5.071,cycle)
		var trace=smoothstep(8.086,8.732,cycle)-smoothstep(10.876,11.876,cycle)
		return Vector4(.048*sin(t*1.711)+.043*rear-.038*trace,-.063-.223*rear-.084*trace+.014*sin(t*4.123),.038*cos(t*1.359)+.026*trace,.0)
	var u=fposmod(t,6.341)
	if i==4:
		var probe=smoothstep(.193,.614,u)-smoothstep(2.017,2.557,u)-.834*(smoothstep(3.691,4.184,u)-smoothstep(5.413,5.874,u))
		return Vector4(.172*probe+.051*cos(4.816*t),.098*sin(3.817*t)+.079*probe,.073*cos(4.913*t),.0)
	if i==11:
		var hold=1.-(smoothstep(3.61,4.1,u)-smoothstep(4.843,5.416,u))
		var gnaw=hold*(.5+.497*sin(16.754*t+1.316*sin(3.414*t)))
		return Vector4(.083*sin(3.374*t),gnaw*.027-.017-(1.-hold)*.198,.029*sin(4.418*t),gnaw)
	return tilt_head(t) if i==7 else odonata(i,t)

func head_rotation(i:int,raw:float)->Basis:
	var p=face(i,world.passage.face_clock(raw))
	return Basis(Vector3(0.,0.,1.),p.z)*Basis(Vector3.RIGHT,p.y)*Basis(Vector3.UP,-p.x)

func portrait_mark(i:int,raw:float)->Vector3:
	if i!=7:return eye_point(i,raw)
	# Centre the first view on the bridge between the two compound eyes.
	# Wheel zoom still converges on the moving cornea via near_eye().
	var pivot:Vector3=stations[i].pivot
	var bridge=Vector3(.06694,2.57136,2.31817)
	return frame(i,raw)*(pivot+head_rotation(i,raw)*(bridge-pivot))

func zoom_mark(i:int,raw:float)->Vector3:
	if i!=7:return eye_point(i,raw)
	# The pseudopupil changes as the mantis turns. A fixed surface vertex
	# drifts out of frame at full zoom. The visible spot is the point on
	# the ellipsoid whose normal points to the lens. Model in centimetres.
	var tab=stations[i]
	var spin=head_rotation(i,raw)
	var cornea=spin*Basis(Vector3(.708891,.224732,-.668558),
		Vector3(.007264,.945505,.325528),Vector3(.705281,-.23562,.668627))
	var radii=Vector3(.144661,.160601,.151517)
	var centre:Vector3=tab.pivot+spin*(tab.eye-tab.pivot)-cornea.z*radii.z
	var normal=cornea.transposed()*(tab.macro-tab.eye)
	var shell=radii*(normal*radii).normalized()
	return frame(i,raw)*(centre+cornea*shell)

func scan_offset(i:int,raw:float)->Vector3:
	if i>=SPECIALISTS:return contact(i,world.passage.face_clock(raw))-stations[i].eye
	if i not in [4,5,7,8,9,10,11,13]:return Vector3.ZERO
	var rel=stations[i].eye-stations[i].pivot
	return head_rotation(i,raw)*rel-rel

func eye_point(i:int,raw:float)->Vector3:
	var eye:Vector3=stations[i].eye
	if i==6:
		var t=world.passage.face_clock(raw)
		eye+=Vector3(.0,.0033*sin(t*3.146+.533*sin(t*1.547)),.0026*sin(t*2.15))
	return frame(i,raw)*(eye+scan_offset(i,raw))

func next(index:int,step:int=1):
	var i=wrapi(index-first+step,0,stations.size()) if has(index) else (0 if step>0 else stations.size()-1)
	show_site(i,false)

func show_site(i:int,close:=false):
	prairie.observe(world,first+i)
	if close:
		portrait=true
		var rig=world.observer
		var tab=stations[i]
		var tr=frame(i,rig.camera_time)
		var target=portrait_mark(i,rig.camera_time)
		if i==7:rig.eye=target+tr.basis*(tab.macro-tab.eye)
		else:rig.eye=tr*tab.macro+tr.basis*scan_offset(i,rig.camera_time)
		rig.look(target)
		view_axis=-(tr.basis.inverse()*rig.direction()).normalized()
		rig.fov=24.6
		rig.wanted_fov=rig.fov
		rig.lens_distance=rig.radius
		rig.start_portrait()
		rig.update_lens(1.)
		if world.ui:world.ui.view_changed()

func minimum(index:int)->float:
	return stations[index-first].minimum

# Start on the dorsal framing, then move toward the open side of the
# head as magnification increases. Reversing the wheel retraces the arc.
func bearing(rig,model:Transform3D,ratio:float):
	var out=view_axis
	if not portrait and ratio>1.:
		var i=rig.field_view-first
		var b=stations[i]
		var close_dir:Vector3=(b.macro-b.eye).normalized()
		var z=log(maxf(1.,ratio))
		var weight=smoothstep(.062,1.574,z)
		if i in [0,1,2,15]:
			# During the upstroke the wing closes inward. Pass in front
			# of the antenna before turning obliquely to the cornea.
			var bridge=Vector3(.198,.417,.887).normalized()
			var curve=view_axis.slerp(bridge,weight)
			var after=bridge.slerp(close_dir,weight)
			out=curve.slerp(after,weight).normalized()
		else:out=view_axis.slerp(close_dir,weight).normalized()
	var d=-(model.basis*out).normalized()
	rig.yaw=atan2(d.x,-d.z)
	rig.pitch=clampf(asin(clampf(d.y,-1.,1.)),-1.551,1.551)

func align(rig,initial:=false):
	var i:int=rig.field_view-first
	var current=frame(i,rig.camera_time)
	# Keep the axis in the animal's local frame. Accumulating tiny world
	# translations over a long flight would eventually move off the cornea.
	if initial:view_axis=(stations[i].camera-stations[i].aim).normalized()
	var ratio=rig.portrait_span/maxf(.0001,rig.radius*tan(deg_to_rad(rig.fov*.5))) if rig.portrait_zoom and not initial else 1.
	bearing(rig,current,ratio)
	var home:Vector3=portrait_mark(i,rig.camera_time) if portrait else current*stations[i].aim
	rig.focus=home
	rig.eye=home-rig.direction()*rig.radius
	if initial:rig.start_portrait()
	else:rig.portrait_home=home-rig.anchor_last


func refresh(eye:Vector3,fov:float,raw:float):
	wind_time=world.passage.face_clock(raw)
	var slope=tan(deg_to_rad(fov*.5))
	for i in stations.size():
		var s=stations[i]
		if i>=SPECIALISTS:
			var pose=frame(i,raw)
			prairie.subjects[subject_base+i*2][0]=pose*s.aim
			prairie.subjects[subject_base+i*2+1][0]=pose*contact(i,wind_time)
			continue
		var group:Node3D=s.group
		var tr:Transform3D=frame(i,raw)
		var shift=motion(i,wind_time)
		group.transform=Transform3D(tr.basis,tr.origin-tr.basis*shift)
		if s.parts.size()>0:
			s.parts[0][0].position=shift
			if i==12:
				group.transform=s.base
				s.parts[0][0].transform=Stride.route(walking.steps(wind_time))
		var anchor:Vector3=tr*s.aim
		var close=eye_point(i,raw)
		prairie.subjects[subject_base+i*2][0]=anchor
		prairie.subjects[subject_base+i*2+1][0]=close
		var coverage=minf(eye.distance_to(anchor),eye.distance_to(close))*slope
		if coverage<108.:
			s.material.set_shader_parameter("time_s",wind_time)
			if i==12 and s.ready:walking.update(s.material,wind_time)
			if i<=2:s.material.set_shader_parameter("stroke",wings(i,wind_time))
			if i in [4,5,7,8,9,10,11,13]:s.material.set_shader_parameter("pose",face(i,wind_time))
			if s.film:
				var spread=perching(i,wind_time)
				s.material.set_shader_parameter("stroke",spread)
				s.film.set_shader_parameter("stroke",spread)
				s.film.set_shader_parameter("time_s",wind_time)
			if i==3:
				var flow=hawk_flow(wind_time)
				s.material.set_shader_parameter("seek",Vector3(flow.x,flow.y,flow.z)-shift)
				# Reduce the angle before committing it to 32-bit uniforms.
				var a=fposmod(wind_time*TAU*73.26+2.67*sin(wind_time*6.108)+.639*sin(11.34*wind_time),TAU)
				moth_stroke=Vector4(a,flow.w,0.,0.)
				s.material.set_shader_parameter("stroke",moth_stroke)
		for j in s.parts.size():
			var layer=s.parts[j]
			var obj:MeshInstance3D=layer[0]
			var cutoff=(15.4 if j==0 or (s.film and j==s.parts.size()-1) else 8.6)*(1. if world.quality==2 else .8)
			var full=coverage<cutoff*(1.17 if obj.mesh==layer[2] else 1.)
			var next_mesh=layer[2] if full else layer[1]
			if obj.mesh!=next_mesh:obj.mesh=next_mesh


# Sub-frame time only for the fastest wingbeats. All other anatomy,
# the camera, the flower, and the wind stay on the selected instant.
func shutter(seconds:float):
	if stations.size()<=3:return
	if world.visitors.lady.wing:world.visitors.lady.wing.set_shader_parameter("shutter_delta",seconds)
	if world.visitors.fly_skin:
		world.visitors.fly_skin.set_shader_parameter("shutter_delta",seconds)
		world.visitors.fly_film.set_shader_parameter("shutter_delta",seconds)
	var ray=moth_stroke
	ray.x+=seconds*TAU*73.26
	stations[3].material.set_shader_parameter("stroke",ray)
