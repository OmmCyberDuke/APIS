extends Node3D
# One world space in centimetres. The entrance, including its bend, is
# cut into the same signed volume as the hillslope that the user sees.
# Layer 1 is the meadow, 2 the flying bees and 4 the cutaway comb.
# Reserve a separate light layer for underground galleries.
const EARTH_LAYER=8
const ORIGIN=Vector3(-523.,-55.273033,-470.)
const Site=preload("prairie.gd")
const PORCH=Vector3(1.26,23.2,88.)
var axis_x:PackedFloat32Array
var axis_y:PackedFloat32Array
var axis_z:PackedFloat32Array
var voxels:PackedByteArray
var ny:int
var nz:int
var outer:MeshInstance3D
var throat:MeshInstance3D
var lights=[]
var grit:MeshInstance3D
var litter:MeshInstance3D
var app

func build(root,soil):
	app=root
	root.add_child(self)
	position=ORIGIN
	name="A termeszvár"
	var clay=soil.duplicate()
	clay.set_shader_parameter("outer",1.)
	clay.set_shader_parameter("damp",.31)
	clay.set_shader_parameter("strength",1.17)
	outer=root.geo.single(self,"hill_clay",clay)
	throat=root.geo.single(self,"hill_shaft",clay)
	throat.layers=1|EARTH_LAYER
	grit=root.geo.single(self,"hill_grit",clay,Vector3.ZERO,false)
	litter=root.geo.single(self,"hill_litter",root.geo.material("termite_props"))
	grit.layers=1|EARTH_LAYER
	litter.layers=1|EARTH_LAYER
	var f=FileAccess.open("res://geo/hill15.inst",FileAccess.READ)
	var nx=f.get_32()
	ny=f.get_32()
	nz=f.get_32()
	axis_x=f.get_buffer(4*nx).to_float32_array()
	axis_y=f.get_buffer(4*ny).to_float32_array()
	axis_z=f.get_buffer(4*nz).to_float32_array()
	voxels=f.get_buffer(f.get_length()-f.get_position()).decompress(nx*ny*nz,FileAccess.COMPRESSION_DEFLATE)
	f.close()
	assert(voxels.size()==nx*ny*nz)
	for i in [9.5,13.7,18.3,25.9,32.1,39.6,46.84]:
		var j=lights.size()
		var lamp=OmniLight3D.new()
		add_child(lamp)
		lamp.light_cull_mask=EARTH_LAYER
		lamp.shadow_caster_mask=EARTH_LAYER
		var d=smoothstep(8.,45.,i)
		var reach=4.4+5.9*d
		lamp.position=axis(i)+Vector3((.46+.76*d)*(-1 if j%2==0 else 1),.69+.884*d,0.)
		lamp.light_color=Color(["ffca91","ffc88d","ffb373","ffd699","ffbe7a","ffdaaa","ffdfb6"][j])
		lamp.light_specular=.65
		lamp.omni_range=reach
		lamp.omni_attenuation=1.28
		lamp.shadow_bias=.013
		lamp.shadow_normal_bias=.59
		lamp.shadow_blur=1.47
		lamp.light_size=.155+.243*d
		lamp.visible=false
		lights.append([lamp,[1.72,1.53,1.77,3.8,4.6,4.71,2.4][j]])

static func axis(z:float)->Vector3:
	var h=smoothstep(8.,49.,z)
	var tip=smoothstep(27.,65.,z)
	var x=1.96*sin((z-8.)*.116)*sin(PI*clampf((z-8.)/55.,0,1))+1.26*smoothstep(38.,59.,z)
	var y=1.27+14.42*h+6.72*tip+.79*smoothstep(62.,88.,z)+4.76*smoothstep(88.,165.,z)
	return Vector3(x,y,z)

static func width(z:float)->float:
	return 1.48+1.79*smoothstep(9.,31.,z)+5.48*smoothstep(35.,69.,z)

static func in_channel(p:Vector3)->bool:
	if p.z<8.:return absf(p.x)<14. and p.y<7. and p.z> -56.
	if p.z>46.5:return false
	return p.distance_to(axis(p.z))<1.38*width(p.z) and p.y<axis(p.z).y+1.14*width(p.z)

static func near_mouth(p:Vector3)->bool:
	return p.z>39. and p.z<155. and p.distance_to(axis(p.z))<minf(32.,6.+.38*(p.z-39.))

static func footprint(p:Vector3)->bool:
	return absf(p.x)<164. and absf(p.z+37.)<163. and p.y<242.

func at(p:Vector3)->float:
	if p.y< -17.9:return -1.
	if not footprint(p):return 3.
	var x=clampi(axis_x.bsearch(p.x)-1,0,axis_x.size()-2)
	var y=clampi(axis_y.bsearch(p.y)-1,0,ny-2)
	var z=clampi(axis_z.bsearch(p.z)-1,0,nz-2)
	var fx=inverse_lerp(axis_x[x],axis_x[x+1],p.x)
	var fy=inverse_lerp(axis_y[y],axis_y[y+1],p.y)
	var fz=inverse_lerp(axis_z[z],axis_z[z+1],p.z)
	var row=ny*nz
	var i=x*row+y*nz+z
	var a=lerpf(lerpf(voxels[i],voxels[i+1],fz),lerpf(voxels[i+nz],voxels[i+nz+1],fz),fy)
	i+=row
	var b=lerpf(lerpf(voxels[i],voxels[i+1],fz),lerpf(voxels[i+nz],voxels[i+nz+1],fz),fy)
	return (lerpf(a,b,fx)-128.)*.025

func refresh(p:Vector3,covered:bool,level:float):
	outer.visible=not covered and app.meadow.visible
	throat.visible=(app.meadow.visible or covered) and (not covered or p.z> -25.)
	grit.visible=throat.visible and p.length_squared()<18500. and p.z> -4.
	litter.visible=grit.visible
	for item in lights:
		var b:OmniLight3D=item[0]
		var d=b.position.distance_to(p)
		b.visible=d<34. and level>.001 and throat.visible
		if b.visible:
			b.light_energy=item[1]*level*(1.-smoothstep(23.,34.,d))
			b.shadow_enabled=d<12.5 and app.graphics.shadows()>=2
