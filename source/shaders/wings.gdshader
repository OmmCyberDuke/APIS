shader_type spatial;
render_mode cull_disabled,blend_mix,depth_draw_never,specular_schlick_ggx;
#include "res://shaders/wing_motion.gdshaderinc"
uniform float comb_fill=0.;
uniform sampler2D pattern : filter_linear_mipmap_anisotropic, repeat_disable;
void fragment(){
	if(apis_lod!=0 && skip_lod_sample(FRAGCOORD.xy))discard;
	// Discard extrapolated fragments outside very narrow MSAA triangles.
	if(any(isnan(UV)) || any(isinf(UV)) || any(isnan(NORMAL)) || any(isinf(NORMAL))) discard;
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	float len=dot(n,n);
	if(len<.000001 || len>4096.)discard;
	n*=inversesqrt(len);
	vec2 uv=clamp(UV,vec2(.0),vec2(1.));
	vec2 st=clamp(sheet,vec2(0.,.5*float(hind)),vec2(1.,.5+.5*float(hind)));
	vec4 ribs=texture(pattern,st);
	float fuzz=ribs.a*1.79;
	float tip=smoothstep(.57,.98,uv.x);
	float edge=min(uv.y,1.-uv.y);
	float feather=clamp(fwidth(uv.y),.002,.048);
	float boundary=(1.-smoothstep(.004,.015+.63*feather,edge))+.484*smoothstep(.989,.999,uv.x);
	float ink=clamp(ribs.r*1.31+boundary*.57,0.,1.);
	float sunlit=1.-clamp(comb_fill,0.,1.);
	float lead=1.-smoothstep(.043,.235,uv.y);
	float root=1.-smoothstep(.03,.414,uv.x);
	vec3 geometric=cross(dFdx(VERTEX),dFdy(VERTEX));
	float g=dot(geometric,geometric);
	if(g>1e-18 && g<1e6){
		geometric*=inversesqrt(g)*sign(dot(geometric,n));
		n=normalize(mix(n,geometric,.394*sunlit+.105));
	}
	vec2 p=st*vec2(1.,.417);
	float coarse=noise2(p*27.33+phase_offset);
	float grain=noise2(p*571.24);
	float fan=sin(21.54*uv.y-10.14*uv.x+2.18*coarse+.81*cos(16.2*uv.x+6.53*uv.y));
	float wave=sin(39.1*uv.y+21.74*uv.x+coarse*4.2+phase_offset);
	float local_detail=1.-smoothstep(.0008,.0091,max(fwidth(p.x),fwidth(p.y)));
	vec2 groove=(ribs.gb-vec2(.502))*vec2(.444,.317);
	vec2 micro=vec2(.018*wave,.053*fan)+vec2(.032,.021)*(grain-.5)*local_detail;
	n=relief(VERTEX,n,p,groove+micro);
	float face=clamp(abs(dot(n,VIEW)),0.,1.);
	float rim=pow(1.-face,2.38);
	// A slight angular colour shift across a nearly transparent membrane.
	float path=17.65*p.x+26.53*rim+14.2*p.y+phase_offset+3.99*coarse+1.23*fan;
	vec3 spectrum=vec3(.55)+.45*cos(vec3(.94,1.,1.078)*path+vec3(.0,2.09,4.19));
	vec3 glaze=mix(vec3(.179,.127,.067),vec3(.11,.132,.153),uv.x);
	glaze=mix(glaze,vec3(.433,.189,.031),clamp(.682*lead+.742*root,0.,1.));
	glaze+=spectrum*vec3(.047,.054,.041)*(.74+.26*fan);
	vec3 rib=mix(vec3(.094,.032,.006),vec3(.239,.124,.063),uv.x*uv.x)*(1.134-.484*lead);
	ALBEDO=mix(glaze,rib,ink)*(.87+.25*grain)*(1.-.82*fuzz);
	ROUGHNESS=.144+ink*.206+.036*grain+.06*coarse;
	SPECULAR=.846-.49*ink;
	METALLIC=.068;
	BACKLIGHT=ALBEDO*(.61+.28*ink);
	vec3 wide=reflect(-VIEW,n);
	vec3 sun=mat3(VIEW_MATRIX)*normalize(vec3(-.715,.665,.61));
	float lobe=clamp(dot(wide,sun),0.,1.);
	float arc=.213*pow(lobe,16.)+.59*pow(lobe,96.)+1.77*pow(lobe,338.);
	float grazed=pow(max(0.,dot(wide,normalize(vec3(.07,.69,.76)))),12.);
	vec3 window=vec3(.839,.711,.466)*arc+vec3(.204,.226,.221)*grazed;
	vec3 color=mix(vec3(.223,.148,.061),vec3(.104,.126,.14),.54+.46*fan);
	EMISSION=(.019+.048*rim)*spectrum+sunlit*(window+lead*color*.367)*(1.-ink*.737);
	float depth=.158+sunlit*(.013+.217*lead+.193*root)+rim*.364;
	depth+=.072*clamp(iridescent,0.,1.)+.039*grain+.367*fuzz+.039*coarse;
	depth+=.398*arc+.030*fan+tip*(.083+.033*wave);
	EMISSION+=sunlit*(1.-ink)*vec3(.143,.118,.074)*(.149+.729*lead+.488*coarse+.292*tip);
	ALBEDO*=1.+sunlit*lead*.52;
	ALPHA=clamp(depth+ink*(.924-.324*uv.x),.053,.925)*(1.-airborne*.24*(1.-apis_shutter))*sample_opacity;
	if(comb_fill>.001) {
		lobe=dot(wide,normalize(vec3(.244,.284,.942)));
		float glint=smoothstep(.716,.997,lobe)*.293+smoothstep(.97,.9992,lobe)*.417;
		EMISSION+=vec3(.86,.888,.917)*(.069+.751*glint)*comb_fill*(1.-ink*.901);
	}
	NORMAL=n;
}
