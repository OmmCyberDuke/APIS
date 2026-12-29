extends RefCounted

# Units are centimetres. The body rests above the XZ plane and faces -Z.
# All individuals of a caste share one surface and one material.
const CUTICLE=preload("res://shaders/termite_body.gdshader")
const PROPORTIONS={
	# Head centre, head radii, leg scale and pattern.
	"worker":[Vector3(0,.122,-.191),Vector3(.087,.077,.095),1.,0],
	"soldier":[Vector3(0,.191,-.263),Vector3(.150,.132,.170),1.60,1],
	"nymph":[Vector3(0,.081,-.125),Vector3(.059,.051,.062),.655,2],
	"king":[Vector3(0,.237,-.560),Vector3(.148,.134,.164),1.96,3],
	"queen":[Vector3(0,.237,-3.30),Vector3(.151,.140,.164),1.96,4]
}

class Specimen extends MeshInstance3D:
	var phase:=0.
	var cycle:=0.
	var previous:=-1.
	var stride:=1.
	var stationary:=false
	var portrait_shape:ArrayMesh
	var near_shape:ArrayMesh
	var far_shape:ArrayMesh
	var extent:=1.
	func detail(range_sq:float,slope:float):
		if stationary:return
		var projection=range_sq*slope*slope
		var budget=extent*(1.49 if mesh!=far_shape else 1.224)
		var threshold=extent*(.567 if mesh==portrait_shape else .473)
		var target=near_shape if projection<budget*budget else far_shape
		if projection<threshold*threshold:target=portrait_shape
		if mesh!=target:mesh=target

var _geometry=preload("geometry.gd").new()
var _skins:Dictionary={}

func create(caste:String,seed_id:int)->Node3D:
	assert(PROPORTIONS.has(caste),"Unknown termite caste")
	var shape:Array=PROPORTIONS[caste]
	if not _skins.has(caste):
		var material=ShaderMaterial.new()
		material.shader=CUTICLE
		material.set_shader_parameter("head_center",shape[0])
		material.set_shader_parameter("head_size",shape[1])
		material.set_shader_parameter("limb_scale",shape[2])
		material.set_shader_parameter("morph",shape[3])
		_skins[caste]=material
	var bug:=Specimen.new()
	bug.portrait_shape=_geometry.shape("termite_"+caste+"_portrait")
	bug.near_shape=bug.portrait_shape if caste=="queen" else _geometry.shape("termite_"+caste)
	bug.far_shape=bug.near_shape if caste=="queen" else _geometry.shape("termite_"+caste+"_fleet")
	bug.extent=shape[2]
	bug.mesh=bug.near_shape if caste=="queen" else bug.far_shape
	bug.material_override=_skins[caste]
	bug.name=caste+"_"+str(seed_id)
	bug.extra_cull_margin=.20*shape[2]
	bug.phase=fposmod(float(seed_id)*2.39996323+shape[3]*.71,TAU)
	var variance=1. if caste in ["king","queen"] else .982+.067*sin(bug.phase*4.74)+.056*cos(bug.phase*2.33)
	if caste=="worker" and seed_id%8==3:variance+=.138
	bug.scale=Vector3(variance,variance,variance)
	bug.extent*=variance
	bug.stride=.212*shape[2]*variance
	bug.stationary=caste=="queen"
	animate(bug,0.,0.)
	return bug

func animate(bug:Node3D,t:float,speed:float,travelled:=NAN):
	var body:=bug as Specimen
	var pace:=0. if body.stationary else absf(speed)
	var dt:=t-body.previous
	# Integrate the measured displacement so that changes of speed preserve
	# foot phase. Re-seed on camera seeks. Repeated samples pause the pose.
	if is_finite(travelled):
		body.cycle=fposmod(body.phase+TAU*travelled/body.stride,TAU)
	elif dt<0. or dt>.25 or body.previous<0.:
		body.cycle=fposmod(body.phase+TAU*t*pace/body.stride,TAU)
	elif dt>0.:
		body.cycle=fposmod(body.cycle+TAU*minf(8.5,pace/body.stride)*dt,TAU)
	body.previous=t
	var lift:=smoothstep(.0,.11,pace/body.stride)
	body.set_instance_shader_parameter("pose",Vector4(t,body.phase,body.cycle,lift))
