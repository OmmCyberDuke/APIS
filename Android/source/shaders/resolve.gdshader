shader_type canvas_item;
render_mode unshaded,blend_disabled;
uniform sampler2D picture : filter_linear,repeat_disable;
uniform float scattering=1.;

// In soft bokeh a finite aperture may leave low-contrast sampling noise.
// Resolve the nearly flat areas only. Sharp motionless edges, pollen grains
// and lens highlights should pass through at the sensor resolution.
vec3 denoise(vec2 uv,vec3 center,vec2 pixel){
	vec3 level=sqrt(max(center,vec3(0.)));
	vec3 avg=center;
	float amount=1.;
	float peak=0.;
	float contrast=0.;
	vec2 point=vec2(1.,0.);
	for(int i=0;i<24;i++){
		float r=i<8?1.12:(i<16?2.36:3.98);
		float w=i<8?1.0:(i<16?.854:.481);
		vec3 sample_light=textureLod(picture,uv+point*r*pixel,0.).rgb;
		vec3 delta=level-sqrt(max(sample_light,vec3(0.)));
		float signal=dot(delta*delta,vec3(.277,.517,.206));
		if(i<8){
			contrast+=signal;
			peak=max(peak,signal);
		}
		float intensity=w*exp2(-signal*899.);
		avg+=sample_light*intensity;
		amount+=intensity;
		point=mat2(vec2(-.737368879,.675490294),vec2(-.675490294,-.737368879))*point;
	}
	float rough=contrast*.09375+peak*.25;
	float blend=1.-smoothstep(.000128,.00123,rough);
	return mix(center,avg/amount,scattering*blend*.943);
}
void fragment(){
	vec3 light=textureLod(picture,UV,0.).rgb;
	if(scattering>.01)light=denoise(UV,light,1./vec2(textureSize(picture,0)));
	vec3 srgb=mix(12.92*light,1.055*pow(max(light,vec3(0.)),vec3(1./2.4))-.055,step(vec3(.0031308),light));
	COLOR=vec4(srgb,1.);
}
