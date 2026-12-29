shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D pine : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pine_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pine_r : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D old : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D old_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D old_r : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D peel : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D peel_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patina : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patina_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patina_r : filter_linear_mipmap_anisotropic, repeat_enable;
// Centimetres. Only the two stacked east inspection panels receive this
// instance value. The original UVs, screws and handle move with each board.
instance uniform float inspection = 0.0;
instance uniform float skylight = 0.0;
varying vec3 world;
varying flat int surface;
void vertex() {
	if (inspection > 0.) {
		// The dark seam overlaps both boxes by a few tenths of a mm.
		// All of its vertices go with the upper panel.
		bool upper=VERTEX.y>(int(UV2.x+.5)==9 ? 25.55 : 25.718);
		VERTEX.y+=inspection*(upper ? 17.1 : -24.68);
	}
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	surface=int(UV2.x+.5);
}
float spangle(vec2 uv){
	vec2 i=floor(uv),f=fract(uv);
	float d=3.,value=0.;
	for(int x=-1;x<=1;x++){
		for(int y=-1;y<=1;y++){
			vec2 off=vec2(float(x),float(y));
			vec2 pt=off+vec2(hash12(i+off),hash12(i+off+2.39))-f;
			float a=dot(pt,pt);
			if(a<d){d=a;value=hash12(i+off+7.)+pt.y*.14;}
		}
	}
	return value;
}
vec3 wood_sample(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return pow(max(vec3(.001),c),vec3(2.2));
#else
	return c;
#endif
}
void fragment() {
	if (inspection > 0. && (world.y<1.265 || world.y>42.546)) discard;
	vec3 base=wood_sample(linear_rgb(COLOR.rgb));
	float seed=UV2.y;
	vec2 coord=UV;
	vec2 slope=vec2(0.);
	float edge=1.0-COLOR.a;
	float rough=.68,metal=0.;
	float ao=1.;
	if(surface<=4 || surface==10 || surface==11){
		vec2 grain=UV.yx/vec2(45.,57.)+vec2(.225,.52)+vec2(.22,-.13)*seed;
		vec2 d=UV.yx/vec2(14.,21.)+vec2(seed,.15);
		vec3 pw=wood_sample(texture(pine,grain).rgb);
		vec3 weather=wood_sample(texture(old,d).rgb);
		float fibrils=clamp(dot(weather,vec3(.8,2.3,.46)),.05,1.8);
		float lightness=dot(pw,vec3(.55,1.35,.21));
		vec2 n1=texture(pine_n,grain).rg*2.-1.;
		vec2 n2=texture(old_n,d).rg*2.-1.;
		slope=n1*1.56+n2*.29;
		coord=UV.yx;
		rough=.28+texture(pine_r,grain).r*.52;
		float scrape=clamp(noise2(UV*vec2(.14,1.7))*.26+noise2(UV*vec2(.45,3.8))*.21+.69,.55,1.21);
		vec3 wood=vec3(1.)*pow(max(.036,lightness),2.1)*vec3(.99,.88,.79)*mix(.74,1.17,clamp(fibrils,0.,1.))*scrape;
		if(surface==0 || surface==10) {
			base*=pow(wood,vec3(1.18))*vec3(1.02,.939,.845);
			float sap=noise2(UV*vec2(.052,.37)+seed*31.);
			vec3 gray=vec3(dot(base,vec3(.31,.57,.12)))*vec3(1.13,1.05,.91);
			float rub=smoothstep(.35,.91,sap+edge*.26-.16*scrape+.34*weather.r);
			base=mix(base,gray,rub*.47);
			slope+=n2*.27;
		}else if(surface==1 || surface==2){
			vec2 u=UV/vec2(49.,37.)+seed;
			vec3 flake=wood_sample(texture(peel,u).rgb);
			float wear=noise2(UV*vec2(.104,.146)+13.8*seed);
			float blown=flake.r+edge*.32+max(.0,.44-lightness)*.17+(.74-scrape)*.18+.115*(wear-.39);
			float worn=smoothstep(.148,.224,blown);
			float grain_strength=clamp(lightness*.65+.42,.45,1.27);
			base*=grain_strength*(.58+.28*fibrils)*scrape*.77;
			base*=mix(vec3(.69,.777,.745),vec3(1.31,1.255,1.12),wear);
			base=mix(base,wood*vec3(.60,.343,.177),worn);
			slope=n1*.78+n2*.24+(texture(peel_n,u).gr*2.-1.)*vec2(-1.33,-1.33);
			rough=.64+worn*.086;
		}else if(surface==11){
			vec2 local=world.xy+vec2(3.43,8.17)*seed;
			float waviness=noise2(local*1.592)+.31*noise2(local*7.23);
			float ridge=length((local-vec2(sign(world.x)*17.993,17.716))*vec2(.879,1.));
			float ring=sin(47.36*ridge+2.42*waviness+7.13*sin(ridge*1.8));
			float full=1.-smoothstep(.056,.178,length(fwidth(local)));
			float checks=noise2(local*vec2(41.,28.431));
			float pore=1.-smoothstep(.079,.31,checks+.088*ring);
			base*=vec3(1.,.911,.901)*(.801+full*(.121*ring-.33*pore+.151*(checks-.4)))*(.67+.48*fibrils);
			slope=n2*.373+vec2(ring*.079,checks*.087)*full;
			rough=.641+.274*checks;
		}else{
			vec2 coord2=UV.yx/(surface==4?vec2(28.,38.):vec2(38.,55.));
			vec3 raw=wood_sample(texture(old,coord2).rgb);
			slope=(texture(old_n,coord2).rg*2.-1.)*(surface==4?.43:.71)+n2*.17;
			base*=clamp(mix(raw*3.1,wood,surface==4?.64:.23),vec3(.055),vec3(1.45))*1.36;
			rough=.36+texture(old_r,coord2).r*.52;
		}
		base*=1.+edge*.21;
		if(surface==0 || surface==1){
			float rim=surface==0?25.72:42.55;
			float low=surface==0?1.27:25.72;
			float rim_distance=min(abs(world.y-rim),abs(world.y-low));
			ao*=.40+.60*smoothstep(0.,1.2,rim_distance+.10);
			base*=.48+.52*smoothstep(0.,.37,rim_distance);
			float along=abs(world.z)>24.8?world.x:world.z;
			float run=noise2(vec2(along*4.28,.431*world.y))*.43+noise2(vec2(along*2.61,.122*world.y))*.57;
			float chafe=1.-smoothstep(.071,1.487,rim_distance+run*.548);
			float deposit=smoothstep(.57,.839,run)*chafe;
			base*=vec3(1.)-deposit*vec3(.37,.441,.483);
			float checkers=noise2(UV*vec2(.317,44.31)+.33*noise2(UV*1.217));
			float checks=1.-smoothstep(.033,.168,checkers);
			float decay=(1.-smoothstep(.0,.118,length(fwidth(UV))))*checks;
			base*=1.-decay*.363;
			slope+=vec2(.126,.012)*(checkers-.39)*decay;
			rough+=.106*decay;
			float under_handle = rim-world.y-(surface==0?6.26:5.67);
			if(under_handle>0.0 && under_handle<3.6){
				float shadow = 1.-smoothstep(0.,3.6,under_handle);
				float dx=abs(world.z)>24.8?abs(world.x):abs(world.z);
				base*=1.-.39*shadow*(1.-smoothstep(5.5,7.3,dx));
			}
		}
		if(surface==4){
			float shadow=smoothstep(23.2,28.42,world.z);
			// A strip of sky becomes visible along the floor as the slats
			// retract. Retain the dark threshold around the flight entrance.
			float gap=skylight*smoothstep(-8.,17.,world.x)*(1.-smoothstep(19.5,23.2,abs(world.z)));
			shadow=max(shadow,.805*gap);
			float well=1.-smoothstep(.0,.66,abs(world.z-25.24));
			float stain=noise2(world.xz*vec2(1.78,1.63)+world.xy*.12);
			float dirt=smoothstep(.46,.79,stain*well+.65*well);
			ao*=mix(.074,1.,shadow);
			base*=mix(.46,1.,shadow);
			base*=mix(vec3(.56,.29,.135),vec3(1.0),1.-dirt*.73);
			// A second independent piece of the scanned wood supplies fibre-sized detail.
			vec2 local=UV.yx/vec2(3.76,5.47)+vec2(.39,.66);
			vec2 grain_n=texture(old_n,local).rg*2.-1.;
			vec3 dense=wood_sample(texture(old,local).rgb);
			float weathered=smoothstep(.04,.18,dense.g*.89+dense.r*.21);
			float valley=noise2(UV*vec2(2.1,33.)+vec2(.00,noise2(UV*.74))*1.91);
			float narrow=1.-smoothstep(.019,.155,length(fwidth(UV)));
			float fiber=noise2(UV*vec2(6.7,167.)+.71*valley);
			float dotted=noise2(UV*164.1+valley*1.72);
			float cracks=1.-smoothstep(.048,.22,valley*.74+.26*fiber);
			float even=(.94+.28*(valley-.5))*(.81+.47*weathered);
			base*=vec3(1.0,.965,.923)*even;
			base*=1.+narrow*((fiber-.5)*.371+(dotted-.5)*.263-cracks*.634);
			ao*=1.-cracks*narrow*.49;
			slope+=.56*grain_n+narrow*vec2(.136*(fiber-.5)+.055*(dotted-.5),.016*(fiber-.45));
			rough=.50+.27*texture(old_r,local).r-.079*dirt;
		}
		if(surface==3)ao*=mix(.32,1.,smoothstep(-29.,-6.,world.y));
		if(surface==10)ao*=.60;
	}else if(surface==5){
		vec2 uv=UV*.0095+.25;
		float scale=1.-smoothstep(.068,.237,length(fwidth(UV)));
		float grain=noise2(UV*78.23);
		float tide=noise2(vec2(.391,-.231)*UV);
		float runoff=noise2(vec2(UV.x*2.12,UV.y*.781));
		float crystal=spangle(UV*3.71+.133*runoff)*.53+spangle(UV*8.227)*.32+grain*.15;
		crystal=mix(.495,crystal,scale);
		vec3 stain=wood_sample(texture(patina,uv*2.217+vec2(.2,-.63)).rgb);
		float plate=dot(stain,vec3(.284,.562,.154));
		float rivet=pow(clamp(1.37*runoff-.53,0.,1.),4.);
		float dull=smoothstep(.358,.852,tide*.72+.413*runoff+.193*plate-.047);
		float traces=.191*rivet+.306*dull;
		base*=vec3(.889,.927,.964)*(.68+.881*plate+.351*crystal)*(.868+.235*tide);
		base=mix(base,stain*1.761+vec3(.26,.193,.094),traces);
		base*=1.+scale*((grain-.51)*.277+.063*runoff);
		metal=.793-.517*traces;
		rough=.317+crystal*.151+texture(patina_r,uv).r*.129+.17*dull;
		slope=(texture(patina_n,uv*2.217+vec2(.2,-.63)).rg*2.-1.)*.327+vec2(.076,-.073)*(crystal-.44);
		slope+=vec2(.037*(grain-.5),.041*(runoff-.61))*scale;
	}else if(surface==6 || surface==7){
		vec2 uv=world.xy*.117+world.z*.133;
		float wear=noise2(uv*155.)*.18+noise2(uv*12.)*.22;
		base*=.75+wear*1.06;
		metal=.76;rough=.23+wear*.47;
		if(surface==7){
			float point=noise2(world.xy*16.7);
			float oxide=clamp(.17+.519*noise2(world.xy*3.164)+.33*point,.0,.813);
			float old_copper=smoothstep(.557,.761,oxide+.21*(1.-smoothstep(.257,.338,world.z-25.24)));
			base=mix(base,vec3(.032,.096,.063)*(.731+.48*point),old_copper*.91);
			rough+=.17*old_copper;
			metal-=.22*old_copper;
		}
		slope=vec2(wear-.19)*.34;
	} else if(surface==12){
		float pebble=noise2(world.xz*238.+.12*world.y);
		base*=.76+.446*pebble;
		rough=.497+seed*.325;
		ao=.67+.33*smoothstep(-.003,.014,world.y);
	}else{rough=.81;}
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO=pow(max(base,vec3(.001)),vec3(.45455));
#else
	ALBEDO=base;
#endif
	ROUGHNESS=clamp(rough,.08,1.0);
	METALLIC=metal;
	NORMAL=relief(VERTEX,NORMAL,coord,slope);
	AO=ao;
	AO_LIGHT_AFFECT=.48;
}
