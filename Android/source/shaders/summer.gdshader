shader_type sky;
uniform sampler2D landscape : source_color, filter_linear_mipmap, repeat_enable;
uniform float angle = -.76;
void sky() {
	vec3 d=EYEDIR;
	vec2 uv=vec2(.6+(atan(d.x,d.z)-angle)/TAU,acos(clamp(d.y,-1.,1.))/PI);
	uv.y-=.032*pow(max(0.,1.-abs(d.y)),2.0)*smoothstep(.06,.32,abs(uv.x-.6));
	vec3 day=textureLod(landscape,uv,AT_CUBEMAP_PASS?3.:0.).rgb;
	if(AT_CUBEMAP_PASS) {
		COLOR=clamp(day*1.45,vec3(0.),vec3(4.));
	} else {
		COLOR=min(day*2.0,vec3(14.));
	}
}
