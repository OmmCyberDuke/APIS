shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
#include "res://shaders/omma_motion.gdshaderinc"

// Independent fragment path for mobile drivers. The full mesh, UV charts,
// pigmentation, pose, wing and foot motion are the same in both modes.
// No screen-space derivatives, accumulation, cutout or ray calculations.
void fragment(){
    highp vec3 n=apis_unit(NORMAL,vec3(0.,0.,1.));
    if(!FRONT_FACING)n=-n;
    highp vec2 st=apis_texel(UV);
    highp vec3 p=apis_paint(rest_p,vec3(.0))*10.;
    float mu=clamp(dot(n,VIEW),0.,1.);
    float edge=(1.-mu)*(1.-mu);
    float x=abs(p.x),y=p.y,z=p.z;
    vec3 base=clamp(apis_paint(tint,vec3(.18,.079,.031)),vec3(.0001),vec3(1.));
    vec3 c=base;
    float gloss=.39;
    float metal=.0;
    float sheen=.0;
    float occ=clamp(access,.18,1.);
    if(surface==0){
        c=texture(pigment_map,st).rgb;
        if(species==6){
            float warm=smoothstep(.114,.292,c.r-c.g);
            c=pow(max(c,vec3(.0001)),vec3(1.109,1.14,1.10))*mix(vec3(.47,.55,.72),vec3(1.028,.617,.469),warm);
            gloss=.307;
        }else if(species==3){
            c=pow(max(c,vec3(.001)),vec3(1.134,1.102,1.096))*vec3(.982,.978,.956);
            gloss=.59;
        }else if(species==7){
            c*=vec3(.81,1.01,.71);
        }
    }else if(surface==2 || surface==5){
        if(species==3 || species==15)c=mix(vec3(.215,.088,.028),vec3(.046,.016,.009),mu);
        else if(species==7 || species==8)c=mix(vec3(.271,.302,.061),vec3(.064,.112,.017),mu);
        else if(species==9 || species==10)c=mix(base,vec3(.027,.056,.046),mu*.58);
        else c=mix(c,vec3(.016,.01,.006),mu*.45);
        gloss=.176;
        sheen=.029+.142*edge;
    }else if(surface==4){
        c*=.81+.24*clamp(st.y,.0,1.);
        gloss=.62;
        sheen=.027*edge;
    }else if(surface==11 || surface==12 || surface==13){
        bool dorsal=surface!=12;
        if(dorsal)c=texture(pigment_map,st).rgb;
        else c=texture(ventral_map,st).rgb;
        float amber=smoothstep(.091,.361,c.r-c.b);
        if(species==0)c*=vec3(1.03,1.,.817);
        else if(species==1 && dorsal)c*=mix(vec3(.938,.881,1.11),vec3(1.36,.611,.688),amber);
        else if(species==15 && dorsal)c*=mix(vec3(.651,.617,.644),vec3(1.31,.469,.34),amber);
        else if(species==2 && dorsal)c*=mix(vec3(1.),vec3(.74,1.23,2.38),smoothstep(.0,.11,c.b-c.g));
        gloss=.57;
        sheen=.061*edge;
    }else if(surface==19){
        // The rose chafer's green shifts toward bronze on the shoulder.
        bool copper=base.r>base.g*2.7;
        float tilt=mu*mu-.11*smoothstep(1.047,3.54,x)+.046*cos(.81*z);
        c=mix(vec3(.011,.074,.04),vec3(.032,.148,.014),smoothstep(.05,.4,tilt));
        c=mix(c,vec3(.328,.121,.023),smoothstep(.686,1.04,tilt));
        if(copper)c=mix(vec3(.045,.017,.041),vec3(.293,.061,.031),mu);
        if(z<2.527 && y>4.11){
            float dash=abs(z+5.661-.247*x+.229*sin(.14+3.51*x))+.73*max(0.,max(1.613-x,x-3.98));
            c=mix(c,vec3(.571,.534,.417),1.-smoothstep(.10,.179,dash));
        }
        gloss=.218; metal=.426; sheen=.019+.062*edge;
    }else if(species==14 && (surface==16 || surface==17 || surface==10)){
        vec3 black=vec3(.0051,.0042,.0048);
        vec3 ivory=vec3(.931,.838,.672);
        if(surface==16){
            float theta=abs(st.x);
            float front=length(vec2(x/.562,(z-1.397+.127*x)/.532));
            float shoulder=length(vec2((theta-1.232)/.219,(z-.021+.211*(theta-1.32))/.374));
            float middle=length(vec2((theta-.609)/.246,(z+.704-.521*(theta-.549))/.504));
            float rear=length(vec2((theta-.942)/.437,(z+2.598-.352*(theta-.956))/.461));
            float mark=min(min(front,shoulder),min(middle,rear));
            c=mix(black,vec3(.749,.033,.004),smoothstep(.95,1.038,mark));
        }else if(surface==17){
            float corner=length(vec2((x-1.313-.059*(y-1.2))/.301,(z-2.397+.237*(x-1.116)+.156*(y-1.46))/.348));
            c=mix(black,ivory,(1.-smoothstep(.94,1.07,corner))*smoothstep(.871,1.127,y));
        }else{
            float fleck=length(vec2((x-.424-.122*(y-1.167))/.146,(y-1.224-.227*(x-.411))/.162));
            c=mix(black,ivory,(1.-smoothstep(.91,1.1,fleck))*smoothstep(3.259,3.411,z));
        }
        gloss=.216; sheen=.073*edge;
    }else if(species==12 && (surface==16 || surface==17)){
        float spot=length(vec2((x-1.153+.15*(z+.827))/.548,(z+.827)/.658));
        float pip=length(vec2((x-1.341-.397*(z-.878))/.151,(z-.878)/.29));
        float dark=max(1.-smoothstep(.94,1.08,min(spot,pip)),1.-smoothstep(-2.39,-2.27,z+.33*sin(1.573*x)));
        if(surface==17)dark=1.-smoothstep(.82,1.11,length(vec2(x/1.125,(z-3.032-.112*x)/.672)));
        c=mix(vec3(.657,.042,.006),vec3(.011,.006,.003),dark);
    }else if(surface==27){
        c*=texture(bark_map,st).rgb*vec3(1.077,1.,.94);
        gloss=.69;
    }else if(surface>=20){
        gloss=.649;
        c*=.933+.061*sin(53.41*st.x+12.404*st.y);
    }
    NORMAL=n;
    ROUGHNESS=gloss;
    SPECULAR=.37;
    METALLIC=metal;
    ALBEDO=clamp(apis_paint(c,base),vec3(.0),vec3(1.27))*(.21+.79*occ);
    EMISSION=(vec3(.661,.792,.983)*sheen+ALBEDO*(surface>=20?.134:.058))*sun_filter;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    ALBEDO=apis_shadow_colour(ALBEDO,.195);
    EMISSION=apis_shadow_colour(EMISSION,.168);
#endif
}
