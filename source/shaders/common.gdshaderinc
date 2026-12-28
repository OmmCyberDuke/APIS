float hash12(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.1031,0.1030,0.0973));
	v += dot(v,v.yzx + 33.33);
	return fract((v.x+v.y)*v.z);
}
float noise2(vec2 uv) {
	vec2 f=fract(uv), i=floor(uv);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash12(i),hash12(i+vec2(1.,0.)),f.x),mix(hash12(i+vec2(0.,1.)),hash12(i+vec2(1.)),f.x),f.y);
}
// Input pigments are normalized paints with small per-plant tint offsets.
// Limit extrapolation over the edges of very thin, multisampled surfaces.
vec3 linear_rgb(vec3 c) { return pow(clamp(c,vec3(.001),vec3(1.38)),vec3(2.2)); }
// Tangent frame from the view-space surface differentials, including mirrored boards.
vec3 relief(vec3 pos,vec3 n,vec2 coord,vec2 slope) {
	vec3 dx=dFdx(pos), dy=dFdy(pos);
	vec2 ux=dFdx(coord),uy=dFdy(coord);
	vec3 r=cross(dy,n), s=cross(n,dx);
	vec3 t=r*ux.x+s*uy.x, b=r*ux.y+s*uy.y;
	float inv=sign(dot(dx,r))*inversesqrt(max(1e-18,max(dot(t,t),dot(b,b))));
	return normalize(n+(t*slope.x-b*slope.y)*inv);
}
