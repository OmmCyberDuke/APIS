global uniform float apis_time;
global uniform float apis_shutter;
#include "res://shaders/bee_motion.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
varying flat float airborne;
varying float beat;
varying flat float sample_opacity;
varying flat int hind;
varying float iridescent;
varying vec2 sheet;
varying flat float phase_offset;
// Camber is evaluated at the same physical station on the two wings.
// Along the row of hooks the leading and trailing edges stay together.
float fixed_edge(float u,float v,float s,float phase,float flex,bool drinking,float hindwing,float t){
	float arch=smoothstep(.0,.21,u)*(1.-smoothstep(.61,1.,u));
	float y=.023*arch+.066*u+.012*s*arch+.032*smoothstep(.81,1.,u);
	y+=(.019*hindwing+.066*cos(phase*.4)+.097*flex)*u+.021*v*sin(u*PI);
	y+=.056*sin(u*PI)-(.041-.023*cos(phase*.37))*u*u;
	if(drinking){
		y+=.031-.041*arch-.069*sin(u*PI)+(.004+.059*s)*u-.043*u*u+.015*sin(2.42*t+1.6*s)*u;
		y+=(.091-.013*s)*(v-.5)*sin(PI*u);
	}
	return y;
}
// Membrane outlines and joints are in normalized span / chord coordinates.
void vertex(){
	vec4 data=INSTANCE_CUSTOM;
	apis_lod=int(data.w)>>8;
	data.w-=float(apis_lod)*256.;
	float t=apis_time;
	float s=UV2.y;
	hind=int(UV2.x+.5);
	float offset_x=UV2.x-float(hind);
	sheet=vec2(UV.x,(.09-VERTEX.x+offset_x)*1.25+.5*float(hind));
	phase_offset=data.x+s*.237;
	airborne=clamp(abs(data.z),0.,1.);
	float phase=t*TAU*(217.8+3.1*cos(data.x))+data.x;
	// Integrate a wingbeat as translucent temporal samples to avoid low-frequency
	// strobing on a 60 Hz display. Folded wings have only one visible sample.
	bool trail=data.y< -1.5;
	float amp=smoothstep(.16,.76,airborne)*(1.-apis_shutter);
	if(trail)phase+=(-2.-data.y)*(TAU/11.);
	sample_opacity=trail?amp*.122:mix(1.,.181,amp);
	beat=sin(phase);
	float flex=pow(max(0.,cos(1.47*t+data.x)),8.);
	float open=1.261-.163*cos(data.x)+.025*sin(3.32*t+data.x)+s*.048*cos(8.13*data.x);
	open-=.164*flex;
	bool bombus=(int(data.w)&16)!=0;
	if(bombus)open-=.198;
	bool queen=(int(data.w)&8)!=0;
	if(queen)open-=.154;
	bool drinking=(int(data.w)&128)!=0;
	if(drinking)open=1.177+.074*s+.073*cos(t*1.35+s*.644)-.222*flex;
	float sweep=-s*mix(open,.102+.195*cos(phase),airborne);
	float stroke=s*(.157+.87*beat)*airborne;
	float pitch=.56*cos(phase)*airborne;
	vec3 p=VERTEX;
	p.z*=1.067;
	// With the pair resting, give the costa a natural camber above the tergites.
	float u=UV.x;
	float folded=1.-airborne;
	float bend=fixed_edge(u,UV.y,s,data.x,flex,drinking,float(hind),t);
	float shared=u;
	if(hind!=0){
		float a=.607*u;
		float link=smoothstep(.099,.242,a)*(1.-smoothstep(.429,.567,a))*(1.-smoothstep(.14,1.31,UV.y));
		shared=mix(u,a/.918,link);
		bend=mix(bend,fixed_edge(a/.918,1.,s,data.x,flex,drinking,0.,t),link);
	}
	p.y+=folded*bend;
	if(bombus)p.y+=.057+folded*.032*shared;
	if(queen)p.y+=.021+folded*.028*shared;
	p.xy=turn(pitch)*p.xy;
	NORMAL.xy=turn(pitch)*NORMAL.xy;
	p.zy=turn(stroke)*p.zy;
	NORMAL.zy=turn(stroke)*NORMAL.zy;
	p.zx=turn(sweep)*p.zx;
	NORMAL.zx=turn(sweep)*NORMAL.zx;
	iridescent=.5+.5*sin(p.z*31.+data.x);
	VERTEX=p+vec3(.059,.453+lift(data,t),s*.132)+flower_offset(MODEL_MATRIX,data,t);
#ifdef RAISED_VEINS
	if(airborne>.213 && apis_shutter<.5)VERTEX=vec3(0.,.31,0.);
#endif
}
