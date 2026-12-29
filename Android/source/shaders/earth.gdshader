shader_type spatial;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D dirt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pores : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D matte : filter_linear_mipmap_anisotropic, repeat_enable;

// Soft contact on the actual meadow soil. The 12 cm terrain grid is used
// only to find a neighbourhood. Contact itself is evaluated per pixel.
uniform vec4 sites[3];
uniform vec4 feet[12];
uniform vec4 body[3];
uniform vec4 step_y[3];
varying vec2 world_xz;
varying flat int nearest;
void vertex(){
	world_xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	float best=10000.;
	nearest=-1;
	for(int i=0;i<3;i++){
		vec2 delta=world_xz-sites[i].xy;
		float dist=dot(delta,delta);
		if(dist<best){nearest=i;best=dist;}
	}
}
float contact(int i){
	vec2 n=sites[i].zw;
	vec2 ray=world_xz-sites[i].xy;
	vec2 at=vec2(dot(ray,vec2(n.x,-n.y)),dot(ray,n.yx));
	vec2 below=(at-vec2(0.,body[i].z))/body[i].xy;
	float shade=body[i].w*exp(-dot(below,below)*1.32);
	for(int j=0;j<4;j++){
		vec4 sole=feet[4*i+j];
		float gap=step_y[i][j]/sole.z;
		vec2 toe=(at-sole.xy)/(sole.zw*(1.+gap*.45));
		float r2=dot(toe,toe);
		shade+=(.52*exp(-r2*1.082)+.117*exp(-r2*.247))*exp(-gap*1.253);
	}
	return clamp(shade,0.,.70);
}
void fragment() {
	vec3 d=texture(dirt,UV).rgb;
	vec3 c=linear_rgb(COLOR.rgb);
	vec3 small=texture(dirt,UV*4.44).rgb;
	float scale=1.+.26*noise2(UV*1.45);
	ALBEDO=(c*clamp((d.g*3.1+small.g*.9),.33,1.49)*scale+d*.068)*.85;
	// Resolve real leaf litter, moss pores and mineral grains at the
	// shorter camera distances. Blend continuously as the observer rises.
	float near_moss=1.-smoothstep(41.,250.,length(VERTEX));
	float magnify=1.-smoothstep(13.,83.,length(VERTEX));
	vec2 local=world_xz/33.71;
	vec2 close_uv=world_xz/9.161;
	vec3 close_dirt=texture(dirt,local).rgb;
	vec3 detail=texture(dirt,close_uv).rgb;
	float scale_dust=noise2(world_xz*.471)+.453*noise2(world_xz*1.93);
	float moss=1.-smoothstep(.437,1.08,scale_dust+.546*close_dirt.r-.236*detail.g);
	vec3 clay=mix(vec3(.096,.056,.034),vec3(.113,.149,.042),moss);
	float layer=clamp(close_dirt.g*3.31+close_dirt.r*.5,.087,1.452);
	float grit=clamp((detail.r+.346*detail.g)*3.11,.181,1.483);
	vec3 composite=clay*(layer*.74+.231)*mix(1.,.317+.826*grit,magnify);
	ALBEDO=mix(ALBEDO,composite,.762*near_moss);
	if(nearest>=0){
		float shadow=contact(nearest);

		ALBEDO*=1.-shadow;
		AO=1.-.72*shadow;
	}
	vec2 coarse=texture(pores,UV).rg*2.-1.;
	vec2 m=texture(pores,local).rg*2.-1.;
	vec2 bits=texture(pores,close_uv).rg*2.-1.;
	vec2 slope=mix(coarse,coarse*.41+.77*m+.634*bits*magnify,near_moss);
	NORMAL=relief(VERTEX,NORMAL,UV,slope);
	ROUGHNESS=texture(matte,UV).r*.35+.63;
	SPECULAR=.22;
}
