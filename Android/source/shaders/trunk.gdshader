shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D foot : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D profile : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_profile : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int tree=0;
uniform int relief_quality=2;
varying vec3 local;
varying float shade;
// Derivative-based relief uses centimetres like the trunk and leaf meshes.
vec3 fleck_normal(vec3 p, vec3 n, float h){
    return apis_height(p,n,h,1.);
}
// Elongated fissures in young birch bark. Periodic in the trunk circumference.
float paper_bark(vec2 uv,float seed,float detail_scale,float noise_value,float low){
	vec2 g=uv*vec2(8.,3.23)+seed;
	g.x+=.654*floor(g.y);
	vec2 j=floor(g);
	j.x=mod(j.x,8.);
	float a=hash12(j+seed),b=hash12(j.yx+48.52);
	vec2 p=fract(g)-.5;
	p.x+=.086*(b-.5)+.158*p.y*(a-.5)+.116*(noise_value-.5);
	p.y+=.129*(a-.55);
	float z=abs(p.x)*mix(5.8,13.2,a)+abs(p.y)*mix(2.61,4.46,b);
	float split=1.-smoothstep(.59,.91,z+(.5-noise_value)*.662);
	return split*smoothstep(.526,.864,b+low*.348)*detail_scale;
}
void vertex(){
	local=VERTEX;
	if(tree==6)local.y+=29.1;
	shade=hash12(MODEL_MATRIX[3].xz);
}

// Follow the microstructure between the displaced vertices. UV gradients
// are in inverse centimetres; a narrowing branch never gains metre-deep
// cracks as the view approaches a grazing angle.
vec2 advance_bark(vec2 st,vec2 du,vec2 dv,vec3 p,vec3 n,vec3 eye,float pixel,float weight){
	highp vec3 px=dFdx(p),py=dFdy(p);
	highp vec3 extent=max(abs(px),abs(py));
	highp float unit=max(.0001,max(extent.x,max(extent.y,extent.z)));
	px/=unit;
	py/=unit;
	highp vec3 r=cross(py,n),s=cross(n,px);
	highp float det=dot(px,r);
	float facing=dot(eye,n);
	float fade=weight*smoothstep(.073,.274,facing)*(1.-smoothstep(.097,.315,pixel));
	if(relief_quality==0 || fade<.001 || !(abs(det)>.0001 && abs(det)<16.))return st;
	highp vec2 per_cm=apis_texel(((du/unit)*dot(r,eye)+(dv/unit)*dot(s,eye))/(det*max(.26,facing)));
	vec2 ts=vec2(textureSize(profile,0));
	float lod=clamp(log2(max(1.,max(length(du*ts),length(dv*ts)))),.0,5.1);
	float depth=tree==0?.377:(tree==1?.114:(tree==2?.212:(tree==3?.514:.243)));
	vec2 span=clamp(per_cm*depth*fade,vec2(-.017),vec2(.017));
	float base=textureLod(profile,st,lod+4.78).r;
	int count=relief_quality==2?int(mix(17.,8.,clamp(facing,0.,1.))):6;
	float step_d=1./float(count);
	float last=.0;
	float old=.55;
	float start=.5;
	float slope=tree==3?3.29:2.94;
	for(int i=0;i<18;i++){
		if(i>count)break;
		float t=float(i)*step_d;
		float h=textureLod(profile,st+span*(start-t),lod).r;
		float side=start-t-clamp((h-base)*slope,-.491,.491);
		if(side<=0.){
			float q=clamp(old/max(.0001,old-side),0.,1.);
			return st+span*(start-mix(last,t,q));
		}
		old=side;
		last=t;
	}
	return st;
}
void fragment(){
	vec3 n=normalize(FRONT_FACING?NORMAL:-NORMAL);
	vec2 du=dFdx(UV);
	vec2 dv=dFdy(UV);
	float pixel=max(length(dFdx(local)),length(dFdy(local)));
	float near_weight=1.-smoothstep(.14,1.96,pixel);
	float bark_weight=tree!=5?1.-smoothstep(.0,1.22,UV2.x):.0;
	vec2 uv=advance_bark(UV,du,dv,VERTEX,n,VIEW,pixel,bark_weight);
	vec3 grain=textureGrad(skin,uv,du,dv).rgb;
	vec2 ridges=textureGrad(detail,uv,du,dv).rg*2.-1.;
	vec3 grain_data=textureGrad(profile,uv,du,dv).rgb;
	float z=noise2(local.xz*.052+local.y*.021);
	float knot=noise2(vec2(local.x+.64*local.z,local.y)*.019);
	float moss=1.-smoothstep(.0,46.+z*102.-34.*knot,local.y);
	vec2 q=vec2(.919*local.x+.739*local.z,local.y+.177*local.x-.321*local.z);
	float fleck=mix(.5,noise2(q*vec2(2.8,2.1)+shade),near_weight);
	float patch=noise2(q*.162+vec2(shade*7.71,z*.34));
	float scar=0.;
	float down=0.;
	vec2 arm=vec2(grain_data.g,grain_data.b);
	if(tree==1){
		// Dark plates below, lenticels and pale papery strips above.
		float lower=1.-smoothstep(27.+knot*68.,44.+knot*149.+12.*z,local.y);
		float aged=1.-smoothstep(48.,254.,local.y);
		float rough=smoothstep(.694,.846,.521*patch+.223*fleck+.158*z+.394*aged);
		lower=max(.823*rough*aged,lower*mix(.704,1.,smoothstep(.31,.548,patch+.16*fleck)));
		float branch=smoothstep(.352,2.8,UV2.x+UV2.y*.61);
		scar=paper_bark(uv,shade,1.-smoothstep(1.43,4.66,pixel),fleck,aged)*(1.-branch);
		// A second set of measured maps governs the fissured basal bark.
		vec2 basal=uv*vec2(1.,.876);
		vec3 bark=textureGrad(foot,basal,du,dv).rgb;
		vec3 older=textureGrad(base_profile,basal,du,dv).rgb;
		vec2 folds=textureGrad(base_normal,basal,du,dv).rg*2.-1.;
		float shadow=clamp(.281+.527*patch+.193*fleck,.2,1.035);
		vec3 pale=grain*(.824+.224*patch+.08*fleck);
		pale=mix(pale,vec3(.029,.021,.015)*(.48+1.12*fleck),.978*scar);
		float chip=smoothstep(.271,.743,1.-older.r+.18*patch);
		down=smoothstep(.218,.757,lower+.57*chip+.236*patch-.317);
		down*=1.-smoothstep(123.,279.,local.y);
		float damage=max(down,branch*.82);
		arm=mix(arm,older.gb,damage);
		ridges=mix(ridges*1.164,folds,damage);
		grain=mix(pale,bark*vec3(.452,.468,.482)*(.76+.38*shadow),down);
		vec3 shoot=mix(vec3(.073,.037,.019),vec3(.254,.138,.059),vec3(fleck*patch))+.369*bark;
		grain=mix(grain,shoot,branch*(.969-.063*rough));
	}else if(tree==2){
		vec2 lines=vec2(q.x*1.1,q.y*15.);
		float mark=smoothstep(.764,.932,noise2(lines+vec2(0.,2.8*patch)));
		grain*=1.+mark*.812*(1.-smoothstep(.018,.58,pixel));
	}else if(tree==4)grain*=1.233;
	else if(tree==6){
		grain=mix(grain,vec3(dot(grain,vec3(.39,.46,.15))),.192)*vec3(1.286,1.245,1.221);
	}
	float shadow_mask=clamp(arm.y,.0,1.);
	float wet=moss*clamp(1.55*z-.391,.0,1.)*(.92+.19*(1.-shadow_mask));
	// Irregular, fine edges follow the physical ridges and occluded cracks.
	float crumbs=clamp(.24+.54*shadow_mask+.286*grain_data.r+.183*length(ridges),.1,1.);
	if(tree==6)wet*=.476;
	float green=smoothstep(.737,.963,wet*.66+patch*.326+fleck*.206+.148*(1.-crumbs));
	grain*=mix(vec3(1.),vec3(.419,.676,.232),wet);
	grain=mix(grain,vec3(.065,.098,.014)*(.36+fleck*1.18),green*.48);
	float cortex=dot(grain,vec3(.29,.585,.125));
	float crust=smoothstep(.904,1.08,.614*patch+.224*fleck+.229*knot-.211*wet+.132*crumbs+.141*sqrt(cortex));
	float spread=crust*(1.-smoothstep(.23,1.52,UV2.x))*(tree==0?.173:.752);
	grain=mix(grain,vec3(.163,.186,.142)*(.366+fleck*.72+grain_data.r*.428),spread*.425);
	grain*=.917+.19*shade+.215*knot;
	float ridge=(.048*green+.042*spread+.014*(fleck-.5)*(1.+wet+spread)-.042*scar)*near_weight;
	if(relief_quality>0 && pixel<.186){
		// Fine cuticle cracks remain legible on a macro approach.
		float f=1.-smoothstep(.032,.186,pixel);
		vec2 fine_uv=uv*4.+vec2(.136,.791);
		vec2 small=textureGrad(detail,fine_uv,du*4.,dv*4.).rg*2.-1.;
		ridges+=small*(.252*f);
	}
	vec3 tint=linear_rgb(COLOR.rgb);
	vec3 surface=relief(VERTEX,n,UV,ridges*(tree==1?.817:.944));
	surface=fleck_normal(VERTEX,surface,ridge);
	if(UV2.x>7.){
		vec2 edge=UV-.5;
		float arc=atan(edge.y,edge.x);
		float lengthwise=length(edge)*35.72+.273*sin(5.*arc)+.348*noise2(UV*vec2(73.,29.));
		float ring=.82+.181*sin(lengthwise*6.28);
		float crack=pow(max(.0,cos(5.*arc+.06*lengthwise)),77.)*smoothstep(.15,.428,length(edge));
		float grainy=noise2(UV*122.);
		ALBEDO=tint*(ring+.19*grainy-.419*crack);
		NORMAL=n;
		AO=1.;
		ROUGHNESS=.861;
	}else{
		ALBEDO=grain*tint*(.897+.103*shadow_mask);
		NORMAL=surface;
		ROUGHNESS=clamp(.167+.803*arm.x-.07*wet+.11*spread,.477,.976);
		AO=mix(1.,shadow_mask,.825);
	}
	AO_LIGHT_AFFECT=.38;
	SPECULAR=.314-.072*wet;
}
