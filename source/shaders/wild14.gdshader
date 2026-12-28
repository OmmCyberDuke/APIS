shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float apis_time;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/breeze.gdshaderinc"
varying vec3 pigment;
varying vec3 rest;
varying flat int organ;
varying flat float phase;
varying float ao;

#include "res://shaders/furrow.gdshaderinc"
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	rest=VERTEX;
	organ=int(UV2.x+.5);
	phase=UV2.y;
	// Inverse-transpose is unnecessary for the uniform scales normally used;
	// handle mismatched stem and leaf scales as well.
	mat3 m=mat3(MODEL_MATRIX);
	vec3 b=sway(p,apis_time);
	b+=wayside_stalk(MODEL_MATRIX[3].xyz,p+b,mat3(MODEL_MATRIX),NORMAL);
	VERTEX+=transpose(m)*b/max(vec3(.001),vec3(dot(m[0],m[0]),dot(m[1],m[1]),dot(m[2],m[2])));
	float cast=hash12(floor(MODEL_MATRIX[3].xz*7.91))-.5;
	pigment=linear_rgb(COLOR.rgb)*vec3(1.+.242*cast,1.+.079*cast,1.-.173*cast);
	ao=clamp(COLOR.a,.22,1.)*mix(.27,1.,smoothstep(0.,26.,VERTEX.y));
}

float line(float t,float width){
	float aa=max(.00001,fwidth(t)*.77);
	return 1.-smoothstep(width-aa,width+aa,abs(t));
}

float spot(vec2 tile,float limit){
	vec2 id=floor(tile);
	float chance=hash12(id+vec2(.31,phase));
	vec2 delta=fract(tile)-.5-.45*(vec2(hash12(id+8.8),hash12(id+14.13))-.5);
	delta.x*=1.14;
	float width=.089+chance*.171;
	float aa=max(.00001,length(fwidth(tile))*.46);
	return (1.-smoothstep(width-aa,width+aa,length(delta)))*step(limit,chance)*(1.-smoothstep(.42,1.05,aa));
}

void fragment(){
	vec3 tx=FRONT_FACING?NORMAL:-NORMAL;
	vec3 c=pigment;
	float u=UV.x, v=UV.y;
	vec2 micro=rest.xz+rest.y*vec2(.438,.743);
	float fine=1.-smoothstep(.004,.028,length(fwidth(rest)));
	float speck=(noise2(micro*369.)-.5)*fine;
	float grain=noise2(micro*45.)-.5;
	float ribs=noise2(vec2(u*68.+grain*.33,v*5.2+phase))-.5;
	float crease=noise2(vec2(u*25.+grain*.12,v*4.+phase))-.5;
	float scatter=.46;
	float rough=.61;
	float haze=.03;
	float spec=.24;
	vec2 slope=vec2(ribs+.63*speck,grain+.72*speck)*.085;
	c*=1.+grain*.132+speck*.13+ribs*.14;
	if(organ==0){
		float midrib=line(u-.5,.035);
		float edge=abs(u-.5);
		float network=line(fract(v*7.51-edge*2.39+phase+.071*grain)-.5,.041);
		c*=.966+.25*midrib+.137*network+crease*.17;
		if(phase>6.){
			float points=spot(UV*vec2(16.,30.),.78);
			c+=points*vec3(.044,.088,.023);
		}
		slope.x+=.12*midrib*sign(u-.5);
		scatter=.72;
	}else if(organ==1){
		c*=.97+crease*.14;
		scatter=.37;
	}else if(organ>=2 && organ<=5){
		// Capillary branching, striations and waviness on the same curved sheet.
		float x=u+.008*sin(v*6.3+phase)+.002*grain;
		float veins=line(fract(x*(7.1+v*1.2)+phase+crease*.24)-.5,.043);
		float fine_lines=line(fract(x*28.13+phase+grain*.19)-.5,.084);
		float striae=noise2(vec2(x*132.+.51*crease,v*17.+phase))-.5;
		float pin=1.-smoothstep(.0,.067,abs(u-.5));
		float edge=smoothstep(.958,1.,abs(u*2.-1.));
		float iridescence=pow(1.-clamp(dot(tx,VIEW),0.,1.),2.3);
		c*=1.+.169*crease+.143*striae-.107*veins-.086*fine_lines+.105*edge;
		slope+=vec2(.113*crease+.076*striae,.068*speck);
		if(organ==2){
			float streak=line(x-.504,.009+.019*(1.-v));
			c*=1.-.261*streak-.07*pin+.08*veins;
			c+=vec3(.012,.008,.036)*iridescence;
			c+=vec3(.11,.091,.18)*spot(UV*vec2(44.,54.),.94)*(1.-smoothstep(.11,.61,v));
			scatter=.81;
			haze=.17;
		}else if(organ==3){
			float ring=line(v-.337-.053*grain+.089*pow(abs(u-.5)*2.,2.),.036+.033*crease);
			float border=line(v-.409-.053*grain+.078*pow(abs(u-.5)*2.,2.),.009);
			c*=mix(vec3(1.),vec3(.34,.087,.28),ring+.51*border);
			float freckles=spot(UV*vec2(11.,16.)+grain*.36,.758)*smoothstep(.36,.47,v)*(1.-smoothstep(.62,.74,v));
			c=mix(c,vec3(.86,.43,.54),freckles*(.8+.41*grain));
			c+=vec3(.046,.008,.024)*iridescence;
			scatter=.86;
			haze=.17;
		}else if(organ==4){
			float glands=spot(UV*vec2(13.,17.)+grain*.39,.79)*max(smoothstep(.81,.914,v),smoothstep(.78,.89,abs(u*2.-1.)));
			c=mix(c,vec3(.052,.009,.006),glands);
			scatter=.72;
			haze=.13;
			rough=.53;
		}else{
			c*=vec3(1.,1.02,1.07)*(.98+.07*pin);
			scatter=.77;
			haze=.104;
		}
		rough+=.128*grain;
		vec3 daylight=mat3(VIEW_MATRIX)*normalize(vec3(-.715,.665,.61));
		LIGHT_VERTEX=VERTEX+daylight*.021;
	}else if(organ==6){
		// Bladder campion. Twenty longitudinal ribs with fine cross-veins.
		float phi=u*20.+.084*sin(v*10.+u*12.566)+grain*.044;
		float lattice=abs(fract(phi+.5)-.5);
		float veins=line(lattice,.041);
		float branch=line(abs(fract(v*9.15+lattice*.65+grain*.25+crease*.16)-.5),.041);
		c*=mix(vec3(1.),vec3(.46,.51,.34),veins+.46*branch);
		c*=1.+.122*crease;
		slope.x+=sign(fract(phi+.5)-.5)*veins*.09;
		scatter=1.09;
		haze=.152;
	}else if(organ==7){
		c*=1.+.243*speck;
		slope*=2.6;
		haze=.156;
		spec=.18;
		rough=.73;
	}else{
		scatter=.834;
		rough=.432;
		haze=.13;
	}
	ALBEDO=c*(.55+.45*ao);
	EMISSION=c*ao*haze;
	SPECULAR=spec;
	ROUGHNESS=rough;
	BACKLIGHT=c*scatter;
	AO=ao;
	AO_LIGHT_AFFECT=.33;
	NORMAL=relief(VERTEX,tx,UV,slope);
}
