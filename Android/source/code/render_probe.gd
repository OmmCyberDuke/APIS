extends RefCounted
# Test-only, use -- ... bench inspect render_timing study=1~g11~... .
# GPU time excludes the limiter and CPU input work. Keep the two separate.
var gpu:=PackedFloat64Array()
var cpu:=PackedFloat64Array()
var ticks:=PackedFloat64Array()
var begin:int
var view:RID
var actual:Viewport
var sequence:=0
func _init(root:Viewport):
	actual=root
	view=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view,true)
func start():
	begin=Time.get_ticks_usec()
func sample(frame:int,limit:int):
	if frame==1:
		gpu.clear()
		cpu.clear()
		ticks.clear()
	if frame<11:return
	ticks.append(.001*(Time.get_ticks_usec()-begin))
	gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
	cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(view))
	if frame!=limit:return
	gpu.sort()
	cpu.sort()
	ticks.sort()
	var k=gpu.size()/2
	var p95=floori(gpu.size()*.95)
	var shaded=actual.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)*1e-6
	var visible=actual.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)*1e-6
	var calls=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	print("RENDER n=%02d GPU=%.2f %.2f draw=%.2f tick=%.3f %.3f seen=%.2f shadows=%.2f calls=%d"%[sequence,gpu[k],gpu[p95],cpu[k],ticks[k],ticks[p95],visible,shaded,calls])
	sequence+=1
