shader_type sky;
uniform bool night = false;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void sky(){
    vec3 d=normalize(EYEDIR);
    float h=max(d.y,0.0);
    vec3 horizon=night?vec3(.075,.12,.20):vec3(.66,.37,.19);
    vec3 top=night?vec3(.006,.014,.035):vec3(.10,.23,.40);
    vec3 col=mix(horizon,top,smoothstep(0.0,.48,h));
    vec2 uv=d.xz/max(h+.13,.06);
    uv.x-=TIME*.006;          // the clouds drift right, with the breeze in the trees (shaders/wind.gdshaderinc)
    float n=noise2(uv*vec2(.65,2.4))*.65+noise2(uv*vec2(1.4,5.2))*.35;
    float cloud=smoothstep(.53,.75,n)*smoothstep(.005,.05,h);
    col=mix(col,night?vec3(.035,.06,.10):vec3(.73,.63,.49),cloud*.65);
    vec3 sd=normalize(vec3(-.5,.12,-1));
    float s=max(dot(d,sd),0.0);
    if(!night)col+=vec3(.85,.45,.16)*pow(s,24.0)*.3;
    else {
        float stars=step(.9988,hash(floor(d.xz*650.0/max(h+.6,.1))));
        col+=vec3(stars*.35)*smoothstep(.12,.55,h);
    }
    if(d.y<0.0)col=mix(col,night?vec3(.012,.018,.02):vec3(.12,.13,.10),smoothstep(0.0,.3,-d.y));
    COLOR=col;
}
