shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D exposed : hint_screen_texture, filter_linear, repeat_disable;
global uniform float apis_time;
uniform float proximity=0.;
uniform float interior=0.;
uniform float magnification=0.;
float luma(vec3 x){return dot(x,vec3(.2126,.7152,.0722));}
float sensor(vec2 p){
	return fract(52.982*.993*fract(dot(p,vec2(.06711056,.00583715))));
}
void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 coord=(uv-.5)*vec2(1.744,1.134);
	float rr=dot(coord,coord);
	vec2 pixel=SCREEN_PIXEL_SIZE;
	float scale=clamp(.00091/pixel.y,.893,2.14);
	vec3 mid=textureLod(exposed,uv,0.).rgb;
	// Mild, sub-pixel lateral dispersion toward the edge of the frame.
	vec2 fringe=coord*rr*pixel*scale*(.229+.133*proximity);
	vec3 c=vec3(textureLod(exposed,uv+fringe,0.).r,mid.g,textureLod(exposed,uv-.784*fringe,0.).b);
	vec2 dx=vec2(pixel.x*1.14*scale,.0);
	vec2 dy=vec2(.0,pixel.y*1.14*scale);
	vec3 average=.25*(textureLod(exposed,uv+dx,0.).rgb+textureLod(exposed,uv-dx,0.).rgb+textureLod(exposed,uv+dy,0.).rgb+textureLod(exposed,uv-dy,0.).rgb);
	vec3 d=mid-average;
	float y=luma(mid);
	// Avoid bright or dark outlines when restoring small contrast lost to TAA.
	float amount=(.234+.11*proximity+.087*magnification)*(1.-smoothstep(.067,.26,abs(luma(d))));
	c+=clamp(d,vec3(-.051),vec3(.046))*amount;
	// Preserve the yellow chroma of the sunlit pollen after the highlight roll-off.
	float yellow=smoothstep(.193,.457,c.g-c.b)*smoothstep(.014,.104,c.r-c.g);
	yellow*=smoothstep(.523,.883,c.r)*(1.-smoothstep(.243,.437,c.r-c.g));
	c+=vec3(.039,.004,-.208)*yellow*min(1.,c.b*2.83);
	float shade=1.-smoothstep(.0,.68,y);
	float shoulder=smoothstep(.71,.994,y);
	c+=vec3(.002,.006,.009)*shade*(1.-interior*.63);
	c+=vec3(.004,.003,.001)*shoulder;
	c+=vec3(.001,.002,.003)+shade*vec3(.004,.003,.003);
	c*=1.-(.079+.051*proximity)*rr*(.39+.61*rr);
	float shot=sensor(floor(FRAGCOORD.xy)+floor(apis_time*24.)*vec2(5.33,1.471));
	float read=sensor(floor(FRAGCOORD.yx)*vec2(1.731,.526));
	float amplitude=(.0037+shade*.0025)*(1.-shoulder*.56);
	c+=vec3(((read-.5)+(shot-.5)*.81)*amplitude);
	COLOR=vec4(clamp(c,.0,1.),1.);
}
