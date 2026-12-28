shader_type spatial;
render_mode cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/flutter.gdshaderinc"
uniform sampler2D panorama : source_color, filter_linear_mipmap,repeat_enable;
uniform int species=0;
global uniform float apis_time;
#include "res://shaders/flight_covers.gdshaderinc"
#include "res://shaders/hoverstroke.gdshaderinc"
uniform float time_s=0.;
uniform float shutter_delta=0.;
uniform vec3 wing=vec3(0.);
uniform vec3 left_ax=vec3(0.);
uniform vec4 stroke=vec4(0.);
uniform vec3 light_dir=vec3(.39,.8,.41);
uniform vec3 sun_filter=vec3(1.);
varying vec3 tint;
varying flat int link;
void vertex(){
 link=int(round(UV2.y));
 int bone=abs(link);
 float side=link<0?-1.:1.;
 tint=linear_rgb(COLOR.rgb);
 vec3 p=VERTEX,n=NORMAL;
 if(species==14){
  release_wings(side,INSTANCE_CUSTOM.w,INSTANCE_CUSTOM.z,apis_time+shutter_delta,wing,p,n);
 }else if(species==16){
  hoverstroke(side,wing,INSTANCE_CUSTOM,shutter_delta,p,n);
 }else flutter(species,time_s,bone,side,wing,left_ax,stroke,p,n);
 VERTEX=p;NORMAL=n;
}
void fragment(){
 if(any(isnan(NORMAL))||any(isinf(NORMAL))||dot(NORMAL,NORMAL)<.00001||
   any(isnan(UV))||any(isinf(UV))||any(greaterThan(abs(UV),vec2(4.))))discard;
 vec2 u=clamp(UV,vec2(0.),vec2(1.));
 vec2 mm=u*vec2(29.,7.);
 vec3 n=normalize(NORMAL);
 if(!FRONT_FACING)n=-n;
 float c=noise2(mm*2.841),h=noise2(mm*14.19);
 float freckle=noise2(mm*41.571+.113);
 float ds=max(length(dFdx(mm)),length(dFdy(mm)));
 float fine=1.-smoothstep(.007,.036,ds);
 n=relief(VERTEX,n,UV,vec2((h-.5)*.064,(freckle-.5)*.053)*fine);
 float facing=clamp(dot(n,VIEW),0.,1.);
 float fres=pow(max(0.,1.-facing),3.7);
 vec3 r=normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n));
 vec2 hp=vec2(atan(r.x,-r.z)*.15915494+.5,acos(clamp(r.y,-1.,1.))*.31830989);
 vec3 scene=textureLod(panorama,hp,4.1).rgb;
 scene=scene/(.92+.53*max(scene.x,max(scene.y,scene.z)));
 vec3 film=vec3(.72)+.28*cos(vec3(2.491,2.93,3.513)*(facing*6.341+1.017+.237*h+.621*c+u.x*.711));
 float flare=pow(max(.0,dot(r,normalize(light_dir))),319.);
 vec3 col=max(vec3(.002),min(tint,vec3(1.2)))*(.267+.068*c+.077*h);
 float alpha=.133+.241*fres+.067*c;
 float gloss=.219+.057*h;
 float spec=.317;
 float reflectance=.247+.211*fres;
 if(species==14){
  if(abs(link)==10){
   alpha=.823;
   col=vec3(.063,.029,.009);
  }else{
   col=vec3(.414,.304,.176);
   alpha=.219+.137*fres;
  }
 }else if(species==16){
  float base=1.-smoothstep(.0,.381,u.x);
  alpha=.141+.211*fres+.093*base+.057*h;
  col=mix(vec3(.276,.245,.224),vec3(.399,.241,.077),base);
  spec=.47;
  reflectance=.181+.174*fres;
 }else if(species==9){
  float base=1.-smoothstep(.0,.18,u.x);
  alpha+=base*(.017+.21*u.y);
  col=mix(col,vec3(.213,.079,.014),base);
 }else if(species==10){
  float start=.427+.056*u.y+.019*cos(4.7*u.y)+.015*(h-.43);
  float last=.94-.072*u.y+.015*(c-.6);
  float band=smoothstep(start-.024,start+.028,u.x)*(1.-smoothstep(last-.06,last+.048,u.x));
  alpha+=.071+band*.618;
  vec3 structural=mix(vec3(.0019,.0049,.035),vec3(.001,.023,.056),.66*h+.34*facing);
  col=mix(vec3(.041,.093,.062)*(.717+.461*c),structural,band);
  reflectance*=.309-.163*band;
  gloss=.268+.047*h;
  spec=.243;
  film*=vec3(.34,.787,1.3);
 }else if(species==4){
  float violet=.5+.5*cos(facing*4.947+u.y*.918+.641*c+.311*h);
  col=mix(vec3(.01,.002,.019),vec3(.0024,.011,.033),violet);
  alpha=.769+.172*fres+.036*h-.066*u.y;
  film=mix(vec3(.331,.297,.933),vec3(.511,.13,.708),violet);
  reflectance=.114+.224*fres;
  spec=.251;
 }else if(species==11){
  col=vec3(.197,.068,.017)*(.763+.179*c+.172*h);
  alpha=.328+.207*fres+.171*(1.-u.y)+.041*c;
  film*=vec3(1.,.817,.529);
 }
 vec3 sparkle=scene*reflectance*film+vec3(1.19,1.15,1.11)*flare;
 if(any(isnan(n))||any(isinf(n))||any(isnan(sparkle))||any(isinf(sparkle)))discard;
 ALBEDO=col;
 NORMAL=n;
 ROUGHNESS=gloss;
 SPECULAR=spec;
 EMISSION=sparkle*sun_filter;
 ALPHA=clamp(alpha+.189*flare,.052,.978);
}
