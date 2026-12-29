shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float apis_time;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/breeze.gdshaderinc"
varying vec3 paint;
varying float light;
varying float tissue;
varying float brightness;
#include "res://shaders/furrow.gdshaderinc"
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	int k=int(UV2.x+.5);
	vec4 d=INSTANCE_CUSTOM;
	vec3 root=MODEL_MATRIX[3].xyz;
	float height=p.y-root.y;
	float shift=d.z;
	vec3 col=COLOR.rgb*vec3(1.+shift*.461,1.,1.-shift*.743);
	light=.73+.29*smoothstep(.0,28.,height);
	brightness=.108;
	tissue=.452;
	vec3 bend=sway(p,apis_time);
	if(k==6) {
		float turn=d.x+dot(VERTEX.xz,vec2(.73,.932));
		bend.y+=.31*sin(turn*1.52+1.1*d.w)+.134*sin(turn+apis_time*3.35);
		float coral=hash12(vec2(d.x*1.11,21.77));
		col*=vec3(.791,.776,.744)*mix(vec3(.899,.722,.812),vec3(1.055,1.302,1.028),coral);
		tissue=.826;
		brightness=.143;
	}else if(k==16) {
		col*=vec3(.785,.926,1.214);
		tissue=.834;
		brightness=.223;
	}else if(k==4 || k==18){
		col*=vec3(.986,1.02,1.117);
		tissue=.801;
		brightness=.196;
	}else if(k==20 || k==21) {
		bend*=1.24+.154*sin(dot(p.xz,vec2(.051,.031))+d.x+apis_time*2.186);
		col*=vec3(.881,.944,1.06);
		tissue=.516;
	}
	float cover=smoothstep(.2,.8,sin(.021*p.x+.016*p.z)+.49*cos(.029*p.z-.039*p.x));
	float field_shade=.786+.194*cover;
	bend+=wayside_stalk(root,p+bend,mat3(MODEL_MATRIX),NORMAL);
	// Retain the fine peduncles when their width falls below one sample.
	if(k==2){
		float dist=distance(p,CAMERA_POSITION_WORLD);
		VERTEX+=NORMAL*(.017*smoothstep(83.,298.,dist)+.052*smoothstep(258.,742.,dist));
	}
	VERTEX+=transpose(mat3(MODEL_MATRIX))*bend/max(.18,dot(MODEL_MATRIX[1].xyz,MODEL_MATRIX[1].xyz));
	paint=linear_rgb(col)*d.y*field_shade*light;
}
void fragment(){
	NORMAL=normalize(FRONT_FACING?NORMAL:-NORMAL);
	ALBEDO=paint;
	BACKLIGHT=paint*tissue;
	EMISSION=paint*brightness;
	SPECULAR=.164;
	ROUGHNESS=.667;
	AO=light;
}
