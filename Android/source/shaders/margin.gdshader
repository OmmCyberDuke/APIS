shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float apis_time;
#include "res://shaders/common.gdshaderinc"
varying vec3 pigment;
varying flat int form;
uniform sampler2D carpet : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
void vertex(){
	form=int(UV2.x+.5);
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	if(form==0)VERTEX.y-=38.*(1.-smoothstep(2050.,2310.,max(abs(p.x),abs(p.z))));
	vec3 c=COLOR.rgb;
	float cover=.68+.19*sin(p.x*.008+p.z*.0037)+.149*cos(p.z*.0165-.0092*p.x);
	
	if(form!=0){
		vec4 meta=INSTANCE_CUSTOM;
		float y=p.y-MODEL_MATRIX[3].y;
		float a=.59*sin(p.x*.009+p.z*.007+apis_time*1.6)+.41*sin(p.x*.014-p.z*.012+apis_time*2.15);
		bool wood=form<3;
		float wind=(wood?.73:1.55)*(a+.217*sin(meta.x+apis_time*2.41));
		float active=smoothstep(.35,wood?112.:48.,y);
		vec3 offset=vec3(wind,.23*sin(meta.w*6.+a),-.59*wind)*active;
		if(form==2)offset.y+=.276*sin(apis_time*2.67+dot(p,vec3(.048,.02,.034)));
		VERTEX+=transpose(mat3(MODEL_MATRIX))*offset/max(.21,dot(MODEL_MATRIX[1].xyz,MODEL_MATRIX[1].xyz));
		c*=vec3(1.+meta.z,.991,1.-meta.z*.831);
		float value=meta.y*(.72+.35*cover)*(.61+.45*active);
		pigment=linear_rgb(c)*value;
	}else{
		pigment=linear_rgb(c)*.786;
	}
}
void fragment(){
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	if(form==0){
		float tuft=.309*noise2(UV*1.61)+.104*noise2(UV*7.9)+.13*noise2(UV*16.36);
		vec3 strand=texture(carpet,UV*.79).rgb;
		float broken=texture(carpet,UV*2.03).g;
		float cover=clamp(3.21*strand.g+1.27*broken,.358,1.37);
		ALBEDO=pigment*(.578+tuft)*(.44+.58*cover)+strand*.054;
		ROUGHNESS=.951;
		NORMAL=n;
		SPECULAR=.071;
	}else{
		vec3 base=clamp(pigment,vec3(.001),vec3(1.7));
		if(form==2){
			float vein=1.-smoothstep(.0,.051,abs(UV.x-.5));
			float tilt=abs(UV.x-.5)*1.76;
			float ribs=1.-smoothstep(.035,.12,abs(fract(UV.y*6.28-tilt)-.5));
			base*=(.91+.216*vein+.094*ribs+.097*noise2(UV*61.));
		}else if(form==3){
			float filament=1.-smoothstep(.0,.127,abs(UV.x-.5));
			base*=1.+.094*filament+.113*noise2(UV*vec2(8.7,.58));
		}
		float light=.58;
		if(form==1)light=.191;
		else if(form==2)light=.339;
		else if(form==5)light=.916;
		vec3 up=VIEW_MATRIX[1].xyz;
		n=normalize(n+up*(form==2?.32:.326));
		ALBEDO=base;
		NORMAL=n;
		BACKLIGHT=base*light;
		EMISSION=base*(form==2?.094:.076);
		SPECULAR=.156;
		ROUGHNESS=.764;
	}
}
