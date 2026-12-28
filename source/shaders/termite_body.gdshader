shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"

uniform vec3 head_center;
uniform vec3 head_size;
uniform float limb_scale = 1.;
uniform int morph = 0;
// Observation time, individual phase, stride phase, and weight on the feet.
instance uniform vec4 pose = vec4(0.);
varying flat int surface_kind;
varying flat int part;
varying vec3 pigment;
varying vec3 rest;
varying float local_ao;
varying vec2 arc;

mat2 sweep(float radians_) {
	float a = cos(radians_);
	float b = sin(radians_);
	return mat2(vec2(a,b),vec2(-b,a));
}

// Offset rows form the tightly packed corneal facets on the royal eyes.
vec2 facet_center(vec2 p) {
	vec2 repeat=vec2(1.,1.732051);
	vec2 a=mod(p,repeat)-repeat*.5;
	vec2 b=mod(p-repeat*.5,repeat)-repeat*.5;
	return dot(a,a)<dot(b,b)?a:b;
}

void vertex(){
	rest=VERTEX;
	local_ao=COLOR.a;
	arc=UV;
	surface_kind=int(UV2.x+.5);
	part=int(UV2.y+.5);
	int joint=part;
	float t=pose.x;
	float seed=pose.y;
	float walk=pose.w;
	pigment=linear_rgb(COLOR.rgb)*mix(.839,1.184,.5+.5*cos(seed*2.12));
	pigment.gb*=vec2(1.)+vec2(.093,.156)*sin(seed+1.);
	if(morph==0){
		float amber=smoothstep(.04,.987,.5+.5*sin(seed*3.411));
		pigment*=mix(vec3(.79,.657,.603),vec3(1.34,1.416,1.68),amber);
	}
	float breath=sin(t*3.23+seed);
	float dx=.0023*limb_scale*walk*sin(pose.z);
	float dy=limb_scale*(.0011*breath+.0028*walk*cos(2.*pose.z));
	if(joint>=7){
		// Alternating tripods. The foot stays down as it moves back and
		// follows a higher return arc. The femur travels less than the tibia.
		float side=(joint<10)?-1.:1.;
		float a=pose.z+((joint%2)==0?PI:0.);
		float rise=max(0.,-cos(a));
		float step_z=asin(clamp(sin(a),-.999,.999))*.03375;
		float idle=smoothstep(.72,.998,sin(2.2*t+seed+float(joint)*1.57))*(1.-walk);
		float lift=walk*rise*rise+.41*idle;
		VERTEX.z+=limb_scale*UV.x*(walk*step_z+.014*idle);
		VERTEX.x+=limb_scale*side*lift*.011*UV.x+dx*(1.-UV.x);
		VERTEX.y+=limb_scale*.034*UV.y*lift+dy*(1.-UV.y);
		NORMAL.xz=sweep(-side*walk*step_z*4.2)*NORMAL.xz;
	}else if(joint==1){
		if(morph==4){
			// Mobile contractions of the distended membranes between the
			// queen's small, sclerotised dorsal and ventral plates.
			float u=clamp((VERTEX.z+2.8)/6.3,0.,1.);
			float zone=smoothstep(.03,.24,u)*(1.-smoothstep(.88,.994,u));
			float pump=sin(2.16*t-2.85*VERTEX.z);
			VERTEX.x+=zone*(.014*pump*VERTEX.x+.012*cos(1.48*t-1.42*VERTEX.z));
			VERTEX.y*=1.+zone*(.016*pump+.010*breath);
			VERTEX.y-=.047*smoothstep(.04,.19,u)*(1.-smoothstep(.85,1.,u));
			VERTEX.z+=zone*.014*cos(2.16*t-2.85*VERTEX.z);
		}else{
			float r=max(0.,VERTEX.z);
			VERTEX.x+=dx+r*(.024*walk*sin(pose.z+.34)+.009*sin(t*2.31+seed));
			VERTEX.y+=dy+r*.018*breath;
		}
	}else{
		if(joint>=2){
			if(joint==5 || joint==6){
				// Moniliform antennae sweep independently from the scape,
				// bending more strongly towards the tip.
				float side=joint==5?-1.:1.;
				float clock=t*(5.17+.59*sin(seed))+.91*seed+side*2.1;
				float feel=smoothstep(-.46,.881,sin(t*(1.726+.116*side)+seed+side*.267)+.196*sin(t*4.116+seed));
				float tap=smoothstep(.011,.96,sin(t*2.526+1.6*seed+side*.87));
				clock+=sin(.394*clock)*.941+tap*.49;
				vec3 socket=head_center+head_size*vec3(.778*side,.02,-.673);
				vec3 stem=VERTEX-socket;
				float bend=smoothstep(.035,.31,length(stem)/limb_scale);
				float yaw=side*(.173*sin(clock)+.073*cos(clock*2.13)+bend*.161*sin(.81*clock)-.288*feel+.032);
				float pitch=.082+.123*sin(clock*.81+1.)+bend*.088*cos(1.21*clock)-.057*tap;
				float tip=smoothstep(.097,.279,length(stem)/limb_scale);
				yaw+=tip*side*(.114*sin(clock*1.548)-.136*tap);
				pitch+=tip*(.097*sin(clock*1.74+.8)+.176*feel);
				stem.xz=sweep(yaw)*stem.xz;
				stem.yz=sweep(pitch)*stem.yz;
				VERTEX=socket+stem;
				NORMAL.xz=sweep(yaw)*NORMAL.xz;
				NORMAL.yz=sweep(pitch)*NORMAL.yz;
			}else if(joint==3 || joint==4){
				float sign_x=joint==3?-1.:1.;
				vec3 pivot=morph==1?vec3(.074*sign_x,.171,-.375):head_center+head_size*vec3(.45*sign_x,-.26,-.66);
				float gape=smoothstep(-.31,.966,sin(1.763*t+seed+.637*cos(.939*t+seed)));
				float flash=smoothstep(.57,1.,sin(t*3.419+seed*.78));
				float chew=.59+.41*sin(4.861*t+seed+.998*sin(1.371*t));
				float a=sign_x*(morph==1?(.028+.261*gape+.069*flash):(.102*chew*smoothstep(-.56,.946,sin(1.96*t+seed))+ .032));
				VERTEX.xz=pivot.xz+sweep(a)*(VERTEX.xz-pivot.xz);
				NORMAL.xz=sweep(a)*NORMAL.xz;
			}
			vec3 neck=head_center+head_size*vec3(0.,0.,.75);
			float yaw=(morph==1?.093:.041)*sin(2.17*t+seed+.54*cos(4.31*t));
			float pitch=.035*cos(4.46*t+seed)+.015*walk*sin(pose.z);
			VERTEX.xz=neck.xz+sweep(yaw)*(VERTEX.xz-neck.xz);
			VERTEX.yz=neck.yz+sweep(pitch)*(VERTEX.yz-neck.yz);
			NORMAL.xz=sweep(yaw)*NORMAL.xz;
			NORMAL.yz=sweep(pitch)*NORMAL.yz;
		}
		VERTEX.xy+=vec2(dx,dy);
		if(joint==5 || joint==6){
			VERTEX.y=max(VERTEX.y,.004*limb_scale);
		}
	}
}

void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 c=pigment;
	// Coordinate frames stay on the cuticle as the animal moves.
	vec2 p=rest.xy+rest.z*vec2(.613,-.893);
	vec2 q=rest.xz+rest.y*vec2(-.523,.719);
	float pixel=length(fwidth(rest));
	float detail=1.-smoothstep(.0012,.012,pixel);
	float grain=noise2(p*277.+.36);
	// The dark food column, transmitted light and flecks of soil all
	// stay in the local coordinates of the individual.
	float variety=fract(sin(53.162*pose.y)*317.722);
	float age=fract(sin(71.841*pose.y)*411.922);
	float face=1.-clamp(dot(n,VIEW),.0,1.);
	float pores=noise2(q*347.+8.17);
	float waves=noise2(p*38.1+pose.y);
	float rough=.35;
	float spec=.42;
	float scattering=.04;
	float relief_power=.119;
	float scatter_radius=.0;
	float vitreous_mask=.0;
	float contrast=clamp(1.-pixel*23.,0.,1.);
	float under=smoothstep(.003,.101*limb_scale,rest.y);
	float ambient=(.49+.51*under)*mix(.263,1.,local_ao);
	if(surface_kind==0 || surface_kind==6){
		// Soft tissue: slightly warmer seams, cooler milk-coloured highlights.
		float scale=(surface_kind==6)?1.:4.6;
		float cloudy=noise2(q*scale*6.71+noise2(p*6.81));
		float mottled=noise2(p*scale*13.9+cloudy);
		vec2 folds=vec2((rest.x+rest.y*.68)*38.,rest.z*153.)*scale;
		float fold=noise2(folds+1.49*cloudy);
		float ridge=noise2(folds*.63+2.0*mottled);
		c*=mix(vec3(.77,.64,.56),vec3(1.16,1.17,1.23),.63*cloudy+.37*mottled);
		c*=1.0+.14*(ridge-.5)+.12*(waves-.5);
		rough=.326+.123*cloudy+.047*grain;
		scattering=.376;
		spec=.311;
		scatter_radius=.032;
		if(surface_kind==0&&part==1&&morph<3){
			float t=rest.z/limb_scale;
			float band=sin(187.124*t+1.08*cloudy+pores*.28)*.5+.5;
			float heart=exp(-pow(abs(rest.x*.66+.018*sin(t*34.)+.008*mottled)*27./limb_scale,2.));
			float shadow=smoothstep(.061,.108,t)*(1.-smoothstep(.212,.284,t))*heart;
			c*=1.-.219*shadow;
			c*=.874+.221*band;
			float depth=.026+.129*mottled;
			c+=vec3(.132,.073,.028)*depth*under*shadow;
			float fold_light=pow(abs(band-.46),2.);
			float axis=(rest.x/limb_scale+.009*sin(43.2*t+variety*4.62));
			float col=1.-smoothstep(.007,.044,abs(axis));
			float core=col*smoothstep(.011,.133,t)*(1.-smoothstep(.212,.306,t));
			float fill=smoothstep(.21,.828,age+cloudy*.17);
			c*=1.-core*(.14+.532*fill)*(.716+.49*mottled);
			c=mix(c,c*vec3(1.11,1.27,1.497),fold_light*1.41);
			scattering+=.154*(1.-shadow);
			scatter_radius+=.062*(1.-core);
			rough+=.047*age-.04;
		}
		relief_power=.071;
		n=normalize(n+detail*vec3(fold-.5,ridge-.5,0.)*.132);
		if(surface_kind==6){
			// Broad, gently wrinkled membranes and fine irregular longitudinal folds.
			float membrane_fine=1.-smoothstep(.004,.024,pixel);
			vec2 w=vec2(rest.x*.67+rest.y*.91,rest.z);
			float swell=noise2(w*9.2+ridge);
			float wavy=noise2(w*vec2(153.,13.)+waves*1.83+swell);
			float wrinkle=noise2(w*vec2(247.,25.)+waves*1.1-wavy);
			float pores_m=pow(max(0.,2.*wavy-1.),3.)*membrane_fine;
			float folds_phase=rest.z*8.974+.31*sin(rest.x*3.718+rest.y*5.68)+noise2(w*9.)*.309;
			float trace=(.5+.5*cos(folds_phase));
			float tissue=noise2(w*vec2(21.3,17.1)+swell);
			float patches=noise2(w*vec2(3.43,5.86)+tissue*.496);
			float lacunae=smoothstep(.49,.88,patches+.23*pow(tissue,2.));
			float rib=pow(max(.0,trace),3.12);
			c*=mix(vec3(.891,.774,.631),vec3(1.029,1.021,1.02),swell+.308);
			c*=mix(vec3(1.),vec3(.776,.584,.459),lacunae*.55);
			c*=1.-.17*rib+.121*(grain-.454);
			rough=.291+.106*ridge+.111*pores_m+.093*lacunae;
			spec=.301+.082*swell;
			scatter_radius=.031+.052*(1.-lacunae);
			scattering=.317;
			c*=1.+membrane_fine*(.116*(wavy-.5)+.114*(wrinkle-.5)-.12*pores_m);
			float slip=noise2(w*vec2(6.7,19.)+swell*.78);
			float gloss=smoothstep(.311,.912,slip+.09*wavy);
			float lobule=noise2(w*vec2(27.1,14.4)+wavy*.37+.514*tissue);
			float pale=smoothstep(.527,.793,lobule+.23*patches)*(.42+.58*membrane_fine);
			float shade=1.-smoothstep(.21,1.19,rest.y+lobule*.068);
			c*=mix(vec3(1.097,.976,.861),vec3(.899,.794,.621),shade);
			c=mix(c,vec3(.834,.672,.418)*(.846+.184*tissue),pale*.406);
			rough=clamp(rough+.086*slip-.167*gloss,.198,.613);
			scatter_radius+=.031*(1.-pale)+.033*face;
			scattering+=.125;
			n=normalize(n+vec3(wavy-.5,wrinkle-.5,swell-.5)*.177*membrane_fine);
		}
	} else if(surface_kind==1 || surface_kind==7){
		float pit=smoothstep(.642,.916,(.59*grain+.41*pores))*detail;
		float quarry=noise2(q*vec2(76.3,43.8)+pose.y);
		float fissure=pow(max(.0,2.*quarry-1.),3.);
		rough=.267+.167*waves+.19*pit;
		c*=mix(.832,1.173,waves)*(1.-.324*pit);
		scattering=.152;
		spec=.296+.062*quarry;
		if(surface_kind==7){
			float a=rest.z/limb_scale;
			float gleam=noise2(q*vec2(132.41,26.)-grain*.25);
			rough=.28+.167*gleam+.065*quarry;
			c*=.894+.194*gleam;
			spec=.339;
			scattering=.271;
			float glow=smoothstep(.017,.087,rest.y/limb_scale);
			c*=mix(vec3(.719,.566,.467),vec3(1.03,1.049,1.057),glow);
			float vitreous=noise2(q*vec2(26.,14.)+pose.y*2.7+.686*waves);
			float rim=smoothstep(.351,.873,gleam);
			c*=mix(vec3(.798,.736,.671),vec3(1.311,1.134,.961),.577*vitreous+.423*variety);
			scatter_radius=.032+.072*rim;
			rough+=.041*pit-.037*rim;
			if(morph<3){
				// Clouds seen through the translucent plates belong to the
				// abdomen, so they align on both sides of each intersegment.
				vec3 v=rest/limb_scale;
				float mid=v.x+.013*sin(28.1*v.z+pose.y)+.004*sin(135.3*v.z);
				float fill=smoothstep(.049,.113,v.z)*(1.-smoothstep(.212,.303,v.z));
				float bowel=fill*(1.-smoothstep(.014,.093,abs(mid)));
				float cells=noise2(73.6*v.xz+.423*vitreous+pose.y);
				float depth=smoothstep(.04,.31,age+.237*bowel)*bowel;
				float trunk=(1.-smoothstep(.006,.019,abs(mid)))*glow;
				float margin=smoothstep(.212,.491,abs(arc.y-.528));
				float fine=pow(max(0.,1.-abs(arc.y-.81)*20.),2.);
				float milk=(1.-bowel)*.29+.17*margin+.16*cells+.097*gleam;
				float pale=(morph==0?.827:(morph==2?.751:.321));
				c*=mix(vec3(1.),vec3(.923,1.31,1.69),pale);
				c+=pale*milk*vec3(.144,.146,.119);
				c*=1.-pale*(.364*depth+.177*trunk)*(.57+.59*cells);
				c*=1.-margin*.13+fine*.137;
				rough=mix(.201,.321,quarry)+.031*pit+.034*margin+.033*gleam;
				scattering=.426+.181*milk;
				spec=.357+.041*glow;
				vitreous_mask=.91;
				relief_power=.046;
			}
		}
		if(part==2){
			// Fine epicranial Y-shaped line between the paired parietal lobes.
			vec3 h=(rest-head_center)/head_size;
			float line=abs(abs(h.x)-max(0.,.204-h.z)*.667+.009*(pores-.5));
			float seam=(1.-smoothstep(.002,.047,line))*smoothstep(.45,.731,h.y);
			float trace=1.-smoothstep(.001,.012,line);
			float taper=1.-smoothstep(.19,.708,-h.z);
			float core=smoothstep(.417,.841,h.y)*taper;
			float pore=smoothstep(.694,.958,noise2(h.xz*vec2(41.,32.6)+h.y*14.3));
			float ridge=noise2(h.zy*vec2(34.84,53.114)+h.x*16.643+1.43*quarry)*.731+.269*noise2(q*129.+.539*pores);
			float warm=noise2(vec2(h.x+h.y*.626,h.z)*3.94+waves*.42);
			c*=mix(vec3(.834,.672,.494),vec3(1.159,1.18,1.17),warm);
			c*=1.-.217*pore*contrast;
			c*=.966+.071*ridge*detail;
			c*=1.-.197*trace*core;
			c*=1.-.132*fissure;
			rough+=.039*ridge+.08*pore-.084*warm;
			scatter_radius=morph==0?.021:.008;
			n=normalize(n+detail*vec3(pore-.28,grain-.434,ridge-.428)*.06);
			float face_tone=smoothstep(.18,.92,-h.z)*smoothstep(.0,.69,abs(h.x));
			c*=mix(vec3(1.),vec3(.69,.431,.28),face_tone*.72);
			c=mix(c,c*vec3(1.24,1.699,2.201),.86*seam);
			c*=1.+.119*(noise2(q*64.+waves)-.5);
			// A smooth reflective capsule, interrupted by wax, abrasion and
			// a little adhering soil around the antennal fossae.
			float cheek=smoothstep(.241,.771,-h.z)*smoothstep(.146,.849,abs(h.x));
			float wax_trace=noise2(h.zy*vec2(17.,8.17)+h.x*3.67+.277*quarry);
			float scuff=noise2(vec2(h.y*121.7+h.z*13.429,h.z*49.13+h.x*9.86)+wax_trace*1.71+grain*.579);
			float stain=smoothstep(.621,.893,.471*wax_trace+.529*grain+.111*pores)*(.156+.844*cheek);
			c*=mix(vec3(.916,.831,.786),vec3(1.18,1.396,1.447),variety*.73+age*.27);
			c*=mix(vec3(.852,.762,.696),vec3(1.16,1.144,1.067),wax_trace*.718+.282*ridge);
			c=mix(c,vec3(.193,.093,.037),.514*stain);
			float lip=smoothstep(.783,.973,-h.z)*(1.-smoothstep(-.276,.24,h.y));
			c*=1.-lip*.241;
			scatter_radius+=.024+.029*face;
			rough+=.055*seam+.041*(scuff-.43)+.206*stain+.026*lip;
			if(morph==0||morph==1)rough-=.037*(1.-cheek);
			c*=1.-.078*scuff+.071*grain;
			n=normalize(n+detail*vec3(wax_trace-.46,scuff-.52,quarry-.5)*.032);
			spec*=.911+.169*variety;
			float cheekbone=smoothstep(.38,.962,abs(h.x))*smoothstep(-.6,.128,h.y);
			float crown=smoothstep(.12,.79,h.y);
			float wax=smoothstep(.024,.970,h.y+.32)*.65+.35*cheekbone;
			if(morph==1)c*=mix(vec3(.863,.929,.993),vec3(1.063,.907,1.21),crown);
			if(morph==0)c*=mix(vec3(.929,1.083,1.078),vec3(1.126,1.218,1.163),crown);
			c*=1.-.094*cheekbone+.068*crown;
			rough=mix(rough,.243+.068*scuff+.177*stain+.024*seam,.681+.156*wax);
			spec=mix(spec,.368+.038*wax,.63);
			vitreous_mask=.743;
			relief_power=mix(.073,.032,wax);
		}
	} else if(surface_kind==2 || surface_kind==3){
		float facets=noise2(p*457.);
		rough=(surface_kind==3?.155:.219)+.077*waves+.049*facets;
		spec=surface_kind==3?.442:.361;
		c*=.869+.307*noise2(q*241.17+waves);
		vitreous_mask=.676;
		if(surface_kind==2){
			c*=vec3(1.063,.946,.836);
			rough+=.026+.084*smoothstep(.381,.826,facets);
		}
		relief_power=.048;
		if(surface_kind==3){
			vec2 cell=facet_center(rest.zy*234.);
			float pores_eye=smoothstep(.404,.491,length(cell))*detail;
			rough+=.071*pores_eye;
			c*=1.-.30*pores_eye;
			n=normalize(n+vec3(cell,0.)*.159*detail);
		}
	} else if(surface_kind==4){
		rough=.298+.153*grain;
		spec=.288;
		scattering=.348;
		scatter_radius=.028;
		c*=1.-.12*waves+.16*(pores-.51);
		float translucency=noise2(p*33.424+pose.y*5.61+waves*.147);
		scatter_radius+=.068*translucency;
		scattering+=.182*translucency;
		c*=mix(vec3(.879,.784,.737),vec3(1.117,1.168,1.417),translucency*.683+age*.317);
		float inside=smoothstep(.28,.692,noise2(q*vec2(107.,93.)+p*26.));
		c*=mix(vec3(.749,.559,.462),vec3(1.112,1.041,.991),inside*.781+.13);
		if(morph==0)c*=vec3(.883,1.063,1.32);
		if(part>=7){
			c*=mix(vec3(.64,.44,.28),vec3(1.),smoothstep(.01,.033,rest.y/limb_scale));
		}
	} else {
		rough=.49;
		spec=.23;
		scattering=.42;
	}
	n=normalize(n+detail*vec3(grain-.5,pores-.5,waves-.5)*relief_power);
	c*=1.+detail*(grain-.5)*.117;
	c*=mix(.524,1.,local_ao);
	// Transmitted colour at grazing angles on pale arthrodial membranes.
	float edge=pow(1.-clamp(abs(dot(n,VIEW)),.0,1.),3.);
	c+=vec3(.0072,.0057,.0049)*edge*vitreous_mask;
	ALBEDO=c*(.714+.286*under);
	vec3 amber=mix(vec3(1.,.427,.126),vec3(1.,.767,.471),smoothstep(.04,.77,c.g));
	EMISSION=scatter_radius*c*amber*(.369+.84*pow(1.-abs(dot(n,VIEW)),2.));
	AO=ambient;
	AO_LIGHT_AFFECT=.52;
	NORMAL=n;
	SPECULAR=spec;
	ROUGHNESS=clamp(rough,.147,.891);
	BACKLIGHT=scattering*c*vec3(1.19,.81,.56);
	RIM=.49*scattering;
	RIM_TINT=.81;
}
