shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
global uniform float apis_time;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/bee_motion.gdshaderinc"
uniform sampler2D diffuse_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D near_sky : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D focused_light : filter_linear_mipmap, repeat_disable;
varying vec3 local;
varying flat float theta;
// Match the head and tongue rotation of the worker in its local frame.
vec3 tongue(float t,vec3 p){
	float seed=5.237;
	float reach=sin(TAU*(5.32+.416*sin(seed))*t+seed);
	p.y+=.022*smoothstep(.0,.117,.086-p.y)*(.512+.485*reach);
	vec3 hinge=vec3(.414,.165,.0);
	p.xy=turn(1.053+.041*sin(t*2.83))*(p.xy-hinge.xy)+hinge.xy;
	p.xy=turn(-.091-.022*cos(3.21*t+seed))*(p.xy-vec2(.215,.309))+vec2(.215,.309);
	p.xz=turn(.042*sin(t*2.11+seed))*(p.xz-vec2(.203,.0))+vec2(.203,.0);
	p.y+=.0048*sin(3.63*t+seed);
	return p;
}
float oval(vec3 p,vec3 ray,vec3 center,vec3 axes) {
	vec3 d=(center-p)/axes;
	vec3 unit=normalize(ray/axes);
	float along=dot(d,unit);
	return 1.-smoothstep(.796,1.14,length(d-unit*max(.0,along)));
}
float filament(vec3 p,vec3 ray,vec3 a,vec3 b,float radius) {
	vec3 e=b-a;
	vec3 origin=a-p;
	vec3 axis=e-dot(e,ray)*ray;
	float t=clamp(-dot(axis,origin)/max(.000001,dot(axis,axis)),0.,1.);
	vec3 d=origin+t*e;
	float dist=length(d-max(0.,dot(d,ray))*ray);
	return 1.-smoothstep(.58*radius,1.22*radius,dist);
}
// Match the two joints and head pose of the forager when its antennae
// appear again, inverted, in a nearby droplet.
vec3 feeler(float s,float t,float u){
	float seed=5.237,offset=seed+1.228*s;
	vec3 socket=vec3(.477,.315,.036*s),joint=vec3(.578,.439,.084*s);
	vec3 p=socket;
	if(u>=0.){
		float v=1.-u;
		p=joint+3.*v*v*u*vec3(.037,.007,s*.089)+3.*v*u*u*vec3(.146,-.107,s*.176)+u*u*u*vec3(.177,-.168,s*.202);
		float curl=s*(.046+.164*sin(5.43*t+offset-.36)+.112*cos(8.931*t-offset));
		float flex=.101*cos(3.21*t+offset)+.064*sin(9.314*t+seed+s)-.218-.054*cos(2.71*t+s);
		p.zy=turn(curl)*(p.zy-joint.zy)+joint.zy;
		p.xy=turn(flex)*(p.xy-joint.xy)+joint.xy;
		float flick=.31+.69*smoothstep(-.877,.348,sin(t*1.95+offset));
		float sweep=.108*sin(t*3.1+offset)+flick*.169*sin(t*5.92+1.43*offset+s)-.328-.043*sin(1.83*t+seed+s);
		float turnout=s*(.106+.135*sin(t*3.819+offset)+.079*cos(7.7*t+s+offset));
		p.xy=turn(sweep)*(p.xy-socket.xy)+socket.xy;
		p.xz=turn(turnout)*(p.xz-socket.xz)+socket.xz;
	}
	p.xy=turn(-.091-.022*cos(3.21*t+seed))*(p.xy-vec2(.215,.309))+vec2(.215,.309);
	p.xz=turn(.042*sin(t*2.11+seed))*(p.xz-vec2(.203,.0))+vec2(.203,.0);
	p.y+=.0048*sin(3.63*t+seed);
	return p;
}
varying flat vec3 l0;
varying flat vec3 l1;
varying flat vec3 l2;
varying flat vec3 l3;
varying flat vec3 r0;
varying flat vec3 r1;
varying flat vec3 r2;
varying flat vec3 r3;
varying flat float span;
void vertex(){
	span=COLOR.g*1.26;
	if(UV2.y>.047 && length(VERTEX)<2.36){
		l0=feeler(-1.,apis_time,-1.);
		l1=feeler(-1.,apis_time,0.);
		l2=feeler(-1.,apis_time,.43);
		l3=feeler(-1.,apis_time,1.);
		r0=feeler(1.,apis_time,-1.);
		r1=feeler(1.,apis_time,0.);
		r2=feeler(1.,apis_time,.43);
		r3=feeler(1.,apis_time,1.);
	}else{
		l0=vec3(0.);l1=l0;l2=l0;l3=l0;r0=l0;r1=l0;r2=l0;r3=l0;
	}
	local=VERTEX;
	if(UV2.y>.204){
		vec3 tip=tongue(apis_time,vec3(.482,-.101,.0));
		vec3 d=local-tip;
		float dist=length(d);
		float wet=exp(-dist*dist*568.);
		float ripple=.000682*sin(94.*dist-apis_time*29.31)*exp(-17.*dist);
		VERTEX+=NORMAL*(.00591*wet+ripple);
		NORMAL=normalize(NORMAL+d*(8.1*wet-.342*ripple));
	}
	theta=COLOR.x*PI*.5;
	VERTEX+=transpose(mat3(MODEL_MATRIX))*sway(MODEL_MATRIX[3].xyz,apis_time);
}
vec3 sky_sample(vec3 dir,float lod){
	vec2 st=vec2(.6+(atan(dir.x,dir.z)+.76)/TAU,acos(clamp(dir.y,-1.,1.))/PI);
	return min(vec3(5.3),textureLod(near_sky,st,lod).rgb*2.37);
}
void fragment(){
	vec3 unit=normalize(NORMAL);
	vec3 world_ray=(INV_VIEW_MATRIX*vec4(-VIEW,0.)).xyz;
	mat3 dock=mat3(MODEL_MATRIX);
	vec3 ray=transpose(dock)*world_ray;
	vec3 n=normalize(transpose(dock)*(INV_VIEW_MATRIX*vec4(unit,0.)).xyz);
	float r=max(.003,UV2.y);
	float height=UV2.x;
	float speed=1./1.333;
	vec3 into=refract(ray,n,speed);
	// Intersect the refracted view with the blade or the far side of the
	// spherical cap. The surface normals also include the leaf curvature.
	float sphere=r/max(.381,sin(theta));
	vec3 axes=vec3(1.,1.,max(.67,span));
	vec3 sphere_n=normalize(n*axes);
	vec3 dir=into/axes;
	float chord=max(.0,-2.*sphere*dot(sphere_n,dir)/max(.001,dot(dir,dir)));
	float on_leaf=height/max(.0001,-into.y);
	float t=min(chord,on_leaf);
	vec2 foot=into.xz*t;
	vec2 target=UV+vec2(-foot.x,foot.y+.108*foot.x)/13.1072;
	float lod=mix(4.752,2.7,smoothstep(.018,.196,r));
	vec3 leaf=texture(diffuse_map,target).rgb*vec3(1.47,2.37,1.207);
	vec3 out_n=normalize((sphere_n+dir*chord/sphere)/axes);
	vec3 through=refract(into,-out_n,1.333);
	float edge_exit=smoothstep(chord-.039*r,chord+.039*r,on_leaf);
	vec3 distant=sky_sample(dock*through,lod);
	vec2 local_foot=local.xz+foot;
	float granular=noise2(local_foot*217.4);
	float cells=noise2(local_foot*62.7+granular*.18);
	leaf*=.718+.319*cells+.184*granular;
	float entry_shadow=1.-smoothstep(-.075,.149,through.y);
	distant=mix(distant,leaf*(.36+.31*cells),entry_shadow);
	float face=clamp(dot(n,-ray),0.,1.);
	float fresnel=.02043+.97957*pow(1.-face,5.);
	float edge=1.-smoothstep(.0,.072,height/r);
	vec3 sun=normalize(vec3(.61,.665,.715));
	vec3 bounce=reflect(ray,n);
	float lit=pow(clamp(dot(bounce,sun),0.,1.),498.);
	float peak=pow(clamp(dot(bounce,sun),0.,1.),2326.);
	float arc=pow(clamp(dot(bounce,sun),0.,1.),53.);
	float sky_band=smoothstep(-.033,.073,bounce.y);
	float high=smoothstep(.0,.271,bounce.y);
	vec3 sky=sky_sample(dock*bounce,lod-.49);
	sky=pow(max(sky,vec3(.0005)),vec3(1.37));
	sky=mix(vec3(.073,.151,.041),sky,sky_band);
	if(r>.047 && length(local)<1.9){
		// In the closest drops, trace a reflection of the dark face, eye
		// and the thin, moving glossa rising from the contact point.
		float head=oval(local,bounce,vec3(.331,.311,.0),vec3(.169,.192,.189));
		float thorax=oval(local,bounce,vec3(.006,.345,.0),vec3(.268,.234,.264));
		float eye=oval(local,bounce,vec3(.398,.319,.161*sign(local.z)),vec3(.052,.126,.043));
		vec3 tip=tongue(apis_time,vec3(.482,-.101,.0));
		vec3 lip=tongue(apis_time,vec3(.416,.171,.0));
		float mouth=filament(local,bounce,tip,lip,.011);
		float horns=max(filament(local,bounce,l0,l1,.010),filament(local,bounce,r0,r1,.010));
		horns=max(horns,max(filament(local,bounce,l1,l2,.0087),filament(local,bounce,r1,r2,.0087)));
		horns=max(horns,max(filament(local,bounce,l2,l3,.0082),filament(local,bounce,r2,r3,.0082)));
		sky=mix(sky,vec3(.107,.067,.033)*(.81+.19*bounce.y),max(head,thorax));
		sky=mix(sky,vec3(.023,.021,.018),max(horns,eye));
		sky=mix(sky,vec3(.252,.087,.033),mouth);
		float glossa=filament(local,into,tip,lip,.0051);
		leaf=mix(leaf,vec3(.211,.053,.025),glossa);
	}
	// Refract to a spot on the lamina. Sample the irradiance distribution
	// of a spherical lens, including light returned by internal reflection.
	vec2 radial=n.xz*sphere/r;
	if(r>.204)radial=(local.xz-vec2(.814,0.))/r;
	vec2 ground=radial+foot/r;
	float concentration=texture(focused_light,ground*.4+.5).r;
	float band=exp(-pow(abs(bounce.y+.01)*12.7,2.));
	float ring=exp(-pow(abs(face-.679)*7.4,2.));
	float inside=(1.-fresnel)*(1.-edge_exit);
	vec3 indirect=leaf*max(.028,.487-.239*band-.269*ring)*(1.-.777*edge);
	float visibility=mix(.16,1.08,smoothstep(-.195,.524,dot(n,sun)));
	vec3 light=leaf*vec3(1.,.959,.86)*(.021+.482*concentration)*visibility;
	light*=1.-.77*edge;
	light*=1.-.43*band;
	light+=leaf*vec3(.83,.848,.519)*arc*.492;
	float lens=smoothstep(2.24,2.911,concentration);
	light+=(leaf+vec3(.039,.042,.026))*lens*visibility*.829;
	float glint=pow(clamp(dot(through,-sun),0.,1.),113.);
	float edge_line=exp(-pow(abs(face-.421)*47.,2.));
	light+=leaf*.091*edge_line;
	light*=.68+.31*granular+.318*cells;
	ALBEDO=indirect*inside;
	ROUGHNESS=.045+.039*edge;
	SPECULAR=.288;
	vec3 highlight=vec3(1.,.945,.794)*(1.57*lit+9.83*peak+.063*arc);
	EMISSION=sky*(.009+.891*fresnel+.047*high)+highlight+(distant*.749+vec3(.934,.811,.512)*glint)*edge_exit*(1.-fresnel)+light*inside;
}
