shader_type canvas_item;
render_mode unshaded,blend_add;
uniform sampler2D picture : filter_nearest, repeat_disable;
uniform float weight=1.;
void fragment(){
	vec3 light=textureLod(picture,UV,0.).rgb;
	COLOR=vec4(clamp(light,vec3(0.),vec3(2.))*weight,1.);
}
