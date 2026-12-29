extends RefCounted

# Every APIS stream is a 3D transform, then four material parameters.
# GLES feeds a joint color/custom attribute to the vertex stage. Explicit
# white keeps the two pairs in different slots even on custom-only batches.
static func configure(mm:MultiMesh,count:int)->void:
	mm.use_custom_data=true
	mm.use_colors=RenderingServer.get_current_rendering_method()=="gl_compatibility"
	mm.instance_count=count
	if mm.use_colors:
		for i in count:mm.set_instance_color(i,Color.WHITE)

static func send(mm:MultiMesh,source:PackedFloat32Array)->void:
	if not mm.use_colors:
		mm.buffer=source
		return
	var colored=PackedFloat32Array()
	colored.resize(mm.instance_count*20)
	for i in mm.instance_count:
		var start=i*16
		var at=i*20
		for n in 12:colored[at+n]=source[start+n]
		for n in 4:
			colored[at+12+n]=1.
			colored[at+16+n]=source[start+12+n]
	mm.buffer=colored
