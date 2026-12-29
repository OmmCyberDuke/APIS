uniform vec3 coxa[6];
uniform vec3 knee[6];
uniform vec3 ankle[6];
uniform vec3 step_to[24];
uniform float foot_turn[24];

vec3 orient_link(vec3 q, vec3 a,vec3 b){
 vec3 u=cross(a,b);
 return q+cross(u,q)+cross(u,cross(u,q))/max(.001,1.+dot(a,b));
}
void stride(int bone,int batch,float side,inout vec3 p,inout vec3 n){
 int k=(bone-20)%3+(side<0.?0:3);
 int section=(bone-20)/3;
 vec3 a=coxa[k],b=knee[k],c=ankle[k];
 vec3 pad=c+step_to[k+batch*6];
 if(section==2){
  float t=foot_turn[k+batch*6];
  mat2 yaw=mat2(vec2(cos(t),-sin(t)),vec2(sin(t),cos(t)));
  p-=c;p.xz=yaw*p.xz;n.xz=yaw*n.xz;p+=pad;
 }else{
  float l1=length(b-a),l2=length(b-c);
  vec3 axis=normalize(pad-a);
  float span=clamp(length(pad-a),abs(l1-l2)+.0001,l1+l2-.0001);
  float reach=(span*span+l1*l1-l2*l2)/max(.00001,2.*span);
  float height=sqrt(max(.0,l1*l1-reach*reach));
  vec3 pole=(b-a)-axis*dot(axis,b-a);
  vec3 joint=a+axis*reach+height*normalize(pole);
  vec3 old_axis=section==0?normalize(b-a):normalize(c-b);
  vec3 new_axis=section==0?normalize(joint-a):normalize(pad-joint);
  vec3 aft=section==0?a:joint;
  vec3 prev=section==0?a:b;
  p=orient_link(p-prev,old_axis,new_axis)+aft;
  n=orient_link(n,old_axis,new_axis);
 }
}
