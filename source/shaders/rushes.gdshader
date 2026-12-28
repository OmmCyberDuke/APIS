shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float apis_time;
#include "res://shaders/common.gdshaderinc"
varying vec3 tone;
varying flat int type_id;
varying float aged;
varying flat float seed;
uniform sampler2D broad : source_color,filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D broad_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_disable;
varying float contact;
uniform sampler2D blade: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D veins:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
#include "res://shaders/furrow.gdshaderinc"
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 root=MODEL_MATRIX[3].xyz;
	vec4 d=INSTANCE_CUSTOM;
	type_id=int(UV2.x+.5);
	float h=max(0.,p.y-root.y);
	float w1=sin(dot(root.xz,vec2(.024,.037))+apis_time*1.77);
	float w2=sin(dot(root.xz,vec2(-.011,.053))+apis_time*1.06);
	float w3=cos(d.x+apis_time*2.39+dot(p.xz,vec2(.021,.167)));
	float wind=w1+.71*w2+.214*w3;
	vec3 breeze=vec3(.39+.43*wind,-.066*abs(wind),.187*wind+.206*cos(apis_time*1.59+p.x*.041));
	vec3 offset=breeze*(h*h*.00158*d.w);
	offset+=deadwood(root,p+offset);
	offset+=wayside(root,p+offset);
	VERTEX+=transpose(mat3(MODEL_MATRIX))*offset/max(vec3(.002),vec3(dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz),dot(MODEL_MATRIX[1].xyz,MODEL_MATRIX[1].xyz),dot(MODEL_MATRIX[2].xyz,MODEL_MATRIX[2].xyz)));
	float patch=sin(dot(root.xz,vec2(.033,.014)))+.591*cos(dot(root.xz,vec2(.014,-.015)))+.32*sin(dot(p.xz,vec2(.164,.079)));
	float dry=smoothstep(.521,1.66,patch);
	vec3 pigment=COLOR.rgb*vec3(1.+d.z*.846,1.-d.z*.231,1.-d.z*.61);
	pigment=mix(pigment,vec3(.781,.682,.372),dry*smoothstep(4.,38.,h)*.559);
	contact=mix(.409,1.,smoothstep(.0,clamp(10.49*length(MODEL_MATRIX[1].xyz),1.,15.),h));
	contact*=.9+.08*patch;
	float soft=.861+.139*smoothstep(1.8,27.,h);
	tone=linear_rgb(pigment)*d.y*contact*soft;
	aged=UV2.y;
	seed=fract(d.x*.453323+d.z*4.4+aged*1.436);
}
void fragment(){
	vec3 c=clamp(tone,vec3(.0),vec3(1.39));
	vec3 n=normalize(NORMAL)*(FRONT_FACING?1.:-1.);
	float fine=1.-smoothstep(42.,163.,length(VERTEX));
	float back=.632;
	float sheen=.211;
	float rough=.714;
	float x=clamp(UV.x,0.,1.);
	float y=clamp(UV.y,0.,1.);
	if(type_id==0){
		float a=abs(x-.5);
		float core=1.-smoothstep(.016,.094,a);
		float vein=sin(x*46.+.7*sin(y*13.));
		c*=.907+.152*y+.112*core+.056*vein*fine;
		// Coordinates follow the interior of a single scanned blade.
		// Keeping the lookup clear of the black backing preserves its hue.
		if(fine>.0){
			float height=.857-.561*y;
			float center=.9316+.0017*sin(11.*height)-.0018*smoothstep(.71,.81,height);
			vec2 scan=vec2(center+(x-.5)*(.014+.013*sin(PI*y)),height);
			vec3 flake=texture(blade,scan).rgb;
			vec2 strand=texture(veins,scan).rg-.5;
			float surface=clamp(dot(flake,vec3(.997,2.139,.431)),.621,1.473);
			vec2 coord=vec2(x*19.+seed*4.72,y*179.);
			float fade=noise2(coord*vec2(.391,.096)+seed);
			float trace=noise2(coord+fade*.681);
			float mark=1.-smoothstep(.0,.158,abs(x-.5));
			float nick=smoothstep(.631,.943,fade*.56+trace*.44)*smoothstep(.331,.5,a);
			float light=mix(.894+trace*.213,surface,.49)-nick*.38;
			c*=1.+fine*(light-1.+.066*mark);
			c=mix(c,c*vec3(1.34,.903,.782),fine*nick);
			n=relief(VERTEX,n,UV,((strand*.371)*vec2(1.,-.471)+vec2(vein*.129+.21*mark*sign(x-.5),.084*(trace-.5)))*fine);
		}
		rough=.684+.2*aged;
		back=.76+.216*aged;
		n=normalize(n+vec3(.014*vein,0.,.042*(core-.7))*fine);
	}else if(type_id==1){
		float flake=noise2(vec2(x*14.+seed*17.,y*4.077));
		c*=.831+.317*y+.279*(flake-.472);
		c*=mix(vec3(1.07,.973,.973),vec3(.879,1.006,1.031),seed);
		back=1.04;sheen=.226;rough=.691+.156*flake;
	}else{
		// Alternate two intact laminae in the leaf atlas. Coherent
		// veins, marginal scars and flecks remain fixed as leaves move.
		float which=step(.437,seed);
		float turn=mix(1.,-1.,step(.54,fract(seed*7.113)));
		float center=mix(.133+.027*y,.618+.056*y-.013*sin(PI*y),which);
		float narrow=.122+.096*sin(PI*y);
		vec2 uv=vec2(mix(.618-.317*y,.623-.391*y,which),center+(x-.5)*narrow*turn);
		float xi=2.*(x-.5);
		float a=abs(xi);
		float rib=1.-smoothstep(.017,.095,a);
		float branch=y*9.174-a*(1.747+.622*y)+seed*.53+.21*sin(y*9.11);
		float rachis=abs(fract(branch+.5)-.5);
		float stripe=1.-smoothstep(.019,.126,rachis);
		float cell=noise2(uv*vec2(123.4,86.)+seed);
		float stain=noise2(uv*43.214+cell*.235);
		float tissue=noise2(uv*287.2+seed+cell);
		float nib=smoothstep(.49,.816,stain*cell+.421*tissue)*smoothstep(.61,.997,a);
		float side=smoothstep(.087,.432,a)*(1.-smoothstep(.767,.991,a));
		vec3 tex=texture(broad,uv).rgb;
		float mantle=clamp(dot(tex,vec3(4.431,9.273,2.896)),.514,1.589);
		float raw=1.061+.244*(tissue-.528)+.379*(stain-.489);
		float exposure=mix(raw,mantle,.596)*(.96+.241*rib+.121*stripe*side);
		c*=mix(1.,exposure,fine);
		c=mix(c,c*vec3(1.273,.661,.431),nib*fine);
		if(type_id==3){
			float chevron=abs(y-.631+a*.247+.071*(cell-.514));
			c+=vec3(.097,.109,.064)*(1.-smoothstep(.019,.108,chevron))*smoothstep(.138,.843,aged)*(.79+.287*tissue);
		}
		vec2 veins_n=texture(broad_n,uv).rg-.5;
		vec2 slope=vec2(.141*rib*sign(xi)+.072*(cell-.51),.112*stripe*side+.047*(tissue-.48));
		n=relief(VERTEX,n,UV,(.916*vec2(turn*veins_n.y,-veins_n.x)+slope)*fine);
		rough=.692+.118*(stain-.571);
		sheen=.231;
		back=.552;
	}
	// Filtered sky light in a bed of leaves. Some light enters through
	// the broad tissue even where the blade just above casts a shadow.
	float moss=smoothstep(.033,.613,contact);
	ALBEDO=c;
	EMISSION=c*(.027+.047*moss)*(type_id>=2?1.:.525);
	NORMAL=n;
	BACKLIGHT=c*back;
	SPECULAR=sheen;
	ROUGHNESS=rough;
	AO=clamp(contact,.0,1.);
}
