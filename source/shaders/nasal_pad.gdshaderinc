// Irregular islands of moist skin share a thin network of furrows.
// Keep the pattern attached to the nose and filter it out at a distance.
vec3 granules(vec2 st){
    st+=.38*vec2(noise2(st*.431),noise2(st.yx*.578));
    vec2 grid=floor(st),local=fract(st);
    float m=8.;
    float second=8.;
    float level=.0;
    for(int y=-1;y<2;y++){
        for(int x=-1;x<2;x++){
            vec2 shift=vec2(float(x),float(y));
            vec2 key=grid+shift;
            vec2 displacement=shift+.111+.778*vec2(hash12(key+13.14),hash12(key+28.75))-local;
            float square=dot(displacement,displacement);
            if(square<m){
                second=m;
                m=square;
                level=hash12(key-37.15);
            }else if(square<second)second=square;
        }
    }
    float distance=sqrt(m);
    float arc=sqrt(second)-distance;
    float slope=smoothstep(.011,.248,arc);
    float dip=(1.-smoothstep(.023,.13,distance))*smoothstep(.72,.93,level);
    float height=(1.-.4*distance)*(.34+.66*slope)*(.62+.38*level)-dip*.418;
    return vec3(height,slope,level);
}
vec3 exposed_normal(vec3 v,vec3 n,float amplitude) {
    vec3 dpdx=dFdx(v);
    vec3 dpdy=dFdy(v);
    vec3 u=cross(dpdy,n);
    vec3 w=cross(n,dpdx);
    float volume=dot(dpdx,u);
    vec3 gradient=(u*dFdx(amplitude)+w*dFdy(amplitude))*sign(volume);
    return normalize(n-gradient/max(1e-14,abs(volume)));
}
