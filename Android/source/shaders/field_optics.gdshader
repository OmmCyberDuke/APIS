shader_type spatial;
// Resolve the unfocused meadow behind transparent wing membranes. The
// geometry and pigment of the wings remain in the scene's transparent pass.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
uniform sampler2D opaque_image : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 depth_limits = vec4(.8,.5,1.14,.6);
uniform float blur_size = .012;
void vertex(){
 POSITION=vec4(VERTEX.xy,1.,1.);
}
void fragment(){
 highp vec2 uv=SCREEN_UV;
 highp float z=textureLod(scene_depth,uv,0.).x;
 highp vec4 pos=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,z,1.);
 highp float d=-pos.z/max(pos.w,.000001);
 highp float coc=clamp(max((depth_limits.x-d)/max(.001,depth_limits.y),(d-depth_limits.z)/max(.001,depth_limits.w)),0.,1.);
 highp float rad=clamp(coc*VIEWPORT_SIZE.y*blur_size,0.,26.);
 highp float level=max(0.,log2(max(rad,.5))-.98);
 highp vec2 xy=rad/VIEWPORT_SIZE;
 highp vec2 diag=xy*vec2(.5,.8660254);
 highp vec2 dx=vec2(xy.x,0.);
 highp vec2 a=diag;
 highp vec2 b=vec2(-diag.x,diag.y);
 highp vec3 c=textureLod(opaque_image,uv,level).rgb*1.35;
 c+=textureLod(opaque_image,uv+dx,level).rgb+textureLod(opaque_image,uv-dx,level).rgb;
 c+=textureLod(opaque_image,uv+a,level).rgb+textureLod(opaque_image,uv-a,level).rgb;
 c+=textureLod(opaque_image,uv+b,level).rgb+textureLod(opaque_image,uv-b,level).rgb;
 ALBEDO=max(vec3(.0),c*(1./7.35));
 ALPHA=smoothstep(.04,1.33,rad);
}
