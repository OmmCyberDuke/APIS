#include "res://shaders/breeze.gdshaderinc"
mat2 turn(float a){
	float c=cos(a),s=sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}
vec3 flower_offset(mat4 model, vec4 data, float t) {
	if ((int(data.w)&2)==0) return vec3(0.);
	vec3 d=sway(model[3].xyz,t);
	return transpose(mat3(model))*d/max(.01,dot(model[0].xyz,model[0].xyz));
}
float lift(vec4 data,float t) {
	return .0048*sin(3.63*t+data.x)+max(0.,-data.z)*.012;
}

// Stable interleaved gradient noise. The two representations of an
// individual cover disjoint samples, including in the shadow atlas.
// Changing the smooth threshold never draws two transparent wing layers.
// Unblended instances retain their original flags and fractional tint.
// During the crossfade the token is an exact negative integer on GLES.
// Body, wing membranes, veins and shadow proxies use the same lookup.
uniform highp sampler2D apis_layers : filter_nearest, repeat_disable;
vec2 bee_layer(float token) {
	if (token < 0.) return texelFetch(apis_layers,ivec2(int(abs(token)) - 1,0),0).rg;
	return vec2(token,0.);
}
varying flat int apis_lod;
bool skip_lod_sample(vec2 coord) {
	float threshold=float(apis_lod&127)*(1./127.);
	float noise=fract(52.9829189*fract(dot(floor(coord),vec2(.06711056,.00583715))));
	return (apis_lod&128)!=0 ? noise<threshold : noise>=threshold;
}
