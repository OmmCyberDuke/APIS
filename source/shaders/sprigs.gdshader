shader_type spatial;
render_mode cull_disabled, diffuse_burley;
global uniform float apis_time;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D coverage : filter_linear_mipmap;
uniform int tree=0;
varying float warm;
void vertex(){
	vec3 p=VERTEX+MODEL_MATRIX[3].xyz;
	warm=hash12(MODEL_MATRIX[3].zx);
	float swing=sin(p.x*.024+p.z*.016+apis_time*1.204)+.24*cos(p.y*.117+apis_time*1.81);
	float tip=tree==5?clamp(.17+.003*VERTEX.y,.0,1.):(UV2.x-.7)*2.5;
	VERTEX+=vec3(.45,.31,-.21)*swing*tip;
}
void fragment(){
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	float amount=texture(coverage,UV).r;
	vec2 width=fwidth(UV);
	float eff=smoothstep(.0012,.012,max(width.x,width.y));
	vec3 grain=texture(skin,UV).rgb;
	vec3 bumps=texture(detail,UV).rgb;
	vec3 r=relief(VERTEX,n,UV,(bumps.rg*2.-1.)*.67);
	if(amount<mix(.365,.119,eff)){discard;}
	vec3 c=grain*linear_rgb(COLOR.rgb)*mix(vec3(.83,.94,.922),vec3(1.114,1.036,.91),warm);
	ALBEDO=c;
	NORMAL=normalize(mix(r,n,eff*.53)+VIEW_MATRIX[1].xyz*.11);
	ROUGHNESS=.72;
	SPECULAR=.198;
	BACKLIGHT=c*vec3(.82,.737,.517);
}
