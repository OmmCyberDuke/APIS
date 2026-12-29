// Hinged, rigid wing cases and folded membranous hindwings, in cm.
void release_wings(float side,float phase,float fly,float time,vec3 hinge,inout vec3 p,inout vec3 n){
 vec3 hub=hinge*vec3(side,1.,1.);
 vec3 q=p-hub;
 float a=clamp(phase,0.,1.);
 float reach=smoothstep(.03,.61,side*q.x);
 float lag=clamp(a*1.56-.55*reach,.0,1.);
 // Open the basal fan first. Extend the folded wing tip behind it.
 float bend=(1.-lag);
 q.x*=.038+.962*lag;
 q.z*=.092+.908*a;
 q.y*=a;
 float cycle=mod(time,31.41592654)*851.6-.301*reach;
 float flap=a*(.116+.829*sin(cycle)*fly-.183*reach+.238*bend);
 float incidence=.173+.393*fly*sin(cycle+1.467);
 mat2 lift=rolls(side*flap);
 mat2 sweep=rolls(side*(-1.211*bend-.417-.229*fly*cos(cycle)));
 mat2 twist=rolls(incidence);
 q.yz=twist*q.yz;q.xz=sweep*q.xz;q.xy=lift*q.xy;
 n.yz=twist*n.yz;n.xz=sweep*n.xz;n.xy=lift*n.xy;
 p=hub+q;
}
