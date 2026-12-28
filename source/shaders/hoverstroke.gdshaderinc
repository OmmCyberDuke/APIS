// The beating forewing and its network of veins use the same local
// frame and angular law. The second pair is reduced to halteres.
void hoverstroke(float sign0,vec3 anchor,vec4 ctrl,float dt,inout vec3 p,inout vec3 n){
 float x=ctrl.x;
 float air=ctrl.z;
 vec3 hub=anchor*vec3(sign0,1.,1.);
 vec3 arm=p-hub;
 float test=pow(max(.0,cos(1.583*x+.71)),19.);
 float reach=smoothstep(.011,.861,length(arm));
 float phi=ctrl.w+1196.17*dt-.32*reach;
 float twist0=air*(.107+.39*cos(phi+1.013));
 float lift=.026+.143*test+.017*sin(8.02*x+sign0*.43)+air*(.339+.831*sin(phi));
 float sweep=test*.282+.028*sin(3.*x)+air*(.833+.514*cos(phi+.53));
 mat2 fan=rolls(sign0*sweep);
 mat2 pitch=rolls(twist0);
 mat2 flap=rolls(sign0*lift);
 arm.xz=fan*arm.xz; arm.yz=pitch*arm.yz; arm.xy=flap*arm.xy;
 n.xz=fan*n.xz;n.yz=pitch*n.yz;n.xy=flap*n.xy;
 p=hub+arm;
}
