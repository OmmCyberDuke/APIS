extends RefCounted

# Models share the centimetre coordinate system of the APIS colony. Each variant
# is a single draw surface. Repeated clusters share mesh and material resources.
const PROP_SHADER := preload("res://shaders/termite_props.gdshader")
const ARRAY_KEYS := [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR,
	Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX]
var _meshes: Dictionary = {}
var _material := ShaderMaterial.new()

func _init() -> void:
	_material.shader = PROP_SHADER

func _model(kind: String, seed_id: int) -> MeshInstance3D:
	var label := kind + str(posmod(seed_id, 3))
	if not _meshes.has(label):
		var path := "res://art/termite_props_" + label + ".geo"
		var f := FileAccess.open(path, FileAccess.READ)
		assert(f != null, "Missing garden model: " + path)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		for key in ARRAY_KEYS:
			arrays[key] = f.get_var(false)
		assert(f.get_position() == f.get_length(), "Incomplete mesh: " + path)
		f.close()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, _material)
		_meshes[label] = mesh
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = _meshes[label]
	if kind != "fragment":
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(label + str(seed_id))
		node.rotation.y = rng.randf_range(-PI, PI)
		node.scale = Vector3(rng.randf_range(.94, 1.04), rng.randf_range(.92, 1.05), rng.randf_range(.94, 1.04))
	return node

func comb(seed_id: int) -> Node3D:
	return _model("comb", seed_id)

func eggs(seed_id: int) -> Node3D:
	return _model("eggs", seed_id)

func grass(seed_id: int) -> Node3D:
	return _model("grass", seed_id)

# Local X axis along the long edge for gripping between mandibles.
func fragment(seed_id: int) -> Node3D:
	return _model("fragment", seed_id)
