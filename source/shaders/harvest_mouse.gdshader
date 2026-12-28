shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float apis_fauna_time;
uniform sampler2D horizon_map : source_color, filter_linear_mipmap, repeat_enable;
instance uniform float character=0.;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/eyelid.gdshaderinc"
#include "res://shaders/nasal_pad.gdshaderinc"
#include "res://shaders/forage.gdshaderinc"
varying flat int kind;
varying vec3 rest;
varying vec3 pigment;
varying float blink;
mat2 arc(float t){
	float a=sin(t),b=cos(t);
	return mat2(vec2(b,a),vec2(-a,b));
}
void vertex(){
	kind=int(UV2.x+.5);
	pigment=linear_rgb(COLOR.rgb);
	rest=VERTEX;
	float t=apis_fauna_time+character;
	float side=sign(VERTEX.x);
	lower_lip(true,rest,1.-COLOR.a,t,VERTEX,NORMAL);
	float sniff=.5+.5*sin(5.3*t+character)*cos(3.21*t);
	float pulse=.48*sin(39.2*t)+.18*sin(22.39*t)+.2*sin(13.71*t);
	float attention=smoothstep(.03,.94,.55+.40*cos(1.33*t)+.27*sin(2.46*t+.3));
	float tick=sin(t*1.07+.33*sin(.78*t));
	blink=smoothstep(.997,1.,tick);
	if(VERTEX.z< -1.73 && (kind==1 || kind==4 || kind==5)){
		VERTEX=close_lid(VERTEX,vec3(.581,3.309,-2.127),vec3(.738,.137,-.677),vec3(.182,.162,.188),blink,kind==4,kind==5);
	}
	if(kind==6){
		float flick=.137*smoothstep(.75,.99,sin(2.49*t+side*2.761))*sin(28.1*t);
		float angle=flick*smoothstep(3.42,3.93,VERTEX.y);
		VERTEX.yz=arc(angle)*(VERTEX.yz-vec2(3.436,-1.34))+vec2(3.436,-1.34);
		NORMAL.yz=arc(angle)*NORMAL.yz;
	}
	if(kind==7){
		float swing=(.049+.103*sniff)*sin(21.3*t+.57*side);
		vec2 root=vec2(side*.21,-2.61);
		float weight=smoothstep(.25,1.14,abs(rest.x))*(1.-smoothstep(3.11,3.46,rest.y));
		VERTEX.xz=arc(swing*side*weight)*(VERTEX.xz-root)+root;
		VERTEX.y+=weight*pulse*.047;
	}
	if(kind==10){
		VERTEX.x+=smoothstep(1.7,3.61,rest.z)*.056*sin(2.14*t+rest.z*1.5);
	}else{
		float breath=.0098*sin(11.9*t)+.0071*sin(17.7*t+.531);
		float torso=smoothstep(.22,1.,rest.y)*(1.-smoothstep(2.32,2.95,rest.y));
		VERTEX.x*=1.+torso*breath;
		VERTEX.y+=torso*breath;
		VERTEX.z+=.52*torso*breath*(rest.z-.17);
		float paw=(kind==8||kind==9)?1.:0.;
		if(paw>.5 && rest.y>1.){
			VERTEX.xyz+=vec3(-side*.031,.035,-.026)*sin(14.1*t+.34*side)*smoothstep(1.38,1.71,-rest.z);
		}
		float face=smoothstep(2.116,2.726,rest.y)*smoothstep(.38,1.19,-rest.z);
		if(kind==7)face=1.;
		float sniff_angle=(.015*pulse+.021*sin(t*4.52)+.114*attention-.029)*face;
		float yaw=(.099*sin(1.381*t)+.104*cos(t*.862)+.041*sin(t*4.37))*face;
		vec3 neck=vec3(0.,2.674,-1.02);
		VERTEX-=neck;
		VERTEX.yz=arc(sniff_angle)*VERTEX.yz;
		VERTEX.xz=arc(yaw)*VERTEX.xz;
		VERTEX+=neck;
		NORMAL.yz=arc(sniff_angle)*NORMAL.yz;
		NORMAL.xz=arc(yaw)*NORMAL.xz;
		float pad=smoothstep(2.54,2.94,-rest.z);
		VERTEX.y+=.038*pulse*pad;
		VERTEX.z+=.021*pad*sin(t*35.7);
	}
	step_little(true,kind,UV2.y,rest,VERTEX,NORMAL);
}
void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 c=clamp(pigment,vec3(.00016),vec3(1.));
	vec2 uv=rest.xy+rest.z*vec2(.421,.78);
	float grain=noise2(uv*244.);
	float fade=1.-smoothstep(.003,.018,length(fwidth(rest)));
	float cloud=noise2(uv*5.61+noise2(uv*11.87)*.41);
	float spec=.217;
	float rough=.69;
	float access=mix(.59,1.,smoothstep(.025,.55,rest.y));
	float sky=clamp(dot(n,VIEW),0.,1.);
	float fres=pow(1.-sky,3.);
	if(kind<=1){
		float edge=clamp(abs(UV.x*2.-1.),0.,1.);
		float tip=kind==1?clamp(UV.y,0.,1.):0.;
		float fur=noise2(vec2(uv.x*340.,uv.y*34.7)+grain*.23);
		float coat=(1.+.235*(cloud-.5))*(1.+fade*(.318*(fur-.5)+.172*(grain-.5)));
		c*=coat*mix(.951,1.042,sin(character)*.5+.5);
		// A shallow parting in the whisker pads, fully attached to the skin.
		float muzzle=(1.-smoothstep(-3.04,-2.848,rest.z))*(1.-smoothstep(2.94,3.035,rest.y))*smoothstep(2.766,2.843,rest.y);
		float crease=muzzle*(1.-smoothstep(.0012,.017,abs(rest.x)));
		c*=1.-.746*crease;
		access*=1.-.32*crease;
		if(kind==1){
			c*=1.08-.129*edge;
			rough=.741-.113*fur;
			spec=.174;
			BACKLIGHT=c*(.37+.54*tip)*vec3(1.,.839,.561);
			EMISSION=.048*fres*sqrt(max(c,vec3(.0001)))*vec3(1.,.89,.717)*(.66+tip);
			RIM=.078;
			RIM_TINT=.89;
		}
		access*=.84+.16*tip;
	}else if(kind==4){
		// Dark iris under a continuous wet, sky-reflecting cornea.
		vec3 r=normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.)).xyz);
		vec2 hp=vec2(.6+(atan(r.x,r.z)+.76)/TAU,acos(clamp(r.y,-1.,1.))/PI);
		vec3 env=textureLod(horizon_map,hp,2.13).rgb;
		float sun=clamp(dot(r,normalize(vec3(-.715,.665,.61))),0.,1.);
		float glint=.56*pow(sun,511.)+1.15*pow(sun,1544.);
		float broad=pow(clamp(dot(r,normalize(vec3(.335,.84,-.63))),0.,1.),149.);
		vec3 sky_env=min(env,vec3(2.8))*mix(.022,.082,fres);
		vec3 local=vec3(abs(rest.x)-.581,rest.y-3.309,rest.z+2.127);
		vec3 forward=normalize(vec3(.738,.137,-.677));
		vec3 side=normalize(cross(vec3(.0,1.,.0),forward));
		vec2 pupil=vec2(dot(local,side),dot(local,cross(forward,side)));
		float radius=length(pupil);
		vec2 sunray=normalize(pupil+vec2(.0001));
		float crypt=noise2(pupil*63.1);
		float iris=noise2(sunray*32.+radius*26.+crypt);
		float striae=noise2(sunray*111.+radius*46.27+.823*iris);
		float fleck=noise2(pupil*413.+iris);
		float border=radius+.003*(iris+crypt-1.);
		c+=vec3(.026,.0104,.0029)*smoothstep(.103,.118,border)*(1.-smoothstep(.129,.177,border))*(.132+.813*iris+.533*striae+.41*fleck);
		c*=1.-.756*smoothstep(.009,.113,pupil.y);
		float low=1.-smoothstep(-.21,.181,r.y);
		vec2 lid=eyelid(pupil/vec2(.182,.162),blink);
		float shut=lid.x;
		float shade=(1.-.737*smoothstep(.073,.151,pupil.y))*(1.-.611*smoothstep(.134,.187,radius));
		EMISSION=(mix(sky_env,vec3(.0036,.0017,.00076),low)+vec3(.876,.921,1.)*broad*.197+glint*.653)*(1.-shut)*shade;
		vec3 skin=vec3(.115,.046,.017)*(.51+.57*grain+.21*cloud);
		skin*=.85+.22*noise2(vec2(pupil.x*43.,pupil.y*362.)+grain*.51);
		c=mix(c,skin,shut)*(1.-.81*lid.y);
		rough=.142+.41*shut;
		spec=.298-.152*shut;
	}else if(kind==5){
		rough=.42+.195*grain+.15*blink;
		n=normalize(n+normalize(VIEW)*.212);
		c*=.901+.197*grain;
		spec=.211-.086*blink;
	}else if(kind==7){
		c*=.77+.37*clamp(UV.y,0.,1.);
		rough=.49;
		BACKLIGHT=c*.621;
	}else{
		// Thin ear, velvet nose and slightly ridged feet.
		float pores=noise2(uv*126.7+grain*.83);
		n=normalize(n+vec3(pores-.5,grain-.5,noise2(uv*81.1)-.5)*.136*fade);
		c*=.94+.14*cloud+fade*(.292*(pores-.5));
		if(kind==6){
			BACKLIGHT=c*vec3(1.68,.64,.34);
			rough=.627;
			spec=.182;
		}else if(kind==3){
			vec3 pad=(rest-vec3(0.,3.028,-3.069))/vec3(.11,.075,.092);
			vec2 coord=vec2(atan(pad.x,-pad.z)*11.74,pad.y*7.52+pad.z*1.14);
			vec3 pore=granules(coord);
			float fine=1.-smoothstep(.24,.91,length(fwidth(coord)));
			float alive=smoothstep(.024,.146,c.r);
			float detail=(pore.x-.417+.106*(grain-.5))*fine;
			n=exposed_normal(VERTEX,n,.00104*detail);
			c*=.935+.287*detail+.127*cloud;
			rough=mix(.648,.381-.12*detail+.064*noise2(coord*.521),alive);
			spec=mix(.047,.368,alive);
			BACKLIGHT=c*vec3(.672,.327,.16)*alive;
		}else if(kind==8){
			float fold=noise2(uv*vec2(23.61,76.25)+grain*.19);
			float scale=noise2(uv*vec2(95.47,45.23)+fold*.317);
			c*=.77+.184*fold+.16*scale;
			c*=mix(vec3(.943,.841,.77),vec3(1.,1.,.983),smoothstep(.007,.178,rest.y));
			n=normalize(n+vec3(fold-.5,scale-.5,pores-.5)*.167*fade);
			BACKLIGHT=c*vec3(.764,.364,.152);
			rough=.493+.183*fold;
			spec=.242;
		}else if(kind==9){
			rough=.319+.146*pores;
			spec=.326;
			BACKLIGHT=c*.26;
		}else{
			rough=.56+.07*grain;
			spec=.267;
			BACKLIGHT=c*.34;
		}
	}
	ALBEDO=c;
	NORMAL=n;
	SPECULAR=spec;
	ROUGHNESS=rough;
	AO=access;
	AO_LIGHT_AFFECT=.31;
}

