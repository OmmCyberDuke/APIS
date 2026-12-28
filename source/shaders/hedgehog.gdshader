shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float apis_fauna_time;
instance uniform float phase=0.;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/eyelid.gdshaderinc"
#include "res://shaders/nasal_pad.gdshaderinc"
varying float blink;
#include "res://shaders/forage.gdshaderinc"
varying flat int kind;
varying vec3 rest_pos;
varying vec3 colorant;

mat2 bend(float a){
	float c=cos(a);
	float s=sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}
void vertex(){
	kind=int(UV2.x+.5);
	colorant=clamp(COLOR.rgb,.0,1.);
	rest_pos=VERTEX;
	float t=apis_fauna_time+phase;
	lower_lip(false,rest_pos,1.-COLOR.a,t,VERTEX,NORMAL);
	blink=smoothstep(.9957,.99999,sin(1.194*t+.661*sin(.531*t+.057)));
	if(VERTEX.z< -9.75 && (kind==2 || kind==3 || kind==7 || kind==8)){
		VERTEX=close_lid(VERTEX,vec3(1.773,4.879,-10.671),vec3(.783,.304,-.552),vec3(.451,.39,.454),blink,kind==3,kind==7||kind==8);
	}
	// Thorax remains anchored at the paws. The head nods from the nape.
	float body=smoothstep(1.09,4.27,VERTEX.y)*smoothstep(-8.68,-3.04,VERTEX.z);
	float inbreath=sin(3.21*t+.16*cos(t*.76))+.21*sin(6.42*t+.24);
	VERTEX.y+=body*inbreath*.051;
	VERTEX.x*=1.+body*.0063*inbreath;
	float face=1.-smoothstep(-10.31,-6.76,VERTEX.z);
	float probe=sin(t*.923+.56*sin(t*.4));
	float sniff=sin(t*22.2+sin(t*2.7))*(.48+.38*sin(t*3.4));
	float pitch=(.034*inbreath+.053*probe+.013*sin(9.3*t)-forage.y*(.18+.178*sin(2.612*t)))*face;
	float yaw=(.104*sin(.853*t)+.053*cos(1.38*t))*face;
	vec3 pivot=vec3(0.,5.53,-7.03);
	vec3 head=VERTEX-pivot;
	head.yz=bend(pitch)*head.yz;
	head.xz=bend(yaw)*head.xz;
	NORMAL.yz=bend(pitch)*NORMAL.yz;
	NORMAL.xz=bend(yaw)*NORMAL.xz;
	VERTEX=head+pivot;
	float tip=1.-smoothstep(-14.53,-11.85,rest_pos.z);
	VERTEX.y+=tip*sniff*.084;
	VERTEX.z+=tip*.055*cos(19.2*t);
	float flick=smoothstep(.84,.99,sin(.61*t+sign(rest_pos.x)*2.1))*sin(t*23.6);
	float ear=smoothstep(2.51,3.54,abs(rest_pos.x))*smoothstep(4.91,6.61,rest_pos.y)*(1.-smoothstep(.0,1.3,abs(rest_pos.z+8.64)));
	VERTEX.z+=ear*.12*flick;
	step_little(false,kind,UV2.y,rest_pos,VERTEX,NORMAL);
}
void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 base=colorant;
	float y=rest_pos.y;
	float ao=.46+.54*smoothstep(.0,4.29,y);
	float rough=.698;
	float spec=.312;
	float scatter=.068;
	float rim=.051;
	vec3 emitted=vec3(0.);
	vec2 uv=rest_pos.xy+vec2(.457,-.871)*rest_pos.z;
	float fwidth_cm=max(length(dFdx(rest_pos)),length(dFdy(rest_pos)));
	float fidelity=1.-smoothstep(.003,.051,fwidth_cm);
	if(kind==1){
		// Horn has a dark shaft, pale subapical band and darker base.
		float k=UV.x;
		float seed=UV.y;
		float tip=.726+.212*seed;
		float stain=.264+.711*fract(76.4*seed);
		float stripe=(smoothstep(.07,.17,k)-smoothstep(.344+.095*seed,.409+.093*seed,k))*.73;
		stripe+=smoothstep(tip-.052,tip+.036,k);
		vec3 tint=mix(vec3(.302,.254,.239),vec3(.919,.873,.833),stripe*mix(.646,1.041,stain));
		base=base*tint*mix(.541,1.037,smoothstep(.121,.813,k));
		base*=.963+.059*noise2(uv*96.);
		rough=.518;
		spec=.31;
		scatter=.275;
		rim=.212;
	}else if(kind==2){
		// Undercoat strands retain skin normals along both sides of each fibre.
		float low=1.-clamp(dot(n,VIEW),.0,1.);
		base*=.973+.058*low;
		rough=.665;
		scatter=.19;
		spec=.191;
		rim=.244;
	}else if(kind==3){
		// The dark iris stays in the socket while the real sky highlight
		// travels across the cornea as the observer moves.
		vec3 local=vec3(abs(rest_pos.x)-1.773,rest_pos.y-4.879,rest_pos.z+10.671);
		vec3 forward=normalize(vec3(.783,.304,-.552));
		vec3 side=normalize(cross(vec3(.0,1.,.0),forward));
		vec2 radial=vec2(dot(local,side),dot(local,cross(forward,side)));
		float radius=length(radial);
		vec2 sunray=normalize(radial+vec2(.0001));
		float crypt=noise2(radial*19.312);
		float grain=noise2(sunray*41.+radius*9.74+crypt);
		float striae=noise2(sunray*117.+radius*31.75+grain);
		float speck=noise2(radial*134.4+striae);
		float border=radius+.009*(crypt+grain-1.);
		float iris=smoothstep(.229,.267,border)*(1.-smoothstep(.323,.436,border));
		base+=vec3(.092,.061,.031)*iris*(.424+.287*crypt+.587*grain+.417*striae+.241*speck);
		base*=.84+.16*smoothstep(-.21,.19,-radial.y);
		spec=.23+.053*iris;
		rough=.114;
		vec3 r=normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.)).xyz);
		float sheen=pow(max(0.,dot(r,normalize(vec3(-.17,.82,.4)))),183.);
		vec2 lid=eyelid(radial/vec2(.451,.39),blink);
		vec3 skin=vec3(.224,.16,.134)*(.73+.514*noise2(uv*51.));
		skin*=.81+.34*noise2(vec2(radial.x*41.,radial.y*187.)+grain*.31);
		base=mix(base,skin,lid.x)*(1.-.63*lid.y);
		rough=mix(rough,.517,lid.x);
		spec=mix(spec,.213,lid.x);
		emitted+=sheen*vec3(.054,.061,.085)*(1.-lid.x);
		scatter=0.;
		rim=.008;
	}else if(kind==7){
		float grain=noise2(uv*43.);
		rough=.427+.129*grain+.153*blink;
		n=normalize(n+normalize(VIEW)*.279);
		spec=.13-.064*blink;
		base*=.876+.25*grain;
		scatter=.052;
		rim=.016;
	}else if(kind==4){
		vec3 pad=(rest_pos-vec3(0.,2.564,-14.527))/vec3(.648,.432,.455);
		vec2 coord=vec2(atan(pad.x,-pad.z)*22.62,pad.y*16.72+pad.z*3.114);
		vec3 pore=granules(coord);
		float fine=1.-smoothstep(.233,.92,length(fwidth(coord)));
		float alive=smoothstep(.033,.107,base.r);
		float grit=noise2(coord*2.761+.44*pore.z);
		float detail=(pore.x-.401+.26*(grit-.5))*fine;
		n=exposed_normal(VERTEX,n,.00437*detail);
		base*=.91+.375*detail+.161*noise2(coord*.29);
		rough=mix(.731,.231-.147*detail+.227*noise2(coord*.371),alive);
		spec=mix(.024,.451,alive);
		scatter=.014;
		rim=.009;
	}else if(kind==5 || kind==8){
		float p=noise2(uv*14.15);
		base*=.956+.101*p;
		rough=.64;
		scatter=.227;
	}else if(kind==6){
		scatter=0.;
		spec=.08;
	}else{
		float p=noise2(uv*43.);
		float q=noise2(uv*32.);
		base*=.815+.38*p;
		n=normalize(n+fidelity*vec3(p-.5,q-.5,0.)*.29);
	}
	// Warm, diffuse fill from the ground and a trace of skylight on
	// the wet cornea in dense vegetation.
	if(kind==3)emitted+=vec3(.011,.016,.024)*(.257+.743*max(.0,n.y));
	ALBEDO=linear_rgb(base)*ao;
	EMISSION=emitted;
	NORMAL=n;
	AO=ao;
	AO_LIGHT_AFFECT=.29;
	SPECULAR=spec;
	ROUGHNESS=rough;
	BACKLIGHT=scatter*ALBEDO*vec3(1.1,.938,.731);
	RIM=rim;
	RIM_TINT=.904;
}
