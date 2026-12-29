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
