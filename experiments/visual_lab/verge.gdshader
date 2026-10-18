shader_type spatial;
uniform vec4 grass_color : source_color = vec4(.28,.34,.15,1.0);
uniform vec4 soil_color : source_color = vec4(.25,.22,.16,1.0);
varying vec3 pos;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;}
void fragment(){
    float n=noise2(pos.xz*1.3)*.7+noise2(pos.xz*3.9)*.3;
    float near_road=1.-smoothstep(6.64,7.25+noise2(vec2(pos.x*.8,0))*.3,pos.z);
    vec3 c=mix(grass_color.rgb,soil_color.rgb,clamp(near_road*.85+smoothstep(.48,.7,n)*.35,0.,1.));
    ALBEDO=c*(.88+noise2(pos.xz*50.)*.24);
    ROUGHNESS=.97;
}
