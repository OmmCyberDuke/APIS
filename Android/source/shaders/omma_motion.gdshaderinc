// Identical skinning and wing strokes for both Android materials.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/flutter.gdshaderinc"
#include "res://shaders/stride.gdshaderinc"
#include "res://shaders/hoverstroke.gdshaderinc"
uniform float shutter_delta=0.;
uniform vec3 landing=vec3(0.);
uniform vec3 other_landing=vec3(0.);
#include "res://shaders/breeze.gdshaderinc"
global uniform float apis_time;
uniform sampler2D pigment_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D cuticle_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D cavity_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bark_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tissue_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 left_ax=vec3(0.);
uniform sampler2D ventral_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_enable;
uniform int species=0;
uniform float time_s=0.;
uniform vec3 antenna=vec3(0.);
uniform vec3 light_dir=vec3(.39,.8,.41);
uniform vec3 wing=vec3(0.);
uniform vec3 seek=vec3(0.);
uniform vec4 stroke=vec4(0.);
uniform vec3 hinge=vec3(0.);
uniform vec4 pose=vec4(0.);
uniform vec3 sun_filter=vec3(1.);
varying flat int surface;
varying flat int link;
varying highp vec3 rest_p;
varying highp vec3 rest_n;
varying vec3 tint;
varying float access;
void vertex(){
 surface=int(round(UV2.x));
 link=int(round(UV2.y));
 int bone=abs(link);
 float side=link<0?-1.:1.;
 vec3 p=VERTEX;
 vec3 n=NORMAL;
 rest_p=p;rest_n=n;
 tint=linear_rgb(COLOR.rgb);
 access=COLOR.a;
 float x=species>=14?apis_time:time_s;
 if(surface<20||(species==4&&surface==22)){
  if(species==12&&bone>=20&&bone<=28)stride(bone,0,side,p,n);
  if(species==16){
   vec4 state=INSTANCE_CUSTOM;
   float t0=state.x,air=state.z;
   if(bone==10)hoverstroke(side,wing,state,shutter_delta,p,n);
   if(bone==6||bone==9||bone==1){
    float nibble=.5+.5*sin(6.88*t0+1.83*cos(2.396*t0));
    float dip=.048*nibble-.195*air;
    float seek0=.046*sin(1.861*t0+.04)+.024*cos(5.017*t0);
    float roll0=.023*sin(t0*2.83+.138*sin(t0*5.447));
    float weight=bone==9?smoothstep(.0,.119,p.y):1.;
    mat2 lower=rolls(weight*dip);
    mat2 yaw=rolls(weight*seek0);
    mat2 roll=rolls(weight*roll0);
    p-=hinge;
    p.yz=lower*p.yz;p.xz=yaw*p.xz;p.xy=roll*p.xy;
    n.yz=lower*n.yz;n.xz=yaw*n.xz;n.xy=roll*n.xy;
    p+=hinge;
    if(bone==9){
     float tip=1.-smoothstep(.0,.128,p.y);
     p.y+=tip*(.117*air+.009*nibble);
     p.x+=tip*(.012*sin(t0*7.61)+.057*air);
     p.z+=tip*(.013*cos(t0*5.17)-.044*air);
    }
   }
   if(bone==8){
    float exhale=.0086*sin(4.01*t0)+.0023*cos(6.37*t0);
    p.y+=clamp(-p.z-.108,.0,.617)*exhale;
   }
   if(bone>=2&&bone<=4){
    float lift=1.-smoothstep(.04,.163,p.y);
    p.xz+=air*lift*vec2(-.073*sign(p.x),-.158);
    p.y+=air*lift*(.066+.023*sin(t0*8.112+float(bone)));
   }
   if((bone>=2&&bone<=4)||bone==9){
    // Use the bending at the actual foot, not just at the centre of
    // the whole umbel. The host can move more than the length of a fly.
    vec3 perch=state.y>.5?other_landing:landing;
    vec3 delta=sway(perch+mat3(MODEL_MATRIX)*p,apis_time)-sway(perch,apis_time);
    float grip=(1.-smoothstep(.043,.144,p.y))*(1.-air);
    p+=transpose(mat3(MODEL_MATRIX))*delta*(grip/max(.15,dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz)));
   }
  }
  if(species==14){
   float open=INSTANCE_CUSTOM.y;
   float fly=INSTANCE_CUSTOM.z;
   if(bone>=20&&bone<=28)stride(bone,int(round(INSTANCE_CUSTOM.x)),side,p,n);
   if(bone==12){
    vec3 hub=vec3(.0341*side,.0712,.3468);
    mat2 shift=rolls(.131*sin(x*11.37+side*.61)+.109*cos(x*8.224+side*2.7));
    mat2 turn0=rolls(.202*sin(7.757*x+.81*side));
    p-=hub;
    p.xz=turn0*p.xz;n.xz=turn0*n.xz;
    p.yz=shift*p.yz;n.yz=shift*n.yz;
    p+=hub;
   }
   if(bone==17){
    vec3 hub=vec3(side*.1427,.1861,.1772);
    mat2 pitch=rolls(1.173*open);
    mat2 yaw=rolls(side*.717*open);
    mat2 roll=rolls(-.326*open*side);
    p-=hub;
    p.yz=pitch*p.yz;p.xz=yaw*p.xz;p.xy=roll*p.xy;
    n.yz=pitch*n.yz;n.xz=yaw*n.xz;n.xy=roll*n.xy;
    p+=hub;
   }
  }

  if(species==13){
   if(bone==12){
    // Male stag beetle. Close the two jaws independently about the
    // basal condyles, leaving room for the palps between them.
    float u=mod(x+.061*side,13.314);
    float warn=smoothstep(.924,1.763,u)-smoothstep(4.616,5.021,u);
    float settle=smoothstep(5.036,5.273,u)-smoothstep(5.367,6.771,u);
    float test=smoothstep(8.176,8.491,u)-smoothstep(8.76,9.276,u);
    float a=.027-.143*warn+.161*settle+.082*test+.011*sin(3.21*x+.512*side);
    vec3 hub=vec3(side*.543,.9612,1.3787);
    mat2 motion=rolls(side*a);
    p.xz=hub.xz+motion*(p.xz-hub.xz);
    n.xz=motion*n.xz;
   }
   if(bone==13){
    vec3 hub=vec3(.0794*side,.8514,1.4527);
    mat2 shift=rolls(.292*sin(x*5.339+3.*side)+.123*cos(3.924*x+side));
    mat2 bend=rolls(.214*sin(x*4.116+side));
    p.xz=hub.xz+shift*(p.xz-hub.xz);n.xz=shift*n.xz;
    p.yz=hub.yz+bend*(p.yz-hub.yz);n.yz=bend*n.yz;
   }
   if(bone==2){
    float u=mod(x+.71*side,10.321);
    float up=smoothstep(.916,1.348,u)-smoothstep(1.622,2.117,u);
    up+=smoothstep(6.191,6.373,u)-smoothstep(6.732,7.138,u);
    vec3 hub=vec3(.5483*side,.4743,.0716);
    mat2 rotate=rolls(-.191*up);
    p.yz=hub.yz+rotate*(p.yz-hub.yz);n.yz=rotate*n.yz;
   }
  }
  if(bone==1){
   float t=x*(side>0.?3.7:4.29)+side*1.711;
   vec3 base=antenna*vec3(side,1.,1.);
   vec3 d=p-base;
   float open=sin(t*.673)+.51*sin(t*1.783)+.156*sin(t*3.431);
   float lift=cos(.747*t+.469)+.31*cos(1.946*t);
   float gain=(species<=2?.507:(species==4?.753:(species==11?.683:1.)));
   if(species==13)gain=.581;
   if(species==15)gain=.581;
   if(species==16)gain=.549;
   if(species==8)gain=.747+.171*sin(.91*x);
   if(species==5)gain=.937;
   float sweep=(.146+.1*smoothstep(.04,.31,length(d)))*open*gain;
   mat2 yaw=rolls(side*sweep);
   mat2 pitch=rolls(lift*.182*gain);
   d.xz=yaw*d.xz;d.yz=pitch*d.yz;
   n.xz=yaw*n.xz;n.yz=pitch*n.yz;
   p=d+base;
  }
  if(species==8){
   if(bone==12||bone==13){
    vec3 hub=bone==13?vec3(.186*side,.6354,1.3376):vec3(.133*side,.597,1.342);
    float limb=bone==13?1.:.413;
    mat2 shift=rolls(limb*(.117*sin(x*9.739+side*.51)+.253*pose.w));
    mat2 raise=rolls(side*limb*(.193*sin(x*4.137+.317*side)+.196*pose.w));
    p-=hub;
    p.yz=shift*p.yz;n.yz=shift*n.yz;
    p.xy=raise*p.xy;n.xy=raise*n.xy;
    p+=hub;
   }
   if(bone==8){
    float mobile=smoothstep(.15,1.317,-p.z);
    float pulse=.063*sin(2.938*x+.627*sin(6.31*x));
    p.y+=mobile*pulse;
    p.x+=.028*mobile*sin(x*1.41);
    p.z*=1.+.008*mobile*cos(3.417*x);
   }
   if(bone==14){
    float hinge0=smoothstep(.0,3.461,-p.z+.421);
    p.y+=hinge0*(.019*sin(2.137*x-1.42*p.z)+.037*pose.w);
    p.x+=hinge0*side*.021*pose.w;
   }
  }
  if((species==13||species==8)&&(bone==1||bone==6||bone==12||bone==13)){
   mat2 yaw=rolls(pose.x),pitch=rolls(pose.y),roll=rolls(pose.z);
   p-=hinge;
   p.xz=yaw*p.xz;p.yz=pitch*p.yz;p.xy=roll*p.xy;
   n.xz=yaw*n.xz;n.yz=pitch*n.yz;n.xy=roll*n.xy;
   p+=hinge;
  }
  if(bone>=2 && bone<=4){
   float phase=3.63*float(bone)-1.75*side;
   float brace=.004*sin(x*3.268+phase)*smoothstep(.0,.13,p.y);
   p.y+=brace;
  }
  if(species==15){
   if(bone==9){
    float trail=smoothstep(.0,1.,UV.y);
    p.x+=.028*sin(x*5.91+.103)*trail+.019*sin(x*3.13)*sin(3.14159*UV.y);
    p.z+=.023*sin(x*4.841+.56)*trail;
    p.y+=trail*(.062*smoothstep(.801,.999,sin(x*2.69))+.021*sin(x*9.137));
   }
   if((bone==3||bone==4)&&INSTANCE_CUSTOM.w>.51){
    float curl=smoothstep(.04,.319,.366-p.y);
    p.y+=.191*curl;p.z-=.32*curl;p.x*=1.-.49*curl;
   }
  }
  if((species<=2||species==15) && (bone==10||bone==11)){
   // Hinge both anatomical pairs on the thorax. Slight torsion tracks
   // angular velocity. Veins, fringes and the pile share the same rig.
   vec4 sweep_motion=species==15?INSTANCE_CUSTOM:stroke;
   float signed_x=p.x*side;
   vec3 hub=wing*vec3(side,1.,1.);
   vec3 arm=p-hub;
   float reach=smoothstep(.014,(species==2?1.46:3.26),signed_x-wing.x);
   float hand=arm.z*(species==2?1.57:1.);
   float tip=sweep_motion.y*.038*reach;
   float flap=sweep_motion.x+(bone==11?-.027:0.)+tip+.0064*side*sin(x*5.673)+.012*reach*sin(x*4.881+side*.21);
   float swivel=bone==10?(-.052+sweep_motion.z*.021):(.123-sweep_motion.z*.023);
   mat2 wind=rolls(side*swivel);
   mat2 pitch=rolls(.018*sweep_motion.y*reach+.011*sin(x*3.1+hand)*reach);
   mat2 lift=rolls(side*flap);
   arm.xz=wind*arm.xz;arm.yz=pitch*arm.yz;arm.xy=lift*arm.xy;
   n.xz=wind*n.xz;n.yz=pitch*n.yz;n.xy=lift*n.xy;
   p=hub+arm;
  }
  if(species>=4&&species<14 && (bone==10||bone==11)){
   flutter(species,x,bone,side,wing,left_ax,stroke,p,n);
  }
  if((species==9 || species==10) && bone==8){
   float amount=smoothstep(.082,.421,-p.z);
   vec3 hub=vec3(0.,species==9?.49:.54,-.205);
   mat2 wiggle=rolls(amount*(.025*sin(x*1.719+.633*float(species))+.042*stroke.w));
   mat2 pitch=rolls(amount*(.019*sin(x*3.342)+.039*stroke.w));
   p-=hub;
   p.xz=wiggle*p.xz;p.yz=pitch*p.yz;
   n.xz=wiggle*n.xz;n.yz=pitch*n.yz;
   p+=hub;
  }
  if(species==0&&bone==9){
   p.x+=.027*sin(3.21*x+.47)*sin(UV.y*3.14);
   p.y+=smoothstep(.0,1.,UV.y)*.038*sin(x*5.13);
  }
  if(species==3){
   float side3=sign(p.x);
   if(bone==9){
    p+=seek*smoothstep(.037,1.,UV.y);
    p.x+=.016*sin(UV.y*3.14159)*sin(x*15.32);
   }else if(bone==7){
    vec3 hub=antenna*vec3(side3,1.,1.);
    float soft=smoothstep(.032,.39,p.z-.79);
    float ag=x*3.54+3.46*side3;
    mat2 shift=rolls(.063*soft*sin(ag));
    mat2 pitch=rolls(.079*soft*cos(ag*1.72));
    p-=hub;
    p.xz=shift*p.xz;p.yz=pitch*p.yz;
    n.xz=shift*n.xz;n.yz=pitch*n.yz;
    p+=hub;
   }else if(surface==0 && abs(p.x)>.404 && p.z<1.292 && p.y>-.134){
    // Respect the original top and underside of each membrane. Elevate
    // around the thoracic hinge and supinate the leading edge, with the
    // distal fan lagging the base on the return stroke.
    vec3 hub=wing*vec3(side3,1.,1.);
    vec3 d=p-hub;
    float s=smoothstep(.405,.587,abs(p.x));
    float reach=clamp(side3*d.x/1.94,.0,1.14);
    float phase=stroke.x-.268*reach+.132*d.z;
    mat2 twist=rolls((.384*cos(phase)-.116)*s);
    mat2 flap=rolls(side3*(.182+1.075*sin(phase))*s);
    mat2 sweep=rolls(side3*(-.212-.267*cos(phase+.62))*s);
    d.yz=twist*d.yz;d.xz=sweep*d.xz;d.xy=flap*d.xy;
    n.yz=twist*n.yz;n.xz=sweep*n.xz;n.xy=flap*n.xy;
    p=hub+d;
   }
  }
  if(species==7||species==9||species==10){
   if(bone==7&&species==7){
    vec3 hub=antenna;
    if(side<0.)hub=left_ax;
    float ag=x*3.23+side*2.08;
    float lever=smoothstep(.011,1.521,length(p-hub));
    mat2 lateral=rolls(lever*(.151*sin(ag)+.073*cos(1.718*ag)+.066*side));
    mat2 lift=rolls(lever*(.147*cos(ag*.913)+.091*sin(ag*1.414)));
    p-=hub;
    p.xz=lateral*p.xz;p.yz=lift*p.yz;
    n.xz=lateral*n.xz;n.yz=lift*n.yz;
    p+=hub;
   }
   if(bone==6||bone==7){
    float pull=surface!=0?1.:smoothstep(2.139,2.311,rest_p.z);
    mat2 look=rolls(pose.x*pull);
    mat2 nod=rolls(pose.y*pull);
    mat2 lean=rolls(pose.z*pull);
    p-=hinge;
    p.xz=look*p.xz;p.yz=nod*p.yz;p.xy=lean*p.xy;
    n.xz=look*n.xz;n.yz=nod*n.yz;n.xy=lean*n.xy;
    p+=hinge;
   }
   if(species==7&&bone==8){
    float lift=smoothstep(1.132,2.278,p.z)*(1.-smoothstep(.421,1.157,p.y));
    p.y+=lift*(.073*sin(x*1.814+.382*side)+pose.w*.39);
    p.x+=lift*.022*cos(x*2.181+side*1.671);
   }
  }
  if(species==4||species==5||species==11){
   if(bone==12){
    vec3 hub=vec3(side*.1649,.2231,.6387);
    float open=pose.w*.112+.027*sin(17.317*x+side*.411)+.031;
    mat2 part=rolls(side*open);
    p-=hub;
    p.xy=part*p.xy;n.xy=part*n.xy;
    p.y+=smoothstep(.0,.113,-p.y)*.019*pose.w;
    p+=hub;
   }
   if(bone==8){
    float amount=smoothstep(.204,.646,-p.z);
    vec3 hub=vec3(0.,species==4?.579:.531,-.311);
    float cough=sin(4.713*x+.197*sin(12.13*x));
    mat2 pitch=rolls(amount*(.025*cough+.051*stroke.w));
    mat2 yaw=rolls(amount*(.041*sin(x*2.761+.46*cos(4.157*x))+.073*pose.x));
    p-=hub;
    p.xz=yaw*p.xz;p.yz=pitch*p.yz;
    n.xz=yaw*n.xz;n.yz=pitch*n.yz;
    p.z*=1.+.006*amount*cough;
    p+=hub;
   }
   if(bone==6||bone==1||bone==9||bone==12){
    float t=bone==9?1.-smoothstep(.08,.674,UV.y):1.;
    mat2 yaw=rolls(pose.x*t),pitch=rolls(pose.y*t),roll=rolls(pose.z*t);
    p-=hinge;
    p.xz=yaw*p.xz;p.yz=pitch*p.yz;p.xy=roll*p.xy;
    n.xz=yaw*n.xz;n.yz=pitch*n.yz;n.xy=roll*n.xy;
    p+=hinge;
   }
  }
  if(species==6){
   float pulse=.0033*sin(x*3.146+.533*sin(x*1.547));
   float lift=smoothstep(.0,.13,p.y);
   p.y+=pulse*lift;
   p.z+=lift*.0026*sin(x*2.15);
  }
 }
 // Subpixel veins must stay connected through the focus blur. Keep the
 // authored tube diameter at macro scale, and only expand hairline spans
 // which would otherwise fall between samples at phone resolution.
 if((species==9||species==10||species==4||species==11)&&(bone==10||bone==11)&&(surface==3||surface==6)){
  highp float encoded=UV2.x-float(surface);
  highp float radius=abs(encoded)*.05;
  if(radius>.00001 && abs(PROJECTION_MATRIX[3].w)<.01){
   highp float dist=abs((MODELVIEW_MATRIX*vec4(p,1.)).z);
   highp float focal=abs(PROJECTION_MATRIX[1].y)*VIEWPORT_SIZE.y*length(MODELVIEW_MATRIX[0].xyz);
   highp float px=2.*dist/max(focal,1.);
   highp float target=encoded>0.?1.01:.128;
   highp float amount=clamp(px*target-radius,0.,min(radius*2.35,.0076));
   p+=n*amount;
  }
 }
 VERTEX=p;NORMAL=n;
}
