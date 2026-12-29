shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#define RAISED_VEINS
#include "res://shaders/wing_motion.gdshaderinc"
void fragment(){
	if(apis_lod!=0 && skip_lod_sample(FRAGCOORD.xy))discard;
	vec3 c=linear_rgb(COLOR.rgb);
	float resin=(1.-smoothstep(.093,.753,UV.x))*(1.-smoothstep(.041,.37,UV.y)*.71);
	float amber=.709+.256*noise2(UV*vec2(136.,24.));
	ALBEDO=c*amber+resin*vec3(.029,.012,.002);
	EMISSION=resin*vec3(.036,.012,.0022);
	NORMAL=FRONT_FACING?NORMAL:-NORMAL;
	ROUGHNESS=.319+resin*.034;
	SPECULAR=.479;
	BACKLIGHT=c*vec3(.81,.623,.414);
}
