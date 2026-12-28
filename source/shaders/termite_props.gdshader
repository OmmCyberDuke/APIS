shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"

// One material for the folds, asexual nodules, chorions and dry litter.
// Local coordinates make microscopic features follow a carried clipping.
varying flat int family;
varying vec3 cm;
varying float seed;

void vertex() {
	family = int(UV2.x + .5);
	cm = VERTEX;
	seed = UV2.y;
}

vec4 granules(vec4 i) {
	vec4 p = fract(i * .1031);
	p *= p + 33.33;
	return fract(p*(p+p));
}

float sample_field(vec3 xyz) {
	vec3 i = floor(xyz), f = fract(xyz);
	f = f*f*(3.0 - 2.0*f);
	float base = dot(i, vec3(1.,57.,137.));
	vec4 lo = vec4(base)+vec4(0.,1.,57.,58.);
	vec4 row = mix(granules(lo), granules(lo+137.), f.z);
	vec2 edge = mix(row.xy, row.zw, f.y);
	return mix(edge.x, edge.y, f.x);
}

// Perturb the visible surface using screen differentials of a height in cm.
// Keep the slope bounded at grazing angles and for subpixel geometry.
vec3 creases(vec3 n, vec3 pos, float h) {
	vec3 a = dFdx(pos), b = dFdy(pos);
	vec3 r = cross(b,n), s = cross(n,a);
	float det = dot(a,r);
	vec3 grad = (dFdx(h)*r + dFdy(h)*s) * sign(det) / max(abs(det),1e-10);
	return normalize(n - grad*inversesqrt(1.+dot(grad,grad)*.85));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 c = linear_rgb(COLOR.rgb);
	float occlusion = COLOR.a;
	float grain = length(fwidth(cm));
	float s = .35;
	float r = .69;
	float rim = .0;
	vec3 scatter = vec3(.0);
	float height = .0;
	float fresnel = pow(1.-clamp(dot(n,VIEW),0.,1.),2.);
	if (family == 0) {
		// Dark fresh folds, pale patches of fungal growth, and cereal fibres
		// breaking through the old material. A damp granular cut surface.
		float broad = sample_field(cm*4.74);
		float pulp = sample_field(cm*17.2 + broad*.67);
		float clump = sample_field(cm*36.5 + pulp*.39);
		float narrow = 1.-smoothstep(.004,.024,grain);
		float grit = mix(.5, sample_field(cm*95. + .24*clump),narrow);
		float dust = mix(.5, sample_field(cm*211. + grit*.57),1.-smoothstep(.001,.009,grain));
		float fibres = sample_field(cm*vec3(34.,178.,47.) + vec3(3.1,-.28,7.36)*pulp);
		float mycelium = smoothstep(.60,.87,broad*.47 + pulp*.29 + clump*.24 + (grit-.5)*.24);
		float holes = smoothstep(.31,.67,(1.-grit)*(1.-clump));
		float straw = smoothstep(.67,.89,fibres)*smoothstep(.40,.66,broad)*narrow;
		c *= (.95+.34*(broad-.5)+.57*(pulp-.5)+.69*(clump-.5)+.7*(grit-.5)+.63*(dust-.5));
		c = mix(c,vec3(.69,.61,.475),mycelium*.77*occlusion);
		c = mix(c,vec3(.607,.41,.202),straw*.52*occlusion);
		c *= 1.-.52*holes;
		height = .0108*pulp + .0061*clump + .0034*grit + .0013*dust + .00074*straw;
		r = .63+.19*mycelium+.12*dust;
		s = .25+.16*clump;
		rim = .025*mycelium;
	} else if (family == 1) {
		float pearl = sample_field(cm*89.+seed);
		float speck = sample_field(cm*251.+seed);
		c *= .93+.205*(pearl-.5)+.215*(speck-.5);
		height = .00168*pearl+.00081*speck;
		r = .58+.19*pearl;
		s = .29;
		rim = .067;
		scatter = c*vec3(.237,.212,.167);
	} else if (family == 2) {
		// A soft, pale body seen through a glossy, slightly uneven chorion.
		float spot = sample_field(cm*47. + seed*3.);
		float veil = sample_field(cm*129.);
		float end = smoothstep(.37,.96,abs(UV.x));
		float yolk = (1.-end)*(.61+.45*spot)*(.6+.4*seed);
		float embryo = smoothstep(.47,.91,seed)*smoothstep(.2,.82,spot+.6*(veil-.5));
		c *= mix(vec3(1.,.996,.976),vec3(.9,.793,.672),yolk*.44);
		c *= mix(vec3(1.),vec3(.838,.754,.684),embryo);
		c *= .93+.12*veil;
		float age=smoothstep(.194,.846,seed);
		float pole=pow(max(0.,1.-abs(UV.x+.137)),2.73);
		float faint=sample_field(cm*722.+seed);
		float opaque=smoothstep(.43,.827,.527*veil+.473*spot+.226*age);
		float ocellus=abs(UV.x+.363-.077*seed)+abs(UV.y-.171)*.719;
		float core=age*(1.-smoothstep(.02,.414,ocellus))*(1.-.416*veil);
		c*=mix(vec3(1.046,1.071,1.109),vec3(.96,.826,.687),opaque*.718+pole*.241);
		c*=1.-.391*core;
		c*=.984+.059*(faint-.417);
		c += (.038*end+.067*fresnel)*occlusion;
		occlusion=mix(occlusion,occlusion*occlusion,.407);
		height = .00045*spot+.00011*veil;
		r = .222 + .098*veil + .071*seed + .043*opaque;
		s = .291+.057*spot;
		scatter = c*vec3(.513,.424,.328);
		rim = .045;
	} else {
		// Longitudinal veins, browned broken tips and detached fibres.
		float grainline = noise2(vec2(UV.x*18.+seed,UV.y*1.27));
		float faint = noise2(vec2(UV.x*54.+seed,UV.y*2.7));
		float broken = smoothstep(.71,.99,abs(UV.y))*(.4+.68*grainline);
		float crease = exp(-abs(UV.x)*17.);
		float stain=sample_field(cm*167.+.173*grainline);
		c *= (.921+.46*(grainline-.5)+.37*(faint-.5)+.171*crease+.216*(stain-.52));
		c *= mix(vec3(1.),vec3(.76,.584,.414),broken*.83);
		height = .00092*grainline+.00061*faint;
		r = .68+.134*grainline;
		s = .32;
		scatter = c*.49;
	}
	NORMAL = creases(n,VERTEX,height);
	ALBEDO = max(c,vec3(.0));
	AO = occlusion;
	AO_LIGHT_AFFECT = .58;
	BACKLIGHT = scatter;
	ROUGHNESS = r;
	SPECULAR = s;
	RIM = rim;
	RIM_TINT = .71;
}
