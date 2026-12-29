extends RefCounted
const Stream=preload("instance_data.gd")

var _meshes: Dictionary = {}
var _materials: Dictionary = {}
# All variants and leg weights were assembled before packing the APK.
# One visible model is shared across every repeated instance.
var _tiles: Dictionary = {}
const PLOTS="res://geo/plots.bin"
var plots:Dictionary={}
var plot_reads:Dictionary={}
var plot_misses:PackedStringArray=[]
var baking:=false

func open_plots():
	plot_reads.clear()
	plot_misses.clear()
	baking=OS.has_feature("editor") and "bake_tiles" in OS.get_cmdline_user_args()
	if not baking and FileAccess.file_exists(PLOTS):
		var source=FileAccess.open(PLOTS,FileAccess.READ)
		plots=source.get_var(false)
		source.close()
		if plots.is_empty():push_error("Empty vegetation cache")

func close_plots():
	if baking:
		var store=FileAccess.open(PLOTS,FileAccess.WRITE)
		store.store_var(plots,false)
		print("APIS Plots ",plots.size()," groups / ",store.get_position()," bytes")
		store.close()
	else:
		for id in plots:
			if not plot_reads.has(id):push_error("Unused vegetation group "+id)
		if not plot_misses.is_empty():push_error("Missing vegetation groups "+str(plot_misses))
		if OS.has_feature("editor") and "plot_audit" in OS.get_cmdline_user_args():
			print("APIS Plots loaded ",plots.size()," groups / ",plot_reads.size()," accessed / ",plot_misses.size()," missing")
			for id in plot_reads:
				if plot_reads[id]>1:print("APIS Shared plot ",id," read ",plot_reads[id]," times")
	plots.clear()

func fetch_plot(id:String)->Dictionary:
	# Multiple material layers may use the same positions. In particular
	# sage_down reads the same plot as sage. Raw seed files are editor-only.
	# Hold the shared transforms until the last consumer has been built.
	if not plots.has(id):
		if not baking:plot_misses.append(id)
		return {}
	plot_reads[id]=int(plot_reads.get(id,0))+1
	return plots[id]
func _init():
	_tiles=JSON.parse_string(FileAccess.get_file_as_string("res://mobile_geometry/pieces.json"))

func shape(name:String)->ArrayMesh:
	if not _meshes.has(name):
		var object: ArrayMesh = load("res://mobile_geometry/"+name+".res")
		if not object:push_error("Missing surface "+name)
		_meshes[name]=object
	return _meshes[name]

func tiles(name:String)->Array[ArrayMesh]:
	var parts:Array[ArrayMesh]=[]
	if not _tiles.has(name):
		parts.append(shape(name))
		return parts
	for i in int(_tiles[name]):parts.append(shape(name+"_%02d"%i))
	return parts

func material(name: String, maps := {}) -> ShaderMaterial:
	if not _materials.has(name):
		var m = ShaderMaterial.new()
		m.shader = load("res://shaders/" + name + ".gdshader")
		for target in maps:
			var path = "res://art/" + maps[target]
			m.set_shader_parameter(target, load(path))
		_materials[name] = m
	return _materials[name]

# GLES shadows land on both sides of submillimetre petals. Let the
# flower receive the insects' shadows but omit its own thin caster.
func petal_shadow(mat:Material)->bool:
	return RenderingServer.get_current_rendering_method()=="gl_compatibility" and mat==_materials.get("flora")

func single(parent: Node3D, model: String, mat: Material, pos := Vector3.ZERO, shadows := true) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.name = model
	i.mesh = shape(model)
	i.material_override = mat
	if not shadows or petal_shadow(mat): i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(i)
	i.position = pos
	return i

func batch(parent: Node3D, model: String, mat: Material, count: int, shadows := true) -> MultiMeshInstance3D:
	var i := MultiMeshInstance3D.new()
	i.name = model
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = shape(model)
	Stream.configure(mm,count)
	i.multimesh = mm
	i.material_override = mat
	if not shadows or petal_shadow(mat): i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(i)
	return i

# Plants displaced by the new mound grow around the toe. Keep the same
# transform for every representation of a plant, including its pollen.
const Survey=preload("prairie.gd")
# Keep the stems at all three levels of detail in register. Only the
# roots of nearby plants are displaced. A flower is never removed.
# Coordinates, rather than instance numbers, survive fresh vegetation bakes.
func bank(plants:PackedFloat32Array,data:String):
	if not (data.ends_with("_field") or data.begins_with("botany_") or data.begins_with("grassland_") or data.begins_with("prairie_bloom")):return
	for p in range(0,plants.size(),16):
		var x=plants[p+3]
		if x> -70. or x< -330.:continue
		var z=plants[p+11]
		var point=Vector2(x,z)
		var dst=point
		if z>80. and z<258.:
			var stag=Vector2(-129.,201.)
			var fire=Vector2(-224.,138.)
			var habitat=stag if point.distance_squared_to(stag)<point.distance_squared_to(fire) else fire
			var da=point-habitat
			var d=da.length()
			var r0=25.82 if habitat==stag else 17.48
			if d<r0+.41:
				# Slight angular dispersion leaves tufts beside the log.
				var turn=sin(x*21.84-z*.349)
				var az=atan2(da.y,da.x)+turn*.234
				dst=habitat+Vector2(cos(az),sin(az))*(r0+2.057+3.121*turn+.211*d)
		if data=="poppy_field":
			if point.distance_squared_to(Vector2(-253.01,-164.86))<.011:dst+=Vector2(-1.27,-16.2)
			if point.distance_squared_to(Vector2(-224.91,-146.99))<.011:dst+=Vector2(12.74,9.33)
		if data=="sage_field" and point.distance_squared_to(Vector2(-294.57,53.98))<.011:
			dst+=Vector2(-7.74,20.44)
		if dst!=point:
			plants[p+7]+=Survey.soil(dst)-Survey.soil(point)
			plants[p+3]=dst.x
			plants[p+11]=dst.y

# The approach to the observation window crosses the original flower bed.
# Move individual roots to the edge of the bed. The anchor, pollen load,
# foliage and every LOD of a plant receive the same ground-height correction.
const VERGE={
	"sage3":["sage",Vector2(35.,4.),Vector2(34.,-29.5)],
	"sage4":["sage",Vector2(38.,8.),Vector2(37.1,-40.2)],
	"umbel4":["umbel_field",Vector2(51.91,2.313),Vector2(49.8,-51.8)],
	"umbel5":["umbel_field",Vector2(42.46,-5.375),Vector2(64.5,-35.6)],
	"drop4":["drop",Vector2(48.,15.),Vector2(48.,46.2)],
	"poppy4":["poppy",Vector2(56.,-12.),Vector2(57.7,-23.9)],
	"barley":["grain",Vector2(55.314,5.306),Vector2(57.5,35.42)],
	"oatA":["oats",Vector2(62.955,-1.068),Vector2(63.67,-28.4)],
	"oatB":["oats",Vector2(48.443,-6.806),Vector2(48.3,-29.4)],
	"oatC":["oats",Vector2(45.81,-12.656),Vector2(36.7,-20.3)],
	"oatD":["oats",Vector2(59.144,8.97),Vector2(70.5,23.1)]}

func verge_shift(label:String)->Vector3:
	if not VERGE.has(label):return Vector3.ZERO
	var item=VERGE[label]
	var source:Vector2=item[1]
	var dest:Vector2=item[2]
	return Vector3(dest.x-source.x,Survey.soil(dest)-Survey.soil(source),dest.y-source.y)

func verge(plants:PackedFloat32Array,data:String):
	if data not in ["sage","umbel_field","poppy","drop","grain","oats"]:return
	for label in VERGE:
		var record=VERGE[label]
		if data!=record[0]:continue
		for i in range(0,plants.size(),16):
			var base=Vector2(plants[i+3],plants[i+11])
			if base.distance_squared_to(record[1])>.0004:continue
			var shift=verge_shift(label)
			plants[i+3]+=shift.x
			plants[i+7]+=shift.y
			plants[i+11]+=shift.z
			break

func replant(plants:PackedFloat32Array,data:String=""):
	verge(plants,data)
	bank(plants,data)
	for start in range(0,plants.size(),16):
		var x=plants[start+3]+523.
		var z=plants[start+11]+507.
		if absf(x)>139. or z< -139. or z>210.:continue
		if x*x+z*z>=139.*139. and x*x+(z-138.)*(z-138.)*.325>=38.*38.:continue
		var seed=sin(x*21.56+z*736.912)*433.795
		var angle=lerpf(-1.25,4.38,seed-floorf(seed))
		var span=143.5+fmod(absf(seed*135.08),103.5)
		var dst=span*Vector2(cos(angle),-sin(angle))-Vector2(523.,507.)
		plants[start+7]+=Survey.soil(dst)-Survey.terrain(x-523.,z-507.)
		plants[start+3]=dst.x
		plants[start+11]=dst.y

# Partition a static instance buffer by ground position. The renderer frustum-culls
# each patch independently for both the eye and the individual shadow cascades.
func sectors(parent:Node3D,model:String,mat:Material,data:String,shadows:bool,cell:float,margin:float,double_sided:=false)->Array:
	var id=data+"@"+str(cell)
	var groups=fetch_plot(id)
	if groups.is_empty():
		groups=arrange_plots(data,cell)
		if baking:plots[id]=groups
	var nodes=[]
	for key in groups:
		var buf:PackedFloat32Array=groups[key]
		var item=batch(parent,model,mat,buf.size()/16,shadows)
		var switchable=data.begins_with("botany_") or data.begins_with("grassland_")
		if switchable or data in ["daisy_detail","poppy","sage"]:
			# Request a CPU mirror before the initial upload, without a GPU readback.
			item.multimesh.get_instance_transform(0)
		Stream.send(item.multimesh,buf)
		if switchable:item.set_meta("stems",buf)
		item.extra_cull_margin=margin
		if double_sided and shadows and not petal_shadow(mat):item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		nodes.append(item)
	return nodes

func arrange_plots(data:String,cell:float)->Dictionary:
	var plants=PackedFloat32Array()
	# Several seed files use identical shaders, buffers and transforms.
	# Combine before tiling so each spatial cell can go to the renderer once.
	for name in data.split("+"):
		var aligned="land_"+name
		if FileAccess.file_exists("res://geo/"+aligned+".inst"):name=aligned
		var f=FileAccess.open("res://geo/"+name+".inst",FileAccess.READ)
		var field:PackedFloat32Array=f.get_var(false)
		f.close()
		replant(field,name)
		plants.append_array(field)
	var groups={}
	for start in range(0,plants.size(),16):
		var key=Vector2i(floori(plants[start+3]/cell),floori(plants[start+11]/cell))
		if not groups.has(key):groups[key]=PackedFloat32Array()
		groups[key].append_array(plants.slice(start,start+16))
	return groups

func instances(parent: Node3D, model: String, mat: Material, data := "", shadows := true) -> MultiMeshInstance3D:
	if data == "": data = model
	var f := FileAccess.open("res://geo/" + data + ".inst", FileAccess.READ)
	var xf: PackedFloat32Array = f.get_var(false)
	f.close()
	var i = batch(parent, model, mat, xf.size() / 16, shadows)
	Stream.send(i.multimesh,xf)
	return i
