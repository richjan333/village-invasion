shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 base_color:source_color=vec4(0.5,0.48,0.43,1);
uniform vec3 bounds_min=vec3(-1,0,-1);
uniform vec3 bounds_size=vec3(2,2,2);
#include "res://shaders/visual/tile_tex.gdshaderinc"
varying vec3 local_pos;
varying vec3 w;
float hash(vec3 v){return fract(sin(dot(v,vec3(127.1,311.7,74.7)))*43758.5453);}
float noise(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){local_pos=VERTEX;w=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;tile_nrm=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);}
void fragment(){
 float y=clamp((local_pos.y-bounds_min.y)/max(bounds_size.y,.01),0.,1.);
 float broad=noise(w*1.8);float pores=smoothstep(.76,.88,noise(w*110.));
 float foot=(1.-smoothstep(.0,.18,y))*(.035+.07*broad);
 float streak=noise(vec3(w.x*14.,w.y*.6,w.z*14.));
 float runoff=smoothstep(.55,.8,streak)*smoothstep(.55,.97,y)*.065;
 vec3 col=base_color.rgb*tile_detail(w,normalize(tile_nrm))*(.97+.06*broad)*(1.-foot-runoff-pores*.045);
 ALBEDO=col;ROUGHNESS=.88+pores*.10;
}
