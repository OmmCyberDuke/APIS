shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float apis_time;
global uniform vec3 apis_alight;
global uniform vec3 apis_walk;
global uniform vec3 apis_pile;
global uniform vec3 apis_gather;
varying vec3 contact;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/breeze.gdshaderinc"
uniform float ray_light=1.;
uniform sampler2D ray_pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D papillae : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tissue_atlas : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 pigment;
varying vec3 organ;
varying flat int variety;
varying flat float phase;
varying float stem_ao;
varying float light_access;
#include "res://shaders/furrow.gdshaderinc"
void vertex(){
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	phase=INSTANCE_CUSTOM.x;
	light_access=clamp(COLOR.a,.14,1.);
	organ=VERTEX;
	variety=int(UV2.x+.5);
	vec3 bend=sway(p,apis_time);
	contact=vec3(3.);
	if(variety==5) {
		contact=vec3(min(length(p-apis_alight)*1.79,length(p-apis_gather)*1.92),length(p-apis_walk)*3.625,length(p-apis_pile)*1.53);
	}
	if(variety==4 || variety==15){
		// Deform the deposited pollen using the same petal coordinates.
		float age=hash12(vec2(phase,12.301));
		float twist=hash12(vec2(phase,UV2.y*197.611))-.5;
		float wave=dot(organ.xz,vec2(1.13,2.52))+phase;
		float lift=.155*sin(wave)+.066*cos(apis_time*3.+phase+wave*.83)+.047*cos(phase*4.);
		// Different neighbouring daisies, including asymmetric weathering.
		float lengthen=.091*twist+.042*sin(phase*7.+UV2.y*TAU);
		vec3 spread=vec3(organ.x,organ.y-37.,organ.z);
		bend+=mat3(MODEL_MATRIX)*spread*lengthen*UV.y*UV.y;
		bend.y+=(lift+.582*twist-.432*(age-.46)+.147*twist*(UV.x-.5))*UV.y*UV.y;
		bend.x+=.051*cos(apis_time*2.7+wave)*UV.y;
	}
	if(variety==6){
		float local=dot(organ.xz,vec2(.73,.932))+phase;
		float tissue=hash12(vec2(phase*1.17,UV2.y*34.8))-.5;
		bend.y+=(.11*sin(apis_time*3.35+local)+.168*cos(local+phase*3.17)+.331*cos(phase*4.65)+.428*tissue)*UV.y*UV.y;
		bend.x+=.103*cos(local*1.63+phase)*UV.y;
		float posture=hash12(vec2(phase*5.61,8.29))-.5;
		vec3 direction=vec3(organ.x,.0,organ.z);
		float fall=mix(-.105,.076,tissue+.5)+posture*.138;
		bend+=mat3(MODEL_MATRIX)*vec3(direction.x*fall,-posture*.841+.076*sin(local*6.),direction.z*fall)*UV.y*UV.y;
		float flutter=.031*cos(apis_time*6.34+local*4.1+phase);
		bend.y+=flutter*UV.y*UV.y;
	}
	// Change the aperture of the outer tubes, keep the base and stem fixed.
	if(variety==16){
		float s=hash12(vec2(phase*.927,UV2.y*29.57))-.5;
		float q=smoothstep(.486,1.3,length(organ.xz));
		bend.y+=q*(.322*s+.14*cos(phase*3.267+UV2.y)+.043*sin(apis_time*3.615+phase+organ.z));
		bend+=mat3(MODEL_MATRIX)*vec3(organ.x,organ.y-54.,organ.z)*s*.136*q;
	}
	if(variety==17){
		float s=hash12(vec2(phase*.827,UV2.y*7.373))-.5;
		bend+=mat3(MODEL_MATRIX)*vec3(organ.x*s,.71*s*(organ.y-33.4),organ.z*s)*.077;
	}
	// Keep every inflorescence intact while moving its root to the edge of a log.
	vec2 anchor=MODEL_MATRIX[3].xz;
	if(anchor.x<0. && anchor.y>80. && anchor.y<252.){
		vec2 fire=anchor-vec2(-224.,138.),stag=anchor-vec2(-129.,201.);
		float a=length(fire),b=length(stag);
		if(a<13.73)bend.xz+=fire/max(.001,a)*(13.73-a);
		if(b<19.68)bend.xz+=stag/max(.001,b)*(19.68-b);
	}
	// Keep the radial opening around the katydid's leaf clear of poppy stems.
	if(anchor.x< -70. && anchor.y< -180. && anchor.y> -300.){
		vec2 rest=anchor-vec2(-144.,-239.);
		float r=length(rest);
		if(r<15.13)bend.xz+=rest/max(.001,r)*(15.13-r);
	}
	bend+=wayside_stalk(MODEL_MATRIX[3].xyz,p+bend,mat3(MODEL_MATRIX),NORMAL);
	// Retain the fine peduncles when their width falls below one sample.
	if(variety==2){
		float dist=distance(p,CAMERA_POSITION_WORLD);
		VERTEX+=NORMAL*(.017*smoothstep(83.,298.,dist)+.052*smoothstep(258.,742.,dist));
	}
	VERTEX+=transpose(mat3(MODEL_MATRIX))*bend/max(.18,dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz));
	vec3 c=COLOR.rgb;
	float v=INSTANCE_CUSTOM.y;
	float shift=INSTANCE_CUSTOM.z;
	if(variety==6){
		float coral=hash12(vec2(phase*1.11,21.77));
		c*=mix(vec3(.899,.722,.812),vec3(1.055,1.302,1.028),coral);
	}
	c*=vec3(1.+shift*.46,1.,1.-shift*.58);
	// Height is measured from the stem, including on the low outer
	// slopes. An absolute height gave their petals the shade of bare soil.
	vec3 root=MODEL_MATRIX[3].xyz;
	float height=p.y-root.y;
	float border=smoothstep(245.,631.,length(root.xz));
	float cover=smoothstep(.2,.8,sin(.021*p.x+.016*p.z)+.49*cos(.029*p.z-.039*p.x));
	float ground=.786+.194*cover;
	float exposure=.31+.703*smoothstep(-1.3,22.7,height);
	stem_ao=mix(exposure,ground*(.536+.48*smoothstep(-.1,25.9,height)),border);
	pigment=linear_rgb(c)*v*stem_ao;
}
void fragment(){
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	float u=UV.x, v=UV.y;
	float edge=abs(u*2.-1.);
	float ribs=sin(u*71.+.62*sin(v*5.))*.035+.042*sin(u*32.+v*2.);
	float bloom=.016;
	float back=.26;
	float rough=.61;
	float spec=.247;
	float openness=clamp(light_access,.19,1.);
	float ao=clamp(stem_ao,.18,1.08)*(.34+.66*openness);
	vec3 c=clamp(pigment,vec3(0.),vec3(1.83));
	vec2 coord=organ.xz+organ.y*vec2(.475,-.18);
	c*=.79+.21*openness;
	float grain=noise2(coord*419.);
	float fine=1.-smoothstep(.006,.036,length(fwidth(coord)));
	float tissue=noise2(coord*43.+.13*grain);
	// The three UV regions keep their real tissue frequencies and gradients.
	vec2 p_uv=clamp(UV,vec2(.0),vec2(1.));
	float section=variety==6?.0:(variety==4?.5:.75);
	float w_uv=variety==6?.5:.25;
	vec2 tile=vec2(.042+.866*p_uv.x+.059*fract(phase+UV2.y*3.13),section+w_uv*(.027+.94*p_uv.y));
	vec4 micro=texture(tissue_atlas,tile);
	float cell=micro.b-.51;
	float network=micro.a-.224;
	vec2 slope_bake=(micro.rg-.5)*vec2(1.,-1.);
	if(variety==3){
		float midrib=1.-smoothstep(.0,.043,abs(u-.5));
		float veins=1.-smoothstep(.0,.068,abs(fract(v*7.2-abs(u-.5)*2.34+.048*tissue)-.5));
		c*=.77+midrib*.42+veins*.19+ribs+.35*tissue+.13*cell+.061*network;
		if(UV2.y>1.82 && UV2.y<1.92){
			bloom=.251;
			ao=max(ao,.66);
			c+=vec3(.014,.02,.007)*(.829+.376*tissue);
		}
		c*=vec3(.87,.968,1.);
		back=.667;
		bloom=max(bloom,.061);
		n=relief(VERTEX,n,UV,slope_bake*.81+vec2(tissue-.5,grain-.5)*.11*fine);
	}else if(variety==2){
		float line=noise2(vec2(u*88.,v*9.));
		c*=.81+line*.33+.09*grain;
		back=.504;
		bloom=max(bloom,.051);
		n=relief(VERTEX,n,UV,vec2(line-.5,grain-.5)*.117);
	}else if(variety==4){
		// UVs lie entirely inside a photographed ray. Only the small luminance
		// and relief variations carry through, leaving the ray its own colour.
		float w=.0066+.0104*sin(.13+2.35*v);
		vec2 tab=vec2(.29145-.0032*v+(2.*u-1.)*w,(1573.-201.*v)/2048.);
		vec3 tex=texture(ray_pigment,tab).rgb;
		vec2 slope=texture(papillae,tab).rg*2.-1.;
		slope+=slope_bake*1.637;
		float stria=noise2(vec2(u*46.+.94*ribs,v*3.1));
		float sheen=noise2(vec2(u*195.+sin(8.*v)*.9,v*9.7));
		float silk=dot(tex,vec3(.362,1.96,.367));
		float line=smoothstep(.419,.492,abs(fract(4.09*u+.14*sin(v*3.1)+.022*tissue)-.5));
		float rim=1.-smoothstep(.87,.999,edge);
		float folded=noise2(vec2(u*19.72+.115*sin(v*5.31),v*2.7));
		float fibres=noise2(vec2(u*413.+.37*sin(v*9.7)+.21*sheen,v*48.));
		float specks=smoothstep(.86,.958,noise2(coord*49.+.26*tissue));
		float light=.931+.224*clamp(silk,.28,1.4)+.122*(stria-.5)+.12*(sheen-.5)-.079*line;
		light+=.115*(folded-.5)+.091*(fibres-.5)*fine-.078*specks;
		c*=light*vec3(1.018,1.062,1.181)*(.988+.13*cell-.051*network);
		c*=mix(vec3(.942,.916,.571),vec3(1.,.986,.978),smoothstep(.048,.385,v));
		c*=.952+.051*rim;
		ao*=.49+.51*smoothstep(.011,.248,v);
		n=relief(VERTEX,n,UV,(slope*vec2(.367,-.472)+vec2(.067*(stria-.5)+.115*(sheen-.5),.05*(grain-.5)*fine)));
		vec3 daylight=mat3(VIEW_MATRIX)*normalize(vec3(-.715,.665,.61));
		float ndl=dot(NORMAL,daylight);
		float facing=smoothstep(-.13,.13,ndl)*2.-1.;
		LIGHT_VERTEX=VERTEX+daylight*(.036+.067*(1.-abs(ndl)))+facing*NORMAL*.0073;
		float pin=1.-smoothstep(.0,.143,abs(v-.094));
		float sienna=noise2(vec2(u*19.7+.51*tissue,4.*v+phase*2.8));
		float stain=pin*(.179+.774*sienna)+.177*specks;
		c*=vec3(1.-stain*.125,1.-stain*.083,1.-stain*.614);
		float crease=1.-smoothstep(.023,.16,abs(fract(u*4.1+.131*sin(v*4.+u*2.1))-.5));
		c*=1.-.103*crease*(.27+.73*folded);
		float worn=smoothstep(.86,.99,v)*smoothstep(.39,.92,sienna)*(.24+.64*tissue);
		c*=mix(vec3(1.),vec3(.817,.666,.422),worn);
		c*=ray_light*(.907+.082*smoothstep(-.144,.274,ndl));
		back=.628;
		bloom=.167+.072*(1.-smoothstep(.0,.13,abs(ndl)));
		rough=.582+.178*tissue;
		spec=.247;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		// In the low dynamic range path white rays saturate before the
		// final exposure. Reserve room for their folds and basal stain.
		c*=.781;
		back=.337;
		bloom=.096;
#endif
	}else if(variety==15){
		float shade=noise2(coord*578.);
		c*=vec3(1.08,.919,.712)*(.881+.232*shade);
		rough=.76;
		back=.41;
		bloom=.077;
		spec=.188;
	}else if(variety==5){
		float pollen=noise2(coord*151.+.37*grain);
		c*=vec3(1.112,1.117,.151)*(.891+.133*pollen+.115*grain);
		c+=vec3(.039,.023,.001)*smoothstep(.76,.961,grain);
		rough=.691+.115*pollen;
		n=normalize(n+vec3(grain-.5,pollen-.5,0.)*.318*fine);
		spec=.088;
		float d=min(contact.y,min(contact.z,contact.x));
		float shade=exp(-d*d*1.35);
		c*=1.-.442*shade;
		ao*=1.-.675*shade;
		back=.504;
		bloom=.258;
		if(UV2.y>1.5){
			// Closed buds are olive at the very centre, shading to amber
			// between the overlapping florets. Their exposed tops stay gold.
			vec3 delta=organ-vec3(0.,37.,0.);
			vec3 axis=normalize(vec3(.1173,.9566,.267));
			float arc=length(delta-axis*dot(delta,axis));
			float immature=(1.-smoothstep(.0,.317,arc))*(UV2.y>3.5?.377:.938);
			c*=mix(vec3(1.,.945,.984),vec3(.423,.858,.814),immature);
			float side=smoothstep(.273,.759,v);
			float aperture=smoothstep(.633,.882,arc);
			float depth=.35+.65*side;
			if(UV2.y<2.5){
				float gap=noise2(coord*38.1+.643*pollen);
				c*=mix(vec3(.669,.57,.181),vec3(.967,1.103,.367),gap);
				ao*=.51+.16*gap;
				back=.327;
				bloom=.142;
			}else if(UV2.y<4.5){
				c*=mix(vec3(.72,.559,.376),vec3(1.08,1.049,.896),side);
				c*=.77+.27*depth+.113*grain+.073*aperture;
				ao*=depth;
				back=.352+.091*side;
				bloom=.181+.232*side;
				float scatter=clamp(dot(n,VIEW),.0,1.);
				c+=vec3(.154,.062,.0005)*(1.-scatter)*side;
				n=normalize(n+vec3(grain-.5,pollen-.5,tissue-.5)*.084*fine);
				float folds=smoothstep(.368,.499,abs(fract(u*4.75+.15*tissue)-.5));
				c*=1.-.081*folds*aperture;
			}else{
				c*=mix(vec3(.972,.784,.712),vec3(1.083,1.055,1.),pollen);
				c+=vec3(.114,.064,.0001)*pollen;
				back=.681;
				bloom=.321;
			}
		}
	}else if(variety==6){
		// Irregular, fine branches spread from the base toward thin margins.
		vec2 local=UV;
		local.x+=.023*sin(3.43*v+2.6*u)+.014*noise2(UV*vec2(13.,6.))+.019*noise2(UV*vec2(8.,3.));
		float crease=noise2(local*vec2(85.,8.)+.22*tissue);
		float ripple=noise2(local*vec2(28.,24.)+.53*crease);
		float epidermis=noise2(local*vec2(391.,134.)+.11*tissue);
		float wrinkle=noise2(local*vec2(7.5,15.)+.28*ripple);
		float furrow=noise2(local*vec2(251.,63.)+wrinkle*.26);
		float hairline=abs(fract(local.x*17.53+.142*wrinkle+.013*crease)-.5);
		float veins=smoothstep(.454,.496,hairline);
		float satin=.71+.159*crease+.215*ripple+.097*furrow+.048*epidermis;
		c*=satin*vec3(.817,.644,.661)*(.978+.117*cell-.125*network);
		float film=smoothstep(.57,.936,v);
		c+=vec3(.074,.006,.003)*film*(.46+.54*wrinkle);
		c*=1.-.087*abs(crease-.5)*film;
		c+=vec3(.033,.003,.001)*smoothstep(.72,.928,tissue);
		c*=1.027-.061*veins+.116*(wrinkle-.51);
		n=relief(VERTEX,n,UV,vec2(.153*(crease-.5)+.119*(furrow-.5)+.049*(epidermis-.5),.191*(ripple-.5)+.034*(furrow-.5))+slope_bake*1.618);
		// Offset the shadow lookup by a fraction of a millimetre on the
		// two-sided membrane. Geometry, focus and silhouettes stay unchanged.
		vec3 daylight=mat3(VIEW_MATRIX)*normalize(vec3(-.715,.665,.61));
		LIGHT_VERTEX=VERTEX+daylight*.062;
		back=1.114-.109*network;
		bloom=.208+.077*film;
		rough=.513+.166*ripple;
		spec=.198;
	}else if(variety==16 || variety==17 || variety==18 || variety==19){
		// Native wildflower models. Thin translucent lips, with muted colour
		// in the protected throat and cooler light on the papery margins.
		float roll=.5+.5*cos(u*21.81+.72*sin(2.31*v+phase));
		float stripe=noise2(vec2(u*68.+.784*tissue,4.2*v+phase*.47));
		float angle=abs(dot(VIEW,n));
		float velvet=pow(max(0.,1.-angle),2.85);
		vec3 daylight=mat3(VIEW_MATRIX)*normalize(vec3(-.715,.665,.61));
		LIGHT_VERTEX=VERTEX+daylight*.014;
		n=relief(VERTEX,n,UV,slope_bake*1.019+vec2(stripe-.5,tissue-.5)*.084);
		float dye=hash12(vec2(phase,1.58));
		c*=.901+.171*stripe+.116*cell-.127*network+.079*roll;
		if(variety==16){
			c*=mix(vec3(.887,.811,1.148),vec3(1.183,.918,1.007),dye);
			c*=.613+.396*smoothstep(.011,.586,v);
			c+=.054*velvet*vec3(.817,.738,1.);
			c*=1.02-.134*network;
			back=.84;
			bloom=.164+.128*velvet;
			rough=.65+.168*tissue;
			spec=.217;
		}else if(variety==17){
			c*=mix(vec3(.922,.835,.926),vec3(1.131,1.087,1.196),dye);
			c*=.609+.427*smoothstep(.143,.783,v);
			c+=.047*velvet*vec3(1.,.446,.764);
			c+=.062*network*vec3(.916,.523,.725);
			c*=1.054+.102*cos(27.*u+4.*v+3.16*UV2.y);
			back=.933;
			bloom=.279;
			rough=.658;
		}else if(variety==18){
			if(c.g<c.r*.48 && abs(phase-.972)>.001 && dye>.36)c=vec3(.91,.911,.893);
			c*=vec3(1.055,1.083,1.154)*(.861+.252*v);
			back=.811;
			bloom=.16;
			rough=.738;
		}else{
			back=.497;
			bloom=.049;
			rough=.546;
		}
	}else if(variety==9){
		// Narrow, glossy epidermis over diffusely reflecting yellow tissue.
		float striae=noise2(UV*vec2(61.,6.1)+.11*tissue);
		float crease=noise2(UV*vec2(23.1,4.7)+.13*striae);
		float glaze=smoothstep(.15,.487,v)*(.776+.236*crease);
		c*=vec3(1.068,.92,.619)*(.798+ribs+.114*striae+.22*crease-.103*network);
		n=relief(VERTEX,n,UV,slope_bake*.766+vec2(.081*(striae-.5),.041*(crease-.5)));
		back=.471;
		bloom=.115;
		spec=.334+.227*glaze;
		rough=.347-.146*glaze+.067*noise2(UV*52.);
	}else if(variety==12){
		float rib=.5+.5*cos(u*TAU*5.+v*.43);
		float coat=noise2(vec2(u*77.+.16*tissue,v*17.));
		c*=mix(vec3(.83,.934,.796),vec3(1.313,1.113,1.105),rib)*(.69+.584*coat);
		c*=.736+.571*smoothstep(.053,.44,v);
		c+=vec3(.023,.018,.009)*smoothstep(.481,.843,grain);
		LIGHT_VERTEX=VERTEX+mat3(VIEW_MATRIX)*normalize(vec3(-.715,.665,.61))*.016;
		n=relief(VERTEX,n,UV,vec2(.107*(coat-.5)+.113*(tissue-.5),.092*(grain-.5)));
		back=.551;
		bloom=.162;
		spec=.356;
	}else if(variety==8){
		float stria=noise2(vec2(u*44.,v*3.1)+.14*tissue);
		float line=noise2(vec2(u*92.+.3*tissue,v*24.4));
		float dust=smoothstep(.821,.981,grain)*smoothstep(.43,.761,line);
		float edge_light=pow(1.-clamp(dot(n,VIEW),0.,1.),1.79);
		float microfold=noise2(vec2(u*49.7,v*42.1)+.378*line);
		float capillary=smoothstep(.424,.489,abs(fract(7.7*u+.115*sin(3.21*v+u*6.13)+microfold*.103)-.5));
		float xylem=noise2(vec2(u*19.21+.497*sin(8.7*v+u*5.96),v*7.33));
		float hairline=noise2(vec2(u*151.6+1.132*xylem,v*71.3+.24*tissue));
		float violet=.5+.397*sin(organ.y*1.548+organ.z*.476+phase*2.311)+.1*xylem;
		float texture_strength=.414+.261*stria+.34*grain+.208*line+.17*microfold+.173*xylem;
		c*=mix(vec3(.76,.67,.842),vec3(1.113,.756,.999),violet)*texture_strength*(1.-.36*capillary);
		c*=.777+.295*hairline+.185*cell-.235*network;
		float veins=smoothstep(.417,.495,abs(fract(u*12.386+.21*sin(v*9.+organ.y)+.109*line)-.5));
		float glands=smoothstep(.751,.915,grain)*smoothstep(.552,.872,line)*fine;
		c*=1.02-.178*veins+.147*network+.033*grain;
		c*=mix(vec3(.968,.884,1.04),vec3(1.201,.904,.886),hash12(vec2(phase,3.187)));
		c+=vec3(.004,.003,.008)*smoothstep(.08,.58,v)+vec3(.257,.216,.329)*glands;
		c+=vec3(.031,.011,.058)*edge_light+vec3(.201,.187,.153)*dust*fine;
		n=relief(VERTEX,n,UV,vec2(.041*(line-.51)+.116*(glands-.13),.082*(veins-.286)));
		LIGHT_VERTEX=VERTEX+mat3(VIEW_MATRIX)*normalize(vec3(-.715,.665,.61))*.019;
		n=relief(VERTEX,n,UV,vec2(.182*(stria-.5)+.26*(microfold-.5)+.28*(grain-.5),.148*(line-.5)+.208*(grain-.5))*fine+.846*slope_bake);
		back=.632;
		bloom=.123;
		rough=.511+.189*tissue-.243*glands;
		spec=.265;
	}else if(variety==20){
		c*=.818+.312*grain;
		rough=.665;
		back=.676;
		bloom=.471;
		c*=vec3(1.264,1.176,.845);
		LIGHT_VERTEX=VERTEX+mat3(VIEW_MATRIX)*normalize(vec3(-.715,.665,.61))*.038;
	}else if(variety==7){
		c*=mix(vec3(.668,.546,.718),vec3(.864,.903,.96),.87*UV.y);
		if(abs(UV2.y-.617)<.001){
			c=c*vec3(1.8,1.514,.653)+vec3(.203,.116,.008);
			LIGHT_VERTEX=VERTEX+mat3(VIEW_MATRIX)*normalize(vec3(-.715,.665,.61))*.027;
		}
		bloom=.085;
		back=.389;
		rough=.438;
	}else if(variety==13){
		n=NORMAL;
		back=1.49;
		bloom=.243;
		c*=vec3(1.,.951,1.09)*(.98+.265*grain);
		rough=.532;
		spec=.368;
	}else if(variety==14){
		back=.79;
		bloom=.114;
		spec=.747;
		bloom=.254;
		LIGHT_VERTEX=VERTEX+mat3(VIEW_MATRIX)*normalize(vec3(-.715,.665,.61))*.022;
		rough=.19;
	}else if(variety==10){
		c*=.712+.365*tissue+.27*grain;
		rough=.662;
		spec=.228;
		bloom=.119;
		n=normalize(n+vec3(tissue-.5,grain-.5,0.)*.373*fine);
	}else if(variety==11){
		n=NORMAL;
		back=1.07;
		rough=.77;
		spec=.14;
	}
	ALBEDO=c;
	NORMAL=n;
	ROUGHNESS=rough;
	SPECULAR=spec;
	EMISSION=c*bloom*ao;
	AO=ao;
	AO_LIGHT_AFFECT=.32;
	BACKLIGHT=c*back;
}
