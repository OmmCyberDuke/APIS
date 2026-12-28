extends RefCounted

# Erinaceus roumanicus, centimetres, +Y up, rostrum towards -Z.
const NOSE=Vector3(0.,2.61,-14.54)
const EYE=Vector3(1.814,4.897,-10.671)
const SHADER=preload("res://shaders/hedgehog.gdshader")

var material:ShaderMaterial

func create(geo,seed_id:int)->Node3D:
	if not material:
		material=ShaderMaterial.new()
		material.shader=SHADER
	var animal=MeshInstance3D.new()
	animal.name="KeletiSün"+str(seed_id)
	animal.mesh=geo.shape("hedgehog")
	animal.material_override=material
	animal.extra_cull_margin=4.7
	animal.set_instance_shader_parameter("phase",fposmod(2.39996323*seed_id,TAU))
	return animal
