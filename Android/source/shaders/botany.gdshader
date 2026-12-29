shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float apis_time;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/breeze.gdshaderinc"
varying flat int kind;
varying vec3 pigment;
varying vec3 source;
varying float seed;
varying float under;
varying float life;
#include "res://shaders/furrow.gdshaderinc"
void vertex(){
	kind=int(UV2.x+.5);
	vec3 root=MODEL_MATRIX[3].xyz;
	vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 probe=vec3(pos.x,pos.y-root.y-27.65,pos.z);
	vec3 len2=vec3(dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz),dot(MODEL_MATRIX[1].xyz,MODEL_MATRIX[1].xyz),dot(MODEL_MATRIX[2].xyz,MODEL_MATRIX[2].xyz));
	vec4 d=INSTANCE_CUSTOM;
	seed=UV2.y+.147*d.w+.079*d.x;
	life=d.z;
	source=VERTEX;
	vec3 shift=sway(probe,apis_time);
	float flutter=sin(5.3*apis_time+pos.x*.271+pos.z*.213);
	if(kind==1)shift+=vec3(.02,.047,.015)*flutter*UV.y*UV.y;
	if(kind==2||kind>=8)shift.y+=.0081*UV.y*UV.y*flutter;
	shift+=wayside_stalk(root,pos+shift,mat3(MODEL_MATRIX),NORMAL);
	VERTEX+=shift*mat3(MODEL_MATRIX)/max(len2,vec3(.00001));
	under=.376+.624*smoothstep(-.4,19.,pos.y-root.y);
	vec3 c=COLOR.rgb;
	if(kind==2||kind>=8){
		float blue=smoothstep(.02,.42,c.b-c.g*.786);
		float yellow=smoothstep(.12,.67,c.g-c.b);
		c*=vec3(1.+d.z*(.333+.834*blue),1.+.267*d.x*.46,1.-d.z*(.417+.83*yellow));
	}else if(kind<2||kind==5){
		c*=vec3(1.+d.z*.89,1.-.367*d.z,1.+.13*d.x);
	}
	pigment=linear_rgb(c)*under*max(.31,d.y);
}
void fragment(){
	vec3 p=pigment;
	vec3 n=normalize(NORMAL);
	if(dot(n,VIEW)<.0)n=-n;
	float resolution=length(dFdx(source))+length(dFdy(source));
	float sharp=1.-smoothstep(.013,.146,resolution);
	float visible=1.-smoothstep(.028,.491,resolution);
	float x=clamp(UV.x,.0,1.)-.5;
	float y=clamp(UV.y,.0,1.);
	float spec=.24;
	float back=.47;
	float edge=.07;
	float rough=.738;
	float shadow=1.;
	float fibre=0.;
	vec2 slope=vec2(0.);
	vec2 s=vec2(seed*1.73,seed*-.58);
	if(kind==2||kind>=8){
		// Radial veins fork just before the lip. The epidermal cells only
		// contribute where the camera can actually resolve a fraction of a mm.
		float line=x*(.51+.46*y)+.018*sin(y*5.+seed*21.)+.0073*sin(x*18.+y*4.49);
		float major=smoothstep(.831,.985,cos(line*34.7+.61*sin(x*7.)));
		float twin=smoothstep(.826,.986,cos(line*67.51+.49*sin(y*7.43)));
		float tiny=sin(line*216.+.83*sin(line*41.+y*6.92)+y*2.7);
		float volume=sin(line*11.74+.241*cos(15.*x));
		float mot=noise2(s+UV*vec2(8.7,3.71))-.5;
		float grain=noise2(s+UV*vec2(82.36,74.18))-.5;
		float dust=noise2(UV*vec2(246.,199.)+s)-.5;
		float throat=1.-smoothstep(.0,.612,y);
		float flare=smoothstep(.62,1.,y);
		vec3 vein=vec3(.61,.552,.752);
		float yellow=smoothstep(.04,.31,p.g-p.b);
		vein=mix(vein,vec3(.963,.368,.21),yellow);
		p*=mix(vec3(1.),vec3(.813,.706,.569),yellow);
		p*=mix(vec3(1.),vein,visible*(.53*major+.28*twin)*(.546+.327*throat));
		float low=1.+.177*mot+.093*volume-.123*throat;
		p*=1.+visible*(low-1.+.048*tiny)+sharp*(.154*grain+.133*dust);
		p*=1.+.077*flare;
		shadow=.672+.328*smoothstep(.0,.34,y);
		slope=vec2(.078*tiny+.121*mot+.138*grain+.149*dust,.093*grain+.161*dust)*sharp;
		spec=.274;
		edge=.094;
		rough=.563+.133*grain;
		back=.658+.122*flare-.187*yellow;
		edge-=.047*yellow;
		spec-=.079*yellow;
		if(kind==8||kind==9){
			// Amber guides fan from the claw of the standard.
			float fan=x*(.51+.58*y+.091*y*y)+.0023*sin(13.*y+seed*3.86);
			float guide=smoothstep(.932,.998,cos(34.1*fan+.16*sin(23.*x+y*7.)))*
					(1.-smoothstep(.213,.742,y))*(1.-smoothstep(.249,.465,abs(x)));
			float seam=1.-smoothstep(.001,.009,abs(fan));
			float dash=.52*guide+.416*seam*(1.-smoothstep(.25,.87,y));
			float wet=smoothstep(.213,.946,y);
			if(kind==9)dash*=.117;
			p=mix(p,pigment*vec3(.887,.809,.477),
				vec3(.469,.671,.857));
			p*=mix(vec3(1.),vec3(.672,.148,.073),dash*visible);
			p*=1.+sharp*(.112*grain+.077*dust+.027*tiny)+.034*mot;
			p.g*=.953+.037*wet;
			slope*=.78;
			shadow=.673+.27*smoothstep(.0,.48,y);
			edge=.035;
			rough=.603+.124*grain;
			back=.911+.041*wet;
			spec=.173;
		}
		if(kind==10){
			float ray=x*(.498+.73*y)+.011*sin(9.4*y+x*17.+seed*6.17);
			float fork=abs(fract(ray*6.3+.25)-.5);
			float lines=1.-smoothstep(.013,.072,fork);
			float secondary=smoothstep(.842,.978,cos(81.67*ray+.24*cos(x*17.67)));
			float base=.95-.861*smoothstep(.158,.949,y);
			p*=mix(vec3(1.),vec3(.412,.544,.973),visible*(lines*.772+secondary*.163)*base);
			p*=1.+sharp*(.071*grain+.091*dust+.032*tiny);
			p*=vec3(.863,.891,1.);
			spec=.182;
			rough=.603+.121*grain;
			back=.872+.096*flare;
			edge=.05;
		}
		if(kind>=11){
			// Different patterns of secondary venation and thin epidermis.
			float branching=x*(.459+.741*y)+.0074*sin(y*5.7+seed*3.89)+.0047*sin(x*17.+y*4.77);
			float fan=abs(branching);
			float gap=abs(fract(branching*5.87+.5)-.5);
			float short_vein=1.-smoothstep(.007,.057,abs(fract(branching*15.3+.49*y)-.49));
			float lower=1.-smoothstep(.32,.998,y);
			float fade=1.-smoothstep(.237,.396,abs(x));
			float stripe=(1.-smoothstep(.011,.097,gap))*(.62+.38*fade);
			if(kind==12||kind==14||kind==18){
				// Purplish stripes leading to the centre of mallow and
				// sainfoin. The veins split below each fold of the lip.
				float width=(kind==12?.0127:.0084);
				float arc=.057+.159*y+.0063*sin(y*9.41+seed*2.7);
				float fork=abs(fan-arc);
				float split=abs(fan-arc-.103*smoothstep(.204,.673,y));
				float center=1.-smoothstep(.0037,width*1.72,abs(branching));
				float trace=1.-smoothstep(.004,width*1.87,fork);
				trace+=.737*(1.-smoothstep(.004,width*1.71,split))*smoothstep(.217,.485,y);
				float capillary=max(trace,center)+.232*short_vein;
				float strength=kind==14?.33:(kind==18?1.08:.921);
				float guide=clamp(strength*(capillary+.276*stripe)*(.32+.863*lower),0.,1.);
				p*=mix(vec3(1.),vec3(.417,.038,.259),visible*guide);
				slope.x+=sharp*.113*guide;
				p*=vec3(1.02,.918,.985);
			}else if(kind==11){
				float grooves=smoothstep(.71,.982,cos(31.4159*x+sin(y*6.13)*.37));
				p*=mix(vec3(1.),vec3(.311,.398,.901),visible*(grooves*.61+short_vein*.22)*(.516+.487*lower));
				p*=vec3(.821,.883,1.);
			}else if(kind==15){
				p*=mix(vec3(1.),vec3(.494,.23,.523),visible*(.336*stripe+.21*short_vein)*lower);
				p*=1.-.328*throat;
			}else if(kind==16){
				p*=vec3(1.076,1.103,.837);
				p*=mix(vec3(1.),vec3(.99,.657,.361),visible*stripe*lower*.77);
			}else if(kind==17){
				p*=mix(vec3(1.),vec3(.873,.877,.918),visible*(.429*stripe+.278*short_vein));
				p*=.813+.083*mot;
			}
			float translucency=kind==17?.69:(kind==16?.74:.853);
			back=translucency;
			rough=.582+.091*grain;
			spec=.176;
			edge=.047;
			shadow=.717+.283*smoothstep(.0,.42,y);
		}
	}else if(kind==1){
		float width=abs(x)*2.;
		float vein=1.-smoothstep(.021,.071,width);
		float uv=17.4*y-4.1*width+.72*sin(7.*y)+.61*seed;
		float secondary=smoothstep(.82,.99,cos(uv*3.4));
		float dots=noise2(s+UV*vec2(47.7,134.31))-.5;
		float chlor=noise2(s+UV*vec2(6.7,13.43))-.5;
		float rim=1.-smoothstep(.913,.971,width);
		float sunburn=smoothstep(.421,.687,chlor+width*.138);
		p=mix(p,vec3(.262,.197,.049),sunburn*.56);
		p*=1.+visible*(.341*vein+.149*secondary+.264*chlor-.098*rim)+sharp*.34*dots;
		slope=sharp*vec2(.183*sign(x)*vein+.162*dots,.081*secondary+.106*dots);
		spec=.226;
		rough=.689+.14*chlor;
		back=.432;
	}else if(kind==0||kind==5){
		fibre=sin(47.*x+seed*3.61)+.547*sin(83.*x+y*14.77);
		p*=1.+.123*visible*fibre;
		rough=.789;
		back=.26;
		edge=.041;
	}else if(kind==3||kind==6){
		back=.491;
		rough=.479;
		spec=.311;
		edge=.13;
		p*=1.+.181*y;
	}else{
		float grain=noise2(UV*28.44+s)-.5;
		rough=.794;
		p*=.943+.354*grain*sharp;
		back=.279;
		edge=.016;
		slope=vec2(.31,-.27)*sharp*grain;
	}
	if(sharp>.001 && dot(slope,slope)>.00001){
		vec3 r=relief(VERTEX,n,UV,slope);
		if(dot(r,r)>.001)n=r;
	}
	ALBEDO=max(vec3(.002),p)*shadow;
	if(kind==8||kind==9||kind==10){
		// Subsurface fill through a very thin petal in summer daylight.
		EMISSION=(kind==10?vec3(.895,.956,1.)*.127:vec3(1.,.731,.414)*.373)*p*shadow*(.68+.332*sharp);
	}
	if(kind>=11)EMISSION=p*shadow*(.068+.038*sharp);
	NORMAL=n;
	SPECULAR=spec;
	ROUGHNESS=rough;
	BACKLIGHT=back*p*shadow;
	RIM=edge;
	RIM_TINT=.69;
}
