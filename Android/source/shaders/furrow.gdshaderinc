// Two fallen logs press down the grass around their footprint throughout
// the season. This depends solely on world coordinates, not on camera zoom.
vec3 deadwood(vec3 base,vec3 p){
 if(p.x>29.||p.x< -371.||p.z< -1.||p.z>351.)return vec3(0.);
 vec2 one=vec2(-224.,138.),two=vec2(-129.,201.);
 float small=min(length(base.xz-one),length(p.xz-one))-13.691;
 float large=min(length(base.xz-two),length(p.xz-two))-21.139;
 float dist=min(small,large);
 if(dist>5.816)return vec3(0.);
 float h=max(.0,p.y-min(base.y,small<large?-26.8437:-28.4122));
 float press=1.-smoothstep(.0,5.816,dist);
 float low=small<large?.529:1.417;
 float length_loss=max(0.,h-low)*press;
 vec2 radial=base.xz-(small<large?one:two);
 vec2 shift=radial/max(.09,length(radial))*min(.156*length_loss,3.8);
 return vec3(shift.x,-length_loss,shift.y);
}
// Rotate an entire inflorescence with its supporting stem. The camera
// must never flatten the pollen, stretch petals or tear the seed head.
global uniform vec4 apis_lane_from;
global uniform vec4 apis_lane_to;
vec3 wayside_stalk(vec3 root,vec3 p,mat3 basis,inout vec3 local_normal){
	float span=apis_lane_to.w;
	if(span<=.001)return vec3(0.);
	vec3 ray=apis_lane_to.xyz-apis_lane_from.xyz;
	float rr=dot(ray.xz,ray.xz);
	vec2 d=root.xz-apis_lane_from.xz;
	if(dot(d,d)>rr*1.98+3200.)return vec3(0.);
	float u=clamp(dot(d,ray.xz)/max(.001,rr),.0,1.);
	vec3 foot=apis_lane_from.xyz+ray*u;
	vec2 side=root.xz-foot.xz;
	float w=mix(min(16.,span*.8),span,sqrt(u));
	float press=1.-smoothstep(w*.726,w*1.647+8.,length(side));
	if(press<=.001)return vec3(0.);
	vec2 away=side/max(.08,length(side));
	float h=clamp(min(apis_lane_from.w,foot.y-root.y-w*.419)/46.,.083,.83);
	float angle=press*acos(h);
	vec3 rel=p-root;
	float across=dot(away,rel.xz);
	float s=sin(angle);
	float c=cos(angle)-1.;
	vec2 slide=(across*c+rel.y*s)*away;
	// The same rotation moves both faces of each petal into the light.
	// Instance bases are orthogonal with independent height/width.
	vec3 sizes=vec3(dot(basis[0],basis[0]),dot(basis[1],basis[1]),dot(basis[2],basis[2]));
	vec3 n=basis*(local_normal/max(sizes,vec3(.00001)));
	float a=dot(away,n.xz);
	n.xz+=(a*c+n.y*s)*away;
	n.y+=c*n.y-s*a;
	local_normal=normalize(transpose(basis)*n);
	return vec3(slide.x,c*rel.y-s*across,slide.y);
}
// The camera can peer through a fringe of stems. Bow the foreground
// gradually with distance, preserving every flower, including far LODs.
vec3 wayside(vec3 base,vec3 p){
	float span=apis_lane_to.w;
	if(span<=.001)return vec3(0.);
	vec3 ray=apis_lane_to.xyz-apis_lane_from.xyz;
	float rr=dot(ray.xz,ray.xz);
	vec2 d=base.xz-apis_lane_from.xz;
	if(dot(d,d)>rr*1.98+3200.)return vec3(0.);
	float u=clamp(dot(d,ray.xz)/max(.001,rr),.0,1.);
	vec3 foot=apis_lane_from.xyz+u*ray;
	vec2 side=base.xz-foot.xz;
	float w=mix(min(16.,span*.8),span,sqrt(u));
	float press=1.-smoothstep(w*.726,w*1.647+8.,length(side));
	float h=max(.0,p.y-base.y);
	float keep=apis_lane_from.w;
	float aperture=smoothstep(.0,.11,u)*(1.-smoothstep(.85,1.,u));
	float margin=max(.23,min(keep,foot.y-base.y-w*.419));
	float bend=press*max(0.,h-margin);
	// Very close to ground level a wide blade can extend into the lens
	// even when its root is a long way to one side of the sight line.
	float brace=1.-smoothstep(2.03,3.8,keep);
	if(brace>.001){
		vec2 near_pos=p.xz-apis_lane_from.xz;
		float at=clamp(dot(near_pos,ray.xz)/max(.001,rr),.0,1.);
		vec2 offset=near_pos-at*ray.xz;
		float camera=mix(max(2.782,span*.437),span*.957,sqrt(at));
		float local=1.-smoothstep(.941*camera,1.882*camera+2.35,length(offset));
		float drop=max(.0,p.y-(apis_lane_from.y+ray.y*at)+max(keep*1.173,camera*.403));
		bend=max(bend,brace*local*min(h,drop));
	}
	// The culm bends about its root. Keep the final tip well above the soil.
	vec2 outwards=side/max(.6,length(side));
	float fold=sin(min(1.,h/(3.8+w))*.88);
	vec2 shift=outwards*bend*fold*(.617+.223*aperture);
	// A curved blade may cross the centre of the frame *after* folding.
	// Test its new position before returning the final deflection.
	if(brace>.001 && h>.01){
		vec2 near_pos=p.xz+shift-apis_lane_from.xz;
		float at=clamp(dot(near_pos,ray.xz)/max(.001,rr),.0,1.);
		float guard=mix(max(2.47,span*.309),span*.886,sqrt(at));
		float around=1.-smoothstep(.977*guard,guard*1.694+1.84,length(near_pos-at*ray.xz));
		float limit=apis_lane_from.y+ray.y*at-max(2.16,guard*.59);
		bend=max(bend,brace*around*clamp(p.y-limit,.0,h));
	}
	return vec3(shift.x,-bend*.974,shift.y);
}
