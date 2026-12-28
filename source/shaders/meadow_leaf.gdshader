shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float apis_time;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D diffuse_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D leaf_mask : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D veins : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D wax : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 tint;
varying float ao;
varying float leaf;
#include "res://shaders/furrow.gdshaderinc"
void vertex() {
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 root=MODEL_MATRIX[3].xz;
	float h=max(0.,p.y-MODEL_MATRIX[3].y);
	float t=apis_time;
	float wave=sin(dot(root,vec2(.024,.037))+t*1.77)+.71*sin(dot(root,vec2(-.011,.053))+t*1.06);
	float rustle=sin(2.82*t+INSTANCE_CUSTOM.x+dot(VERTEX.xz,vec2(.25,.213)))+.39*sin(root.y*.37+t*4.43);
	float drape=COLOR.g*COLOR.g*INSTANCE_CUSTOM.w;
	vec3 bend=vec3(.88+wave+.21*rustle,-.11*abs(wave+1.1),.43*wave+.39*cos(t*1.57+root.x*.043))*h*h*.00074;
	bend.y+=rustle*COLOR.b*drape*.144;
	bend.x+=.23*rustle*drape;
	leaf=UV2.x;
	if(leaf>0.5)bend*=.62;
	if(length(root)<117. && (leaf<.5 || leaf==3.)) {
		vec2 xz=p.xz+bend.xz;
		float dist=min(length(xz-vec2(44.,31.)),length(xz-vec2(-48.,42.)));
		float garden=1.-smoothstep(4.5,12.,dist);
		float under=1.-smoothstep(-1.,4.,max(abs(xz.x)-20.,abs(xz.y)-24.));
		bend.y-=garden*max(0.,p.y-3.)*.92+under*max(p.y+15.,0.)*.97;
	}
	float occupied=min(length(root-vec2(-500.,-56.))-27.,length(root-vec2(268.,556.))-46.);
	bend.y-=(1.-smoothstep(.0,9.,occupied))*(h+bend.y+8.);
	bend+=deadwood(MODEL_MATRIX[3].xyz,p+bend);
	bend+=wayside(MODEL_MATRIX[3].xyz,p+bend);
	VERTEX+=inverse(mat3(MODEL_MATRIX))*bend;
	float f=INSTANCE_CUSTOM.z;
	tint=vec3(1.+f*.77,1.-f*.18,1.-.52*f)*INSTANCE_CUSTOM.y;
	ao=COLOR.r*(.64+.36*smoothstep(-.4,11.,h));
}
void fragment(){
	float a=texture(leaf_mask,UV).r;
	float far_away=smoothstep(83.,352.,length(VERTEX));
	if (a<.443-.154*far_away) discard;
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	float local_ao=clamp(ao,.01,1.);
	vec3 c=texture(diffuse_map,UV).rgb*clamp(tint,vec3(.0),vec3(1.87));
	float yellows=smoothstep(.71,1.33,c.r/(c.g+.0001));
	vec2 v=texture(veins,UV).rg*2.-1.;
	n=relief(VERTEX,n,UV,v*(FRONT_FACING?.83:-.69));
	float body=leaf<.5?.24:.091;
	NORMAL=normalize(n+VIEW_MATRIX[1].xyz*body);
	ALBEDO=c*(.48+.65*local_ao)*mix(1.0,1.26,yellows);
	ROUGHNESS=.42+.47*texture(wax,UV).r;
	SPECULAR=.32;
	BACKLIGHT=c*mix(vec3(.64,.83,.44),vec3(.69,.48,.21),yellows)*local_ao;
	AO=local_ao;
	AO_LIGHT_AFFECT=.28;
}
