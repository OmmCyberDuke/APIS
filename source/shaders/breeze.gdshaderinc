// Height of the ray-flower disc relative to the botanical anchor, in cm.
float surface_of_disc(float radius){
	float r=clamp(radius,0.,.861);
	float d=r*r;
	return -.021-.083*d-.132*d*d-.240*d*d*d*d-.062*exp(-d*79.)+.023*smoothstep(.56,.742,r);
}
vec3 sway(vec3 world_pos, float t) {
	float h=clamp((world_pos.y+27.65)*.025,0.,1.62);
	vec2 r=world_pos.xz;
	float w=sin(dot(r,vec2(.024,.037))+t*1.77)+.71*sin(dot(r,vec2(-.011,.053))+t*1.06);
	return vec3(.32+w*.37,-.012*(w+1.),.16*w+.23*cos(t*1.57+r.x*.043))*h*h;
}
