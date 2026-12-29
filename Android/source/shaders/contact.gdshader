shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled;
varying float strength;
void vertex(){strength=INSTANCE_CUSTOM.x;}
void fragment(){
	vec2 s=(UV-.5)*vec2(2.,2.);
	s.x+=.129;
	float d=dot(s,s);
	ALBEDO=vec3(.014,.006,.003);
	ALPHA=strength*exp(-d*3.8)*(1.-smoothstep(.6,.9,d));
}
