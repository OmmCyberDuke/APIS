extends Node3D

var walls := {}
var frames := []
var wood: ShaderMaterial
var geo
const PITCH := 3.5
const TOP := 42.546
const MIDDLE := 25.718

func build(geometry):
	geo = geometry
	wood = geo.material("timber", {
		"pine":"Wood096_4K-JPG_Color.jpg", "pine_n":"Wood096_4K-JPG_NormalGL.jpg","pine_r":"Wood096_4K-JPG_Roughness.jpg",
		"old":"rough_wood_diff_4k.jpg","old_n":"rough_wood_nor_gl_4k.jpg","old_r":"rough_wood_rough_4k.jpg",
		"peel":"wood_peeling_paint_weathered_diff_2k.jpg","peel_n":"wood_peeling_paint_weathered_nor_gl_2k.jpg",
		"patina":"metal_plate_02_diff_2k.jpg","patina_n":"metal_plate_02_nor_gl_2k.jpg","patina_r":"metal_plate_02_rough_2k.jpg"
	})
	for panel in ["front","back","west","east","roof","floor","stand"]:
		walls[panel] = geo.single(self,panel,wood)
	for index in 10:
		var frame := Node3D.new()
		frame.name = "Frame"+str(index+1)
		add_child(frame)
		frame.position.x = PITCH*(float(index)-4.5)
		for height in ["deep","medium"]:
			geo.single(frame,"frame_"+height,wood)
		frames.append(frame)
		# Conservative inner volumes, entirely inside wood and wax. The
		# occluders ride the physical frames, including visibility changes.
		mask(frame,Vector3(0.,13.61,0.),Vector3(.35,20.,42.1))
		mask(frame,Vector3(0.,34.32,0.),Vector3(.35,12.41,42.1))
	# Keep the entrance, shutter opening and viewing alleys unobstructed.
	for sign_z in [-1.,1.]:
		mask(self,Vector3(.0,21.9,24.21*sign_z),Vector3(40.78,40.31,.86))
	mask(self,Vector3(-19.61,21.9,0.),Vector3(.92,40.45,46.))
	mask(self,Vector3(0.,43.1,0.),Vector3(40.92,.68,49.12))
	mask(self,Vector3(0.,-.88,0.),Vector3(37.,.81,49.2))

func mask(parent:Node3D,at:Vector3,size:Vector3):
	var obstacle=OccluderInstance3D.new()
	var volume=BoxOccluder3D.new()
	volume.size=size
	obstacle.occluder=volume
	obstacle.position=at
	parent.add_child(obstacle)
