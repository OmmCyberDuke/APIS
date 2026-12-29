shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Both maps come from tools/nest_earth.py. RGB pigment is sRGB.
// The companion RGBA map is linear: negative XY height gradient, roughness, height.
uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float outer = 0.0;
uniform float brightness : hint_range(0.0, 3.0) = 1.0;
uniform float strength : hint_range(0.0, 2.0) = 1.0;
uniform float damp : hint_range(0.0, 1.0) = 0.6;
varying vec3 position_cm;
varying vec3 face;

void vertex() {
    position_cm = VERTEX;
    face = MODEL_NORMAL_MATRIX * NORMAL;
}

// Paired planes share a coordinate system, independent of the face sign.
// Perturb by the projected world-space gradient rather than a UV tangent frame.
vec3 slope(vec2 dx, vec2 dy, vec2 dz, vec3 w) {
    return vec3(dy.x*w.y + dz.x*w.z, dx.x*w.x + dz.y*w.z, dx.y*w.x + dy.y*w.y);
}

float iron(vec3 p) {
    vec3 i = floor(p);
    vec3 f = fract(p);
    f = f*f*(3.0-2.0*f);
    vec4 n = dot(i, vec3(.1031, .13787, .11369)) + vec4(0.0,.1031,.13787,.24097);
    // Eight corners, hashed without trigonometry.
    vec4 a = fract(n);
    vec4 b = fract(n+.11369);
    a *= a+33.33;
    b *= b+33.33;
    vec4 t = mix(fract(a*(a+a)), fract(b*(b+b)), f.z);
    vec2 h = mix(t.xy, t.zw, f.y);
    return mix(h.x,h.y,f.x);
}

void fragment() {
    vec3 n = normalize(face);
    float broad = iron(position_cm * vec3(0.58,1.31,0.65) + 32.2) - 0.5;
    float fine = iron(position_cm * vec3(2.07,3.98,2.52) + 1.4*broad) - 0.5;
    // The deformation tracks the same packed soil continuously around corners.
    vec3 p = position_cm * (1.0/3.0) + vec3(0.052,-0.047,0.069)*broad + vec3(-0.013,0.015,0.009)*fine;
    vec2 x = p.yz+vec2(.317,.128);
    vec2 y = p.xz+vec2(.072,.919);
    vec2 z = p.xy+vec2(.580,.424);
    vec4 rx = texture(relief_map, x);
    vec4 ry = texture(relief_map, y);
    vec4 rz = texture(relief_map, z);
    vec3 w = n*n;
    w *= w;
    w *= w;
    // Blend in height space to retain individual soil pellets at the seams.
    vec3 h = vec3(rx.a,ry.a,rz.a);
    w *= (h+0.12)*(h+0.12);
    w /= max(1e-5,w.x+w.y+w.z);
    vec3 pigment = texture(soil,x).rgb * w.x + texture(soil,y).rgb * w.y + texture(soil,z).rgb * w.z;
    vec3 grain = slope(rx.rg-.5,ry.rg-.5,rz.rg-.5,w)*2.65;
    float rough = dot(vec3(rx.b,ry.b,rz.b),w);
    float height = dot(h,w);

    // Finer particles break up specular highlights in close views. Use a second,
    // unrelated projection period, filtered to neutral slopes at a distance.
    vec3 micro = position_cm * 1.789 + vec3(.411,.327,.887);
    vec4 fx = texture(relief_map,micro.yz);
    vec4 fy = texture(relief_map,micro.xz);
    vec4 fz = texture(relief_map,micro.xy);
    grain += slope(fx.rg-.5,fy.rg-.5,fz.rg-.5,w)*.64;
    float dust = dot(vec3(fx.a,fy.a,fz.a),w)-.615;
    float moisture = damp*clamp(.68 - broad*.81 + .20*fine + (.62-height)*.88,0.0,1.0);
    float track = smoothstep(.62,.95,n.y);
    float contact = clamp(COLOR.r,0.0,1.0);
    vec3 tint = vec3(1.0) + vec3(.46,.29,.19)*broad + .18*fine + .63*dust;
    ALBEDO = pigment * tint * contact * brightness * (1.065-.25*moisture);
    if (outer > 0.001) {
        float baked = smoothstep(13.,42.,position_cm.y + max(0.,position_cm.z-26.)*.62);
        float iron_wash = iron(position_cm*vec3(.078,.106,.078)+.204*broad);
        float bloom = iron(position_cm * vec3(.24,.43,.27)+1.2*iron_wash);
        vec3 clay = mix(vec3(1.13,.91,.69),vec3(1.74,1.39,1.04),smoothstep(.19,.82,iron_wash*.73+bloom*.27));
        float vein=abs(iron_wash-.45);
        float crumb = mix(.78,1.0,smoothstep(.002,.026,vein));
        float pale = smoothstep(.47,.99,bloom)*smoothstep(.41,.89,n.y+.29*iron_wash);
        ALBEDO *= mix(vec3(1.), clay*(crumb+.22*pale)*(.68+.59*iron_wash+.17*height),baked);
        ALBEDO += vec3(.049,.036,.023)*pale*baked*contact;
    }
    ROUGHNESS = clamp(rough - .217*moisture - .037*track + .071*dust, .36, .99);
    SPECULAR = .274 + .205*moisture;
    vec3 tangent_gradient = grain - n*dot(n,grain);
    vec3 normal_world = normalize(n + tangent_gradient * strength * (1.0-.27*track));
    NORMAL = normalize(mat3(VIEW_MATRIX)*normal_world);
}

