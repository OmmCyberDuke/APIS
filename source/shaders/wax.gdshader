shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
varying flat int type_id;
varying vec3 place;
varying float seed;
uniform vec3 light_position;
uniform float artificial = 1.0;
// 0 cell wall, 1 brood cap, 2 honey cap, 3 open stores, 4 pollen, 5 larva, 6 egg, 7 food
void vertex(){
	place=VERTEX;
	seed=UV2.y;
	type_id=int(UV2.x+.5);
}
float wax_foam(vec2 uv) {
	// Torn grains and small patches of old wax do not follow the cell lattice.
	vec2 p=uv*17.73;
	float q=noise2(p+.397*noise2(p*3.1));
	q+=.48*noise2(p*2.14+.518*q);
	q+=.24*noise2(p*4.44-.331*q);
	q+=.146*noise2(p*8.01);
	return q*.536;
}
void fragment(){
	vec3 n=normalize(FRONT_FACING?NORMAL:-NORMAL);
	vec3 c=linear_rgb(COLOR.rgb);
	vec2 uv=place.yz+vec2(.367,-.681)*place.x;
	float micro=noise2(uv*205.7);
	float pores=noise2(uv*81.3+micro*.336);
	float fleck=noise2(uv*27.84);
	float broad=noise2(uv*3.48+1.);
	float grain=.52*pores+.27*micro+.21*fleck;
	float rough=.55;
	float spec=.39;
	float ao=COLOR.a;
	vec3 emit=vec3(0.);
	float rim=0.;
	float grazing=1.-clamp(abs(dot(n,VIEW)),0.,1.);
	float weight=1.-smoothstep(.007,.044,length(fwidth(uv)));
	vec3 lamp=normalize((VIEW_MATRIX*vec4(light_position,1.)).xyz-VERTEX);
	vec3 reflected=reflect(-VIEW,n);
	float lamp_angle=clamp(dot(reflected,lamp),0.,1.);
	float strength=clamp(artificial,.0,1.35);
	float weather=wax_foam(uv);
	if(type_id==0){
		float d=clamp((place.x-.24)/1.028,0.,1.);
		float young=smoothstep(25.3,28.22,place.y);
		float edge=smoothstep(.835,1.,COLOR.a);
		float amber=smoothstep(.31,.77,weather+.14*(broad-.5));
		float remnants=smoothstep(.54,.89,weather+grain*.19-.084);
		float chipped=noise2(uv*53.+.337*pores);
		float marks=.73*(weather-.5)+.513*(grain-.5)+.28*(broad-.5)+.22*(chipped-.5);
		c*=.969+marks;
		float roughness=smoothstep(.563,.891,weather+.22*(pores-.5));
		c*=mix(vec3(.668,.419,.197),vec3(.99,.963,.932),d*d);
		c*=mix(vec3(.922,.752,.656),vec3(1.,.992,1.),edge);
		c=mix(c,vec3(.731,.474,.211),edge*remnants*(.31-.17*young));
		c*=.85+.261*amber;
		c+=vec3(.11,.076,.042)*roughness*edge;
		c*=1.-.52*smoothstep(.743,.947,pores)*smoothstep(.4,.68,fleck);
		rough=.414+.241*grain+.106*remnants;
		spec=.337;
		rim=.065;
		n=normalize(n+vec3(pores-.5,weather-.5,micro-.5)*(.286+.24*edge)*weight);
		emit=c*vec3(.277,.169,.103)*(.73+d*.21);
		emit+=vec3(.018,.006,.0017)*(.34+.68*weather)*smoothstep(.0,.32,d)*(.569+young);
		emit+=c*edge*(.023+.113*young+.121*grazing);
		BACKLIGHT=c*.391;
	}else if(type_id==1 || type_id==2){
		bool brood=type_id==1;
		float pits=smoothstep(.519,.819,pores)*smoothstep(.36,.78,fleck);
		float lump=smoothstep(.287,.712,weather);
		float pack=noise2(uv*8.12+.91*weather);
		float mottled=.611+.531*lump+.203*broad+.265*(grain-.5);
		c*=mottled;
		c*=1.-pits*(brood?.748:.444);
		if(brood){
			float pin=smoothstep(.712,.91,micro)*smoothstep(.34,.59,pores);
			c*=1.-pin*.625;
			c=mix(c,vec3(.544,.241,.084),smoothstep(.61,.773,pack)*.35);
			c*=vec3(1.,.912,.877);
		}else{
			// A white seal encloses a fine air layer. Thinner patches show
			// the dark store beneath and soften the ideal hexagonal outline.
			float window=smoothstep(.47,.81,.47*weather+.28*pack+.37*broad+.117*(seed-.5));
			c=mix(c,vec3(.342,.137,.036)*(.68+.607*grain),window*.86);
			c=mix(c,vec3(.88,.793,.589),(.33+.47*lump)*(1.-window));
			c*=.81+.41*grain;
		}
		rough=brood?.811:.669;
		spec=brood?.256:.336;
		float amt=weight*(brood?.853:.776);
		n=normalize(n+vec3(pores-.5,weather-.5,micro-.5)*amt);
		emit=c*(brood?vec3(.129,.082,.046):vec3(.169,.146,.11));
		BACKLIGHT=c*.356;
	}else if(type_id==3){
		// Honey in the meniscus darkens with optical path length. View and
		// lamp vectors are in the same frame so reflections follow the light.
		vec2 m=UV*vec2(3.69,3.713);
		float radius=max(abs(m.y),dot(abs(m),vec2(.8660254,.5)));
		float edge=smoothstep(.677,.948,radius);
		float wet=smoothstep(.701,.846,radius)*(1.-smoothstep(.87,.971,radius));
		float warp=sin(seed*161.62)+cos(124.31*seed);
		float depth=clamp(.24+.62*seed*seed+.27*broad+.14*grazing,.0,1.12);
		float sunken=smoothstep(.301,.947,depth);
		float sap=.51+.33*sin(.53*place.y+place.z*1.17)+.14*warp+.08*fleck;
		float penetration=smoothstep(-.8,.743,-m.x+.131*reflected.x+.137*warp);
		vec3 amber=mix(vec3(.314,.064,.0037),vec3(.764,.244,.017),clamp(sap,0.,1.));
		vec3 wine=vec3(.064,.012,.0027);
		float scattering=clamp(.197-.135*sunken+.23*penetration-.111*edge+.06*warp,.008,.823);
		c=mix(wine,amber,scattering)*(.331+.19*(1.-sunken));
		c*=mix(vec3(1.,.839,.71),vec3(1.,1.136,1.22),clamp(sap,0.,1.));
		float lift=wet*(1.-sunken*.58);
		float under=pow(max(0.,dot(normalize(vec2(m.x+.002,m.y)),normalize(vec2(-.87,.39)))),3.);
		float tangent=reflected.y-.32*reflected.x;
		float rim_gloss=(1.-smoothstep(.015,.057,abs(tangent-.63)))*wet;
		float bounce=pow(max(0.,dot(reflected,normalize(vec3(.497,-.21,.841)))),13.);
		float box=dot(reflected,normalize(vec3(.164,.237,.965)));
		float soft=smoothstep(.887,.997,box);
		vec3 strip_n=normalize(mix(lamp,normalize(-VERTEX),.55)+vec3(-.25,.148,.02));
		vec3 rel=reflected-strip_n;
		float strip=(1.-smoothstep(.039,.098,abs(rel.y+rel.x*.311)))*(1.-smoothstep(.35,.52,abs(rel.x)));
		float catchlight=dot(reflected,normalize(lamp*.43+VIEW*.57));
		float glitter=smoothstep(.9915,.9996,catchlight)+smoothstep(.9976,.9998,catchlight)*3.613;
		float thin=smoothstep(.964,.996,dot(reflected,normalize(lamp+vec3(.097,-.142,.0))))*(.764+.268*seed);
		float sharp=smoothstep(.988,.9996,lamp_angle)*1.13+smoothstep(.9982,.99964,lamp_angle)*3.64;
		float direct=smoothstep(.9982,.99958,box)*(.7+.54*seed);
		emit=c*(.29+.511*penetration);
		emit+=amber*lift*under*(.55+.6*penetration);
		emit+=vec3(.914,.496,.102)*rim_gloss*.62;
		emit+=vec3(.98,.931,.857)*(sharp+direct+.101*bounce+glitter+.247*thin);
		emit+=vec3(.784,.86,.963)*(.049*soft+.397*strip)*(.677+.163*warp+.124*seed);
		// Small groups of entrained bubbles at the wax boundary.
		if(seed>.677 && weight>.018){
			vec2 off=normalize(vec2(sin(seed*379.5),cos(seed*148.71)+.013))*.659;
			for(int i=0;i<7;i++){
				float j=float(i);
				vec2 q=m+off+vec2(cos(seed*715.71+j*5.98),sin(seed*564.24+j*1.147))*(.014+j*.029);
				float bubble=.011+.057*fract(seed*46.+j*.732);
				float x=length(q)/bubble;
				float mask=1.-smoothstep(.023,.213,abs(x-.822));
				float rimlight=.136+.433*step(.0,q.x)+.26*step(.0,q.y);
				emit+=vec3(.93,.73,.38)*mask*weight*rimlight;
				c*=1.-.45*(1.-smoothstep(.362,.823,x));
			}
		}
		rough=.123+.047*seed+.021*pores;
		spec=.347;
		ao=.91-.24*edge;
	}else if(type_id==4){
		float clump=smoothstep(.265,.769,weather);
		c*=.47+.873*grain+.21*broad+.38*(clump-.5);
		c*=1.-.4*smoothstep(.743,.91,pores)*smoothstep(.38,.763,fleck);
		rough=.884;
		spec=.178;
		n=normalize(n+vec3(micro-.5,pores-.5,fleck-.5)*.873*weight);
		emit=c*.089;
	}else if(type_id==5 || type_id==6){
		rough=.171+.046*grain;
		spec=.467;
		c*=.77+.146*grain;
		float gel=pow(max(.0,dot(reflected,normalize(vec3(.169,.173,.965)))),30.);
		float sheen=smoothstep(.972,.9995,lamp_angle)*.61+smoothstep(.998,.99996,lamp_angle)*2.03;
		float gleam=dot(reflected,normalize(lamp*.42+VIEW*.58));
		sheen+=smoothstep(.995,.99965,gleam)*1.67;
		c*=mix(vec3(.817,.868,.956),vec3(1.,.992,.997),.3+.68*seed);
		emit=c*vec3(.224,.244,.248)+vec3(1.,.963,.904)*(.168*gel+sheen);
		rim=.115;
		if(type_id==5){
			// A semitranslucent cuticle picks up amber light from the cell.
			float curl=.5-.5*cos(3.141593*clamp(UV.y,0.,1.));
			float fold=pow(abs(cos(3.141593*11.47*curl)),9.)*weight;
			float diffuse=clamp(.19+.31*grazing+.24*(1.-seed)+.12*fold,0.,1.);
			c*=mix(vec3(1.,.948,.867),vec3(.923,.718,.534),diffuse);
			c*=1.025-.084*fold;
			float hotspot=dot(reflected,normalize(VIEW*.57+lamp*.43+vec3(.17,-.09,.0)));
			float lens=smoothstep(.988,.999,hotspot)*.486+smoothstep(.9982,.99994,hotspot)*1.79;
			emit=c*vec3(.292,.259,.246)+vec3(1.,.94,.85)*(.215*gel+sheen*1.126+lens);
			rough=.117+.043*grain+.03*fold;
			spec=.544;
		}
		BACKLIGHT=c*.413;
	}else{
		// At the meniscus the wax tints the wet surface near the wall.
		vec2 m=clamp(UV*3.81,vec2(-1.3),vec2(1.3));
		float r=length(m);
		float side=smoothstep(.38,1.02,r);
		float opacity=.5+.5*cos(seed*19.17+1.61*weather);
		float milk=mix(.237,.756,opacity)*(1.-.844*side)*(.764+.387*weather);
		vec3 amber=mix(vec3(.862,.622,.377),vec3(.986,.885,.741),opacity);
		c*=milk*mix(amber,vec3(.667,.257,.069),side*.67);
		emit=c*vec3(.32,.273,.214);
		vec3 ripple=reflect(-VIEW,normalize(n+vec3(.064*fleck-.032,.086*weather-.043,.0)*weight));
		vec3 card=normalize(lamp*.32+VIEW*.68);
		float band=1.-smoothstep(.012,.065,abs(ripple.y-card.y+.248*(ripple.x-card.x)));
		float spot=smoothstep(.971,.9998,dot(card,ripple));
		float key=dot(ripple,normalize(lamp*.45+VIEW*.55+vec3(.11,-.17,.03)));
		float pin=smoothstep(.993,.9997,key)+1.4*smoothstep(.999,.99991,key);
		float streak=smoothstep(.674,.96,r)*smoothstep(.867,.997,dot(ripple,card));
		float arc=smoothstep(-.37,.77,dot(m,normalize(vec2(cos(seed*5.7),sin(seed*5.7))))+.53*(weather-.487));
		emit+=vec3(.994,.958,.911)*(.116*band+spot*.386+pin*.772+streak*(.022+.246*arc)+smoothstep(.997,.99976,lamp_angle)*1.433);
		rough=.161+.064*grain;
		spec=.263-.152*side+.211*arc*side;
	}
	ALBEDO=c;
	NORMAL=n;
	ROUGHNESS=rough;
	SPECULAR=spec;
	AO=ao;
	AO_LIGHT_AFFECT=.728;
	EMISSION=emit*clamp(.032+strength,.038,1.34);
	RIM=rim;
	RIM_TINT=.69;
}
