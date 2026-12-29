// The fast upper lid moves toward the lower lid in the local corneal frame.
// Return the cover and a narrow pigmented line, including subpixel filtering.
vec2 eyelid(vec2 position, float close_eye) {
    float q = sqrt(max(.01, 1. - position.x * position.x));
    float lean = .038 * position.x + .028 * sin(position.x * 2.7 + .28);
    float upper = q * (1.014 - 1.257 * close_eye) + lean;
    float lower = q * (-1.038 + .818 * close_eye) + lean;
    float edge = max(position.y - upper, lower - position.y);
    float aa = clamp(fwidth(edge),.009,.12);
    float cover = smoothstep(-aa, .018 + aa, edge);
    float line = 1. - smoothstep(.024, .061 + aa, abs(edge));
    return vec2(cover,line);
}

// The upper and lower folds slide over the cornea. The soft tissue and its
// follicles gather toward the margin. A closed eye loses its round outline.
vec3 close_lid(vec3 p, vec3 origin, vec3 optical, vec3 radius, float shutter, bool glass, bool rim) {
    vec3 dp=vec3(abs(p.x),p.y,p.z)-origin;
    if(dot(dp,dp)>radius.x*radius.x*4.)return p;
    vec3 axis=normalize(optical);
    vec3 right=normalize(cross(vec3(0.,1.,0.),axis));
    vec3 up=cross(axis,right);
    float h=dot(dp,right)/radius.x;
    float v=dot(dp,up)/radius.y;
    float z=dot(dp,axis)/radius.z;
    float radius_2d=length(vec2(h,v));
    if(z<-.34 || (!glass&&!rim&&radius_2d>1.86))return p;
    float lift=shutter*smoothstep(-.34,.53,z);
    if(glass){
        z*=1.-.366*lift;
    }else{
        float weight=rim?1.:(1.-smoothstep(.963,1.781,radius_2d))*.823;
        float amount=shutter*weight*smoothstep(-.223,.23,z);
        float margin=-.226*sqrt(max(.0,1.-h*h))+.038*h+.028*sin(2.7*h+.28);
        v=mix(v,margin+.048*v,amount);
        // Preserve the short fur in front of the fold, including its tufts.
        float cover=sqrt(max(.0,1.-.92*h*h-.836*v*v))*(1.-.349*shutter);
        z=mix(z,max(.392*z+.043,cover+(rim?.024:.062)*z),amount);
    }
    // The upper orbital rim leans forward and tapers toward the inner
    // canthus. The hair whorl and the damp skin follow the same contour.
    float fold=1.-smoothstep(1.09,1.81,radius_2d);
    fold*=smoothstep(-.32,.26,z);
    float tilt=radius.x<.3?.054:.082;
    v+=fold*(-v*(.049+.138*h*h)+tilt*h+.039*sin(h*3.23)-.059*max(.0,v)*v);
    z*=1.-.071*fold*smoothstep(.32,1.,v);
    vec3 q=origin+right*(radius.x*h)+up*(radius.y*v)+axis*(radius.z*z);
    return vec3(sign(p.x)*q.x,q.yz);
}

