shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 base_color : source_color = vec4(0.43,0.42,0.38,1.0);
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
float hash(vec2 v){return fract(sin(dot(v,vec2(127.1,311.7)))*43758.5453);}
void fragment(){
 vec2 uv=p.xz/0.85; uv.x+=mod(floor(uv.y),2.0)*0.5;
 vec2 f=fract(uv); vec2 edge=min(f,1.0-f);
 float joint=1.0-smoothstep(0.008,0.025,min(edge.x,edge.y));
 float variation=hash(floor(uv));
 ALBEDO=base_color.rgb*(0.94+variation*0.12)*mix(1.0,0.65,joint);
 ROUGHNESS=0.88; NORMAL=normalize(NORMAL+vec3(dFdx(joint)*0.10,dFdy(joint)*0.10,0.0));
}
