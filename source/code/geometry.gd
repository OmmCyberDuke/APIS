extends RefCounted

var _meshes: Dictionary = {}
var _materials: Dictionary = {}
var _plant_indices: Dictionary = {}
var _lod_scale:=.62

func _init():
	var file="res://geo/forest.lod"
	if FileAccess.file_exists(file) and "full_plants" not in OS.get_cmdline_user_args():
		var lod=FileAccess.open_compressed(file,FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
		_plant_indices=lod.get_var(false)
		lod.close()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("foliage_scale="):_lod_scale=clampf(float(arg.trim_prefix("foliage_scale=")),.1,2.)

func mesh_data(name: String)->FileAccess:
	var path="res://geo/" + name + ".geo"
	var f = FileAccess.open(path, FileAccess.READ)
	assert(f, "Missing mesh: " + name)
	# Support both the raw art export and its verified, compact Zstandard version.
	if f.get_32()>0x3fffffff:
		f.close()
		f=FileAccess.open_compressed(path,FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
	else:f.seek(0)
	return f

func load_array(f:FileAccess, label:="")->ArrayMesh:
	var a = []
	a.resize(Mesh.ARRAY_MAX)
	for i in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX]:
		a[i] = f.get_var(false)
	# Additional fractions identify rigid leg links. The original component
	# number of every UV pair and all material indices are preserved.
	if label in ["worker1","worker2","queen1","queen2","drone1","drone2"]:
		var size:int=a[Mesh.ARRAY_VERTEX].size()*8
		var bones:=FileAccess.get_file_as_bytes("res://geo/joints_"+label+".inst").decompress(size,FileAccess.COMPRESSION_DEFLATE)
		assert(bones.size()==size,"Leg rig "+label)
		if bones.size()==size:a[Mesh.ARRAY_TEX_UV2]=bones.to_vector2_array()
	var model = ArrayMesh.new()
	var lods={}
	if label!="sward" and _plant_indices.has(label):
		var saved=_plant_indices[label]
		# Raw artwork can be rendered before re-baking LODs in a new build.
		if a[Mesh.ARRAY_VERTEX].size()==saved[0] and a[Mesh.ARRAY_INDEX].size()==saved[1]:
			for size in saved[2]:lods[size*_lod_scale]=saved[2][size]
		_plant_indices.erase(label)
	var flags=0
	if label.begins_with("fauna_"):
		var weights="res://geo/rig_"+label+".inst"
		if FileAccess.file_exists(weights):
			a[Mesh.ARRAY_CUSTOM0]=FileAccess.get_file_as_bytes(weights)
			assert(a[Mesh.ARRAY_CUSTOM0].size()==a[Mesh.ARRAY_VERTEX].size()*4)
			flags=Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods,flags)
	return model

func shape(name: String) -> ArrayMesh:
	if not _meshes.has(name):
		var f=mesh_data(name)
		_meshes[name]=load_array(f,name)
		f.close()
	return _meshes[name]

func tiles(name:String)->Array[ArrayMesh]:
	# Tile borders share identical vertex data. Only the indices are local.
	var f=mesh_data(name)
	var count=f.get_32()
	if count>256:
		count=1
		f.seek(0)
	var parts:Array[ArrayMesh]=[]
	for i in count:parts.append(load_array(f))
	assert(f.get_position()==f.get_length(),"Unread mesh in "+name)
	f.close()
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

func single(parent: Node3D, model: String, mat: Material, pos := Vector3.ZERO, shadows := true) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.name = model
	i.mesh = shape(model)
	i.material_override = mat
	if not shadows: i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(i)
	i.position = pos
	return i

func batch(parent: Node3D, model: String, mat: Material, count: int, shadows := true) -> MultiMeshInstance3D:
	var i := MultiMeshInstance3D.new()
	i.name = model
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = shape(model)
	mm.instance_count = count
	i.multimesh = mm
	i.material_override = mat
	if not shadows: i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	var nodes=[]
	var total=0
	for key in groups:
		var buf:PackedFloat32Array=groups[key]
		var item=batch(parent,model,mat,buf.size()/16,shadows)
		var switchable=data.begins_with("botany_") or data.begins_with("grassland_")
		if switchable or data in ["daisy_detail","poppy","sage"]:
			# The renderer retains a CPU mirror after per-instance access.
			# Request it while the buffer is empty. Otherwise a mesh change
			# can wait for a GPU readback, even with our own bounding box.
			item.multimesh.get_instance_transform(0)
		item.multimesh.buffer=buf
		if switchable:item.set_meta("stems",buf)
		item.extra_cull_margin=margin
		if double_sided and shadows:item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		total+=buf.size()
		nodes.append(item)
	assert(total==plants.size(),"Incomplete plants "+data)
	return nodes

func instances(parent: Node3D, model: String, mat: Material, data := "", shadows := true) -> MultiMeshInstance3D:
	if data == "": data = model
	var f := FileAccess.open("res://geo/" + data + ".inst", FileAccess.READ)
	var xf: PackedFloat32Array = f.get_var(false)
	f.close()
	var i = batch(parent, model, mat, xf.size() / 16, shadows)
	i.multimesh.buffer = xf
	return i
