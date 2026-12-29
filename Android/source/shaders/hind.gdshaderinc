// Analytic hind-leg solver. Lengths in cm. All hair guides, basket loads and
// their supporting cuticle share a rigid motion on each side of the joint.
vec3 map_segment(vec3 p,vec3 u,vec3 v){
	vec3 a=normalize(u);
	vec3 b=normalize(v);
	vec3 k=cross(a,b);
	vec3 d=cross(k,p);
	return p+d+cross(k,d)/max(.001,1.+dot(a,b));
}
float hind_surface(vec2 xz,int flags,float ratio,float flower,float offset,bool visiting){
	if((flags&32)!=0){
		float reach=visiting?.167:.279;
		float r=length(vec2((xz.x+offset)*cos(.221)-reach,xz.y))*ratio/flower;
		float disc=surface_of_disc(r)-.111*smoothstep(.70,.963,r);
		return (disc*flower/ratio+(visiting?.033:.038)-sin(.221)*(xz.x+offset))/cos(.221);
	}
	if((flags&64)!=0){
		float r=length(xz*ratio/flower-vec2(.641,0.));
		float ring=mix(.18,-.034,smoothstep(.33,.555,r))-.16*smoothstep(.96,1.30,r);
		return (ring-.067)*flower/ratio-.027*xz.x;
	}
	if((flags&128)!=0){
		float x=xz.x;
		float z=xz.y;
		float rib=z+.599;
		float leaf=.061*z*z-.018*x*x+.015*sin(5.1*x+1.97*z)*sin(5.3*z)+.011*sin(x*11.3+z*13.4)*z*z;
		return leaf+.052*exp(-411.*rib*rib)-.087*exp(-5.3*rib*rib)+.011;
	}
	return .0;
}
void hind_foot(inout vec3 p,inout vec3 n,int link,float side,int mask,float ratio,float flower,float offset,bool visiting,float stride,float up,float air,float lift_y){
	if(link<3)return;
	vec3 A=vec3(-.081,.373,.297*side);
	vec3 B=vec3(-.296,.151,.353*side);
	vec3 C=vec3(-.466,.043,.363*side);
	vec3 D=vec3(-.59,.01,.374*side);
	bool petals=(mask&96)!=0;
	float gx=petals?(visiting?-.406:-.33):((mask&128)!=0?-.411:-.441);
	gx+=stride*(petals?.537:.774)+.008*side;
	float gz=(petals?.365:.37)*side;
	gx-=.089*air;
	gz*=1.-air*.213;
	float y=hind_surface(vec2(gx,gz),mask,ratio,flower,offset,visiting);
	y=y*(1.-air)+.042+up+.048*air-lift_y;
	vec3 goal=vec3(gx,y,gz);
	vec3 dir=normalize(goal-A);
	float u=length(B-A), v=length(C-B);
	float len=clamp(length(goal-A),u-v+.0001,u+v-.0001);
	float along=.5*(len*len+u*u-v*v)/len;
	vec3 away=normalize(vec3(dir.y,-dir.x,.0));
	vec3 ankle=A+dir*along+away*sqrt(max(.0,u*u-along*along));
	vec3 end=A+dir*len;
	vec3 h=A,base=A;
	vec3 before=B-A;
	vec3 after=ankle-A;
	if(link==4){
		h=B;base=ankle;
		before=C-B;
		after=end-ankle;
	}else if(link>=5){
		h=C;base=end;
		before=D-C;
		vec3 toe=end+vec3(-.112,0.,.016*side);
		toe.y=mix(hind_surface(toe.xz,mask,ratio,flower,offset,visiting)+.01+up-lift_y,end.y-.043,air);
		after=toe-end;
	}
	p=base+map_segment(p-h,before,after);
	n=map_segment(n,before,after);
}
