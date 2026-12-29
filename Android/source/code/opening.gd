extends Control
# The stages advance when the associated part is built. No countdown timer.
const FACE=preload("res://fonts/Lora.ttf")
const TEXT=preload("res://fonts/Manrope.ttf")
const MARK=preload("res://ui/icon.svg")
const FIELD=preload("res://ui/morning.jpg")
const CREAM=Color("#fffdf4")
const HONEY=Color("#ffd681")
const MOSS=Color("#0c1e19")
var shade:=GradientTexture2D.new()
var progress:=.0
var caption:=""
var step:=0
var proof:=""
var born:=0
var header:FontVariation
var common:FontVariation
var bold:FontVariation

func typeface(source:Font,weight:float):
	var out=FontVariation.new()
	out.base_font=source
	out.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("weight"):weight}
	return out

func _ready():
	born=Time.get_ticks_msec()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	header=typeface(FACE,520.)
	common=typeface(TEXT,551.)
	bold=typeface(TEXT,743.)
	shade.width=8
	shade.height=512
	shade.fill_from=Vector2(.5,0)
	shade.fill_to=Vector2(.5,1.)
	var grad=Gradient.new()
	grad.offsets=PackedFloat32Array([0.,.21,.38,.54,.73,.87,1.])
	grad.colors=PackedColorArray([Color(MOSS,.61),Color(MOSS,.049),Color(MOSS,.0),Color(MOSS,.09),Color(MOSS,.64),Color(MOSS,.9),MOSS])
	shade.gradient=grad
	resized.connect(queue_redraw)

func mark(amount:float,message:String):
	progress=amount
	caption=message
	step+=1
	queue_redraw()
	await get_tree().process_frame
	if not proof.is_empty():
		await RenderingServer.frame_post_draw
		print("LOAD ",step," ",Time.get_ticks_msec()-born," ms ",caption)
		if step in [2,6]:
			var shot=get_viewport().get_texture().get_image()
			if shot.save_png(proof.get_basename()+"-load%d.png"%step)!=OK:push_error("Opening test image missing")

var english:=false
func words(font:Font,s:String,p:Vector2,px:int,c:Color,right:=false):
	if english:s=preload("words.gd").english(s)
	if right:p.x-=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	draw_string(font,p.round(),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func _draw():
	if size.x<2. or size.y<2.:return
	var z=minf(size.x/1216.,size.y/810.)
	var w=size.x/z
	var h=size.y/z
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*z)
	var multiplier=maxf(w/FIELD.get_width(),h/FIELD.get_height())
	var d=FIELD.get_size()*multiplier
	draw_texture_rect(FIELD,Rect2((Vector2(w,h)-d)*.5,d),false)
	draw_texture_rect(shade,Rect2(0,0,w,h),false)
	var inset=clampf(w*.061,62.,160.)
	draw_texture_rect(MARK,Rect2(inset,44,48,48),false)
	words(header,"A P I S",Vector2(inset+64,78),30,CREAM)
	words(bold,ProjectSettings.get_setting("application/config/version","1.6.2.0"),Vector2(w-inset,76),20,CREAM,true)
	var base=h-87.
	words(bold,"EGY NYÁRI DÉLELŐTT",Vector2(inset,base-139),16,HONEY)
	words(header,"Kaptár a réten",Vector2(inset-3,base-58),73,CREAM)
	var end=w-inset
	draw_rect(Rect2(inset,base-14,end-inset,3),Color(CREAM,.26))
	draw_rect(Rect2(inset,base-14,(end-inset)*progress,3),HONEY)
	words(common,caption,Vector2(inset,base+29),19,CREAM)
	words(common,"Pinch to zoom" if english else "Két ujjal nagyíthatsz",Vector2(end,base+29),19,Color(CREAM,.91),true)

func finish():
	var cover=get_parent()
	var fade=cover.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_property(self,"modulate:a",.0,.38)
	fade.tween_callback(cover.queue_free)
