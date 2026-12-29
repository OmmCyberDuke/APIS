extends Node3D
var bunches := []
var near_bunches := []
var vegetation := []
var pasture:=Node3D.new()
var horizon:=Node3D.new()
var margin_flowers:=preload("field.gd").new()
var field_manager:=preload("field.gd").new()
var heads: Array=[]
var precision: Array=[]
var sepals: Array=[]
var stands=preload("stands.gd").new()
var coppice=preload("trees.gd").new()
var floor_node
var geo
func build(geometry):
	geo = geometry
	add_child(pasture)
	var earthy=geo.material("earth",{
		"dirt":"leafy_grass_diff_2k.jpg",
		"pores":"leafy_grass_nor_gl_2k.jpg",
		"matte":"leafy_grass_rough_2k.jpg"
	})
	floor_node=geo.single(pasture,"sward",earthy,Vector3.ZERO,false)
	var grass = geo.material("grass",{
		"blade":"grass_medium_02_diffuse_2k.jpg",
		"striations":"grass_medium_02_nor_gl_2k.jpg"
	})
	for tuft in ["bent","fescue","hay","straw","dunes"]:
		var seeds=PackedStringArray()
		for i in 8:seeds.append(tuft+str(i))
		var grouped="+".join(seeds)
		if tuft in ["bent","fescue"]:
			var patches=geo.sectors(pasture,tuft,grass,grouped,true,214.,4.7)
			near_bunches.append_array(patches)
			bunches.append_array(patches)
		else:
			var patches=geo.sectors(pasture,"hay",grass,grouped,false,381. if tuft=="hay" else 519.,6.)
			bunches.append_array(patches)
	for stem in ["grain","oats","grainfar","oatsfar"]:
		var far_away=stem.ends_with("far")
		vegetation.append_array(geo.sectors(pasture,stem,grass,stem,not far_away,749. if far_away else 211.,8.))
	var layers={
		"grass_medium_01":[0,2,4,5],"grass_medium_02":[0,2,3,4],
		"dandelion_01":[0,1,2],"weed_plant_02":[0,1,3],
		"nettle_plant":[0,1,4,5],"shrub_sorrel_01":[1,4,5]}
	for layer in layers:
		var folio=geo.material("meadow_leaf").duplicate()
		var files={"diffuse_map":"diffuse_2k.jpg","leaf_mask":"alpha_2k.png","veins":"nor_gl_2k.jpg","wax":"rough_2k.jpg"}
		for param in files:
			folio.set_shader_parameter(param,load("res://art/"+layer+"_"+files[param]))
		for v in layers[layer]:
			var label=layer+"_"+str(v)
			vegetation.append_array(geo.sectors(pasture,label,folio,label,true,346.,5.73,true))
	# Rain held on a leaf. The leaf, the wet caps, feet and mouthparts all
	# share a local frame and a single wind sample at the attachment point.
	var maps={"diffuse_map":"weed_plant_02_diffuse_2k.jpg",
		"leaf_mask":"weed_plant_02_alpha_2k.png","veins":"weed_plant_02_nor_gl_2k.jpg","wax":"weed_plant_02_rough_2k.jpg"}
	var broad=preload("blossom.gd")
	var leaf=geo.single(pasture,"dock",geo.material("dock",maps),broad.WATER)
	var water=geo.material("dew",{"diffuse_map":maps.diffuse_map,"near_sky":"meadow_2_8k.hdr"})
	var shadow_bytes=FileAccess.get_file_as_bytes("res://geo/shade_drops.bin")
	if shadow_bytes.size()==2048*1280*3:
		var projected=Image.create_from_data(2048,1280,false,Image.FORMAT_RGB8,shadow_bytes)
		projected.generate_mipmaps()
		geo.material("dock").set_shader_parameter("beads",ImageTexture.create_from_image(projected))
	else:push_error("Water shadow map incomplete")
	var rays=FileAccess.get_file_as_bytes("res://geo/dewlight.bin")
	if rays.size()==256*256*2:
		var light=Image.create_from_data(256,256,false,Image.FORMAT_RH,rays)
		light.generate_mipmaps()
		water.set_shader_parameter("focused_light",ImageTexture.create_from_image(light))
	else:push_error("Water lighting data incomplete")
	var drops=geo.single(pasture,"dew",water,broad.WATER,false)
	for item in [leaf,drops]:
		item.basis=broad.WATER_PLANE
		item.extra_cull_margin=1.5
		vegetation.append(item)
	leaf.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	var bloom=geo.material("flora",{
		"ray_pigment":"flower_ursinia_diffuse_2k.jpg",
		"papillae":"flower_ursinia_nor_gl_2k.jpg"
	})
	# Cycles baked surface slopes, cell reflectance and branching vein masks.
	var field=FileAccess.get_file_as_bytes("res://geo/epidermis.bin")
	if field.size()==2048*2048*4:
		var atlas=Image.create_from_data(2048,2048,false,Image.FORMAT_RGBA8,field)
		atlas.generate_mipmaps()
		var relief=ImageTexture.create_from_image(atlas)
		bloom.set_shader_parameter("tissue_atlas",relief)
		grass.set_shader_parameter("tissue_atlas",relief)
	else:push_error("Incomplete petal atlas")
	var open_head=geo.shape("daisy_mature")
	var visitor=JSON.parse_string(FileAccess.get_file_as_string("res://geo/blooms.json"))["daisy9"]
	var ripe=Vector3(visitor[0],visitor[1],visitor[2])
	# Pollination hosts retain the same stalk, leaves and petal pattern.
	# Godot switches indexed levels of that plant rather than replacing it.
	for host in geo.sectors(pasture,"daisy_detail",bloom,"daisy_detail",true,1.,5.,true):
		var xf=host.multimesh.get_instance_transform(0)
		var tip=xf*Vector3(.071,37.58,.161)
		if tip.distance_to(ripe)<.05:host.multimesh.mesh=open_head
		heads.append(host)
		precision.append([host,tip,xf.basis.y.length(),host.multimesh.mesh,geo.shape("daisy"),12.9,4.27])
		vegetation.append(host)
	for pl in geo.sectors(pasture,"sage_down",bloom,"sage",false,1.,5.):
		var xf=pl.multimesh.get_instance_transform(0)
		sepals.append([pl,xf*Vector3(0.,35.32,0.),xf*Vector3(.06,52.7,1.008),xf.basis.y.length()])
		pl.visible=false
	for kind in ["daisy","poppy","sage","drop","buttercup"]:
		var plants=geo.sectors(pasture,kind,bloom,kind,true,1. if kind in ["poppy","sage"] else 41.,7.)
		vegetation.append_array(plants)
		if kind in ["poppy","sage"]:
			for pl in plants:
				var xf=pl.multimesh.get_instance_transform(0)
				var height=46. if kind=="poppy" else 44.6
				precision.append([pl,xf*Vector3(0.,height,0.),xf.basis.y.length(),pl.multimesh.mesh,geo.shape(kind+"mid"),14.7 if kind=="poppy" else 12.62,5.67 if kind=="poppy" else 11.6])
	pasture.add_child(stands)
	stands.build(geo)
	field_manager.build(pasture,geo,bloom,grass)
	vegetation.append(field_manager.state)
	pasture.add_child(horizon)
	horizon.name="Mezsgye"
	var sunset=geo.material("horizon")
	margin_flowers.build(horizon,geo,bloom,grass,sunset)
	geo.sectors(horizon,"horizon_oats",sunset,"horizon_oats",false,445.,7.1)
	vegetation.append(horizon)
	var hedges=Node3D.new()
	pasture.add_child(hedges)
	hedges.name="Erdőszegély"
	var brush=geo.material("margin",{"carpet":"leafy_grass_diff_2k.jpg"})
	geo.single(hedges,"margin_soil",brush,Vector3.ZERO,false)
	for label in ["wood0","wood1","wood2","hay0","hay1","short","patch0","patch1","patch2"]:
		var id="margin_"+label
		geo.sectors(hedges,id,brush,id,false,865.,12.7)
	vegetation.append(hedges)
	pasture.add_child(coppice)
	coppice.build(geo)
	coppice.orchard_tree(self,geo)
	var canopy=geo.single(self,"leaves",geo.material("canopy"))
	canopy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED

func flower_resolution(eye:Vector3,fov:float,look:Vector3,focus:float):
	if not visible or not pasture.visible:return
	var scale=tan(deg_to_rad(fov*.5))
	var aspect=get_viewport().get_visible_rect().size.aspect()
	var cone=scale*sqrt(1.+aspect*aspect)
	coppice.refresh(eye,fov,look,focus)
	stands.refresh(eye,fov,look)
	field_manager.refresh(eye,look,scale,focus,cone)
	margin_flowers.refresh(eye,look,scale,focus,cone)
	# Macro petals and glandular hairs should not be submitted four times
	# as shadow casters outside the field of view. A lighter, matching mesh
	# keeps each stem and its shadow in place. Use a little hysteresis.
	for item in precision:
		var plant:MultiMeshInstance3D=item[0]
		var ray:Vector3=item[1]-eye
		var span:float=ray.length()*scale/maxf(.44,item[2])
		var aim=ray.dot(look)
		var radius:float=item[2]*item[6]
		var in_shot:=aim>=-radius and ray.length_squared()-aim*aim<pow(maxf(.0,aim)*cone+radius,2.)
		if not in_shot:span=maxf(span,21.)
		elif focus>.1 and aim>focus*1.52:
			span*=lerpf(1.,5.4,smoothstep(1.52,3.24,aim/focus))
		var was:bool=plant.multimesh.mesh==item[3]
		var full:bool=span<item[5]*(1.23 if was else 1.)
		if full!=was:plant.multimesh.mesh=item[3] if full else item[4]
		var bias=lerpf(1.,.51,smoothstep(8.7,30.9,span))
		if absf(plant.lod_bias-bias)>.027:plant.lod_bias=bias
	for item in sepals:
		var plant:MultiMeshInstance3D=item[0]
		var line=Geometry3D.get_closest_point_to_segment(eye,item[1],item[2])
		var distance=6.9 if plant.visible else 5.86
		var ray:Vector3=(item[1]+item[2])*.5-eye
		var aim=ray.dot(look)
		var buffer:float=12.4*item[3]
		var visible_head:=aim>-buffer and ray.length_squared()-aim*aim<pow(maxf(.0,aim)*cone+buffer,2.)
		if focus>.1 and aim>focus*2.7:visible_head=false
		plant.visible=visible_head and (eye.distance_to(line)-1.53*item[3])*scale<distance*item[3]
