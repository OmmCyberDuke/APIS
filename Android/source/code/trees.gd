extends Node3D
# Branch skeletons and leaf origins are shared by all three levels of detail.
const Prairie=preload("prairie.gd")
const TAXA=["oak","birch","cherry","pine","fir","shrub","orchard"]
const BARK=["jolcham_oak_bark_01","birch_bark","sakura_bark","pine_bark","fir_tree_01","tree_small_02","bark_brown_01"]
const HEIGHT=[809.,917.,614.,972.,867.,453.]
const SPREAD=[423.,285.,326.,269.,241.,222.]
# x, z, direction, height ratio, radial ratio
const HOST=Vector2(224.,-943.)
const EDGE=[
	[0,224,-943,0.,1.,1.],
	[4,-2021,-750,.69,1.05,.776],[3,-1534,-1291,2.4,.861,.893],
	[1,-1396,-1283,1.1,.843,.754],[5,-1285,-959,.71,1.167,.481],
	[0,-946,-1593,1.69,1.381,1.43],[3,-604,-1815,3.8,1.21,.961],
	[4,-414,-1896,2.,1.02,1.11],[4,-752,-1442,4.34,.491,.617],
	[0,332,-1306,.82,1.08,1.091],[2,-78,-1618,5.92,.767,.753],
	[5,291,-1064,.9,.80,.794],[1,517,-1174,4.56,.593,.693],
	[1,672,-1327,1.54,.837,.846],[1,887,-1661,3.76,1.163,.991],
	[5,1180,-1254,4.017,.91,.957],[0,1576,-1224,3.38,1.16,1.06],
	[3,1759,-789,6.,1.04,.86],[3,1827,-518,.99,.883,.967],
	[3,1988,-312,1.61,1.21,1.251],[1,1724,-466,5.65,.634,.603],
	[0,1688,162,5.96,.862,.891],[5,1401,329,1.13,.683,.722],
	[2,1413,849,1.83,1.119,1.082],[1,1757,1015,5.1,.683,.807],
	[1,1219,1462,.924,.939,.917],[0,1064,1729,3.11,1.379,1.173],
	[5,1288,1381,3.179,1.12,1.032],[3,607,1851,1.73,.928,.894],
	[5,401,1476,2.39,.896,.928],[2,52,1802,.73,.697,.826],
	[1,-396,1885,3.51,1.16,.884],[1,-231,1933,4.85,.803,.659],
	[3,-904,1512,2.94,1.041,.953],[4,-937,1641,.519,.914,.793],
	[4,-1401,1346,3.294,1.16,1.12],[2,-1867,1013,3.148,.83,.917],
	[2,-1252,379,-1.03,.862,.831],[5,-1021,318,2.26,.782,.743],
	[1,-1468,627,5.32,.68,.827],[1,-1493,496,1.391,.731,.671],
	[1,-1958,-554,.47,.943,.853],[1,-1427,-337,2.63,1.17,.933],
	[5,-1715,-429,4.669,.943,1.003],[5,97,-1489,5.12,.811,.982],
	[5,-982,-1792,3.03,1.029,1.143],[2,-1304,-1741,4.3,.814,.768],
	[0,-1955,134,2.904,1.173,1.25],[1,-1694,962,1.82,.83,.872],
	[1,-1646,572,2.67,.668,.77],[1,-1526,-491,4.65,.892,.717],
	[2,-1108,-1153,3.911,1.126,1.05],[1,-600,-1589,2.83,.792,.876],
	[2,-346,-1276,.122,1.285,1.11],[0,166,-1802,4.481,.931,.889],
	[1,848,-1373,.443,.653,.592],[0,1811,-157,3.7,1.17,1.174],
	[2,1849,487,5.32,.947,1.114],[1,1369,1047,2.78,1.016,.9],
	[3,1045,1450,5.883,1.082,1.106],[2,802,1310,1.412,.752,.831],
	[1,119,1473,5.613,.728,.618],[1,-452,1391,3.89,.919,.864],
	[0,-717,1141,5.78,.837,.966],[2,-1465,955,4.417,.726,.789],
	[1,-1099,1212,4.89,1.017,.979],[2,-1562,40,4.31,.943,1.14]]
var orchard:MeshInstance3D
var orchard_meshes:Array=[]
var orchard_detail:=2
var parts:Array=[]
var materials:Dictionary={}
var forms:Dictionary={}
# A welded contact surface is shared by the camera and focus picker.
# It follows the real buttresses and forks. Fine twigs remain passable.
var hulls:Dictionary={}
var bounds_world:Array[AABB]=[]
var contacts:Array=[]

func register_tree(label:String,pose:Transform3D):
	if not hulls.has(label):
		var raw:=FileAccess.get_file_as_bytes("res://geo/touch_"+label+".inst")
		assert(raw.size()>4)
		var data:=raw.slice(4).decompress(raw.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
		var faces:=data.to_vector3_array()
		var shell:=TriangleMesh.new()
		if not shell.create_from_faces(faces):
			push_error("Missing trunk envelope "+label)
			return
		var bounds:=AABB(faces[0],Vector3.ZERO)
		for p in faces:bounds=bounds.expand(p)
		hulls[label]=[shell,bounds.grow(.15)]
	var entry:Array=hulls[label]
	bounds_world.append(pose*entry[1])
	contacts.append([entry[0],pose,pose.affine_inverse(),pose.basis.inverse().transposed()])

func bark_hit(start:Vector3,finish:Vector3)->Dictionary:
	var nearest:=INF
	var found:={}
	for j in bounds_world.size():
		if bounds_world[j].intersects_segment(start,finish)==null:continue
		var record:Array=contacts[j]
		var inv:Transform3D=record[2]
		var touch:Dictionary=record[0].intersect_segment(inv*start,inv*finish)
		if touch.is_empty():continue
		var point:Vector3=record[1]*touch.position
		var d:=start.distance_squared_to(point)
		if d>=nearest:continue
		nearest=d
		found={"where":point,"normal":(record[3]*touch.normal).normalized(),"distance":sqrt(d)}
	return found

const RAYS:=[Vector2.ZERO,Vector2(1.,.0),Vector2(-1.,.0),Vector2(.0,1.),Vector2(.0,-1.),Vector2(.707,.707),Vector2(.707,-.707),Vector2(-.707,.707),Vector2(-.707,-.707)]
func slide(start:Vector3,target:Vector3)->Vector3:
	var travel:=target-start
	if travel.length_squared()<.000000001:return target
	var close:=[]
	var span:=AABB(start,Vector3.ZERO).expand(target).grow(5.43)
	for j in bounds_world.size():
		if bounds_world[j].intersects(span):close.append(contacts[j])
	if close.is_empty():return target
	# Sweep a small disc, including its centre and its perimeter. Recheck
	# the straight segment to the projected destination at a fork. A fast
	# step must not cut through the bark on the inside of a bend.
	var safe:=start
	for i in 4:
		var length:=travel.length()
		if length<.000015:break
		var axis:=travel/length
		var side:=axis.cross(Vector3.UP if absf(axis.y)<.8 else Vector3.RIGHT).normalized()*1.371
		var up:=side.cross(axis)
		var shortest:=length
		var normal:=Vector3.ZERO
		for record in close:
			var inv:Transform3D=record[2]
			var from:=inv*start
			var to:=inv*(start+axis*(length+4.06))
			for offset:Vector2 in RAYS:
				var spread:=inv.basis*(side*offset.x+up*offset.y)
				var hit:Dictionary=record[0].intersect_segment(from+spread,to+spread)
				if hit.is_empty():continue
				var distance:float=(record[1].basis*(hit.position-from-spread)).length()
				var plane:Vector3=(record[3]*hit.normal).normalized()
				var gap:=minf(4.05,(1.478 if offset==Vector2.ZERO else .617)/maxf(.145,absf(plane.dot(axis))))
				if distance-gap<shortest:
					shortest=maxf(.0,distance-gap)
					normal=plane
		if shortest>=length:return start+travel
		safe=start+axis*shortest
		var adjusted:=axis*shortest+(axis*(length-shortest)).slide(normal)
		if adjusted.distance_squared_to(travel)<.00000001:break
		travel=adjusted
	return safe

func surface(geo,i:int,section:String)->ShaderMaterial:
	var key=TAXA[i]+section
	if materials.has(key):return materials[key]
	var shader="trunk"
	var texture=BARK[i]
	if section=="0":texture+="_branch"
	if section=="leaf" or section=="1":
		if i<3:shader="woodland"
		else:
			shader="sprigs"
			texture=["pine_tree_01_twig","fir_tree_01_twig","tree_small_02_leaves"][i-3]
	var m:ShaderMaterial=geo.material(shader).duplicate()
	m.set_shader_parameter("tree",i)
	if shader!="woodland":
		var path="res://art/"+texture
		var suffix="_4k.jpg" if shader=="trunk" and i!=5 else "_2k.jpg"
		m.set_shader_parameter("skin",load(path+"_diff"+suffix))
		m.set_shader_parameter("detail",load(path+"_nor_gl"+suffix))
		if shader=="trunk":
			m.set_shader_parameter("profile",load("res://art/"+BARK[i]+"_relief.png"))
			if i==1:
				m.set_shader_parameter("foot",load("res://art/bark_willow_02_diff_2k.jpg"))
				m.set_shader_parameter("base_normal",load("res://art/bark_willow_02_nor_gl_2k.jpg"))
				m.set_shader_parameter("base_profile",load("res://art/bark_willow_02_relief.png"))
		else:m.set_shader_parameter("coverage",load(path+"_alpha_2k.png"))
	materials[key]=m
	return m

func detail_level(level:int):
	for key in materials:
		if key.ends_with("wood") or key.ends_with("0") or key.ends_with("2"):
			materials[key].set_shader_parameter("relief_quality",level)

func build(geo):
	name="Liget"
	for record in EDGE:
		var i:int=record[0]
		var at:=Vector2(record[1],record[2])
		var base=Vector3(at.x,Prairie.soil(at)-1.,at.y)
		var parent=Node3D.new()
		parent.name=TAXA[i]+str(parts.size()+1)
		add_child(parent)
		parent.position=base
		parent.rotation.y=record[3]
		parent.scale=Vector3(record[5],record[4],record[5]*(1.+.096*sin(record[3]*17.)))
		var key:="forest_shrub20" if i==5 else ("forest_hostwood0" if at==HOST else "forest_"+str(TAXA[i])+"wood0")
		register_tree(key,parent.transform)
		var limbs=[]
		for group in (["0","1","2"] if i==5 else ["wood","leaf"]):
			var label="forest_"+("host" if at==HOST else TAXA[i])+group
			if not forms.has(label):
				forms[label]=[geo.shape(label+"0"),geo.shape(label+"1"),geo.shape(label+"2")]
			var plant=geo.single(parent,label+"2",surface(geo,i,group))
			if group=="leaf" or group=="1":plant.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			limbs.append([plant,forms[label]])
		var size=(874. if at==HOST else HEIGHT[i])*record[4]
		var r=(496. if at==HOST else SPREAD[i])*record[5]
		parts.append([base,size,r,2,limbs])
func orchard_tree(parent,geo):
	register_tree("boughs",Transform3D.IDENTITY)
	orchard_meshes=[geo.shape("boughs"),geo.shape("boughs_mid"),geo.shape("boughs_lo")]
	orchard=geo.single(parent,"boughs_lo",surface(geo,6,"wood"))

func refresh(eye:Vector3,fov:float,look:Vector3,focus:float):
	var tangent=tan(deg_to_rad(fov*.5))
	var cone=tangent*2.087
	var tree_base:=Vector3(-229.,clampf(eye.y,-28.,345.),60.)
	var extent:float=maxf(.0,eye.distance_to(tree_base)-16.)*tangent
	var level:=0 if extent<(46. if orchard_detail==0 else 41.) else (1 if extent<(122. if orchard_detail<2 else 108.) else 2)
	if orchard and level!=orchard_detail:
		orchard.mesh=orchard_meshes[level]
		orchard_detail=level
	for entry in parts:
		var trunk:Vector3=entry[0]
		var height:float=entry[1]
		var radius:float=entry[2]
		var axis=trunk+Vector3.UP*clampf(eye.y-trunk.y,.0,height)
		var d=eye.distance_to(axis)
		var off=trunk+Vector3.UP*(.551*height)-eye
		var along=look.dot(off)
		var r=maxf(radius,.595*height)
		var in_focus=(along>=-r and off.length_squared()-along*along<pow(maxf(.0,along)*cone+r,2.))
		var span=maxf(.0,d-radius*clampf((eye.y-trunk.y)/height,.0,.724))*tangent
		var old:int=entry[3]
		if not in_focus or (focus>0. and d>focus*4.32+radius*1.12):span=maxf(span,368.)
		var next=0 if span<(111. if old==0 else 96.) else 1 if span<(322. if old<2 else 286.) else 2
		if old!=next:
			entry[3]=next
			for branch in entry[4]:branch[0].mesh=branch[1][next]
