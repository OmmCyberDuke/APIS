// The skin is cut into two UV-continuous sets at the commissures. Alpha
// stores the jaw attachment for each root, not an opacity. Additional
// geometry seals the two surfaces and models the palate, teeth and tongue.
uniform vec4 mandibular; // anatomical hinge yz, lip corner, end of blend
uniform vec4 oral_pose; // opening, extension, lower jaw side shift, pulse
uniform float dental_scale=1.;
void move_jaw(int part, vec2 st, float weight, float enamel, vec3 raw, inout vec3 p, inout vec3 n){
	if(mandibular.w<.01)return;
	float radius=dental_scale;
	float angle=oral_pose.x;
	float extension=oral_pose.y;
	float soft=smoothstep(mandibular.z,mandibular.w,p.z);
	if(part==20){
		float u=st.y;
		float front=smoothstep(.23,1.,u);
		float loose=extension*front;
		float over=smoothstep(.578,.972,u);
		p.z+=radius*(3.269*loose+.132*over*extension*oral_pose.w);
		p.y+=radius*(.13*front+.083*sin(3.21*u)*extension
			-smoothstep(.798,1.013,u)*loose*(1.669+.214*oral_pose.w));
		p.x+=radius*(.194*loose+.141*extension*oral_pose.z);
		p.y+=radius*(.149*loose*sin(3.7*st.x+.41*oral_pose.w)+.094*over*over*extension);
		p.y+=.091*loose*sin(3.21*st.x+.7*oral_pose.w)*radius;
		p.x*=1.-.086*loose;
		n.yz=turn(.862*loose*smoothstep(.69,.94,u))*n.yz;
		weight*=.926;
	}
	if(part==19||part==20){
		// Submerge lipside crowns during the final millimetres of closure.
		float hide=1.-smoothstep(.003,.101,angle);
		float inside=1.-smoothstep(.01,.17,angle);
		if(part==19){
			float recess=.26*((enamel>.6&&enamel<1.46?.436:.629)+enamel*.073);
			p.y+=radius*hide*recess*(1.-2.*weight);
			p.x*=1.-(.097)*inside;
		}
		if(part==20)p.z-=radius*inside*.163;
	}
	float jaw=soft*weight;
	float theta=jaw*angle;
	p.yz=turn(theta)*(p.yz-mandibular.xy)+mandibular.xy;
	n.yz=turn(theta)*n.yz;
	p.x+=oral_pose.z*radius*jaw;
	p.x*=1.-.067*jaw*smoothstep(.0,.214,angle);
}
