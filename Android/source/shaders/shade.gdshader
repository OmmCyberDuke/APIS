shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture,filter_linear_mipmap;
void fragment(){
	vec3 c=textureLod(frame,SCREEN_UV,4.0).rgb;
	COLOR=vec4(c*.215+vec3(.034,.059,.052),.974);
}
