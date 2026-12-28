// Motion for the two small mammals, in the bind frame of the older sculpts.
uniform vec4 joint_row[48];
uniform vec4 forage; // crouch, food, velocity fraction, enabled
mat2 little_rotation(float a){
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}
void paw_pose(int slot,vec3 p,vec3 n,out vec3 target,out vec3 normal){
	int j=slot*3;
	vec4 x=vec4(p,1.);
	target=vec3(dot(joint_row[j],x),dot(joint_row[j+1],x),dot(joint_row[j+2],x));
	normal=vec3(dot(joint_row[j].xyz,n),dot(joint_row[j+1].xyz,n),dot(joint_row[j+2].xyz,n));
}
void lower_lip(bool small_mouse,vec3 raw,float weight,float t,inout vec3 p,inout vec3 n){
	vec2 hinge=small_mouse?vec2(2.987,-2.163):vec2(3.121,-11.673);
	float place=small_mouse?smoothstep(2.239,2.553,-raw.z):smoothstep(11.733,12.912,-raw.z);
	if(weight*place<.002)return;
	float eating=forage.y;
	float rate=small_mouse?22.17:13.97;
	float chew=.5+.5*sin(t*rate+.416*sin(4.713*t));
	float stir=pow(.5+.5*cos(t*1.061+.237*sin(t*3.47)),3.);
	float portion=clamp(.19*stir+eating+.36*float(small_mouse)*(1.-forage.x),.0,1.);
	float gape=weight*place*portion*(.02+.149*chew);
	p.yz=hinge+little_rotation(-gape)*(p.yz-hinge);
	n.yz=little_rotation(-gape)*n.yz;
	p.x+=gape*sin(t*rate*.506)*(small_mouse?.062:.319);
}
void step_little(bool small_mouse,int part,float skin,vec3 raw,inout vec3 p,inout vec3 n){
	if(forage.w<.5)return;
	vec3 target,normal;
	if(small_mouse&&part==10){
		int k=clamp(int(skin),0,10);
		float w=clamp(skin-float(k),.0,1.);
		paw_pose(k+4,raw,n,target,normal);
		vec3 other,tilt;
		paw_pose(k+5,raw,n,other,tilt);
		p=mix(target,other,w);
		n=normalize(mix(normal,tilt,w));
		return;
	}
	vec3 n0=n;
	if(small_mouse){
		float run=forage.x;
		// A harvest mouse's nape, abdomen and long lumbar spine flatten
		// together. The skull keeps its volume throughout the transition.
		float skull=(part==7||part==6||part==4||part==5)?1.:(1.-smoothstep(-1.39,-.342,raw.z))*smoothstep(1.38,2.52,raw.y);
		float angle=-.164*run;
		vec2 shoulder=vec2(3.117,-1.601);
		vec2 face=shoulder+little_rotation(angle)*(p.yz-shoulder)-vec2(1.526,.663)*run;
		float core=1.-smoothstep(1.46,2.216,raw.z);
		vec2 low=p.yz;
		float arch=.193+.082*smoothstep(-1.201,.043,raw.z)-.079*smoothstep(.376,1.353,raw.z);
		low.x=arch+.701*p.y;
		low.x=mix(low.x,p.y-.23*smoothstep(1.23,1.92,p.y),1.-core);
		low.x-=smoothstep(2.17,3.027,raw.y)*smoothstep(.704,1.883,raw.z)*.323;
		low.y-=.558*(1.-smoothstep(-1.606,1.878,raw.z));
		p.yz=mix(mix(p.yz,low,run),face,skull);
		n.yz=little_rotation(angle*skull)*n.yz;
	}
	if(skin<1.999)return;
	int slot=clamp(int(skin*.5)-1,0,3);
	float w=clamp(skin-float((slot+1)*2),0.,1.);
	paw_pose(slot,raw,n0,target,normal);
	if(small_mouse&&slot>=2)w*=smoothstep(.0,.44,forage.x);
	p=mix(p,target,w);
	n=normalize(mix(n,normal,w));
}
