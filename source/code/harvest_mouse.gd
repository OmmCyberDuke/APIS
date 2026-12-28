extends RefCounted

# Geometry and material resources are reused by all individuals.
func create(geo,seed_id:int)->Node3D:
	var mouse=MeshInstance3D.new()
	mouse.name="Micromys_"+str(seed_id)
	mouse.mesh=geo.shape("harvest_mouse")
	mouse.material_override=geo.material("harvest_mouse",{"horizon_map":"meadow_2_8k.hdr"})
	mouse.extra_cull_margin=6.9
	mouse.set_instance_shader_parameter("character",fposmod(.548+float(seed_id)*2.39996323,TAU))
	return mouse

