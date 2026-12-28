// Four-byte limb attributes. The omitted weight belongs to the torso.
// Each row carries the animated inverse bind transform and translation.
uniform vec4 joint_row[48];
uniform bool articulated=false;
instance uniform bool skin_weights=false;
// The transported frame keeps long hairs together as the brush curls
// over the back. Its length stays constant through turns and bounds.
uniform vec4 plume[26];
void brush_curve(vec4 bind_info, inout vec3 p, inout vec3 n){
	float weight=float(int(bind_info.x*255.+.5)/16)/15.;
	if(weight<.003)return;
	float station=clamp(-p.z-7.39,0.,24.998);
	int i=int(station);
	float f=fract(station);
	vec3 u=plume[max(0,i-1)].xyz;
	vec3 a=plume[i].xyz;
	vec3 b=plume[i+1].xyz;
	vec3 v=plume[min(25,i+2)].xyz;
	vec3 fz=normalize(mix(normalize(u-b),normalize(a-v),f));
	vec3 fy=normalize(cross(fz,vec3(1.,0.,0.)));
	vec3 fx=cross(fy,fz);
	vec3 point=mix(a,b,f)+fx*p.x+fy*(p.y-13.91);
	n=normalize(mix(n,n.x*fx+n.y*fy+n.z*fz,weight));
	p=mix(p,point,weight);
}
void apply_rig(vec4 bind, inout vec3 p, inout vec3 n){
	vec3 w=bind.yzw;
	float total=dot(w,vec3(1.));
	if(total<.001)return;
	int j=3*min(13,int(bind.x*255.+.5)%16);
	vec4 a=joint_row[j]*w.x+joint_row[j+3]*w.y+joint_row[j+6]*w.z;
	vec4 b=joint_row[j+1]*w.x+joint_row[j+4]*w.y+joint_row[j+7]*w.z;
	vec4 c=joint_row[j+2]*w.x+joint_row[j+5]*w.y+joint_row[j+8]*w.z;
	vec4 pt=vec4(p,1.);
	p=(1.-total)*p+vec3(dot(a,pt),dot(b,pt),dot(c,pt));
	n=normalize((1.-total)*n+vec3(dot(a.xyz,n),dot(b.xyz,n),dot(c.xyz,n)));
}
