shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float apis_time;
#include "res://shaders/common.gdshaderinc"
uniform int tree=0;
varying float phase;
varying vec3 tint;
// Derivative-based relief uses centimetres like the trunk and leaf meshes.
vec3 fleck_normal(vec3 p, vec3 n, float h){
	vec3 a=cross(dFdy(p),n),b=cross(n,dFdx(p));
	float d=dot(dFdx(p),a);
	vec3 m=sign(d)*(dFdx(h)*a+dFdy(h)*b)/max(abs(d),1e-8);
	return normalize(n-m*inversesqrt(1.+dot(m,m)));
}
void vertex(){
	vec3 p=VERTEX+MODEL_MATRIX[3].xyz;
	phase=hash12(MODEL_MATRIX[3].zx);
	float low=sin(p.x*.024+p.z*.016+apis_time*1.204);
	float high=.52*cos(p.y*.117+apis_time*1.81)+.216*sin(3.41*apis_time+dot(p.xz,vec2(.21,.036)));
	float tip=UV2.x>3.?.286:UV.y;
	VERTEX+=vec3(.607*low+.362*high,.31*low+.73*high,.46*high-.24*low)*tip;
	tint=COLOR.rgb*(.888+.167*phase)*mix(vec3(.931,.982,1.),vec3(1.1,1.023,.962),phase);
}
void fragment(){
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	vec2 q=UV;
	float x=abs(q.x-.5);
	float y=q.y;
	vec3 c=linear_rgb(tint);
	if(UV2.x<3.){
		float g=tree==0?7.:10.;
		float vein=(y-.249*x-.457*x*x-.021*x*cos(y*21.+phase))*(g+.441*UV2.x)+.081*sign(q.x-.5);
		float w=max(.012,fwidth(vein));
		float rib=1.-smoothstep(.0,.028+w*.5,abs(fract(vein+.5)-.5));
		float mid=1.-smoothstep(.0,.019+fwidth(x)*.5,x);
		float strand=1.-smoothstep(.0,.05,abs(fract(vein*6.+x*10.)-.5));
		float close=1.-smoothstep(.009,.186,w);
		float grain=mix(.5,noise2(q*vec2(42.,110.)+phase),close);
		float field=cos(6.283*vein)*x;
		float lattice=noise2(vec2(q.x*72.,vein*8.)+vec2(phase*9.1,x*27.));
		float pores=(.5-abs(lattice-.5))*close;
		float marks=noise2(q*vec2(13.,24.)+UV2.x*3.1);
		float spot=smoothstep(.804,.938,marks+.106*grain)*smoothstep(.23,.48,x);
		float age=mid*.46+rib*.23/(1.+8.*w)+strand*.091/(1.+19.*w);
		c*=.891+grain*.134+.11*marks+.093*field*close+.092*pores;
		c*=mix(vec3(1.),vec3(1.38,1.145,.73),smoothstep(.389,.5,x)*(.317+.438*marks));
		c*=mix(vec3(1.),vec3(1.6,.737,.407),spot);
		c+=vec3(.137,.151,.039)*age/(1.+2.*w);
		c*=.911+.14*abs(dot(n,VIEW_MATRIX[1].xyz));
		ALBEDO=c;
		BACKLIGHT=c*vec3(1.012,.884,.413);
		ROUGHNESS=.636-.092*grain+.14*spot;
		SPECULAR=.267;
		float rise=close*(mid*.034*(1.-y*.811)+rib*.011+.0037*strand+.0051*pores+.0082*field+.0032*grain);
		NORMAL=fleck_normal(VERTEX,normalize(n+VIEW_MATRIX[1].xyz*.172),rise);
	}else{
		ALBEDO=c*(.96+.12*noise2(q*20.));
		SPECULAR=.41;
		ROUGHNESS=UV2.x>5.5?.312:.78;
		NORMAL=n;
	}
}
