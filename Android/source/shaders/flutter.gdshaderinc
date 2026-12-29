mat2 rolls(float a){
 float c=cos(a),s=sin(a);
 return mat2(vec2(c,s),vec2(-s,c));
}
// The film and the spar network use the same deformation at any instant.
// In a rest pose the damselfly's costal margins run upwards and backwards.
void flutter(int sp,float x,int bone,float side,vec3 fore,vec3 rear,vec4 stroke,inout vec3 p,inout vec3 n){
 bool back=bone==11;
 vec3 hub=(back?rear:fore)*vec3(side,1.,1.);
 vec3 d=p-hub;
 if(sp==9){
  float reach=smoothstep(.03,2.84,abs(d.x));
  float a=back?stroke.y:stroke.x;
  float droop=.0185*sin(3.292*x+side*.832+1.184*reach)+.021*sin(4.44*x+reach*.48);
  mat2 pitch=rolls(.094+stroke.z*.074*reach-.037*reach);
  mat2 flap=rolls(side*(a+droop*(.27+.73*reach)));
  d.yz=pitch*d.yz;d.xy=flap*d.xy;
  n.yz=pitch*n.yz;n.xy=flap*n.xy;
 }else if(sp==10){
  float a=back?stroke.y:stroke.x;
  float fan=back?1.127:1.618;
  float spread=clamp(a,0.,1.);
  float reach=smoothstep(.018,2.53,-d.z);
  mat2 swivel=rolls(side*(spread*fan+.0148+.008*sin(x*3.411+side*.319+.82*reach)));
  mat2 pitch=rolls(-side*(1.532*spread-.013+.017*sin(x*2.114+reach)));
  mat2 flap=rolls(side*(.112*spread+stroke.z*.087*reach));
  d.xy=pitch*d.xy;d.xz=swivel*d.xz;d.xy=flap*d.xy;
  n.xy=pitch*n.xy;n.xz=swivel*n.xz;n.xy=flap*n.xy;
 }else{
  float a=back?stroke.y:stroke.x;
  float reach=smoothstep(.017,1.671,-d.z);
  mat2 swivel=rolls(side*(a+.012*sin(3.179*x+side+.783*reach)));
  mat2 tilt=rolls(-.071+.169*stroke.z+reach*.013*sin(4.152*x+side));
  d.yz=tilt*d.yz;d.xz=swivel*d.xz;
  n.yz=tilt*n.yz;n.xz=swivel*n.xz;
 }
 p=hub+d;
}
