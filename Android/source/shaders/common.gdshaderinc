// Suppress the contrast of transparent film away from the focused
// subject only when the independent meadow blur is active.
float apis_film_visibility(float depth_z,vec3 focus_band){
	if(focus_band.z<=0.)return 1.;
	highp float t=(depth_z-focus_band.x)/max(.001,focus_band.y);
	return 1.-smoothstep(.012,.065,focus_band.z)*smoothstep(.27,1.,t);
}

// Outdoor bodies were shaded in scene-linear values. In an LDR
// framebuffer restore dark shell detail without lifting the bright
// markings or turning the pupil grey.
vec3 apis_shadow_colour(vec3 tint,float lift){
	vec3 low=max(tint,vec3(0.));
	return tint+(sqrt(low)-low)*lift*(1.-smoothstep(vec3(.032),vec3(.225),low));
}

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
vec3 linear_rgb(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// The GLES lighting path expects sRGB pigments.
	return clamp(c,vec3(.001),vec3(1.38));
#else
	return pow(clamp(c,vec3(.001),vec3(1.38)),vec3(2.2));
#endif
}
// Tangent frame from screen-space differentials. Both pairs can be
// microscopic at macro magnifications. Scaling each pair together keeps
// the orientation and the ratio of the two axes, without squaring tiny
// values. A collapsed UV chart keeps the interpolated geometric normal.
vec3 apis_unit(highp vec3 value, highp vec3 fallback) {
    highp float mag = dot(value,value);
    if (mag > 0.0001 && mag < 16384.0) {
        return value * inversesqrt(mag);
    }
    return fallback;
}
vec3 apis_paint(highp vec3 value, highp vec3 fallback) {
    if (all(lessThanEqual(abs(value), vec3(128.0)))) { return value; }
    return fallback;
}
vec2 apis_texel(highp vec2 value) {
    if (all(lessThanEqual(abs(value), vec2(1024.0)))) { return value; }
    return vec2(0.5);
}
vec3 relief(highp vec3 pos,highp vec3 n,highp vec2 coord,highp vec2 slope) {
    highp vec3 dx=dFdx(pos), dy=dFdy(pos);
    highp vec2 ux=dFdx(coord), uy=dFdy(coord);
    highp vec3 v=max(abs(dx),abs(dy));
    highp vec2 uv=max(abs(ux),abs(uy));
    highp float spatial_scale=max(0.0001,max(v.x,max(v.y,v.z)));
    highp float uv_scale=max(0.0001,max(uv.x,uv.y));
    dx/=spatial_scale;
    dy/=spatial_scale;
    ux/=uv_scale;
    uy/=uv_scale;
    highp vec3 r=cross(dy,n), s=cross(n,dx);
    highp vec3 t=r*ux.x+s*uy.x, b=r*ux.y+s*uy.y;
    highp float mag=max(dot(t,t),dot(b,b));
    if (mag > 0.0001 && mag < 128.0) {
        highp float inv=sign(dot(dx,r))*inversesqrt(mag);
        highp vec2 bump=clamp(slope,vec2(-8.0),vec2(8.0));
        return apis_unit(n+(t*bump.x-b*bump.y)*inv,n);
    }
    return n;
}

// Shared height gradient for bark, termite habitat and mammal skin.
// Normalise the spatial and relief derivatives by the same amount before
// taking the determinant. Degenerate triangles keep their geometric normal.
vec3 apis_height(highp vec3 p,highp vec3 n,highp float h,highp float damping) {
    highp vec3 dx=dFdx(p),dy=dFdy(p);
    highp vec2 dh=vec2(dFdx(h),dFdy(h));
    highp vec3 span=max(abs(dx),abs(dy));
    highp float unit=max(.0001,max(span.x,max(span.y,span.z)));
    dx/=unit;
    dy/=unit;
    dh/=unit;
    highp vec3 r=cross(dy,n),s=cross(n,dx);
    highp float det=dot(dx,r);
    if (!(abs(det)>.0001 && abs(det)<16.0)) { return n; }
    highp vec3 grad=clamp((r*dh.x+s*dh.y)/det,vec3(-24.0),vec3(24.0));
    return apis_unit(n-grad*inversesqrt(1.+damping*dot(grad,grad)),n);
}
