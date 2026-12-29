shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float apis_time;
global uniform vec3 apis_nectar;
uniform float royal_fill = 1.0;
uniform float sky_bounce = 1.0;
uniform sampler2D tarsal_pose : filter_nearest, repeat_disable;
uniform sampler2D horizon_map : source_color, filter_linear_mipmap, repeat_enable;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/bee_motion.gdshaderinc"
#include "res://shaders/hind.gdshaderinc"
varying flat int material_id;
varying vec3 local;
varying vec3 pigment;
varying float seed;
varying flat int joint;
varying flat int traits;
varying float tint;
varying float shade_cage;
void vertex(){
	vec4 data=INSTANCE_CUSTOM;
	vec2 layer=bee_layer(data.w);
	data.w=layer.x;
	apis_lod=int(layer.y);
	seed=data.x;
	float t=apis_time;
	float air=clamp(data.z,0.,1.);
	float fan=max(0.,-data.z);
	int planted=int(data.y)-1024;
	float walking=step(0.,data.y)*(1.-air);
	int group=int(UV2.y+.5);
	int flags=int(data.w);
	material_id=int(UV2.x+.5);
	joint=group;
	traits=flags;
	tint=fract(data.w);
	local=VERTEX;
	shade_cage=clamp(COLOR.a,.19,1.);

	pigment=linear_rgb(COLOR.rgb)*mix(.64,1.24,tint);
	pigment.gb*=mix(vec2(.98,.89),vec2(1.11,1.32),.5+.5*cos(seed));
	if(material_id==7 && (flags&1)==0 && fract(data.x*1.319)>.242)VERTEX=vec3(.0,.30,.0);
	float posture=lift(data,t);
	bool sipping=(flags&128)!=0;
	bool visiting=data.y>17.9 && (flags&32)!=0;
	bool feeding=data.y>=16. && !visiting && (flags&96)!=0;
	float meal=feeding?clamp(data.y-16.,0.,1.):0.;
	float phase=feeding?6.7*sin(meal*TAU)*sin(PI*meal):data.y;
	float settle=feeding?smoothstep(0.,.081,meal)*(1.-smoothstep(.909,1.,meal)):0.;
	if(visiting){
		phase=(data.y-18.42)*5.35;
		settle=.844+.137*cos(t*1.266+seed);
	}
	float flower_size=fract(seed)*1.25+.5;
	if((flags&16)!=0 && group==0 && UV2.y>.118){
		// The Bombus scape sweeps about the socket. Its distal articles
		// search the flower independently, even while the insect is at rest.
		float k=sign(local.z);
		float phase_b=t*2.897+seed+k*2.191;
		float delta=.166*sin(phase_b)+.067*cos(phase_b*2.31);
		vec3 elbow=vec3(.562,.362,k*.112);
		vec3 socket=vec3(.441,.292,k*.063);
		float flex=smoothstep(.561,.597,local.x);
		float angle=(.166*sin(t*4.3+seed*3.1+k*.821)+.138)*flex;
		VERTEX.xy=turn(angle)*(VERTEX.xy-elbow.xy)+elbow.xy;
		NORMAL.xy=turn(angle)*NORMAL.xy;
		VERTEX.xy=turn(delta)*(VERTEX.xy-socket.xy)+socket.xy;
		NORMAL.xy=turn(delta)*NORMAL.xy;
		float sweep_b=.184*cos(t*1.94+2.23*k+seed);
		VERTEX.xz=turn(sweep_b)*(VERTEX.xz-socket.xz)+socket.xz;
		NORMAL.xz=turn(sweep_b)*NORMAL.xz;
	}
	float examining=.0;
	if(planted>=2 && (group==1 || group==2 || group==3 || group==4 || group>=11)){
		vec4 state=texelFetch(tarsal_pose,ivec2(36,planted),0);
		examining=state.z*state.w;
	}
	if(group==1) {
		// Pumping abdomen, with an elevated posture during fanning.
		float r=max(0.,-VERTEX.x-.15);
		VERTEX.y+=r*(.018*sin(t*4.34+seed)+.26*fan-.09*air+.107*examining);
		VERTEX.x-=r*.012*sin(t*4.34+seed);
		VERTEX.z+=.011*r*sin(t*2.35+seed);
		// Different workers carry the abdomen at slightly different angles.
		float repose=(flags&24)==0?.059*sin(seed*1.381):0.;
		VERTEX.y+=r*repose*(1.-air);
		if(sipping)VERTEX.y+=.038-.164*r*r-.047*r;
	}else if(group==2 || group==3 || group==4 || group>=11){
		if(group>=13){
			// The glossa slides inside paired sheaths. Only expose the distal
			// portion while the mouthparts are down among the disc flowers.
			vec3 root=vec3(.414,.165,.0);
			float extend=sipping?1.:((flags&32)!=0?smoothstep(.04,.588,settle):0.);
			float tip=sin(TAU*(5.32+.416*sin(seed))*t+seed);
			if(group==14){
				if(material_id==1){
					// The hair tips splay on withdrawal and streamline on extension.
					float spread=cos(TAU*(5.32+.416*sin(seed))*t+seed);
					float amt=smoothstep(.03,1.,UV.y)*smoothstep(.0,.55,extend);
					VERTEX+=NORMAL*(.00305*spread-.00067)*amt;
					VERTEX.y+=(.00261*spread-.00032)*amt;
				}
				VERTEX.y+=(sipping?.022:.058)*smoothstep(.0,.117,.086-VERTEX.y)*(.512+.485*tip);
			}
			if(group==15)VERTEX=mix(VERTEX,root,extend);
			else {
				VERTEX=mix(root,VERTEX,extend);
				float probe=sipping?1.053+.041*sin(t*2.83):extend*(-.136+.144*sin(t*3.23+seed));
				VERTEX.xy=turn(probe)*(VERTEX.xy-root.xy)+root.xy;
				NORMAL.xy=turn(probe)*NORMAL.xy;
			}
		}else if(group!=2){
			float s=(group==3 || group==11)?1.:-1.;
			float offset=seed+1.228*s;
			vec3 socket=vec3(.477,.315,.036*s);
			vec3 pedicel=vec3(.578,.439,.084*s);
			float flick=.31+.69*smoothstep(-.877,.348,sin(t*1.95+offset));
			float sweep=.108*sin(t*3.1+offset)+flick*.169*sin(t*5.92+1.43*offset+s);
			sweep+=examining*(-.285+.074*sin(t*10.47+s));
			float turn_out=s*(.082+.135*sin(t*3.819+offset)+.079*cos(7.7*t+s+offset)-air*.106);
			if(sipping){
				sweep-=.328+.043*sin(1.83*t+seed+s);
				turn_out+=.024*s;
			}
			if(group>=11){
				float curl=s*(.046+.164*sin(5.43*t+offset-.36)+.112*cos(8.931*t-offset))+air*.042*s;
				float flex=.101*cos(3.21*t+offset)+.064*sin(9.314*t+seed+s);
				if(sipping)flex-=.218+.054*cos(2.71*t+s);
				VERTEX.zy=turn(curl)*(VERTEX.zy-pedicel.zy)+pedicel.zy;
				VERTEX.xy=turn(flex)*(VERTEX.xy-pedicel.xy)+pedicel.xy;
				NORMAL.zy=turn(curl)*NORMAL.zy;
				NORMAL.xy=turn(flex)*NORMAL.xy;
			}
			VERTEX.xy=turn(sweep)*(VERTEX.xy-socket.xy)+socket.xy;
			VERTEX.xz=turn(turn_out)*(VERTEX.xz-socket.xz)+socket.xz;
			NORMAL.xy=turn(sweep)*NORMAL.xy;
			NORMAL.xz=turn(turn_out)*NORMAL.xz;
		}
		float examine=(flags&4)>0?.111+.061*sin(2.46*t+seed):0.;
		examine+=examining*(.507+.045*cos(6.7*t+seed));
		examine+=settle*((flags&32)!=0?.339:.244)*(.857+.128*cos(7.26*t+seed)+.347*sin(t*3.23+seed));
		float head_motion=sipping?.091+.022*cos(3.21*t+seed):sin(t*2.63+seed)*.062+examine;
		VERTEX.xy=turn(-head_motion)*(VERTEX.xy-vec2(.215,.309))+vec2(.215,.309);
		VERTEX.xz=turn((sipping?.042:.08)*sin(t*2.11+seed))*(VERTEX.xz-vec2(.203,0.))+vec2(.203,0.);
		NORMAL.xy=turn(-head_motion)*NORMAL.xy;
		NORMAL.xz=turn((sipping?.042:.08)*sin(t*2.11+seed))*NORMAL.xz;
		if(visiting && (group==13 || group==14)){
			// Bend the distal part into one real corolla, raise the tip
			// clear of the lobes and travel to the next feeding site.
			vec3 end=vec3(.482,-.101,.0);
			end.y+=.058*(.512+.485*sin(TAU*(5.32+.416*sin(seed))*t+seed));
			float probe=-.136+.144*sin(t*3.23+seed);
			end.xy=turn(probe)*(end.xy-vec2(.414,.165))+vec2(.414,.165);
			end.xy=turn(-head_motion)*(end.xy-vec2(.215,.309))+vec2(.215,.309);
			end.xz=turn(.08*sin(t*2.11+seed))*(end.xz-vec2(.203,.0))+vec2(.203,.0);
			end.y+=posture;
			float portion=smoothstep(.002,.266,.165-local.y);
			VERTEX+=(apis_nectar-end)*portion;
		}
	}else if(group>=5 && group<=10) {
		int pair=(group-5)/2;
		float side=(group==5 || group==7 || group==9)?1.:-1.;
		float tripod=side*(pair==1?-1.:1.);
		float grip=1.-smoothstep(.0,.206,VERTEX.y);
		float gait=cos(phase)*tripod;
		float step_height=pow(max(0.,sin(phase)*tripod),1.25);
		int section=int(round((UV2.y-float(group))*16.));
		vec4 state=vec4(0.,phase,0.,0.);
		vec3 rest_normal=NORMAL;
		float breathing=posture;
		if(planted>=2)state=texelFetch(tarsal_pose,ivec2(36,planted),0);
		if((flags&242)==0){
			// A planted foot travels backwards in body coordinates while
			// the other tripod swings forward. This is also the far LOD.
			float f=fract(state.y);
			float swing=mod(floor(state.y)+(tripod>0.?0.:1.),2.)<.5?1.:0.;
			float w=smoothstep(.078,.922,f);
			walking=step(0.,state.y)*(1.-air);
			gait=(.5-f+swing*(2.*w-1.))*(.166/.078);
			step_height=swing*3.26*w*(1.-w);
		}
		if(pair==2 && section>0){
			float scale=length(MODEL_MATRIX[0].xyz);
			float offset=visiting?(data.y-18.42)*.25/scale:0.;
			float growth=feeding?smoothstep(.0,.72,meal):1.;
			bool invisible=material_id==3 && ((flags&1)==0 || growth<.018);
			if(material_id==3){
				vec3 load=local-vec3(-.218,.234,.372*side);
				VERTEX+=load*(growth*(.937+.083*cos(seed*2.6))-1.);
			}
			hind_foot(VERTEX,NORMAL,section,side,flags,scale,flower_size,offset,visiting,walking*.078*gait,walking*.078*step_height,air,posture);
			if(invisible)VERTEX=vec3(.0,.287,.0);
		}else {
		VERTEX.x+=walking*grip*(.078*gait);
		VERTEX.y+=walking*grip*.078*step_height;
		VERTEX.x-=air*grip*(pair==0?.113:.156);
		VERTEX.y+=air*grip*(pair==2?.048:.105);
		VERTEX.z*=1.-air*grip*.32;
		posture*=1.-grip;
		if((flags&16)!=0){
			float land=1.-air;
			if(pair==2){
				VERTEX.x+=.216*grip*land;
				VERTEX.z+=.091*side*grip*land;
			}
			float scale=length(MODEL_MATRIX[0].xyz);
			float flower=seed<2.9?1.07:(seed<4.?1.2:.67);
			float r=length(VERTEX.xz*scale-vec2(.294,0.))/flower;
			VERTEX.y+=grip*land*(surface_of_disc(r)*flower+.039)/scale;
		}
		if((flags&32)!=0){
			// Project each tarsus onto the domed disc, including the uphill
			// inclination of the body and the size of the host inflorescence.
			float contact=grip*(1.-air);
			if(pair==2){
				VERTEX.x+=contact*.171;
				VERTEX.z+=.049*contact*side;
			}
			float scale=length(MODEL_MATRIX[0].xyz);
			vec2 foot=turn(.221)*VERTEX.xy;
			float offset=visiting?(data.y-18.42)*.25/scale:0.;
			float reach=visiting?.167:.279;
			float r=length(vec2(foot.x+offset*cos(.221)-reach,VERTEX.z)*scale)/flower_size;
			float disc=surface_of_disc(r)-.111*smoothstep(.70,.963,r);
			float upper=visiting?.033:.038;
			VERTEX.y+=contact*(disc*flower_size/scale+upper-sin(.221)*(VERTEX.x+offset))/cos(.221);
		}
		if((flags&64)!=0){
			float contact=grip*(1.-air);
			float scale=length(MODEL_MATRIX[0].xyz);
			float r=length(vec2(VERTEX.x*scale/flower_size-.641,VERTEX.z*scale/flower_size));
			float ring=mix(.18,-.034,smoothstep(.33,.555,r))-.16*smoothstep(.96,1.30,r);
			VERTEX.y+=contact*((ring-.067)*flower_size/scale-.027*VERTEX.x);
		}
		if(sipping){
			VERTEX.x+=grip*(pair==2?.091:(pair==0?-.048:.056));
			VERTEX.y+=.027*(1.-grip);
			float x=VERTEX.x;
			float z=VERTEX.z;
			float rib=z+.599;
			float leaf=.061*z*z-.018*x*x+.015*sin(5.1*x+1.97*z)*sin(5.3*z)+.011*sin(x*11.3+z*13.4)*z*z;
			leaf+=.052*exp(-411.*rib*rib)-.087*exp(-5.3*rib*rib)+.011;
			VERTEX.y+=grip*leaf;
		}
		if(material_id==3){
			float growth=feeding?smoothstep(.0,.72,meal):1.;
			if((flags&1)==0 || growth<.018) VERTEX=vec3(.0,.30,.0);
			else {
				vec3 load=local-vec3(-.25,.167,.307*side);
				VERTEX+=load*(growth*(.92+.098*cos(seed*2.6))-1.);
			}
		}
		}
		if(planted>=2 && section!=0 && !(material_id==3 && (flags&1)==0)){
			// Keep every vertex in one cuticle segment, hair or pollen pellet
			// on the same transform as the corresponding solved link.
			int link=abs(section);
			int slot=(group-5)*6+link-1;
			vec3 a=texelFetch(tarsal_pose,ivec2(slot,int(state.x)),0).xyz;
			vec3 b=texelFetch(tarsal_pose,ivec2(slot+1,int(state.x)),0).xyz;
			vec3 c=texelFetch(tarsal_pose,ivec2(slot,planted),0).xyz;
			vec3 d=texelFetch(tarsal_pose,ivec2(slot+1,planted),0).xyz;
			c.y+=breathing*(1.-smoothstep(.0,3.,float(link-1)));
			d.y+=breathing*(1.-smoothstep(.0,3.,float(link)));
			vec3 v=b-a;
			vec3 r=d-c;
			float k=dot(local-a,v)/max(dot(v,v),.000001);
			vec3 art=c+map_segment(local-a-k*v,v,r)+k*r;
			VERTEX=mix(VERTEX+vec3(0.,posture,0.),art,state.w);
			NORMAL=normalize(mix(NORMAL,map_segment(rest_normal,v,r),state.w));
			posture=.0;
		}
	}
	if(sipping && group==0)VERTEX.y+=.026;
	VERTEX.y+=posture;
	VERTEX+=flower_offset(MODEL_MATRIX,data,t);
}
void fragment() {
	if(apis_lod!=0 && skip_lod_sample(FRAGCOORD.xy))discard;
	vec3 n=normalize(FRONT_FACING?NORMAL:-NORMAL);
	vec3 c=clamp(pigment,vec3(0.),vec3(1.43));
	float rough=.49,spec=.38;
	float rim=0.;
	float d=length(VERTEX);
	vec2 uv=vec2(local.x+.37*local.z,local.y+.612*local.z);
	vec2 fine_uv=uv*263.+seed;
	float fine=1.-smoothstep(.00132,.0071,length(fwidth(uv)));
	float q=noise2(fine_uv);
	float strand=noise2(fine_uv*vec2(.27,1.46)+.94*q);
	float broad=noise2(uv*43.+.18*strand);

	// Per-vertex hemisphere integral evaluated on the sculpt in Blender.
	float access=clamp(shade_cage,.19,1.);
	float ao=.19+.81*access;
	c*=.77+.23*access;
	bool royal=(traits&8)!=0;
	bool wild=(traits&16)!=0;
	if(material_id==1){
		// Filtered fibre colour and forward scattering along the light-facing edge.
		n=normalize(NORMAL);
		rough=.626+.13*strand;
		spec=.17;
		rim=.025;
		float coat=smoothstep(.145,.422,local.y);
		float blond=.5+.5*sin(seed*2.7+.17);
		float location=joint==0?.774:(joint==2?.369:.241);
		vec3 cream=vec3(1.+.267*blond,1.321+.389*blond,1.523+.749*blond);
		c*=mix(vec3(1.),cream,coat*location);
		if(joint==2){
			float honey=(traits&32)!=0?.86:.22+.14*blond;
			c*=mix(vec3(1.),vec3(1.02,.826,.621),honey);
			float behind=(1.-smoothstep(.338,.387,local.x))*smoothstep(.11,.161,abs(local.z));
			c*=mix(vec3(1.),vec3(.808,.729,.658),behind);
		}
		// The shaft is round. Give its lit half a narrow pearly reflection.
		vec2 tip=clamp(UV,vec2(0.),vec2(1.));
		float edge=abs(2.*tip.x-1.);
		float broadside=1.-pow(edge,3.);
		float transition=mix(.78,1.21,tip.y);
		float gold=sin(seed*4.391+local.x*36.+local.y*71.+11.4*local.z);
		float sparkle=pow(clamp(dot(n,normalize(VIEW+vec3(-.41,.63,.364))),0.,1.),7.);
		float fringe=pow(clamp(1.-abs(dot(n,VIEW)),0.,1.),3.);
		c*=.868+.166*strand+.081*gold;
		c*=mix(.911,1.104,broadside);
		EMISSION+=sky_bounce*(.009+.048*sparkle+.042*fringe)*transition*sqrt(max(c,vec3(.0)))*vec3(1.,.908,.785)*access;
		BACKLIGHT=c*vec3(.54,.505,.413)*transition;
		c=mix(c,vec3(dot(c,vec3(.339,.509,.152))),.19)*.891;
		ao*=.79+.21*tip.y;
	}else if(material_id==8){
		// Split the pin light of the sky across the curved lens caps.
		// These are the normals of the six sides. Corners are at 30 + 60*k degrees.
		float r=max(abs(UV.x),dot(abs(UV),vec2(.5,.8660254)));
		float edge=smoothstep(.682,.893,r);
		float center=1.-smoothstep(.0,.793,length(UV));
		float facing=clamp(dot(n,VIEW),0.,1.);
		c*=mix(vec3(.547,.758,.867),vec3(.739,.521,.448),smoothstep(.51,.91,facing));
		c*=1.037-.354*edge+.028*center;
		c*=.89+.166*q;
		c*=vec3(1.21,1.017,.939);
		c+=vec3(.00143,.00115,.00078)*center;
		// Higher-angle rays reflect cool sky above the dark melanin. Let
		// each cap break the reflection into small displaced pin lights.
		vec3 ray=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.)).xyz;
		float horizon=1.-smoothstep(-.391,.109,ray.y);
		float sunward=clamp(dot(ray,normalize(vec3(-.715,.665,.61))),0.,1.);
		float glint=smoothstep(.957,.99935,sunward);
		float roundness=(1.-edge*.729)*(.629+.371*center);
		float ground=horizon*roundness*sky_bounce;
		float glaze=smoothstep(.0,.581,ray.y)*roundness*sky_bounce;
		EMISSION+=vec3(.0099,.0038,.00187)*ground;
		float prismatic=clamp(.24+.43*ray.x+.35*strand+.19*center,.0,1.);
		vec3 colour=mix(vec3(.393,.634,.705),vec3(.503,.353,.294),prismatic);
		EMISSION+=colour*glaze*(.008+.015*center);
		// Reflect the panoramic sky about the individual facet normal.
		// Lower facets pick up the colour of the board, the leaf or disc.
		vec2 hp=vec2(.6+(atan(ray.x,ray.z)+.76)/TAU,acos(clamp(ray.y,-1.,1.))/PI);
		vec3 hdr=textureLod(horizon_map,hp,4.76+.733*edge).rgb;
		float fresnel=pow(1.-facing,3.8);
		float band=(1.-smoothstep(-.433,.2,ray.y));
		bool nectar=(traits&32)!=0;
		bool leaf=(traits&128)!=0;
		vec3 below=(nectar||wild)?vec3(.47,.266,.017):(leaf?vec3(.146,.233,.038):vec3(.241,.148,.085));
		if(wild)below*=vec3(.513,.47,.588);
		vec3 reflection=mix(min(hdr,vec3(2.36)),below,.76*band);
		EMISSION+=sky_bounce*roundness*(.049+.081*fresnel)*reflection;
		float point=.138*pow(sunward,127.)+.28*pow(sunward,461.)+.696*pow(sunward,1379.);
		EMISSION+=sky_bounce*point*roundness*mix(vec3(.822,.971,1.),vec3(1.,.914,.866),prismatic);
		float inner=smoothstep(.198,.264,local.y)*(1.-smoothstep(.338,.393,local.y));
		float red_eye=.62+.38*cos(seed*1.94+.711);
		c+=vec3(.0104,.00286,.00081)*(1.-.7*inner)*(.614+.923*red_eye);
		c*=1.08-.41*inner;
		c*=.901+(.334*strand-.08)*center;
		c*=mix(vec3(1.16,.877,.871),vec3(.893,1.012,.93),smoothstep(.247,.369,local.y));
		rough=.198+.106*edge+.035*q+.033*(1.-glint);
		if(wild){
			float light_dot=max(.0,dot(ray,normalize(vec3(.091,.923,-.317))));
			EMISSION+=sky_bounce*(.055*pow(light_dot,11.)+.084*pow(light_dot,54.))*vec3(.892,.946,1.)*roundness;
			rough=.176+.153*edge+.041*q;
		}
		spec=.496-.241*edge;
		ao=1.-edge*.29;
	}else if(material_id==9){
		rough=.397+.133*strand;
		spec=.272;
		BACKLIGHT=c*.915;
		c*=vec3(1.203,1.123,.915)*(.811+.323*strand);
		float downward=1.-smoothstep(.188,.335,local.y);
		EMISSION+=sky_bounce*vec3(.133,.098,.039)*downward*(.19+q*.69);
	}else if(material_id==10){
		// Ocelli have one curved lens apiece.
		float glint=pow(1.-clamp(dot(n,VIEW),0.,1.),2.);
		rough=.168+.033*broad;
		spec=.649;
		c*=vec3(.631,.756,.879);
		c+=vec3(.016,.017,.024)*glint;
	}else if(material_id==11){
		float pit=noise2(uv*597.+q*.174);
		float scute=smoothstep(.669,.84,pit);
		float dimple=noise2(uv*293.5+q*.339);
		c*=.853+.386*dimple-.527*scute;
		rough=.279+.269*dimple;
		spec=.399;
		n=normalize(n+vec3(pit-.5,dimple-.5,strand-.5)*fine*.317);
		// Dark median stripe flanked by polished, punctate fields.
		if(local.y>.191 && local.y<.308 && local.x>.418){
			vec2 plate=local.zy*vec2(152.,144.);
			float rim=smoothstep(.023,.055,abs(local.z)+.004*(strand-.5));
			float field=smoothstep(.196,.213,local.y)*(1.-smoothstep(.283,.304,local.y));
			vec2 pocket=fract(plate+.375*vec2(pit,dimple)+.12*sin(plate.yx*.83))-.5;
			float pore=1.-smoothstep(.088,.353,length(pocket));
			float roughness=(.63+.37*strand)*(1.-pore*.549);
			c*=mix(vec3(.924,.787,.728),vec3(1.086,1.18,1.28),rim);
			c*=.77+.64*roughness;
			float fill=sky_bounce*(.43+.57*field)*(.34+.931*rim);
			EMISSION+=vec3(.039,.035,.028)*fill*roughness;
			rough=.246+.229*pit+.215*pore;
			spec=.448;
			n=normalize(n+vec3(pocket.x,pocket.y,pit-.5)*(.21+.437*pore)*fine);
		}
	}else if(material_id==12){
		float pits=noise2(uv*716.);
		float linen=noise2(uv*vec2(653.,131.));
		c*=.671+.334*pits+.378*linen;
		rough=.271+.193*linen;
		spec=.433;
		c*=vec3(.862,.914,.958);
		n=normalize(n+vec3(pits-.5,linen-.5,.0)*.099*fine);
	}else if(material_id==2){
		// A triangular lattice of corneal lenses follows the cheek.
		vec2 cells=UV*vec2(59.8,105.08);
		vec2 grid=vec2(1.,1.732051);
		vec2 a=mod(cells,grid)-.5*grid;
		vec2 b=mod(cells+.5*grid,grid)-.5*grid;
		vec2 df=dot(a,a)<dot(b,b)?a:b;
		float dist=max(abs(df.x),dot(abs(df),vec2(.5,.8660254)));
		float ridge=smoothstep(.372,.501,dist);
		float res=1.-smoothstep(.53,1.54,max(fwidth(cells.x),fwidth(cells.y)));
		float lens=hash12(floor((cells-df)*vec2(2.,1.1547)+.5))-.5;
		c*=vec3(.67,.773,.88)*(.87+q*.26+res*(lens*.365-.09*ridge));
		float edge=pow(1.-clamp(dot(n,VIEW),0.,1.),2.);
		c+=vec3(.004,.003,.002)*edge;
		rough=.232+res*(.176*ridge+.067*lens)+.039*broad;
		spec=.605;
		n=relief(VERTEX,n,UV,df*vec2(-.136,.122)*res);
	}else if(material_id==13){
		float spin=noise2(uv*583.);
		c*=vec3(1.36,1.33,.75)*(.899+.32*spin);
		rough=.725;
		spec=.206;
		BACKLIGHT=c*.53;
		EMISSION=c*.069;
		n=normalize(n+vec3(q-.5,spin-.5,0.)*.391);
	}else if(material_id==3 || material_id==7){
		float wax=noise2(uv*95.+vec2(13.13,.685));
		float grain=noise2(uv*491.+vec2(7.46,92.01));
		float amber=.44+.28*cos(seed*3.86)+.35*wax;
		c*=vec3(1.,1.28-.45*amber,.94+.78*amber);
		c*=.487+.61*grain+.33*broad;
		c.gb*=vec2(1.109,.849);
		rough=.81;
		spec=.217;
		EMISSION=c*.025;
		BACKLIGHT=c*.26;
		float lump=.51*grain+.16*wax+.33*strand;
		float pore=smoothstep(.694,.839,lump);
		c*=.923+.131*broad-.39*pore;
		if(material_id==3){
			float oats=noise2(uv*281.+strand*.93);
			float recess=smoothstep(.609,.834,grain*.47+oats*.53);
			c*=mix(vec3(1.039,1.047,.917),vec3(.764,.579,.728),recess*.823);
			c*=1.061+.372*(oats-.51);
			n=normalize(n+vec3(oats-.5,q-.5,grain-.5)*.753*fine);
		}
		n=normalize(n+vec3(grain-.5,strand-.5,broad-.5)*.581*fine);
	}else{
		// Minute pits, polished areas and a less reflective undercoat.
		float sim=material_id==4?.0:1.;
		float fuzzy=sim*float(joint==0 || joint==2);
		float humeral=smoothstep(.28,.50,local.y);
		float dark_spot=1.-smoothstep(.036,.103,length((local.xy-vec2(.073,.451))*vec2(.89,1.22)));
		if(joint==1){
			float t=-local.x;
			float line=noise2(vec2(t*82.,(local.z+local.y*.416)*571.)+q*.26);
			float dark=royal?.92:mix(.41,1.22,tint);
			c*=mix(vec3(dark,dark*1.055,dark*1.14),vec3(.97,.976,.93),.42);
			c*=1.+(.63*(line-.5)+.26*(q-.5))*fine+.28*(broad-.5);
			if(!royal && !wild){
				// Melanin occupies varying fractions of the tergites. Pale
				// bands formed by the short abdominal setae keep their colour.
				float variation=.5-.5*cos(seed*1.918);
				float coverage=clamp(.149+.523*variation+.171*(1.-tint),.0,.925);
				float shade=smoothstep(.22,.74,t)*.22;
				float copper=smoothstep(.028,.189,c.r-c.b);
				float scallop=clamp(.752+.32*broad+.139*sin(t*79.+local.y*18.),.43,1.);
				c*=1.-coverage*copper*scallop*(.896+shade);
				c.gb*=mix(vec2(.943,.933),vec2(1.056,1.27),variation);
			}
			float plates=smoothstep(.21,.83,UV.y)*(1.-smoothstep(.926,1.,UV.y));
			rough=.344+.132*(line-.5)*fine+.041*broad+.059*(1.-plates);
			rough+=royal?-.124:.047;
			spec=royal?.527:.346;
			ao*=.7+.3*smoothstep(.163,.257,t);
			if(royal) c*=vec3(1.,.959,.913);
		} else {
			float pores=q*.29+broad*.21+strand*.5;
			c*=.788+.447*pores;
			if(fuzzy>.5){
				float shadow=royal?.1:(wild?.2:.77);
				rough=.532+.21*strand;
				spec=.21;
				float dorsal=joint==0?smoothstep(.363,.489,local.y)*dark_spot:0.;
				c*=1.-shadow*.37*dark_spot;
				if(!wild && joint==0){
					float pits=smoothstep(.684,.902,noise2(uv*471.+1.736*q));
					rough=mix(rough,.178+.146*pores+.217*pits,dorsal);
					spec=mix(spec,.543,dorsal);
					c*=1.-.41*dorsal*pits;
				}
				vec3 undercoat=vec3(.212,.137,.069)*(.22+strand*.77);
				c=mix(c,undercoat,(joint==0?.198:.097)*shadow*(1.-.874*dorsal));
				if(royal&&joint==0){rough-=.337*humeral;spec+=.35*humeral;fuzzy*=.271;}
			} else {
				c*=vec3(.827,.833,.873);
				rough=.263+.283*pores;
				spec=.417;
				if(joint>=5 && joint<=10){
					float chitin=smoothstep(.028,.065,local.y);
					c*=mix(vec3(.929,.855,.793),vec3(.673,.737,.819),chitin);
					rough=.209+.193*pores;
					spec=.487;
				}
			}
		}
		n=normalize(n+vec3(q-.5,strand-.5,0.)*fine*(.182+.309*fuzzy));
	}
	if(royal && (joint==1 || joint==0) && material_id==0){
		float returned=dot(reflect(-VIEW,n),normalize(vec3(.303,.234,.941)));
		float diffuser=smoothstep(.909,.9994,returned)*.071+smoothstep(.995,.99986,returned)*.278;
		EMISSION=vec3(.972,.926,.879)*diffuser*clamp(royal_fill,0.,1.24);
	}
	float dust=(traits&1)>0?1.:(wild?.61:.047);
	if(material_id==1 || material_id==4 || material_id==0){
		float flour=noise2((local.xy+local.z*vec2(.92,.731))*579.+seed);
		float clustered=smoothstep(.771,.933,flour)*smoothstep(.44,.84,broad);
		float ankle=(joint>4 && joint<11)?1.:.0;
		float shin=smoothstep(.031,.126,local.y)*ankle;
		float speck=smoothstep(.809,.86,flour)*(.43+.57*broad);
		float stain=clamp(clustered*.53+speck*shin*(.641+.22*strand),0.,1.);
		c=mix(c,vec3(.882,.516,.074),stain*fine*dust);
	}
	// Flecks of loose pollen on the scapes. Minute glints catch the sun
	// along the dark articulations, with a warmer, polished basal joint.
	if(material_id==4 && (joint==3 || joint==4 || joint==11 || joint==12 || (joint==2 && local.y>.291 && local.x>.447))){
		vec2 grain=local.xy+local.z*vec2(.59,-.84);
		float scab=noise2(grain*1082.);
		float fleck=smoothstep(.853,.981,noise2(grain*579.+seed))*(.48+.52*scab)*fine;
		float socket=1.-smoothstep(.014,.041,length(vec2(abs(local.z)-.036,local.y-.315)));
		c*=.683+.76*scab+.363*socket;
		c=mix(c,vec3(.884,.672,.342),.861*fleck);
		EMISSION+=(vec3(.0076,.0051,.0038)*(.44+.65*scab)+vec3(.014,.006,.003)*socket)*sky_bounce;
		rough=.225+.206*scab;
		spec=.47;
		n=normalize(n+vec3(scab-.5,q-.5,.0)*.226*fine);
	}
	// Warm diffuse light returned by the flight board under the head.
	if((joint==2 || joint==3 || joint==4 || joint>=11) && material_id!=2 && material_id!=8 && material_id!=10){
		float jaw=smoothstep(.335,.478,local.x)*(1.-smoothstep(.285,.464,local.y));
		float hair=material_id==1?.783:1.011;
		float fill=.739*sky_bounce+.286*clamp(royal_fill,0.,1.22)*(1.-sky_bounce);
		EMISSION+=(c*vec3(.771,.713,.62)+vec3(.017,.015,.013)*jaw)*(.21+.792*jaw)*fill*hair;
	}
	float belly=smoothstep(.047,.326,local.y);
	ao*=.61+.39*belly;
	c*=.763+.237*belly;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	c=apis_shadow_colour(c,.24*sky_bounce);
	EMISSION=apis_shadow_colour(EMISSION,.45*sky_bounce);
#endif
	ALBEDO=c;
	NORMAL=n;
	ROUGHNESS=rough;
	SPECULAR=spec;
	RIM=rim;
	RIM_TINT=.75;
	AO=ao;
	AO_LIGHT_AFFECT=.32;
}
