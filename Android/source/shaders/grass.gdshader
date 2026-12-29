shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float apis_time;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D blade : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tissue_atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D striations : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 pigment;
varying float occlusion;
varying flat float leaf;
varying float depth;
varying float local_tone;
#include "res://shaders/furrow.gdshaderinc"
void vertex(){
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 root=MODEL_MATRIX[3].xz;
	float h=max(0.,p.y-MODEL_MATRIX[3].y);
	float wave=sin(dot(root,vec2(.024,.037))+apis_time*1.77)+.71*sin(dot(root,vec2(-.011,.053))+apis_time*1.06);
	// Panicles share a wind phase from their roots to the smallest spikelet.
	bool panicle=UV2.x>5.5 || UV2.y<-.5;
	float phase=INSTANCE_CUSTOM.x+(panicle?.0:UV2.y*6.);
	local_tone=.5+.5*sin(phase*1.117+root.x*.089-root.y*.013);
	depth=COLOR.a;
	float flicker=.63*sin(3.43*apis_time+phase)+.37*cos(4.76*apis_time+.66*phase);
	vec2 wind=vec2(.95+wave+.437*flicker,.49*wave+.41*cos(apis_time*1.57+root.x*.043)+.155*flicker);
	if(UV2.x>1.5 || panicle)wind*=INSTANCE_CUSTOM.w;
	if(panicle){
		wind+=vec2(.237*sin(phase+2.826*apis_time),.167*cos(phase+2.74*apis_time))*smoothstep(27.,61.,h);
	}
	float w=h*h*.00085;
	vec3 bend=vec3(wind.x,-length(wind)*.083,wind.y)*w;
	// Reduce competing stems in the two dense flower crowns. Use the
	// same transformed head for the base, branches and seeds, in every
	// mesh tier. A moving camera must never make this grass disappear.
	if(panicle && length(root)<100.){
		vec3 head=(MODEL_MATRIX*vec4(3.4,48.2,3.54,1.)).xyz;
		float room_at_bloom=min(length(head-vec3(-31.53,9.56,59.49)),length(head-vec3(-56.74,6.61,46.76)));
		bend.y-=.295*h*(1.-smoothstep(3.85,6.6,room_at_bloom));
	}
	if(length(root)<114.) {
		vec2 xz=p.xz+bend.xz;
		float clear_flower=min(length(xz-vec2(44.,31.)),length(xz-vec2(-48.,42.)));
		float local=1.-smoothstep(4.5,12.,clear_flower);
		float under=1.-smoothstep(-1.,4.,max(abs(xz.x)-20.,abs(xz.y)-24.));
		bend.y-=local*max(p.y-4.,0.)*.867+under*max(p.y+15.,0.)*.988;
	}
	// Taller grass gives way to fine vegetation at the viewer's feet.
	float lens_dist=length(CAMERA_POSITION_WORLD.xz-root);
	if (UV2.x<.5 && length(root)>153.) {
		float local=smoothstep(99.,211.,lens_dist);
		float occupied=min(length(root-vec2(-500.,-56.))-24.,length(root-vec2(268.,556.))-43.);
		bend.y-=(1.-local*smoothstep(.0,9.,occupied))*(h+bend.y+3.);
	}
	if (UV2.x>1.5 && UV2.x<5.5 && length(root)>171.) {
		float thin=smoothstep(172.,246.,lens_dist)*smoothstep(171.,212.,length(root));
		bend.y-=thin*(h+bend.y+3.);
	}
	float room=min(length(p.xz-vec2(-500.,-56.))-10.,length(p.xz-vec2(268.,556.))-31.);
	if(UV2.x>=.5 && room<6.){
		float target=mix(.63,1.42,step(0.,p.x));
		bend.y-=max(.0,h+bend.y-target)*(1.-smoothstep(.0,6.,room));
	}
	bend+=deadwood(MODEL_MATRIX[3].xyz,p+bend);
	bend+=wayside(MODEL_MATRIX[3].xyz,p+bend);
	VERTEX+=inverse(mat3(MODEL_MATRIX))*bend;
	// Rooted branches should still bridge the gaps between seed heads
	// at phone resolution. Radius is encoded only for the supporting
	// tubes. Preserve their original size on a close approach.
	if(UV2.y < -1. && abs(PROJECTION_MATRIX[3].w)<.01){
		highp float radius=(-UV2.y-1.)*.1;
		highp float dist=abs((MODELVIEW_MATRIX*vec4(VERTEX,1.)).z);
		highp float span=abs(PROJECTION_MATRIX[1].y)*VIEWPORT_SIZE.y*length(MODELVIEW_MATRIX[0].xyz);
		highp float px=2.*dist/max(span,1.);
		VERTEX+=NORMAL*clamp(px*.703-radius,0.,min(.024,radius*3.3));
	}
	vec3 c=COLOR.rgb;
	float v=INSTANCE_CUSTOM.y;
	c*=vec3(1.+INSTANCE_CUSTOM.z,1.,1.-INSTANCE_CUSTOM.z);
	float inv=sin(root.x*.0333+root.y*.074)+.59*sin(root.x*.079-root.y*.013+.332);
	float patch=smoothstep(-.93,.738,inv);
	float old=sin(root.x*.061+root.y*.026)+.46*cos(.148*root.y+.004*root.x)+.431*sin(root.x*.172+root.y*.128);
	vec3 bleach=mix(vec3(.726,.945,1.116),vec3(1.301,1.021,.929),patch);
	if(UV2.x<5.5){
		float straw=smoothstep(.367,1.671,old)*smoothstep(1.,25.,h);
		c=mix(c,vec3(.711,.658,.396)*(.731+.273*local_tone),.433*straw);
		c=mix(c,vec3(.397,.572,.358),.286*smoothstep(-.4,.74,-old)*smoothstep(2.,21.,h));
	}
	occlusion=.46+.54*smoothstep(-1.,16.,h);
	pigment=linear_rgb(c)*bleach*v*occlusion*mix(1.,.85,smoothstep(155.,594.,length(p.xz)));
	leaf=UV2.x;
}
void fragment(){
	vec3 normal=FRONT_FACING?NORMAL:-NORMAL;
	vec3 y=VIEW_MATRIX[1].xyz;
	// Raster samples on wind-blown, subpixel blades may fall outside the
	// centre of their triangle with MSAA. Keep interpolants in leaf range.
	vec3 c=clamp(pigment,vec3(0.),vec3(1.63));
	float far_away=smoothstep(53.,215.,length(VERTEX));
	float back=1.;
	float glint=.0;
	if(leaf>5.5){
		// Light can pass through the paired glumes at a grazing angle.
		float edge=pow(1.-clamp(dot(VIEW,normal),.0,1.),2.547);
		float shade=noise2(vec2(UV.x*14.113,UV.y*5.96));
		c*=.853+.269*shade+.09*local_tone;
		if(leaf>6.5){
			c*=.833+.318*UV.y;
			c+=vec3(.095,.079,.049)*edge;
			glint=.197*edge+.076*local_tone;
			back=1.73;
		}else {
			c*=.97+.16*shade;
			glint=.034;
			back=1.01;
		}
	}else if(leaf>4.5){
		vec2 q=vec2(.053+.838*UV.x+.067*local_tone,.503+.23*UV.y);
		vec4 relief_map=texture(tissue_atlas,q);
		float groove=.56+.44*cos(50.*UV.x+2.404*sin(3.43*UV.y));
		float rib=1.-smoothstep(.013,.218,abs(UV.x-.5));
		float tip=smoothstep(.735,1.03,UV.y);
		float seed=noise2(vec2(7.21*UV.x+local_tone*12.,UV.y*1.871));
		c*=.737+.268*relief_map.b+.139*groove+.081*seed+.163*rib;
		c*=mix(vec3(.866,.998,.891),vec3(1.368,1.098,.829),tip*seed);
		c+=vec3(.004,.006,.003);
		normal=relief(VERTEX,normal,UV,((relief_map.rg-.5)*vec2(.39,.18)+vec2(.087*(groove-.5),0.))*(1.-far_away));
		back=1.336;
	}else if(leaf>2.5){
		float stripe=noise2(UV*vec2(36.,4.7));
		float dust=noise2(UV*vec2(172.,47.));
		float vein=1.-smoothstep(.007,.063,abs(UV.x-.5));
		float bloom=leaf>3.5?.661:.39;
		c*=.77+.29*stripe+.31*(dust-.35)+vein*bloom;
		c*=mix(vec3(.79,.936,.83),vec3(1.121,.973,1.019),.5+.5*stripe);
		vec4 flesh=texture(tissue_atlas,vec2(.058+.88*UV.x,.756+UV.y*.23));
		c*=.859+.14*flesh.b+.21*flesh.a;
		normal=relief(VERTEX,normal,UV,vec2(.073*(stripe-.5)+.049*(dust-.49),.042*(dust-.5))+(flesh.rg-.5)*.49);
		back=1.35;
	}else if(leaf>1.5){
		vec3 sample_rgb=texture(blade,UV).rgb;
		vec2 vein=texture(striations,UV).rg*2.-1.;
		float resolved=1.-smoothstep(44.,143.,length(VERTEX));
		normal=relief(VERTEX,normal,UV,vein*resolved*.71);
		vec3 sample_tint=sample_rgb*vec3(3.46,3.54,8.48);
		c*=mix(vec3(1.),(.365+sample_tint)*vec3(.943,1.08,.923),.49+.51*resolved);
		float age=smoothstep(.807,.987,depth)*local_tone;
		c*=mix(vec3(.971,1.,1.16),vec3(1.687,1.141,.879),age);
		c+=vec3(.0045,.0067,.004);
		back=1.174;
	}else if(leaf<.5) {
		c*=.908+.09*cos(UV.x*38.)+.086*(1.-smoothstep(.0,.13,abs(UV.x-.5)));
	}else {
		c*=.86+noise2(UV*vec2(15.,61.))*.29;
	}
	NORMAL=normalize(normal+mix(.241,.497,far_away)*y);
	ALBEDO=c;
	ROUGHNESS=leaf>5.5?.479:(leaf>2.5?.59:.676);
	SPECULAR=.264+glint;
	EMISSION=c*(.068+glint+.06*far_away);
	AO=clamp(occlusion,.365,1.);
	AO_LIGHT_AFFECT=.29;
	BACKLIGHT=c*vec3(.709,.763,.501)*back;
}
