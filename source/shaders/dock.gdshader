shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float apis_time;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/breeze.gdshaderinc"
uniform sampler2D diffuse_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D leaf_mask : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D veins : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D wax : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D beads : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 local;
varying flat int stem;
void vertex(){
	local=VERTEX;
	stem=int(UV2.x+.5);
	vec3 offset=sway(MODEL_MATRIX[3].xyz,apis_time);
	VERTEX+=transpose(mat3(MODEL_MATRIX))*offset*smoothstep(-33.,-1.,VERTEX.y);
}
void fragment(){
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	if(stem==1){
		ALBEDO=linear_rgb(COLOR.rgb)*(.718+.484*noise2(UV*vec2(23.,5.)));
		BACKLIGHT=ALBEDO*.53;
		ROUGHNESS=.655;
	}else{
		if(texture(leaf_mask,UV).r<.461)discard;
		vec3 c=texture(diffuse_map,UV).rgb*vec3(1.71,2.185,1.121);
		vec2 slope=texture(veins,UV).rg*2.-1.;
		float wide=texture(wax,UV).r;
		float grain=noise2(local.xz*213.51);
		float cuticle=noise2(local.xz*86.31+grain*.237);
		float ribs=noise2(vec2(local.x*41.-abs(local.z+.588)*23.,local.z*5.21));
		n=relief(VERTEX,n,UV,slope*(FRONT_FACING?1.09:-.618));
		n=normalize(n+vec3(grain-.5,cuticle-.5,.0)*.112);
		c*=.712+.243*grain+.175*cuticle+.118*ribs;
		// Subtle contact shade and the two bright crescents formed where
		// sunlight converges under the largest refracting water cap.
		float near_leaf=1.-smoothstep(.41,1.44,abs(local.y));
		vec2 st=(local.xz+vec2(2.5))*vec2(.15625,.25);
		vec3 mark=texture(beads,st).rgb*near_leaf;
		float spray=noise2(local.xz*36.46+vec2(.38*ribs));
		float damp=smoothstep(.04,.938,mark.z*(.32+.81*spray+.19*grain));
		float under=exp(-dot(local.xz*vec2(2.16,4.35),local.xz*vec2(2.16,4.35)))*near_leaf;
		c*=1.-.461*under-.39*damp;
		c*=1.-.71*mark.r;
		float sun=mark.g*(.247+.81*spray);
		ALBEDO=c;
		NORMAL=n;
		ROUGHNESS=mix(.357+.342*wide+.073*cuticle,.132+.131*grain,damp);
		SPECULAR=.277+.109*damp;
		AO=1.-.627*under;
		AO_LIGHT_AFFECT=.31;
		BACKLIGHT=c*vec3(.848,1.012,.618);
		EMISSION=c*(sun+.041);
	}
}
