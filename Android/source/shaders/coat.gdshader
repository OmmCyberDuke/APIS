shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/nasal_pad.gdshaderinc"
global uniform float apis_fauna_time;
uniform sampler2D pelt:source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D landscape : source_color, filter_linear_mipmap,repeat_enable;
uniform vec4 neck; // yz pivot followed by two components of a weight gradient
uniform vec4 ear;  // lower and upper y, minimum lateral offset, splay
uniform vec4 eye;  // normal of the right eye and aperture half-width
uniform vec4 flank; // leg root, shoulder, back of tail, end of tail
uniform vec4 action; // yaw, pitch, lid closure, breath
uniform vec4 gesture; // left and right ear, tail, forepaw
uniform float phase;
#include "res://shaders/rig.gdshaderinc"
uniform vec4 muzzle;
uniform vec4 pace;
uniform vec4 posture; // neck drop, reach, roll and torso sway
instance uniform float density=1.;
varying flat int kind;
varying vec3 rest_pos;
varying vec3 pigment;
varying float cover;
mat2 turn(float a){
	float c=cos(a), s=sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}
#include "res://shaders/jaw.gdshaderinc"
// The mouth is an indentation in the jaw. Signed distance in units of
// the local lip width follows the profile round to the philtrum.
vec2 oral_fold(vec3 p){
	vec4 profile=vec4(11.57,13.74,11.67,12.35);
	float width=.037;
	float shape=.044;
	float u=clamp((p.z-profile.x)/(profile.y-profile.x),0.,1.);
	float center=mix(profile.z,profile.w,u);
	center+=shape*(.814*sin(PI*u)-.873*sin(TAU*u)+.73*exp(-pow(abs(u-.114)*7.4,2.)));
	float a=abs(p.x)/width;
	float front=smoothstep(.637,.994,u);
	float split=exp(-a*a*.0326);
	center+=width*front*(.29-.78*split+.34*cos(a*.422)+.084*sin(2.87*p.x));
	center+=width*front*1.126*split;
	float d=(p.y-center)/width;
	float emergence=smoothstep(-.037,.223,(p.z-profile.x)/(profile.y-profile.x));
	return vec2(d,emergence);
}
void vertex(){
	kind=int(UV2.x+.5);
	pigment=COLOR.rgb;
	rest_pos=VERTEX;
	vec3 p=VERTEX;
	vec3 n=NORMAL;
	float side=sign(p.x);
	float t=apis_fauna_time+phase;
	move_jaw(kind,UV,1.-COLOR.a,UV2.y,rest_pos,p,n);
	float reach=dot(rest_pos.yz-neck.xy,neck.zw);
	float head=smoothstep(-.43,.88,reach);
	if(kind==14){
		// Held by the incisors, with the wider basal scar facing out.
		// The whole shell is rigid. The angle varies slightly with the jaw.
		head=1.;
		vec3 jaw=vec3(.132,12.41,13.47);
		vec3 rel=p-jaw;
		rel.xz*=vec2(1.038,1.015);
		rel.y*=.932;
		float tilt=-.387+.51*oral_pose.x;
		rel.xy=turn(-.194)*rel.xy;
		rel.yz=turn(tilt)*rel.yz;
		n.xy=turn(-.194)*n.xy;
		n.yz=turn(tilt)*n.yz;
		p=rel+jaw;
	}
	float torso=smoothstep(flank.x*.48,flank.y,p.y)*(1.-.86*head);
	float tail=1.-smoothstep(flank.w,flank.z,p.z);
	// A flick propagates down the brush, without moving the hind paws.
	tail*=smoothstep(1.3,5.1,p.y);
	float crown=smoothstep(ear.x,ear.y,p.y)*smoothstep(ear.z*.7,ear.z,abs(p.x))*step(.079,head);
	float breath=action.w;
	float size=eye.w;
	if((kind==0||kind==1||kind==13)&&abs(p.y-muzzle.y)<4.4*size&&p.z>muzzle.z-14.2*size){
		vec2 mouth=oral_fold(rest_pos);
		float d=mouth.x;
		float pocket=exp(-.173*d*d);
		float lower=exp(-.311*(d+2.617)*(d+2.617));
		float upper=exp(-.38*(d-2.329)*(d-2.329));
		p+=n*(size*mouth.y*(.045*lower+.035*upper-.092*pocket))*(1.-smoothstep(.0,.041,oral_pose.x));
	}
	// Upper eyelid follows the spherical surface over a sliding lower margin.
	if(kind==2||kind==3||kind==12){
		float aperture=abs(UV2.y)*action.z;
		vec3 outwards=normalize(eye.xyz*vec3(sign(UV2.y),1.,1.));
		vec3 up=normalize(vec3(0.,1.,0.)-outwards*outwards.y);
		float crease=.148-.123*UV.x*UV.x-.039*UV.x*sign(UV2.y);
		float shift=(UV.y+crease)*aperture;
		p-=up*size*shift;
		p+=outwards*size*(.356*(UV.y*UV.y-(UV.y-shift)*(UV.y-shift))+(kind==2?-.018:.031)*aperture);
	} else if(kind==11){
		// The root travels with the upper eyelid. The bend out of the
		// cartilage tips forward as the eyelashes sweep across the eye.
		vec3 outwards=normalize(eye.xyz*vec3(sign(UV2.y),1.,1.));
		vec3 up=normalize(vec3(0.,1.,0.)-outwards*outwards.y);
		float root=abs(UV2.y)-2.;
		float sweep=(root+.117)*action.z*.886;
		p-=up*size*(sweep+UV.y*.191*action.z);
		p+=outwards*size*(.356*(root*root-(root-sweep)*(root-sweep))+.027*action.z);
	}
	// Local articulation before rotating the skull keeps whiskers
	// and corneas rigidly attached and preserves the volume of the cheeks.
	if(kind!=6){
		float e=(p.x<0.?gesture.x:gesture.y)*crown*ear.w;
		vec2 base=vec2(ear.z*side,ear.x);
		p.xy=turn(side*e)*(p.xy-base)+base;
		n.xy=turn(side*e)*n.xy;
		p.z+=e*size*1.12;
	}
	// Weight rests on a diagonal pair of feet. The supporting hock, carpus
	// and toe pads have different moment arms. All four paws stay planted.
	float dorso=1.-smoothstep(.0,flank.x*1.52,p.y);
	// The same differentiable junction as in the centimetre reference
	// mesh. A sign discontinuity between opposite strides parts the fur.
	float limb_side=2.*smoothstep(-.27*flank.x,.27*flank.x,p.x)-1.;
	float bearing=limb_side*(2.*smoothstep(-.31*flank.x,.31*flank.x,p.z)-1.);
	float stem=1.-smoothstep(.0,flank.x*1.98,p.y);
	float knee=smoothstep(.0,.79*flank.x,p.y)*(1.-smoothstep(.81*flank.x,1.71*flank.x,p.y));
	float motion=posture.w;
	float front=smoothstep(-.5*flank.x,.5*flank.x,p.z);
	{
		if(kind!=14)head*=smoothstep(8.97,11.541,rest_pos.y);
		if(kind==4){
			p.z-=.067;
			p.y+=.028*(12.723-p.y);
		}
		if(kind==8){
			float long_hair=smoothstep(10.6,12.36,rest_pos.z);
			p.x+=side*UV.y*(.25+.338*long_hair);
			p.y+=UV.y*UV.y*(.418*long_hair+.092);
		}
		if(kind==1){
			float bush=smoothstep(8.8,14.,-rest_pos.z);
			float strand=fract(13.357*UV.x);
			float wisp=smoothstep(.821,.991,strand);
			// A loose fringe around the darker central tail.
			float f=bush*UV.y*UV.y*(.491*wisp+.073*strand);
			p.xy+=f*((p.xy-vec2(0.,13.91))*.531+
				vec2(.477*sin(13.7*strand),.627*sin(6.7*strand))-.292*n.xy);
		}
		float tuft=smoothstep(15.86,18.79,rest_pos.y)*smoothstep(4.7,7.3,rest_pos.z);
		p.y-=(p.y-16.04)*.273*tuft;
		p.z-=(p.y-16.04)*.173*tuft;
		p.x+=side*(p.y-16.04)*.071*tuft;
	}
	// The neck can move lower without rotating the bridge of the nose
	// into the chest. Horizontal roll is independent of snout pitch.
	p.y+=head*posture.x;
	p.z+=head*posture.y;
	float roll=posture.z*head;
	vec2 occ=vec2(0.,ear.x-size*2.);
	p.xy=turn(roll)*(p.xy-occ)+occ;
	n.xy=turn(roll)*n.xy;
	p.x+=size*motion*torso;
	float flick=gesture.z*tail;
	float width=flank.z;
	p.zx=turn(flick)*(p.zx-vec2(width,0.))+vec2(width,0.);
	n.zx=turn(flick)*n.zx;
	p.y+=abs(flick)*tail*size*.84;
	float leg=1.-smoothstep(.0,flank.x*1.34,p.y);
	float paw=gesture.w*leg*step(.0,p.z)*step(0.,p.x);
	p.y+=paw*size*.58;
	p.z+=paw*size*.85;
	p.x*=1.+.014*breath*torso;
	p.y+=torso*breath*.132*size;
	vec2 pivot=neck.xy;
	p.yz=turn(action.y*head)*(p.yz-pivot)+pivot;
	n.yz=turn(action.y*head)*n.yz;
	p.zx=turn(action.x*head)*(p.zx-vec2(pivot.y,0.))+vec2(pivot.y,0.);
	n.zx=turn(action.x*head)*n.zx;
	if(articulated&&skin_weights){
		apply_rig(CUSTOM0,p,n);
		brush_curve(CUSTOM0,p,n);
	}
	if((kind<14||kind>=17)&&kind!=2&&kind!=3&&kind!=11&&kind!=12){
		float muzzle_area=smoothstep(muzzle.z-2.94*size,muzzle.z-.86*size,rest_pos.z);
		float jab=muzzle.w*muzzle_area;
		p.z+=jab*size*.147;
		p.y+=jab*size*.094;
		p.x*=1.+jab*.043;
		// Lower jaw, with the lips and whisker pads following the skin.
		float lower=1.-smoothstep(muzzle.y-2.69*size,muzzle.y-.49*size,rest_pos.y);
		float chin=smoothstep(muzzle.z-6.3*size,muzzle.z-2.1*size,rest_pos.z);
		p.y-=muzzle.x*lower*chin*size;
	}
	if(kind==13){
		if(density<UV.x)p=vec3(0.,flank.x,0.);
	}
	if(kind==1){
		p.x+=size*UV.y*UV.y*.0191*(sin(t*3.48+dot(rest_pos,vec3(.236,.15,.1)))+.32*sin(4.44*t+UV.x*32.));
		// Companions become individual guards as their projected size grows.
		if(density<UV.x)p=vec3(0.,flank.x,0.);
	}
	cover=clamp(.65+.35*smoothstep(0.,.78*size,p.y),0.,1.);
	VERTEX=p;
	NORMAL=normalize(n);
}
void fragment(){
	vec3 tint=linear_rgb(pigment);
	float damp=.0;
	float gloss=.274;
	float rough=.784;
	float scatter=.12;
	float rim=.09;
	vec3 add=vec3(.0);
	vec3 n=normalize(NORMAL);
	float scale=max(.045,eye.w);
	vec2 field=(rest_pos.xy+rest_pos.z*vec2(.584,.49))/scale;
	float sampling=max(length(dFdx(rest_pos)),length(dFdy(rest_pos)))/scale;
	float sharp=1.-smoothstep(.009,.17,sampling);
	if(kind==0){
		vec4 a=texture(pelt,UV);
		// The height channel is the accumulated bedding of coat fibres.
		vec2 px=1./vec2(textureSize(pelt,0));
		float e=texture(pelt,UV+vec2(px.x,0.)).a;
		float f=texture(pelt,UV+vec2(0.,px.y)).a;
		vec2 slope=(a.a-vec2(e,f))*1.511;
		vec3 normal=relief(VERTEX,n,UV,slope);
		if(dot(normal,normal)>.001)n=normal;
		tint=mix(tint,a.rgb,.958);
		damp=UV2.y;
		rough=mix(.841,.487,damp)-.162*(a.a-.47);
		gloss=.217+.061*damp;
		scatter=.128*(1.-damp);
		rim=.17*(1.-damp);
		tint*=.959+.163*a.a;
	} else if(kind==13){
		float crest=UV.y;
		tint*=.918+.142*crest;
		rough=.751-.12*crest+.138*UV.x;
		gloss=.193+.063*crest;
		rim=.097;
		scatter=.145+.097*crest;
	} else if(kind==12){
		float fuzz=noise2(field*57.04);
		tint*=.947+.133*fuzz;
		rough=.734+.09*fuzz;
		gloss=.197;
		rim=.064;
		scatter=.095;
	} else if(kind==1){
		float along=UV.y;
		tint*=.93+.156*along;
		rough=.65+.121*UV.x;
		gloss=.286;
		scatter=.337;
		rim=.253;
	} else if(kind==2){
		// A shallow iris below the tear film. The tangent plane is recovered
		// from the cornea itself, avoiding a texture-space sliding highlight.
		vec3 view_normal=normalize(n);
		vec3 view_ray=normalize(VIEW);
		float slope=clamp(dot(view_normal,view_ray),.0,1.);
		highp vec2 a=dFdx(UV),b=dFdy(UV);
		highp vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
		highp vec3 span=max(abs(dx),abs(dy));
		highp float unit=max(.0001,max(span.x,max(span.y,span.z)));
		dx/=unit;
		dy/=unit;
		highp vec2 extent=max(abs(a),abs(b));
		highp float width_uv=max(.0001,max(extent.x,extent.y));
		a/=width_uv;
		b/=width_uv;
		highp float ori=sign(a.x*b.y-b.x*a.y);
		vec3 du=apis_unit((dx*b.y-dy*a.y)*ori,vec3(0.));
		vec3 dv=apis_unit((dy*a.x-dx*b.x)*ori,vec3(0.));
		vec2 slip=vec2(dot(view_ray,du),dot(view_ray,dv));
		vec2 v=UV-.091*slip*(1.-smoothstep(.187,.868,length(UV)));
		float radius=length(v);
		float theta=atan(v.y+.00001,v.x);
		float key=5.*1.773+.371*sign(UV2.y);
		float fine=1.-smoothstep(.0012,.024,length(fwidth(v)));
		vec3 amber=vec3(.22,.143,.075);
		vec2 iris=vec2(.592,.647);
		vec2 sizep=abs(v/iris);
		float pupil=length(sizep);
		// The radial fibres leave a shaped pupil and bend around each
		// iris crypt. The ring is broken up by small capillary branches.
		vec2 spin=vec2(cos(theta),sin(theta));
		float edge_radius=radius/max(.002,pupil);
		float section=clamp((radius-edge_radius)/max(.093,.784-edge_radius),0.,1.);
		float crypt=noise2(v*12.69+key);
		float flow=noise2(3.83*spin+radius*2.83+key);
		float fringe=noise2(spin*57.761+v*1.14+key);
		float angle=(.016*(flow-.537)+.054*(crypt-.467)+.007*(fringe-.446))*(sin(section*PI)+.37);
		vec2 twist=turn(angle)*spin;
		vec2 zone=twist*8.373+vec2(.673,-.49)*radius*5.7+flow;
		float coarse=noise2(zone+key);
		float spines=noise2(twist*36.345+vec2(section*4.137,flow+key)*1.37);
		float seam=noise2(v*53.634+spines*.39);
		float stripe=noise2(twist*94.727+vec2(-1.,1.)*(section*7.474+spines*.88+seam*.427+key));
		float bristle=noise2(twist*187.783+vec2(spines*1.451-section*13.31,coarse)+.74*stripe);
		float speck=noise2(v*143.29+flow);
		pupil+=fine*(.033*(fringe-.5)+.011*(stripe-.5)+.009*(speck-.5));
		float edge=1.-smoothstep(.59,.864,radius+.052*(spines-.43)+.041*(coarse-.5));
		float bundle=.326+.459*coarse+.717*spines+.448*stripe;
		bundle*=1.+fine*(.739*(bristle-.478)+.367*(speck-.5)+.236*(seam-.5));
		float ruff=exp(-pow(abs((section-.274+.234*(coarse-.5)+.213*(spines-.5)+.067*(seam-.5))/.111),2.));
		float gap=smoothstep(.507,.884,crypt)*smoothstep(.374,.791,coarse);
		float pigment_spot=smoothstep(.683,.821,seam)*smoothstep(.382,.92,spines);
		float lace=smoothstep(.381,.784,speck)*smoothstep(.442,.809,spines);
		// Diffuse radiance from the iris is filtered twice by the cornea.
		vec3 honey=mix(amber*vec3(.735,.605,.621),amber*vec3(1.057,1.111,1.269),clamp(.431+.78*(flow-.27)+.334*(coarse-.54),.0,1.));
		tint=linear_rgb(honey)*bundle*(.826-.363*v.y);
		tint*=mix(vec3(.077,.102,.127),vec3(1.,1.,1.),edge);
		tint+=linear_rgb(amber)*vec3(.511,.793,.817)*edge*(ruff*.941+lace*.627)*fine;
		tint*=1.-.385*gap-.263*pigment_spot;
		tint=max(vec3(.0),tint);
		// The upper lid shadows the iris, including a fine fringe at the edge.
		float brow=v.y-.083*v.x*sign(UV2.y);
		float lid_shadow=smoothstep(-.116,.39,brow+.133*v.x*v.x+.063*(coarse-.46));
		tint*=1.-.886*lid_shadow;
		tint*=.471+.547*smoothstep(.0,.245,abs(pupil-1.071));
		tint=mix(vec3(.00158,.00134,.00124),tint,smoothstep(.978,1.064,pupil));
		tint+=.0023*exp(-abs(pupil-1.15)*19.)*vec3(1.,.72,.47);
		rough=.117;
		gloss=.096;
		// Reflections pivot with the moving head and the viewing ray.
		float fres=.025+.357*pow(1.-slope,4.32);
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-view_ray,n);
		vec2 sky=vec2(.6+(atan(ray.x,ray.z)+.76)/TAU,acos(clamp(ray.y,-1.,1.))/PI);
		vec3 horizon=textureLod(landscape,sky,mix(2.42,1.104,fine)).rgb;
		float shade=noise2(9.239*ray.xz+ray.xy*2.761)+.463*noise2(ray.xz*36.441);
		float branches=mix(.341,1.,smoothstep(-.041,.16,ray.y+.461*(shade-.92)));
		float frame=(1.-.84*smoothstep(.25,.593,brow))*(1.-.694*smoothstep(.562,.94,radius));
		float height=smoothstep(-.07,.24,ray.y+.157*shade);
		add=min(horizon,vec3(3.34))*(.011+fres)*branches*frame*vec3(1.07,1.036,.947);
		add+=vec3(.009,.015,.022)*height*(.109+.67*shade)*frame;
		float sparkle=dot(ray,normalize(vec3(-.715,.665,.61)));
		add+=vec3(1.22,1.165,.92)*smoothstep(.9967,.99986,sparkle);
		vec2 gleam=UV-vec2(-.183*sign(UV2.y)+.123*ray.x,.195+.052*ray.z);
		vec2 arc=gleam*vec2(.897,1.18)+.011*(shade-.65);
		float highlight=exp(-dot(arc,arc)*(342.+231.*fine));
		float sunlet=1.-smoothstep(.000282,.00271,dot(arc,arc));
		add+=vec3(.679,.762,.791)*(highlight*.527+sunlet*.677)*(.43+.61*shade);
		vec2 echo=(gleam-vec2(.126,.032))*vec2(.71,1.21);
		add+=vec3(.051,.084,.106)*exp(-dot(echo,echo)*769.);
		float film=smoothstep(.568,.758,-v.y+.327*v.x*v.x+.106*v.x*sign(UV2.y));
		add+=vec3(.019,.013,.012)*film*(.439+.776*shade);
		tint*=1.-.574*smoothstep(.598,.967,radius);
		{
			float window=exp(-19.*abs(v.y-.095+.22*v.x+.49*v.x*v.x))*(1.-smoothstep(.21,.56,abs(v.x)));
			add=1.417*add+.137*vec3(.714,.827,.91)*window*height;
			float nick=exp(-116.*dot(arc-vec2(.114,-.049),arc-vec2(.114,-.049)));
			add+=vec3(.336,.406,.475)*nick*frame;
		}
		add*=1.-action.z;
		tint*=1.-action.z;
		scatter=.0;rim=.0;
	} else if(kind==3){
		float edge=abs(UV2.y);
		rough=.814-.318*edge;
		float fold=smoothstep(.0,.54,UV.y+.184*dot(UV,UV));
		tint*=1.-.359*fold;
		float leather=noise2(field*37.);
		float furrow=noise2(vec2(atan(UV.y+.00001,UV.x)*19.,length(UV)*43.));
		tint*=.637+.466*leather+.261*furrow;
		// The wet lower lid has a broken dark rim. Broad grazing
		// reflections over the full thickness resemble a chrome ring.
		float lower=1.-smoothstep(-.38,.05,UV.y);
		float wet=lower*smoothstep(.684,.99,edge);
		float ridge=noise2(vec2(UV.x*8.371,UV.y*11.37)+.273*leather);
		rough=.698-.137*wet+.125*leather-.21*pow(ridge,5.);
		n=normalize(n+normalize(VIEW)*.367*edge);
		gloss=.104-.062*wet+.136*pow(ridge,4.);
		tint*=.819+.213*ridge;
		float meniscus=smoothstep(.977,.999,edge)*wet;
		float sparkle=pow(noise2(vec2(UV.x*7.293,UV.y*8.796)+.161*furrow),6.86);
		add=vec3(.0033,.0029,.0026)*wet*(.421+.882*ridge);
		add+=vec3(.071,.077,.089)*meniscus*sparkle;
		scatter=.036;
		rim=.0;
	} else if(kind==4){
		// Irregular, finely grooved rhinarium, hollowed around both nares.
		float hi=noise2(field*29.);
		float grit=noise2(field*81.3+hi);
		float pores=hi-.47+.43*(grit-.465);
		rough=.384+.149*pores+.261*UV2.y;
		tint*=.84+.77*pores;
		tint*=1.-.23*smoothstep(.46,.825,abs(UV.x));
		tint+=vec3(.0023,.0013,.0009)*(1.-UV2.y);
		float wet=1.-smoothstep(.59,.845,length(UV));
		rough-=wet*.084;

		// Fine irregular islands on the moist rhinarium.
		float pitch=.029;
		vec2 cells=(rest_pos.xy+vec2(.331,.621)*rest_pos.z)/pitch;
		vec3 pore=granules(cells);
		float island=1.-smoothstep(.261,1.11,length(fwidth(cells)));
		float ridge=(pore.x-.434+.149*(grit-.5))*island;
		n=exposed_normal(VERTEX,n,pitch*.146*ridge);
		float inner_disc=1.-smoothstep(.647,.971,length(UV));
		float living=(1.-UV2.y)*(.649+.351*inner_disc);
		rough=clamp(rough-.198*ridge,.124,.932);
		tint*=1.+.487*ridge;
		{
			float surface=clamp(.321+.43*inner_disc+.273*UV.y+.171*pores,.0,.942);
			vec3 rr=mat3(INV_VIEW_MATRIX)*reflect(-normalize(VIEW),n);
			vec2 br=vec2(.6+(atan(rr.x,rr.z)+.76)/TAU,acos(clamp(rr.y,-1.,1.))/PI);
			vec3 env=min(textureLod(landscape,br,3.8).rgb,vec3(1.7));
			add+=env*vec3(.068,.072,.076)*(living*surface)*(.79+.304*ridge);
			rough=mix(rough,.243+.11*grit-.178*ridge,living);
		}
		gloss=.427-.261*UV2.y;
		{
			float dry=smoothstep(.178,.871,UV.y+.13*grit);
			float soft=(1.-smoothstep(.26,.677,UV2.y));
			tint*=vec3(.775,.893,.788);
			tint=mix(tint,vec3(.224,.115,.066)*(.67+.39*grit+.78*pores),.824*dry*soft);
			tint*=.681+.219*grit+.079*UV.y;
			gloss*=.407+.294*soft;
			rough=.621+.074*hi+.083*dry;
		}
		n=normalize(n+vec3(pores,grit-.5,hi-.4)*(.279-.162*island)*sharp);
		rim=.016;
		scatter=.026;
	} else if(kind>=17){
		// Wet transition at the lip, oral mucosa, enamel and lingual papillae.
		if(dot(n,VIEW)<.0)n=-n;
		vec2 mucosa=field*vec2(11.17,8.07);
		float coarse=noise2(mucosa*1.193)-.5;
		float salt=noise2(mucosa*4.138+coarse)-.5;
		float film=noise2(mucosa*.41+salt*.237);
		float open=smoothstep(.003,.161,oral_pose.x);
		float height=.0;
		float inner=mix(.081,1.,open);
		if(kind==17){
			float edge=1.-smoothstep(.037,.117,UV.y);
			rough=.217+.216*film+.033*salt;
			gloss=.173+.096*edge;
			tint*=mix(inner,.96,edge)*(.8+.133*coarse+.253*salt);
			height=.011*coarse+.006*salt;
		}else if(kind==18){
			rough=.294+.13*film;
			gloss=.126;
			tint*=inner*(.531+.311*coarse+.159*salt);
			add+=vec3(.0041,.00072,.00064)*inner;
			height=.018*coarse+.013*salt;
		}else if(kind==19){
			float stripe=noise2(vec2(UV.x*47.127,3.664*UV.y)+.07*coarse);
			rough=.239+.135*stripe;
			gloss=.264;
			float stain=smoothstep(.0,.571,UV.y);
			tint*=inner*(.481+.353*stain+.051*stripe);
			tint*=mix(vec3(.943,.745,.562),vec3(1.),stain);
			height=.0017*stripe+.0018*salt;
		}else{
			float axis=1.-smoothstep(.01,.114,abs(UV.x-.5));
			float dotty=noise2(UV*vec2(82.31,213.34)+coarse*.361);
			float ridge=noise2(vec2(31.*UV.x,158.*UV.y-3.28*abs(UV.x-.5))+.54*coarse);
			float wet=smoothstep(.021,.826,film+.291*coarse+.422*ridge);
			float forward=smoothstep(.42,.861,UV.y);
			float cut=abs(UV.x-.5)*2.;
			float lip=1.-smoothstep(.713,.995,cut);
			float flow=noise2(vec2(UV.x*41.+salt*.72,UV.y*35.7));
			tint*=inner*vec3(.892,.747,.717)*(.654+.36*dotty+.218*ridge-.243*axis+.173*salt+.078*flow);
			tint*=.726+.261*lip+.063*smoothstep(.76,.993,UV.y);
			float gleam=smoothstep(.72,.93,dotty+.471*salt)*smoothstep(.721,.985,UV.y);
			add+=vec3(.087,.073,.064)*gleam*wet*forward;
			rough=.224+.178*dotty+.031*coarse-.052*wet;
			gloss=.267+.088*forward;
			add+=vec3(.029,.012,.008)*smoothstep(.692,.927,flow+.31*salt)*lip*wet*forward;
			height=.009*ridge+.012*dotty+.003*coarse-.014*axis;
			add+=tint*forward*(.053+.114*wet)*open;
		}
		rough=mix(.832,rough,open);
		gloss*=inner;
		n=exposed_normal(VERTEX,n,height*scale*sharp);
		rim=.008;
		scatter=.0;
	} else if(kind==14){
		// A hazelnut has a dark woody shell, irregular pale vascular
		// traces and a matt, porous attachment scar at the broad end.
		vec3 seed=rest_pos-vec3(.044,11.28,13.46);
		float fine=noise2(seed.xy*31.7+seed.z*17.78);
		float roughness=noise2(seed.xy*6.79+seed.z*7.9);
		float hilum=dot(seed,normalize(vec3(-.338,-.882,.257)));
		float scar=smoothstep(.859,.921,hilum+.071*(roughness-.41)+.042*(fine-.48));
		float curve=UV.x+.008*noise2(vec2(UV.x*19.03,UV.y*2.7))+.011*seed.y;
		float hue=noise2(vec2(curve*7.82,UV.y*1.12));
		float lace=noise2(vec2(curve*36.46,UV.y*1.61)+.076*roughness);
		float grain=noise2(vec2(curve*141.42,UV.y*6.1)+.103*lace);
		float fiber=smoothstep(.536,.896,lace+.277*grain-.098*roughness);
		float tip=smoothstep(.387,1.07,UV.y);
		float lint=smoothstep(.689,.881,fiber*.631+.659*grain+.307*tip);
		vec3 warm=mix(vec3(.139,.041,.013),vec3(.404,.114,.037),hue);
		tint=.192*tint+.791*warm*(.551+.371*fine+.287*lace+.173*grain);
		tint+=vec3(.046,.039,.018)*fiber;
		tint=mix(tint,vec3(.519,.399,.231)*(.626+.617*fine),lint*(.107+.476*tip));
		vec3 crown=vec3(.534,.362,.184)*(.31+.864*fine+.234*roughness);
		tint=mix(tint,crown,scar);
		tint*=.893-.41*smoothstep(.686,1.13,seed.y);
		n=exposed_normal(VERTEX,n,(.0031*grain+.0037*lace+.0046*fine+.008*scar*(fine-.53)+.0041*lint-.014*scar)*sharp);
		rough=.368+.207*grain+.253*scar;
		gloss=.285-.134*scar;
		rim=.031;
		scatter=.02;
	} else if(kind==15||kind==16){
		float fold=noise2(rest_pos.xy*vec2(37.13,54.2)+rest_pos.z*31.18);
		float crack=noise2(field*22.2);
		tint*=.686+.217*crack+.379*fold;
		rough=kind==16?.431:.772;
		gloss=kind==16?.347:.217;
		rim=.062;
		scatter=.083;
		n=exposed_normal(VERTEX,n,.0091*sharp*fold);
	} else if(kind==10){
		float band=noise2(vec2(UV.y*42.+UV.x*4.,UV.x*7.));
		float rib=noise2(field*17.);
		float sand=(1.-smoothstep(.084,.66,rest_pos.y-.392*band))*(.4+.6*rib);
		tint*=.752+.372*band+.15*rib;
		tint=mix(tint,vec3(.091,.059,.039),.51*sand);
		tint*=vec3(.208,.316,.436)*(.72+.321*rib);
		rough=.383+.15*band+.176*sand;
		gloss=.328;
		rim=.037;
		scatter=.023;
	} else if(kind==9){
		// Lower cutters and smaller upper whetters. Deposits in the root
		// grooves grade into the brighter surface polished by attrition.
		float wear=noise2(vec2(UV.x*61.+UV.y*1.12,UV.y*5.61));
		float scale=noise2(vec2(UV.x*14.+UV.y*.623,UV.y*6.37));
		float dentine=noise2(vec2(UV.x*134.-UV.y*1.34,UV.y*8.01));
		float grain=noise2(field*39.);
		float attrition=smoothstep(.467,.992,UV.y+scale*.103+grain*.061);
		float patina=(1.-attrition)*smoothstep(.341,.826,wear+.338*scale-.144*grain);
		tint*=.918+.087*grain+.169*(wear-.513)+.226*(dentine-.49);
		tint=mix(tint,tint*vec3(.39,.273,.172),.72*patina);
		tint*=.899+.086*grain-.097*scale;
		n=exposed_normal(VERTEX,n,sharp*(.022*wear+.008*dentine+.004*grain)*(1.-.694*attrition));
		rough=.523-.163*attrition+.159*wear;
		gloss=.259+.046*wear+.146*attrition;
		rim=.031;
		scatter=.026;
	} else if(kind==6){
		float stripe=noise2(rest_pos.xz*vec2(7.757,4.32)+rest_pos.y*.213);
		float grain=noise2(field*63.)-.4;
		float beam= noise2(rest_pos.xz*vec2(18.47,12.41)+rest_pos.y*.57+stripe*.489);
		float polish=smoothstep(.61,.995,UV.y);
		float bark=smoothstep(103.,113.,rest_pos.y+grain*2.7);
		float occlude=.88+.16*bark;
		tint*=occlude*mix(.723+.563*stripe+.328*grain+.323*(beam-.489),1.01,polish);
		n=exposed_normal(VERTEX,n,sharp*(.031*stripe+.012*beam+.005*grain)*(1.-.81*polish));
		rough=.764-.217*polish+.063*grain;
		gloss=.233+.098*polish;
		rim=.022;
		scatter=.012;
	} else {
		rough=(kind==8||kind==11)?.53:.66;
		gloss=.257;
		scatter=(kind==8||kind==11)?.14:.01;
		rim=.046;
	}
	if(kind==8){
		float strand=smoothstep(.034,.49,UV.y);
		tint=mix(vec3(.006,.0031,.0017),tint*.51,strand);
		gloss=.221;
	}
	if((kind==0||kind==1||kind==13)){
		float wave=noise2(rest_pos.xy*vec2(.913,1.63)+rest_pos.z*.635);
		float grain=noise2(rest_pos.xy*vec2(2.311,2.38)+rest_pos.z*.996);
		float edge_fibre=kind==1?fract(147.49*UV.x)*.273:0.;
		float plume_area=smoothstep(8.,11.,-rest_pos.z);
		float face=smoothstep(4.62,8.52,rest_pos.z);
		// Darker back and limber, red-brown forearms on the summer pelage.
		// The underside of the throat and the belly are ivory in the sun.
		float shade=smoothstep(11.62,16.,rest_pos.y+.78*wave+.36*grain);
		float tip=kind==1?smoothstep(.22,.91,UV.y):0.;
		float gold=smoothstep(.021,.116,tint.r-tint.b);
		float soft=smoothstep(7.46,9.41,rest_pos.y);
		float mantle=smoothstep(-8.63,-6.79,rest_pos.z)*(1.-face);
		float chin=smoothstep(3.28,7.44,rest_pos.z)*(1.-smoothstep(10.73,13.07,rest_pos.z));
		float ventral=11.42+.59*chin+.318*smoothstep(-4.81,2.31,rest_pos.z)+.094*sin(rest_pos.z*1.631);
		float underside=1.-smoothstep(ventral-.18,ventral+.624,rest_pos.y+(grain-.536)*.616+edge_fibre+.386*(wave-.53));
		underside*=1.-smoothstep(2.13,3.293,abs(rest_pos.x));
		underside*=soft*smoothstep(-7.41,-4.88,rest_pos.z)*(1.-smoothstep(10.1,12.11,rest_pos.z));
		float ear_tip=smoothstep(15.96,19.86,rest_pos.y)*face;
		float ash=smoothstep(.66,.88,.53*wave+.55*grain+edge_fibre);
		vec3 gray=vec3(dot(tint,vec3(.243,.682,.075)));
		tint=mix(tint,gray,min(.35,.133*gold+.091*shade+.147*plume_area));
		tint*=mix(vec3(1.),mix(vec3(.563,.423,.534),vec3(.326,.268,.319),shade),gold*mantle);
		tint*=mix(vec3(1.),vec3(.748,.563,.611),face*gold);
		tint*=.777+.244*grain+.182*wave;
		tint+=vec3(.019,.011,.008)*(.31+ash)*shade*mantle;
		// Longer dark hairs have a translucent, silvered end. Undercoat and
		// fingers retain their own pigments in the shadow of a branch.
		float rust=mix(.563,.94,.331*grain+.669*wave);
		tint*=1.-.429*plume_area*(1.-tip);
		tint+=plume_area*tip*vec3(.074,.042,.026)*rust*(.409+ash);
		tint+=ear_tip*tip*vec3(.092,.044,.023)*(.334+.794*grain);
		tint=mix(tint,vec3(.763,.711,.603)*(.548+.043*grain+.231*wave+.284*tip)+.073*tint,.766*underside);
		float grip=1.-smoothstep(7.57,9.28+.67*wave,rest_pos.y);
		tint*=mix(vec3(1.),vec3(.276,.245,.238)*(.68+.69*grain),grip);
		if(kind==1){
			float rank=fract(13.357*UV.x);
			if(UV2.y>.847){
				// Guide hairs on the toes retain their narrow pale tips.
				tint=mix(tint,linear_rgb(pigment)*(.229+.267*tip),.687);
			}
			float shade_line=smoothstep(.166,.711,rank)*tip;
			float dark_guard=1.-smoothstep(.231,.614,rank);
			tint*=1.-.477*dark_guard*(.49+.51*tip);
			tint*=mix(vec3(1.),vec3(.911,1.127,1.162),gold);
			float upper=smoothstep(13.67,16.3,rest_pos.y)*(1.-ear_tip);
			tint=mix(tint,vec3(.193,.137,.103)*(.291+.683*grain),upper*(.21+.344*dark_guard));
			tint*=1.-.214*upper;
			tint+=vec3(.124,.081,.036)*shade_line*plume_area*smoothstep(.49,.897,rank);
			tint+=vec3(.081,.061,.045)*smoothstep(.913,.978,fract(71.3*UV.x))*tip*shade;
			float salt=fract(UV.x*479.7);
			float lighter=smoothstep(.942,.987,salt)*smoothstep(.318,.97,UV.y);
			tint+=vec3(.133,.098,.064)*lighter*(.42+.58*shade)*gold;
			scatter*=.822+tip*.495+plume_area*.261;
			gloss*=.809;
			rim*=.781;
		}
	}
	if((kind==0||kind==1||kind==13)&&abs(rest_pos.y-muzzle.y)<4.4*scale&&rest_pos.z>muzzle.z-14.2*scale){
		vec2 mouth=oral_fold(rest_pos);
		float grain=noise2(field*18.36);
		float ridge=noise2(field*vec2(16.92,53.174)+grain*.421);
		float mark=mouth.x+.37*(grain-.5)+.19*(ridge-.5);
		float edge=abs(mark);
		float lip=mouth.y*(1.-smoothstep(.616,2.42,edge));
		float groove=mouth.y*(1.-smoothstep(.219,1.18,edge));
		float wet=lip*(1.-groove)*(.319+.681*smoothstep(-1.6,.147,-mark));
		float spot=pow(1.-smoothstep(.0,.287,abs(grain-.707)),3.)*ridge;
		vec3 skin=vec3(.039,.022,.021)*(.477+.546*ridge+.226*grain);
		tint=mix(tint,skin,(kind==0?.864:.427)*lip);
		tint*=1.-.791*groove;
		rough=mix(rough,.611-.231*wet+.164*ridge,lip);
		gloss=mix(gloss,.127+.316*wet,lip)*(1.-.791*groove);
		scatter*=1.-.895*lip;
		rim*=1.-.99*lip;
		n=exposed_normal(VERTEX,n,sharp*scale*mouth.y*(.0128*wet+.0061*ridge*lip-.021*groove));
		add+=vec3(.023,.016,.009)*spot*wet;
	}
	if(kind==0||kind==1||kind==13){
		// Very soft canopy light in the shaded side of the pelage.
		// The underside receives a low, warmer reflection off the sward.
		vec3 up=mat3(INV_VIEW_MATRIX)*n;
		float sky_weight=smoothstep(-.72,.87,up.y);
		float tr=kind==1||kind==13?1.124:.341;
		float value=dot(tint,vec3(.21,.72,.07));
		vec3 light=mix(vec3(.016,.017,.007),vec3(.039,.049,.063),sky_weight);
		float dark=1.-smoothstep(.025,.183,value);
		add+=light*sqrt(max(vec3(.0),tint))*(.749+.939*dark)*cover*tr;
	}
	ALBEDO=tint*cover;
	NORMAL=n;
	ROUGHNESS=clamp(rough,.074,.978);
	SPECULAR=gloss;
	BACKLIGHT=tint*scatter;
	RIM=rim;
	RIM_TINT=.85;
	EMISSION=add;
}
