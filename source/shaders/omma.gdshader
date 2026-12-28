shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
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
varying vec3 rest_p;
varying vec3 rest_n;
varying vec3 tint;
varying float access;
vec3 sky(vec3 r,float lod){
 vec2 hp=vec2(atan(r.x,-r.z)*.15915494+.5,acos(clamp(r.y,-1.,1.))*.31830989);
 vec3 c=textureLod(panorama,hp,lod).rgb;
 return c/(.9+.45*max(c.x,max(c.y,c.z)));
}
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
 VERTEX=p;NORMAL=n;
}
// Ommatidia share a hexagonal lattice with a separate height, edge and
// reflection per facet. Filter the structure out before it aliases.
vec2 cell(vec2 x){
 vec2 rep=vec2(1.,1.7320508);
 vec2 p=mod(x+.5*rep,rep)-.5*rep;
 vec2 q=mod(x,rep)-.5*rep;
 return dot(p,p)<dot(q,q)?p:q;
}
void fragment(){
 // Subpixel hairs and the rim of a compound eye produce long narrow
 // triangles. MSAA can extrapolate their attributes far beyond the surface.
 if(any(isnan(NORMAL))||any(isinf(NORMAL))||dot(NORMAL,NORMAL)<.000001||
    any(isnan(UV))||any(isinf(UV))||any(isnan(rest_p))||any(isinf(rest_p))||
    any(greaterThan(abs(rest_p),vec3(139.)))||any(greaterThan(abs(UV),vec2(1024.)))) discard;
 vec3 n=normalize(NORMAL);
 if(!FRONT_FACING)n=-n;
 vec3 p=rest_p*10.;
 vec3 e=VIEW;
 vec3 col=clamp(tint,vec3(.00001),vec3(1.377));
 vec3 emission=vec3(0.);
 float ao=clamp(access,.093,1.);
 float rough=.441;
 float spec=.322;
 float metal=.0;
 float thickness=.0;
 vec2 xz=vec2(p.x+p.y*.343,p.z+p.y*.816);
 float ds=max(length(dFdx(p)),length(dFdy(p)));
 float micro=1.-smoothstep(.012,.065,ds);
 float pores=noise2(37.8*xz);
 float grain=noise2(138.41*xz);
 float clouds=noise2(4.713*xz);
 float cosi=clamp(dot(n,e),.0,1.);
 vec3 r=normalize(mat3(INV_VIEW_MATRIX)*reflect(-e,n));
 if(surface==0){
  vec3 c=texture(pigment_map,UV).rgb;
  vec3 detail=texture(cuticle_map,UV).rgb*2.-1.;
  vec3 material=texture(cavity_map,UV).rgb;
  ao*=.38+.62*material.r;
  col=c;
  float vig=1.14;
  if(species==6){
   float warm=smoothstep(.114,.292,c.r-c.g);
   col=pow(max(c,vec3(.0001)),vec3(1.109,1.14,1.10))*mix(vec3(.47,.55,.72),vec3(1.028,.617,.469),warm);
   col*=vec3(1.047,.941,.88);
   rough=.298+.113*material.g+.06*(pores-.5);
   spec=.402;vig=1.62;
  }
  if(species==3){
   col=pow(max(c,vec3(.001)),vec3(1.134,1.102,1.096))*vec3(.982,.978,.956);
   rough=.571+.11*pores;spec=.231;
   vig=.872;
   if(abs(p.x)>4.17&&p.z<12.83&&p.y>-1.46&&abs(link)!=7){
    float stria=noise2(vec2(p.x*11.+p.z*7.26,p.z*66.1-p.x*11.83));
    col*=.781+.379*stria;
    float warm=smoothstep(.014,.162,c.r-c.g);
    col*=mix(vec3(1.),vec3(1.156,.891,.58),warm);
    rough=.46+.271*pores;spec=.216;thickness=.183;
   }
   if(abs(link)==7){
    float line=smoothstep(.44,.881,sin((abs(p.x)*.643+p.z*.714)*48.71));
    col*=1.-line*.421;
   }
  }
  if(species==7){
   // Fade the straw tint of the dried skin into the leafy green summer
   // morph while keeping the dark foreleg patch and small wing markings.
   float lum=dot(c,vec3(.269,.641,.09));
   float green=smoothstep(.032,.119,lum)*(1.-smoothstep(.38,.83,c.b));
   float edge=smoothstep(.021,.241,c.r-c.g);
   vec3 tint7=vec3(.718+.185*edge,1.229,.128+.054*edge);
   float dark=smoothstep(.0,.681,(-p.z-13.)*.04);
   tint7=mix(tint7,vec3(.689,1.217,.107),dark*.417);
   col=mix(c*vec3(.844,.779,.737),tint7*lum,green*.821);
   col*=.936+.143*clouds;
   spec=.354;rough=.339+.171*pores;vig=1.13;
   thickness=.077*green;
  }
  vec2 slope=detail.xy*vig+vec2(grain-.5,pores-.5)*.136*micro;
  n=relief(VERTEX,n,UV,slope);
  col*=(.961+.083*clouds)*(.953+.094*grain);
 }else if(surface==1){
  float fine=noise2(xz*64.2);
  n=relief(VERTEX,n,xz,vec2(pores-.5,grain-.5)*.077*micro);
  col*=(.863+.217*clouds+.065*fine);
  rough=.305+.096*pores;
  if(species==8){
   vec3 wall=abs(rest_n);
   vec2 skin=(wall.y>wall.z && wall.y>wall.x)?p.xz:(wall.z>wall.x?p.xy:p.zy);
   float fleck=noise2(skin*7.493+.26*pores);
   float mute=1.-smoothstep(.021,.164,ds);
   vec2 print0=cell(skin*vec2(8.13,8.574)+vec2(clouds,.217*pores));
   float pit=1.-smoothstep(.037,.271,length(print0));
   float spot=smoothstep(.854,.987,fleck);
   float speck=spot*mute;
   n=relief(VERTEX,n,skin,vec2(fleck-.5,grain-.5)*.117*micro+print0*pit*1.013*mute);
   float wax=noise2(skin*1.777+clouds*.319);
   col*=vec3(.734,.944,1.271)*(.767+.138*grain+.148*fleck+.207*wax-.29*pit*micro);
   col=mix(col,vec3(.071,.021,.009),.656*speck);
   if(abs(link)==4){
    vec2 crimp=UV*vec2(14.03,39.713)+vec2(.39*clouds,.278*pores);
    vec2 d=abs(cell(crimp));
    float seam=max(d.x,dot(d,vec2(.5,.866)))*2.;
    float groove=smoothstep(.604,.963,seam);
    float radial=smoothstep(.023,.16,UV.y)*(1.-smoothstep(.457,.817,UV.y));
    col*=1.-.336*radial*groove;
    n=relief(VERTEX,n,UV,radial*cell(crimp)*.173*groove);
   }
   rough=.199+.097*grain+.046*fleck;
   thickness=.127;
   emission+=sky(r,3.83)*(.048+.084*spec)*(.731+.217*wax);
  }
  if(species==9){
   col*=.61+.274*clouds+.151*grain;
   float pepper=noise2(xz*13.141);
   col*=1.-.438*smoothstep(.759,.949,pepper);
   n=relief(VERTEX,n,xz,vec2(pores-.5,grain-.5)*.177*micro);
  }
  spec=.372;
 }else if(surface==2){
  float fade=1.-smoothstep(.227,.891,max(length(dFdx(UV)),length(dFdy(UV))));
  vec2 delta=cell(UV);
  vec2 centre=UV-delta;
  float jitter=hash12(floor(centre*100.+.5));
  vec2 q=abs(delta);
  float span=max(q.x,dot(q,vec2(.5,.8660254)))*2.;
  float wall=smoothstep(.704,.994,span);
  float dome=1.-smoothstep(.029,.544,length(delta));
  float fres=pow(max(0.,1.-cosi),2.2);
  vec2 bump=delta*(.113+.097*wall)+vec2(jitter-.5,.5-jitter)*.013;
  n=relief(VERTEX,n,UV,vec2(bump.x,-bump.y)*fade);
  if(species==3){
   float opt=cosi+.021*(jitter-.5)+.043*(clouds-.5)+.056*cos(.051*UV.y+.62);
   float centre_dark=smoothstep(.865,1.013,opt);
   float glint=smoothstep(.731,.865,opt)*(1.-smoothstep(.837,.925,opt));
   float bands=smoothstep(.448,.844,opt)+.39*smoothstep(.19,.62,opt);
   col*=vec3(1.02,1.127,1.062)*(.621+.582*clouds)*(.25+.713*bands);
   col=mix(col,vec3(.207,.13,.066),glint*.458);
   col=mix(col,vec3(.008,.015,.006)*(.77+.584*clouds),.95*centre_dark);
   col*=.552+.4*smoothstep(.063,.873,cosi);
  }
  if(species==7){
   float opt=cosi+.003*(jitter-.5)+.013*(clouds-.5);
   float dark=smoothstep(.967,.999,opt);
   float fleck=smoothstep(.712,.891,noise2(UV*.169));
   col*=vec3(.924,1.097,.836)*(.782+.241*clouds+.151*pores)*(.819+.21*cosi);
   col*=1.-.207*fleck;
   col=mix(col,vec3(.009,.014,.003),dark*.954);
  }
  if(species==9){
   // Dorsal red facets, a narrow cream seam and a moving pseudopupil.
   float horizon=p.y-5.707+.153*(p.z-4.836)+.081*(abs(p.x)-1.4)+.036*(clouds-.5);
   float dorsal=smoothstep(-.032,.073,horizon);
   float sunward=smoothstep(-.03,1.77,horizon);
   vec3 below=normalize(e-(VIEW_MATRIX*MODEL_MATRIX*vec4(0.,.56,0.,0.)).xyz);
   float opt=dot(n,below)+.017*(jitter-.5)+.029*(clouds-.5);
   float dark=smoothstep(.846,.993,opt)*(1.-.93*dorsal);
   float ribbon=1.-smoothstep(.0,.121,abs(horizon+.069));
   vec3 gold=mix(vec3(.027,.011,.0021),vec3(.231,.107,.017),.98-.887*cosi+.11*clouds);
   vec3 wine=mix(vec3(.221,.019,.013),vec3(.061,.007,.013),sunward*.873+.081*cosi);
   col=mix(gold,wine,dorsal);
   col=mix(col,vec3(.006,.002,.001),dark);
   col=mix(col,vec3(.457,.326,.083),ribbon*.277);
   col*=.653+.329*clouds+.173*pores;
   col*=1.-.413*smoothstep(1.,1.61,-horizon);
  }
  if(species==10){
   float opt=cosi+.003*(jitter-.5)+.011*(clouds-.5);
   col=mix(vec3(.041,.032,.024),vec3(.0051,.0032,.007),smoothstep(.21,.854,opt));
   col*=.8+.211*clouds+.13*grain;
  }
  if(species==11){
   float freckle=smoothstep(.671,.924,noise2(UV*.238));
   float optical=clamp(cosi+.031*(grain-.5),0.,1.);
   vec3 brown=mix(vec3(.087,.027,.009),vec3(.026,.008,.004),optical);
   vec3 silver=vec3(.094,.049,.021)*(.741+.51*clouds+.437*jitter);
   col=mix(brown,silver,smoothstep(.489,.944,optical));
   col*=1.- .482*freckle;
   col=mix(col,vec3(.014,.007,.004),smoothstep(.958,1.,optical)*.732);
  }
  if(species==4){
   float opt=cosi+.003*(jitter-.5)+.011*(clouds-.5);
   col=mix(vec3(.023,.017,.024),vec3(.003,.002,.006),smoothstep(.107,.736,opt));
   col*=.743+.281*clouds+.099*pores;
  }
  if(species==8){
   float opt=cosi+.0023*(jitter-.5)+.0041*(clouds-.5);
   float pupil=smoothstep(.965,.988,opt);
   float region=noise2(UV*.107);
   float flecks=smoothstep(.77,1.,noise2(UV*.47));
   col=mix(vec3(.06,.263,.004),vec3(.531,.464,.067),.237+.563*region+.117*clouds);
   col*=(.73+.321*pores+.211*clouds)*(.736+.264*opt);
   col=mix(col,vec3(.037,.013,.003),.479*flecks);
   col=mix(col,vec3(.003,.005,.002),pupil);
  }
  if(species==5 || species==13){
   float mottling=noise2(UV*.107);
   col*=(.73+.346*grain+.421*mottling)*vec3(.923,.882,.722);
  }
  if(species==12){
   float opt=cosi+.022*(jitter-.5)+.03*(clouds-.5);
   col=mix(vec3(.097,.019,.013),vec3(.024,.005,.006),smoothstep(.281,.884,opt));
   col*=.785+.231*clouds+.136*pores;
  }
  if(species==15){
   // Tawny eye with a fine, irregular mottling and small brown spots
   // over the angular lattice, independent of the specular highlights.
   float patch=noise2(UV*.141+vec2(.219*grain,.352*clouds));
   float shadow=smoothstep(.879,1.033,cosi+.027*(jitter-.5));
   float mark=smoothstep(.717,.888,patch);
   float trail=noise2(UV*.045);
   col=mix(vec3(.303,.121,.043),vec3(.754,.489,.233),.071+.553*trail+.246*clouds);
   col=mix(col,vec3(.023,.011,.006),mark*.93);
   col*=1.11+.147*jitter+.153*pores-.569*shadow;
   emission+=col*vec3(.079,.047,.021);
  }
  if(species==16){
   float tint0=.813+.046*clouds+.116*noise2(UV*.172);
   float dorsal=smoothstep(1.784,3.427,p.y+.273*p.z-.693);
   float mu=cosi+.007*(jitter-.5)+.011*(clouds-.5);
   float zone=smoothstep(.631,.897,mu);
   float rims=1.-smoothstep(.471,.839,mu+.127*dorsal);
   float bloom=zone*(1.-smoothstep(.922,.998,mu));
   vec3 brown=mix(vec3(.071,.011,.008),vec3(.267,.041,.034),dorsal);
   col=brown*tint0*(.917+.071*grain+.327*zone+.22*bloom)*(1.-.697*rims);
   col+=vec3(.027,.005,.002)*dome*fade;
   emission+=vec3(.053,.028,.009)*fade*dome*dome*(.41+.59*jitter);
  }
  if(species<=2) col*=1.143;
  col*=mix(.866,(.783+.379*jitter+.157*dome)*(1.-.518*wall),fade);
  r=normalize(mat3(INV_VIEW_MATRIX)*reflect(-e,n));
  vec3 mirror=sky(r,((species<=2||species==4||species==11)?5.64:4.07)+.91*wall);
  emission+=(.051+.108*fres)*mirror*(1.-wall*.47*fade);
  emission+=vec3(.0099,.0037,.0019)*(.414+.586*dome)*fade;
  float sun=pow(max(.0,dot(r,normalize(light_dir))),278.);
  emission+=min(1.8,sun*1.927)*vec3(1.,.944,.852)*(.536+.464*jitter);
  rough=(species==3?.187:(species==16?.237:.214))+fade*(.066*wall+.047*jitter-.018*dome);
  spec=species==16?.353:.455;
 }else if(surface==3){
  float longitudinal=noise2(UV*vec2(39.,8.81));
  float spine=sin(UV.x*131.946+2.831*pores)*micro;
  n=relief(VERTEX,n,UV,vec2(.052*spine,.034*(grain-.5))*micro);
  col*=(.764+.204*longitudinal+.163*pores+.083*spine);
  if(species==4||species==11){
   float pores2=noise2(21.3*p.xy+.272*clouds);
   n=relief(VERTEX,n,UV,vec2(pores2-.5,grain-.5)*.131*micro);
   col*=.691+.312*pores2+.143*grain;
   if(species==11)col*=vec3(.784,.831,.911);
  }
  if(species==5){
   float tip=smoothstep(.13,.681,p.y);
   vec2 dimple=cell((p.xy+.839*p.z)*vec2(16.74,16.39)+vec2(.81*clouds,.5*pores));
   float pit=1.-smoothstep(.007,.312,length(dimple));
   n=relief(VERTEX,n,UV,vec2(grain-.5,pores-.5)*.136*micro-1.742*dimple*pit*micro);
   float salt=noise2(xz*27.);
   float copper=1.-smoothstep(.05,.87,cosi);
   col=mix(col,col*vec3(.73,1.47,.72),.321*tip+.483*copper);
   col*=.81+.446*salt-.617*pit;
   metal=.416;
   emission+=sky(r,3.9)*sqrt(max(col,vec3(.0)))*(.087+.296*salt);
  }
  if(species==8){
   float spot=noise2(p.zy*vec2(7.21,6.127)+p.x*4.281+.331*pores);
   float fleck=smoothstep(.857,.978,spot+.033*clouds);
   col*=vec3(.941,1.067,.824)*(.73+.173*grain+.317*clouds);
   col=mix(col,vec3(.047,.021,.006),fleck*.923);
   thickness=.136;
   n=relief(VERTEX,n,UV,vec2(spot-.5,grain-.5)*.128*micro);
  }
  if(species==15&&(abs(link)==3||abs(link)==4)){
   float printed=noise2(vec2(p.y*6.92,p.x*7.01+p.z*6.543)+.14*pores);
   float spots=smoothstep(.679,.812,printed);
   col=mix(col,vec3(.041,.018,.006),spots*.971);
   col*=.91+.21*clouds;
  }
  if((species<=2||species==15) && link==9){
   float d=UV.x*(species==0?167.:124.)+UV.y*.343+pores*.061;
   float grad=sin(6.2831853*d)*(1.-smoothstep(.187,.663,fwidth(d)));
   col*=1.+.117*grad;
   n=relief(VERTEX,n,UV,vec2(.114*grad,.021*grad));
  }
  spec=.428;rough=.306+.097*grain;
 }else if(surface==4){
  vec3 tangent=normalize(dFdx(VERTEX)*dFdy(UV.x)-dFdy(VERTEX)*dFdx(UV.x)+vec3(1e-12));
  col*=.83+.224*clamp(UV.y,0.,1.);
  rough=.528;spec=.285;
  float scatter=pow(max(0.,1.-abs(dot(tangent,e))),2.);
  emission+=sqrt(col)*(.006+.047*scatter+.119*pow(1.-cosi,3.))*ao;
 }else if(surface==5){
  rough=.174;spec=.574;
  emission+=(.048+.136*pow(1.-cosi,1.9))*sky(r,3.46);
 }else if(surface==11 || surface==12 || surface==13){
  // Separate, independently registered dorsal and ventral material.
  bool top=surface!=12;
  vec3 pigment=top?texture(pigment_map,UV).rgb:texture(ventral_map,UV).rgb;
  vec3 reference=top?textureLod(pigment_map,UV,3.8).rgb:textureLod(ventral_map,UV,3.8).rgb;
  vec3 paint=clamp(mix(reference,pigment,.829),vec3(.0017),vec3(.973));
  float luma=dot(paint,vec3(.269,.644,.087));
  float coal=smoothstep(.009,.113,luma);
  if(species==0){
   paint*=mix(vec3(.453,.421,.674),vec3(1.071,1.023,.738),coal);
   if(!top)paint*=vec3(1.117,1.097,.986);
  }else if(species==1){
   float umber=smoothstep(.057,.279,paint.r-paint.b);
   if(top)paint=pow(paint,vec3(.901,1.118,1.147))*mix(vec3(.932,.871,1.199),vec3(1.417,.617,.683),umber);
   else paint=pow(paint,vec3(1.21))*vec3(.596,.734,.881);
  }else if(species==15){
   if(top){
    float sienna=smoothstep(.117,.394,paint.r-paint.b);
    paint=pow(paint,vec3(.967,1.099,1.093))*mix(vec3(.631,.572,.617),vec3(1.371,.488,.357),sienna);
   }else{
    float amber=smoothstep(.101,.371,paint.r-paint.b);
    paint=pow(paint,vec3(.968,1.062,1.128))*mix(vec3(.864,.937,.97),vec3(1.198,.661,.521),amber);
   }
  }else{
   if(top){
    float blue=smoothstep(-.021,.067,paint.b-paint.g)*smoothstep(.007,.073,luma);
    float tilt=sin(cosi*5.832+.21+.631*clouds);
    vec3 violet=vec3(.491-.171*tilt,.894-.157*tilt,2.214+.547*tilt);
    vec3 hue=mix(violet,vec3(.831,1.537,3.471),smoothstep(.351,.976,cosi));
    paint*=mix(vec3(.974,.991,.983),hue,blue);
    emission+=paint*blue*(.037+.161*pow(1.-cosi,2.4));
   }else{
    paint*=vec3(.922,.856,.882);
   }
  }
  // Imbricate wing scales, each with a socket, a fluted edge and
  // several parallel ridges. Filter the structure out in flight.
  vec2 v=vec2(abs(p.x)-wing.x*10.,p.z-wing.z*10.);
  float a=atan(v.y,v.x+.21);
  float row=length(v);
  float k=species==2?.728:1.;
  float layer=row/(.083*k);
  float sub=fract(layer);
  float angle=a*(289./k);
  angle+=.046*pores;
  float cross_u=fract(angle+.5*mod(floor(layer),2.));
  float code=hash12(vec2(floor(angle+.5*mod(floor(layer),2.)),floor(layer)));
  float band=cos(37.699*cross_u);
  float top_edge=.862+.048*band-.921*(cross_u-.5)*(cross_u-.5)+.086*code;
  float lip=smoothstep(top_edge-.049,top_edge,sub)*(1.-smoothstep(top_edge,top_edge+.073,sub));
  float flatness=1.-smoothstep(.0037*k,.037*k,ds);
  float rib=sin(43.982*cross_u+.593*code);
  vec2 relief_uv=vec2(row,angle);
  vec2 rough_ridge=vec2(.153*lip-.064*sub,.062*rib+.034*band);
  n=relief(VERTEX,n,relief_uv,(rough_ridge+vec2(.057,.087)*(code-.5))*flatness);
  col*=paint*((.929+.133*pores)*mix(1.,.844+.342*code-.217*lip+.071*rib,flatness));
  if(surface==13){
   rough=.542;spec=.196;
   col=mix(col,paint,.517)*.988;
  }else{
   rough=.467+.092*pores-.091*flatness;
   spec=.228;thickness=.181;
  }
 }else if(species==16&&(surface==14||surface==16||surface==17)){
  vec2 chart=vec2(p.x-.287*p.y,p.z+.621*p.y);
  float fleck=noise2(chart*27.4+.091*clouds);
  float shell=noise2(chart*5.84+.271*pores);
  float fine=noise2(UV*vec2(23.445,101.841));
  vec2 dimple=cell(chart*vec2(15.67,16.817)+vec2(.831*clouds,.843*shell));
  float pit=(1.-smoothstep(.0,.19,length(dimple)))*micro;
  float mu=clamp(dot(n,e),.0,1.);
  float edge=pow(1.-mu,2.4);
  col*=.883+.117*pores+.071*grain+.037*shell;
  n=relief(VERTEX,n,chart,vec2(fleck-.5,grain-.5)*.084*micro-.693*dimple*pit);
  r=normalize(mat3(INV_VIEW_MATRIX)*reflect(-e,n));
  if(surface==14){
   float black=1.-smoothstep(.03,.132,col.r);
   col*=mix(vec3(1.173,.831,.7),vec3(.69,.649,.775),black);
   col*=.913+.074*fine+.083*clouds-.369*pit;
   thickness=.131-.079*black;
   emission+=sky(r,4.66)*(.014+.013*black+.073*edge);
   rough=.241+.079*pores+.051*fine;
   spec=.413;
  }else if(surface==16){
   col*=vec3(1.161,1.26,1.473)*(.8+.286*shell+.132*grain-.217*pit);
   col=mix(col,vec3(.017,.0078,.004),.962*smoothstep(.874,.999,noise2(chart*16.35+.463*fine)));
   thickness=.147;
   rough=.321+.083*pores;
   spec=.34;
  }else{
   float strike=.64+.311*sin(10.21*mu+.411*shell)+.171*fine;
   float stripe=sin(71.*(p.x+.41*p.y)+.383*sin(6.571*p.z)+1.08*shell);
   vec3 tint0=mix(vec3(1.207,1.239,.813),vec3(1.171,1.337,1.071),strike);
   float hairline=exp(-pow(abs(abs(p.x)-.719-.171*p.z-.031*(shell-.5))*11.717,2.));
   float fall=smoothstep(2.631,3.071,p.y)*smoothstep(.019,.334,abs(p.x));
   col=col*tint0*(.819+.374*grain+.301*shell+.093*stripe-.539*pit);
   col+=vec3(.121,.073,.021)*fall*hairline;
   float dust=smoothstep(.671,.961,fleck);
   col+=vec3(.026,.013,.007)*dust;
   rough=.19+.088*fine+.043*grain+.081*pit;
   spec=.467;
   metal=.158;
   emission+=sky(r,3.8)*(.026+.038*edge)*tint0;
  }
 }else if(species==14&&(surface==16||surface==17||surface==10)){
  // Seven spots. One is shared across the suture. Each side
  // has a lateral, a median and a posterior macula on the dome.
  float x=abs(p.x),z=p.z,y=p.y;
  float warp=.041*(noise2(p.xz*3.147-p.y*1.92)-.5);
  vec2 chart=vec2(x+.119*z,z+.57*y);
  float tone=noise2(p.xz*1.929+p.y*.728);
  float print0=.142*(tone-.5)+.169*(noise2(p.xz*6.121+p.y*5.2)-.5)+.103*(pores-.5)+.021*(grain-.5);
  vec3 black=vec3(.0041,.0039,.0047)*(.917+.281*clouds+.314*grain);
  vec3 milk=vec3(.967,.882,.681)*(.901+.12*grain);
  if(surface==16){
   float theta=abs(UV.x)+warp;
   float centre=length(vec2(x/.562,(z-1.397+.127*x)/.532));
   float shoulder=length(vec2((theta-1.232)/.219,(z-.021+.211*(theta-1.32))/.374));
   float median=length(vec2((theta-.609)/.246,(z+.704-.521*(theta-.549))/.504));
   float rear=length(vec2((theta-.942)/.437,(z+2.598-.352*(theta-.956))/.461));
   float edge=min(min(centre,shoulder),min(median,rear))+print0;
   float dark=1.-smoothstep(.97,1.023,edge);
   float shade=1.-smoothstep(.877,1.239,edge);
   float red=.602+.182*sin(.913*z-.603*x)+.101*tone+.134*clouds;
   vec3 shell=mix(vec3(.527,.013,.0028),vec3(.873,.067,.0028),red);
   shell*=1.-.116*shade-.091*smoothstep(1.71,1.96,theta);
   float mark=abs(x-.543+.297*(1.71-z))-.323+1.163*(1.731-z);
   float ivory=1.-smoothstep(-.037,.018,mark+.391*print0);
   col=mix(mix(shell,black,dark),milk,ivory);
   float margin=smoothstep(1.798,1.863,theta);
   col=mix(col,vec3(.479,.028,.005),margin*.69);
   chart=vec2(2.4*theta,z+.131*x-.368*y);
  }else if(surface==17){
   // Pale angular anterior corners bow around the dark pronotal edge.
   float u=x-1.313-.059*(y-1.2)+warp;
   float y0=z-2.397+.237*(x-1.116)+.156*(y-1.46)+.041*sin(x*11.83)+warp;
   float corner=pow(abs(u)/.273,4.127)+pow(abs(y0)/.329,4.031);
   float wedge=1.-smoothstep(.817,1.231,corner+2.91*print0);
   wedge*=smoothstep(.871,1.127,y);
   col=mix(black,milk,wedge);
   chart=vec2(.884*x+.593*y,z-.348*y);
  }else{
   float macula=length(vec2((x-.424-.122*(y-1.167)+.389*warp)/.146,(y-1.224-.227*(x-.411))/.162));
   float fleck=(1.-smoothstep(.844,1.061,macula+print0*1.391))*smoothstep(3.259,3.411,z);
   col=mix(black*1.392,milk,fleck);
   chart=vec2(x,y-.391*z);
  }
  // Minute punctures and waxy abrasion disrupt the reflected panorama.
  vec2 coords=chart*vec2(11.9,12.631)+vec2(.927*tone,.844*clouds);
  vec2 dot0=cell(coords);
  float j=hash12(floor(3.17*(coords-dot0)+.017));
  float pit=(1.-smoothstep(.0,.094+.144*j,length(dot0)))*micro;
  float strain=noise2(chart*vec2(51.218,7.931));
  float cut=pow(max(.0,sin(chart.x*129.1+3.377*noise2(chart*1.286)+.113*grain)),49.);
  float wear=.531*micro*cut*smoothstep(.52,.793,strain);
  col*=.861+.092*grain+.104*pores+.071*tone-.302*pit;
  n=relief(VERTEX,n,chart,vec2(grain-.5,pores-.5)*.092*micro-.983*dot0*pit+vec2(.061*wear,.016*wear));
  r=normalize(mat3(INV_VIEW_MATRIX)*reflect(-e,n));
  float fres=pow(max(.0,1.-cosi),3.16);
  float window=pow(max(.0,dot(r,normalize(light_dir))),189.);
  float enamel=surface==16?1.:.833;
  emission+=(.034+.128*fres)*sky(r,4.047+pores*.82)*enamel;
  emission+=window*vec3(.299,.287,.271)*enamel;
  float patch=noise2(chart*4.73+clouds*.133);
  rough=.198+.047*grain+.049*patch+.129*pit+.083*wear+.039*(1.-enamel);
  spec=.47;
 }else if(surface==16||surface==17){
  // The deep black spots of the two short forewings. Slightly different
  // cuticle at each boundary, down to the rows of minute indentations.
  float x=abs(p.x);
  float z=p.z;
  float noise_field=.091*(noise2(p.xz*4.116)-.5)+ .049*(noise2(p.xz*21.73)-.5);
  float dark=.0;
  if(surface==16){
   vec2 spot=vec2(x-1.153,z+.827);
   spot.x+=.153*spot.y+.027*sin(spot.y*5.844)+.021*cos(6.179*spot.x);
   float blot=length(spot/vec2(.548,.658));
   vec2 pip=vec2(x-1.341,z-.878);
   pip.x-=.397*pip.y;
   float small=length(pip/vec2(.151,.29));
   float patch=1.-smoothstep(.891,1.036,blot+2.011*noise_field);
   float minor=1.-smoothstep(.841,1.124,small+3.06*noise_field);
   float band=-z-2.283-.33*sin(x*1.573)+.158*cos(x*3.481);
   float rear=smoothstep(-.037,.043,band+noise_field);
   dark=max(max(patch,minor),rear);
  }else{
   float centre=abs(z-3.032-.112*abs(p.x));
   float form=length(vec2(pow(x/(1.102+.123*cos(5.12*z)),3.6),pow(centre/.661,3.5)));
   float notch=1.027*exp(-6.31*x*x)*(1.-smoothstep(2.251,2.789,z));
   dark=1.-smoothstep(.61,.978,form+notch+noise_field*4.7);
   dark=max(dark,1.-smoothstep(2.06,2.133,p.y));
   dark=max(dark,1.-smoothstep(.644,1.,length(vec2(x/.774,(z-3.512)/.282))));
  }
  float shine=noise2(xz*15.311);
  vec2 indent=cell(p.xz*vec2(8.92,9.441)+vec2(.693*clouds,.346*pores));
  float pits=(1.-smoothstep(.012,.153,length(indent)))*micro;
  vec3 shell=mix(vec3(.498,.025,.004),vec3(.764,.056,.005),.382+.161*sin(z*3.217)+.43*clouds);
  col=mix(shell,vec3(.0078,.0061,.0091),dark);
  col*=(.738+.237*grain+.162*shine+.082*pores)*(1.-.393*pits);
  n=relief(VERTEX,n,p.xz,(vec2(.118*(grain-.5),.136*(shine-.5))-.478*indent*sqrt(pits))*micro);
  spec=.412;rough=.283+.137*pores+.084*pits+.103*dark;
 }else if(surface==19){
  // The cuticle of Cetonia reflects a narrow spectral band. It shifts
  // toward shorter wavelengths at glancing angles and varies over the
  // shoulders. A broken ivory macula is little affected by this shift.
  bool copper=col.r>col.g*2.7;
  bool plate=p.z<2.527&&p.y>4.11;
  vec3 wall=abs(rest_n);
  vec2 chart=(wall.y>wall.z && wall.y>wall.x)?p.xz:(wall.z>wall.x?p.xy:p.zy);
  float etch=noise2(26.77*chart+.33*clouds);
  vec2 coords=chart*vec2(5.613,6.863)+
     vec2(.933*noise2(chart*3.743),.847*noise2(chart*4.116+.214))+
     (plate?.531:.036)*sin(chart.yx*3.721);
  vec2 dot0=cell(coords);
  float patch=hash12(floor((coords-dot0)*5.+.2171));
  float radius=.089+.201*patch;
  float indent=smoothstep(radius+.121,radius+.223,length(dot0));
  float aperture=1.-smoothstep(.043,.154,ds);
  float pit=(1.-smoothstep(.014,radius,length(dot0)))*aperture;
  float rim=(1.-indent)*aperture;
  float strain=noise2(chart*vec2(21.3,1.982));
  vec2 scoops=-dot0*(1.131*pit+.533*rim-.294*(1.-pit)*rim);
  vec2 wash=vec2(etch-.5,clouds-.5)*.212+vec2(pores-.5,grain-.5)*.179*micro;
  n=relief(VERTEX,n,chart,wash+scoops*1.77+vec2((strain-.5)*.051,.0));
  r=normalize(mat3(INV_VIEW_MATRIX)*reflect(-e,n));
  float mu=clamp(dot(n,e),.0,1.);
  float side=abs(p.x);
  float bright=.301*clouds+.149*pores+.127*grain;
  float lobes=.822+.21*sin(.841*p.z+.231*p.x)+.29*noise2(chart*1.336);
  float grade=.406+.611*pow(mu,2.1)+.092*lobes+.111*(strain-.5)+.086*bright;
  grade-=.121*smoothstep(1.047,3.54,side)-.043*cos(.979*p.z-.61);
  if(link==6)grade-=.104;
  vec3 teal=vec3(.011,.074,.04);
  vec3 bronze=vec3(.417,.132,.029);
  vec3 olive=mix(vec3(.019,.171,.011),vec3(.129,.166,.007),smoothstep(.673,.941,grade));
  vec3 alloy=mix(teal,olive,smoothstep(.316,.694,grade));
  alloy=mix(alloy,bronze,smoothstep(.873,1.193,grade));
  if(copper)alloy=mix(vec3(.045,.017,.041),vec3(.293,.061,.031),smoothstep(.217,.947,mu));
  float dust=.0;
  if(plate){
   float variance=(clouds-.5)*.201+.159*(pores-.5)+.066*(grain-.5);
   float wiggle=.123*sin(6.513*p.x+.13)+.061*sin(12.741*p.x);
   float z=p.z+wiggle+variance;
   float x=side+.096*(pores-.5)+.059*(clouds-.5);
   float big=abs(z+5.661-.247*side+.229*sin(.14+3.51*x));
   big+=max(0.,max(1.614-x,x-3.98))*.724;
   float end=abs(z+7.13-.116*side-.117*cos(6.61*x+.91));
   end+=max(0.,max(.693-x,x-2.03))*.93;
   float near0=abs(z+2.013+.131*side-.077*sin(4.38*x));
   near0+=max(.0,max(2.34-x,x-3.43))*.414;
   float trail=abs(z+3.41-.134*side+.121*sin(4.87*x));
   trail+=max(.0,max(.924-x,x-1.42))*.667;
   float mark=min(big-.091,min(end-.037,min(trail+.002,near0-.014)));
   if(p.x<.0)mark=min(mark,length(vec2((x-2.03)*.938,z+4.46)*vec2(1.367,.74))-.27);
   float wear=.111*noise2(chart*27.13)+.041*grain;
   dust=(1.-smoothstep(.041,.164,mark+wear))*smoothstep(.219,.489,etch+.414*clouds);
  }
  spec=.483;
  rough=.177+.076*grain+.051*(etch-.5)+.107*pit+.254*dust;
  metal=.77*(1.-dust);
  col=alloy*(.498+bright+.211*lobes)*(1.-.713*pit);
  col=mix(col,vec3(.628,.59,.489)*(.714+.441*etch),dust);
  vec3 canopy=sky(r,3.424+grain*1.56);
  float glint=pow(max(0.,dot(r,normalize(light_dir))),117.);
  vec3 paint=sqrt(max(col,vec3(.0)));
  emission+=(paint*(canopy*.407+.027)+col*(.143+4.291*glint))*(1.-.693*pit)*(1.-dust);
 }else if(surface==18){
  // Dark, pebbled head and pronotum. The worn chestnut cuticle on the
  // elytra and the jaws has shallower pits and smoother reflexes.
  bool jaw=(link==12||link==-12);
  float lacquer=jaw?.774:1.-smoothstep(-5.621,-3.324,p.z);
  vec3 wall=abs(rest_n);
  vec2 chart=(wall.y>wall.z && wall.y>wall.x)?p.xz:(wall.z>wall.x?p.xy:p.zy);
  float etch=noise2(3.2*p.xy+.737*p.z);
  float cast=noise2(31.*chart+vec2(2.612*etch,1.836*clouds));
  vec2 pores_uv=chart*vec2(11.917,12.611)+vec2(.613*clouds,.813*noise2(chart*9.137));
  vec2 dimple=cell(pores_uv);
  float chip=hash12(floor((pores_uv-dimple)*4.+.31));
  float width=(.103+.28*chip)*(1.-.271*lacquer);
  float pit=1.-smoothstep(.0,width+.087,length(dimple));
  float step0=1.-smoothstep(.031,.143,ds);
  float rind=noise2(17.113*chart+.016*grain);
  float grainy=noise2(47.417*chart+vec2(.382*rind,.611*pores));
  float skuff=sin(16.416*p.x+.268*p.z+8.331*noise2(vec2(p.x*7.223,p.z*1.939)));
  float abrasion=pow(max(.0,skuff),17.)*smoothstep(.472,.691,rind)*micro;
  vec2 relief0=vec2(rind-.5,cast-.5)*.217+
      vec2(cast-.5,etch-.5)*.121+
      vec2(grainy-.5,grain-.5)*.213*micro-dimple*(2.18*pit+.032)*step0;
  n=relief(VERTEX,n,chart,relief0*(1.-.614*lacquer));
  col*=vec3(1.08,1.02,1.012)*(.607+.18*pores+.314*rind+.138*grain+.144*etch+.136*cast+
     .347*abrasion-.473*pit*step0);
  spec=.418+.067*lacquer;
  rough=.429-.122*lacquer+.071*(clouds-.5)+.113*(rind-.5)+.136*pit*step0;
  vec3 refl=sky(normalize(mat3(INV_VIEW_MATRIX)*reflect(-e,n)),5.33+.786*rough);
  emission+=refl*(.0098+.004*lacquer+.071*pow(max(0.,1.-cosi),2.77))*(.81+.37*rind);
 }else if(surface==14){
  // Vespa. The plate contours and the relief field are independent of
  // the source illumination. Suppress the recorded antenna silhouettes.
  vec3 skin=texture(tissue_map,UV).rgb;
  vec3 blur=textureLod(tissue_map,UV,5.183).rgb;
  float lum=dot(skin,vec3(.28,.612,.108));
  float local=dot(blur,vec3(.28,.612,.108));
  float q=clamp((lum+.017)/(local+.017),.313,1.738);
  float glare=smoothstep(.082,.417,min(skin.g,skin.b));
  skin=mix(skin,blur,glare*.976);
  float edge=abs(UV.x-.5341);
  float occlusion=1.-smoothstep(.007,.036,abs(UV.y-.489+.819*edge-.127*edge*edge));
  occlusion*=smoothstep(.024,.043,edge)*(1.-smoothstep(.095,.215,edge));
  float cut=1.-smoothstep(.124,.192,edge);
  float fade=smoothstep(5.831,6.977,p.z)*(1.-occlusion*.917)*cut;
  vec3 pigment=mix(blur,skin,.49)*vec3(.897,.719,.454);
  float deep=noise2(p.xy*7.143+.063*pores);
  col=mix(col*(.694+.382*clouds+.119*grain),pigment*pow(q,.579),fade*.932);
  col*=vec3(.893,.914,.813)*(.728+.213*pores+.133*grain+.079*noise2(p.xy*7.73));
  vec2 slope=vec2(.117*(pores-.5)+.163*(deep-.5),.091*(grain-.5)+.092*(clouds-.5));
  n=relief(VERTEX,n,UV,slope*micro+vec2(dFdx(q),dFdy(q))*.091*fade);
  spec=.374;rough=.374+.158*pores+.047*grain;
 }else if(surface==15){
  float puncture=noise2(xz*13.61+.139*clouds);
  float pit=smoothstep(.703,.921,puncture);
  float brush=noise2(vec2(p.x*54.1+p.y*28.31,p.z*13.19));
  vec2 slope=vec2(.108*(pores-.5)+.064*(brush-.5),.142*(grain-.5)+.089*(clouds-.5));
  n=relief(VERTEX,n,xz,slope*micro+vec2(dFdx(puncture),dFdy(puncture))*.344*micro);
  r=normalize(mat3(INV_VIEW_MATRIX)*reflect(-e,n));
  col*=vec3(.861,.891,.947)*(.69+.314*brush+.115*clouds+.153*pores)*(1.-.674*pit);
  rough=.273+.127*grain+.131*pit;
  spec=.381;
  emission+=(.016+.026*pow(1.-cosi,2.1))*sky(r,4.637)*(1.-.737*pit);
 }else if(surface==8){
  // UV projection of the facial lobes; retain only the pigmentation, with
  // new light and relief from this actual three-dimensional surface.
  vec3 skin=texture(tissue_map,UV).rgb;
  vec3 flat_colour=textureLod(tissue_map,UV,3.98).rgb;
  float lum=dot(skin,vec3(.39,.518,.092));
  float local=dot(flat_colour,vec3(.39,.518,.092));
  float k=clamp((lum+.017)/(local+.017),.28,1.591);
  float glare=smoothstep(.183,.584,lum)*smoothstep(.067,.162,min(skin.b,skin.g));
  skin=mix(skin,flat_colour,glare*.963);
  vec3 tissue=mix(skin,flat_colour,.312)*vec3(.833,.737,.611);
  float fade=smoothstep(5.583,6.311,p.z);
  col=mix(col*.634,tissue*pow(k,.659),fade*.861);
  col*=.638+.331*clouds+.237*pores+.211*grain;
  vec2 slope=vec2(.132*(pores-.5)+.043*(grain-.5),.124*(grain-.5)+.052*(clouds-.5));
  n=relief(VERTEX,n,UV,slope*micro);
  spec=.339;rough=.336+.083*pores+.088*grain;
 }else if(surface==9){
  vec3 skin=texture(pigment_map,UV).rgb;
  vec3 diffuse=textureLod(pigment_map,UV,3.81).rgb;
  float glare=smoothstep(.171,.389,min(skin.g,skin.b));
  skin=mix(skin,diffuse,glare*.921);
  float span=smoothstep(.171,.714,abs(p.x));
  col=mix(col*.752,skin*vec3(.728,.67,.637),span*.856);
  col*=.671+.269*pores+.273*clouds+.146*grain;
  n=relief(VERTEX,n,UV,vec2(.149*(pores-.5),.156*(grain-.5))*micro);
  spec=.382;rough=.336+.116*grain;
 }else if(surface==6 && species==8){
  float frag=noise2(vec2(p.z*31.63,p.y*38.69)+p.x*.721);
  float tissue=noise2(vec2(p.z*2.661+p.x*.412,p.y*4.116+p.x*2.261));
  float inner=1.-smoothstep(.066,.737,cosi);
  n=relief(VERTEX,n,p.zy,vec2((frag-.5)*.23,(clouds-.5)*.267)*micro+vec2(tissue-.5,pores-.5)*.149);
  col*=vec3(.829,1.07,1.113)*(.703+.143*tissue+.241*clouds+.24*frag+.09*inner);
  rough=.189+.102*pores+.045*clouds;
  thickness=.167;
  spec=.47;
  emission+=(.047+.427*inner)*sky(r,4.1)*sqrt(max(col,vec3(.023)));
 }else if(surface==6){
  // The cuticle reflects a narrow hue at head-on viewing angles. At
  // grazing angles the hue shifts and the sharp image of the sky returns.
  float ridge=noise2(vec2(p.z*17.9+p.y*8.46,p.x*57.4+p.y*49.87));
  float pits=smoothstep(.769,.937,noise2(xz*29.31+.247*clouds));
  vec2 slope=vec2(.129*(pores-.5)+.041*(ridge-.5),.107*(grain-.5)+.058*(clouds-.5));
  n=relief(VERTEX,n,xz,slope*micro);
  r=normalize(mat3(INV_VIEW_MATRIX)*reflect(-e,n));
  float shifted=cosi+.143*(clouds-.5)+.074*(grain-.5);
  float iridescence=smoothstep(.17,.966,shifted);
  if(species==10){
   col*=mix(vec3(.743,.727,1.342),vec3(.656,1.197,.922),iridescence);
   col*=.636+.241*ridge+.121*grain+.236*clouds;
   metal=.671;
   float lobe=pow(max(.0,dot(r,normalize(light_dir))),131.);
   emission+=(col*(.106+4.39*lobe)+sky(r,3.8)*sqrt(col)*(.183+.218*iridescence))*(1.-pits*.839);
  }
  spec=.483;rough=.192+.116*grain+.134*pits;
  col*=1.-.649*pits;
 }else if(surface==10){
  // Photographed cranial sutures are pigments of the frontoclypeal
  // cuticle. Suppress the illumination of the studio voucher and renew
  // its detail with a tangent-space microrelief under the current sun.
  vec3 skin=texture(tissue_map,UV).rgb;
  vec3 blur=textureLod(tissue_map,UV,6.32).rgb;
  float lum=dot(skin,vec3(.32,.578,.102));
  float local=dot(blur,vec3(.32,.578,.102));
  float k=clamp((lum+.028)/(local+.028),.361,1.68);
  float tissue=mix(.079,.419,smoothstep(.017,.541,local));
  float border=abs(UV.x-.516);
  float fade=(1.-smoothstep(.249,.358,border))*(1.-smoothstep(.784,.936,UV.y));
  // The actual antennae and palps are meshes. Suppress their source shadows.
  vec2 lip=vec2(border-.156,UV.y-.651);
  float ray=UV.x>.516?abs(UV.y-.562-.49*(UV.x-.633)):abs(border-.083-.691*(UV.y-.556));
  float darken=smoothstep(.096,.163,border)*(1.-smoothstep(.036,.104,ray));
  fade*=1.-darken;
  col*=1.-.384*darken;
  vec3 dry=mix(vec3(.451,.629,.173),vec3(.846,1.221,.381),smoothstep(.007,.154,lum));
  vec3 pigment=dry*tissue*pow(k,1.16);
  col=mix(col*(.786+.283*clouds+.092*pores),pigment,fade*.884);
  vec2 d=vec2(dFdx(k),dFdy(k));
  n=relief(VERTEX,n,UV,vec2(.124*(pores-.5),.074*(grain-.5))+d*.109*fade);
  spec=.345;rough=.374+.167*grain;thickness=.067;
 }else if(surface>=20){
  // Ribbed stems, petal striations, veins and the individual pollen sacs.
  float rib=sin(UV.x*56.549+.73*pores);
  if(surface==20){
   col*=.871+.064*rib+.157*clouds+.083*pores;
   rough=.57;spec=.203;thickness=.109;
  }else if(surface==21){
   float stripes=noise2(vec2(UV.x*63.1,UV.y*5.31));
   col*=.771+.156*stripes+.091*grain+.093*clouds;
   n=relief(VERTEX,n,UV,vec2((stripes-.5)*.132,(grain-.5)*.098)*micro);
   rough=.557;spec=.233;thickness=.172;
  }else if(surface==22){
   col*=.714+.256*pores+.132*grain;
   rough=.743;spec=.17;thickness=.076;
  }else if(surface==27){
   vec3 base=texture(bark_map,UV).rgb;
   vec2 norm=texture(bark_normal,UV).rg*2.-1.;
   n=relief(VERTEX,n,UV,norm*1.831+vec2(grain-.5,pores-.5)*.167*micro);
   col*=base*vec3(1.09,1.043,.992)*(.823+.211*clouds+.103*pores);
   rough=.712+.13*grain;spec=.173;
  }else if(surface==28){
   float age=length(UV)+.016*noise2(UV*8.15);
   float dark=smoothstep(.86,.917,age);
   float zone=sin(146.1*age+.527*clouds+1.14*pores);
   float groove=pow(max(0.,zone),5.);
   col*=.621+.218*clouds+.086*pores-.211*groove+.115*grain;
   col=mix(col,col*vec3(.331,.213,.174),dark);
   rough=.753;spec=.172;
  }else if(surface==29){
   col*=.758+.316*pores+.128*grain+.091*clouds;
   n=relief(VERTEX,n,xz,vec2(pores-.5,clouds-.5)*.422*micro);
   rough=.83;spec=.123;thickness=.076;
  }else if(surface==26){
   float leaf_pore=noise2(xz*4.112);
   float q=abs(UV.x);
   float mid=1.-smoothstep(.009,.036,q);
   float pulp=sin((UV.y*149.223-18.183*q)+2.4*leaf_pore+.71*grain);
   float trace=pow(max(0.,pulp),9.);
   vec2 net=cell(xz*4.68+vec2(clouds,.563*leaf_pore));
   float ridge=1.-smoothstep(.457,.493,length(net));
   float stipple=smoothstep(.821,.939,noise2(xz*1.816+.371*grain));
   vec2 tilt=vec2(.082*(grain-.5)+.051*ridge,.079*(pores-.5)+trace*.053);
   n=relief(VERTEX,n,xz,tilt*micro);
   col*=.841+.117*trace+.057*ridge+.064*grain+.091*leaf_pore+.317*mid;
   col=mix(col,vec3(.207,.109,.024),stipple*.437);
   thickness=.137;rough=.546+.121*pores;spec=.26;
  }else if(surface==23){
   float shaft=abs(UV.x);
   float mid=1.-smoothstep(.0,.047,shaft);
   float crease=sin(77.*UV.y-9.4*shaft-1.11*clouds);
   float veins=pow(max(0.,crease),14.);
   col*=.861+.223*mid+.152*veins+.17*clouds+.099*pores;
   n=relief(VERTEX,n,UV,vec2(.081*(grain-.5),veins*.092+.092*(pores-.5))*micro);
   spec=.346;rough=.492;thickness=.181;
  }else{
   col*=.882+.226*pores+.054*rib;
   spec=.191;rough=.721;thickness=.09;
  }
 }
 if(any(isnan(n))||any(isinf(n))||any(isnan(col))||any(isinf(col))||
    any(isinf(emission))||any(isnan(emission))||isnan(ao)||isnan(rough))discard;
 col=clamp(col,vec3(.0),vec3(1.8));
 emission=clamp(emission,vec3(.0),vec3(3.));
 NORMAL=n;
 ROUGHNESS=clamp(rough,.14,1.);
 SPECULAR=spec*(.451+.549*ao);
 METALLIC=metal;
 AO=.18+.82*ao;
 AO_LIGHT_AFFECT=.307;
 ALBEDO=col*(.197+.803*ao);
 EMISSION=(emission*(.511+.489*ao)+col*thickness*.63*ao)*sun_filter;
}
