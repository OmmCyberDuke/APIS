shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float apis_time;
#include "res://shaders/common.gdshaderinc"
uniform vec4 feet[12];
uniform vec4 body[3];
uniform vec4 sites[3];
uniform vec4 step_y[3];
uniform vec4 grazing[3];
instance uniform int occupant=0;
varying vec3 pigment;
varying float shade;
varying flat int species;
varying float tint;
varying vec3 basal;
void vertex(){
	// Project each rooted blade onto the support frame of its visitor.
	int i=occupant;
	vec3 p=VERTEX;
	basal=p;
	float h=max(.0,p.y-UV2.y);
	float t=UV.y;
	species=int(floor(UV2.x));
	tint=fract(UV2.x);
	vec2 at=p.xz;
	vec2 cs=vec2(1.,0.);
	{
		vec2 to_blade=(MODEL_MATRIX*vec4(p,1.)).xz-sites[i].xy;
		vec2 n=sites[i].zw;
		at=vec2(dot(to_blade,vec2(n.x,-n.y)),dot(to_blade,n.yx));
		vec2 d=MODEL_MATRIX[2].xz;
		cs=vec2(dot(d,n.yx),n.y*d.y-n.x*d.x);
	}
	vec2 below=(at-vec2(0.,body[i].z))/body[i].xy;
	float shadow=body[i].w*exp(-dot(below,below)*1.32);
	float pressure=0.;
	vec2 lean=vec2(0.);
	for(int j=0;j<4;j++){
		vec4 sole=feet[4*i+j];
		float gap=step_y[i][j];
		vec2 toe=(at-sole.xy)/sole.zw;
		float r2=dot(toe,toe);
		float settle=1.-smoothstep(.0,.32+h*.977,gap);
		float press=(1.-smoothstep(.21,2.4,r2))*settle;
		pressure=max(pressure,press);
		lean+=toe*press;
		shadow+=(.448*exp(-r2*1.081)+.136*exp(-r2*.328))*exp(-gap/sole.z);
	}
	if(grazing[i].w>0.){
		// Pressure from a muzzle is calculated from this blade's height.
		// A lip just above a clover leaf leaves its base and stem intact.
		vec4 tip=grazing[i];
		float gap=max(0.,tip.y-UV2.y-MODEL_MATRIX[3].y);
		vec2 delta=(at-tip.xz)/vec2(tip.w*1.082,tip.w*1.24);
		float r2=dot(delta,delta);
		float force=(1.-smoothstep(.17,1.93,r2))*smoothstep(-.76,1.74,h-gap);
		float depress=max(.0,1.-gap/max(.161,h));
		pressure=max(pressure,force*(.131+.868*depress));
		lean+=delta*.791*force;
		shadow+=.528*exp(-r2*.87-.83*gap/tip.w);
	}
	if(occupant>=1){
		vec2 snout=(at-vec2(.0,occupant==1?2.36:12.41))/(occupant==1?vec2(1.15,2.51):vec2(1.799,4.27));
		shadow+=.317*exp(-dot(snout,snout));
		pressure=max(pressure,.713*(1.-smoothstep(.021,.429,dot(below,below))));
	}
	lean=mat2(vec2(cs.x,-cs.y),vec2(cs.y,cs.x))*lean;
	float breeze=sin(apis_time*1.763+dot(p.xz,vec2(.036,.054)))+.54*cos(apis_time*2.176+dot(p.xz,vec2(-.063,.017)));
	float over=cos(apis_time*2.26+dot(p.xz,vec2(.173,-.19))+tint);
	vec2 wind=vec2(.363+.602*breeze,.087*breeze+.358*over);
	float flex=species==0?.937:(species<3?.43:.0);
	if(species>=3){
		pressure*=species==3?.27:.0;
		lean*=.0;
	}
	p.xz+=wind*(.00537*h*h*flex*(1.-pressure));
	p.xz+=lean*(min(4.1,.713*h)*smoothstep(.01,.39,h));
	p.y-=h*(.97*pressure+.017*abs(breeze)*(1.-pressure));
	VERTEX=p;
	NORMAL=normalize(NORMAL+vec3(.17*lean.x,.131*pressure,.17*lean.y));
	float base=.77+.23*smoothstep(.03,2.41,h);
	if(species>=2)base=.697+.303*smoothstep(.007,.236,h);
	shade=clamp((1.-shadow)*base*(1.-.274*pressure),.126,1.);
	pigment=linear_rgb(COLOR.rgb)*shade;
}
void fragment(){
	vec3 n=normalize(NORMAL);
	if(!FRONT_FACING)n=-n;
	float t=UV.y;
	float a=abs(UV.x-.5);
	vec3 rgb=pigment;
	float central=1.-smoothstep(.012,.065,a);
	float rough=.723;
	float scatter=.817;
	float side=sin(UV.x*31.+tint*2.+t*2.11);
	if(species==0||species==2){
		float streaks=sin((UV.x+.027*sin(t*8.6))*49.+tint*5.13);
		rgb*=.947+.101*t+.143*central+.027*side+.042*streaks;
		n=normalize(n+vec3(side*.016,(streaks-.4)*.019,.011*central));
		rough-=.044*side;
	}
	else if(species==3){
		float fold=abs(2.*UV.x-1.);
		float rib=sin(59.493*t-38.77*fold+9.68*tint+.621*sin(t*24.98));
		float strand=sin((UV.x+.036*sin(t*12.23))*69.479+2.446*tint);
		float freckle=noise2(vec2(t*33.6+UV.x*3.4,UV.x*5.7+tint*14.384));
		float cell=noise2(vec2(t*167.153,UV.x*24.7+tint*153.25));
		rgb*=.634+.107*strand+.068*rib+.437*freckle+.156*cell+.179*central;
		rgb*=1.-.45*smoothstep(.793,.987,freckle+.244*cell);
		n=relief(VERTEX,n,UV,vec2(.17*sign(UV.x-.5)*central+.055*strand,.054*rib+.041*freckle));
		rough=.752+.177*freckle;
		scatter=.364;
	}
	else if(species==4){
		float clay=noise2(basal.xy*33.49+basal.z*17.94+tint);
		rgb*=.72+.387*clay;
		rough=.84;
		scatter=.013;
	}
	else{
		float pulse=noise2(vec2(t*12.39+UV.x*.883,UV.x*14.1+tint*5.113))-.5;
		float path=abs(t-.634+.437*a+.017*pulse);
		float mark=(1.-smoothstep(.021,.11,path))*smoothstep(.123,.767,tint);
		float rib=sin(61.63*t-31.173*a-7.971*a*t);
		float web=sin(139.1*t-19.31*UV.x+41.*a);
		rgb*=.972+.181*central+.072*rib+.107*pulse+.028*web-.168*smoothstep(.413,.51,a);
		rgb+=vec3(.105,.121,.043)*shade*mark;
		n=relief(VERTEX,n,UV,vec2(.12*sign(UV.x-.5)*central+.034*side,.064*rib+.058*web));
		rough=.617+.08*pulse;
		scatter=.52;
	}
	ALBEDO=rgb;
	BACKLIGHT=rgb*scatter;
	ROUGHNESS=rough;
	SPECULAR=.254;
	AO=shade;
	NORMAL=n;
}
