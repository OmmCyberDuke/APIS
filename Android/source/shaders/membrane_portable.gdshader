shader_type spatial;
render_mode cull_disabled, depth_draw_never, diffuse_lambert, specular_schlick_ggx;
#include "res://shaders/membrane_motion.gdshaderinc"
void fragment(){
    vec3 n=apis_unit(NORMAL,vec3(0.,0.,1.));
    if(!FRONT_FACING)n=-n;
    vec2 st=clamp(apis_texel(UV),vec2(0.),vec2(1.));
    float face=clamp(dot(n,VIEW),0.,1.);
    float edge=(1.-face)*(1.-face);
    vec3 pigment=apis_paint(tint,vec3(.498,.431,.287))*.422;
    if(species==4)pigment=mix(vec3(.021,.017,.089),vec3(.093,.029,.153),face);
    if(species==10)pigment*=vec3(.57,1.21,1.86);
    if(species==11)pigment=vec3(.158,.068,.017);
    NORMAL=n;
    ROUGHNESS=.26;
    SPECULAR=.56;
    ALBEDO=pigment;
    EMISSION=vec3(.121,.189,.232)*(.083+.67*edge)*sun_filter;
    float base=(species==4 || species==10)?.54:(species==11?.34:.133);
    ALPHA=clamp(base+.247*edge+.08*(1.-st.y),.08,.91);
}
