shader_type spatial;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D profile : filter_linear_mipmap_anisotropic, repeat_enable;
void fragment(){
	vec2 uv=UV*vec2(.75,2.);
	vec3 color=texture(bark,uv).rgb;
	vec3 c=linear_rgb(COLOR.rgb);
	ALBEDO=c*clamp(color*3.,vec3(.28),vec3(1.));
	NORMAL=relief(VERTEX,NORMAL,uv,texture(detail,uv).rg*2.-1.);
	vec3 grain=texture(profile,uv).rgb;
	ROUGHNESS=.19+.78*grain.g;
	AO=.27+.73*grain.b;
	AO_LIGHT_AFFECT=.31;
	SPECULAR=.304;
}
