shader_type spatial;
render_mode cull_disabled, diffuse_burley;
global uniform float apis_time;
#include "res://shaders/common.gdshaderinc"
void vertex(){
	vec3 p=VERTEX;
	float wind=sin(p.x*.068+p.z*.035+apis_time*1.67)+.52*cos(p.y*.117+apis_time*1.84);
	float flutter=.2*sin(apis_time*3.59+dot(p.xz,vec2(.35,.07)));
	VERTEX+=vec3(.69*wind,.32*wind+flutter,-.21*wind)*(.42+.66*UV.y);
}
void fragment(){
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	float d=abs(UV.x-.5);
	float mid=1.-smoothstep(.0,.032,d);
	float rib=1.-smoothstep(.0,.052,abs(fract(UV.y*8.-1.85*d)-.5));
	vec3 c=linear_rgb(COLOR.rgb)*(.86+.48*mid+.25*rib+noise2(UV*52.)*.21);
	ALBEDO=c;
	NORMAL=normalize(n+VIEW_MATRIX[1].xyz*.20);
	BACKLIGHT=c*vec3(.98,.94,.46);
	SPECULAR=.26;
	ROUGHNESS=.57;
}
