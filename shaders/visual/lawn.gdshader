shader_type spatial;
uniform vec4 base_color:source_color=vec4(.28,.35,.19,1);
uniform vec4 paths[8];
uniform vec4 roots[16];
uniform int path_count=0;
uniform int root_count=0;
#include "res://shaders/visual/tile_tex.gdshaderinc"
varying vec3 world_pos;
float h(vec2 q){return fract(sin(dot(q,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 q){vec2 a=floor(q),f=fract(q);f=f*f*(3.-2.*f);return mix(mix(h(a),h(a+vec2(1,0)),f.x),mix(h(a+vec2(0,1)),h(a+vec2(1,1)),f.x),f.y);}
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;tile_nrm=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);}
void fragment(){
 vec2 p=world_pos.xz;float patch=n(p*1.1)*.65+n(p*3.4)*.35;float wear=0.;
 for(int i=0;i<8;i++){if(i>=path_count)break;vec2 q=max(paths[i].xy-p,p-paths[i].zw);float d=length(max(q,vec2(0)))+min(max(q.x,q.y),0.);wear=max(wear,1.-smoothstep(.01,.25+n(p*4.)*.2,d));}
 float root_wear=0.;
 for(int i=0;i<16;i++){if(i>=root_count)break;root_wear=max(root_wear,1.-smoothstep(.15,.55+n(p*5.)*.15,distance(p,roots[i].xz)));}
 vec3 grass=base_color.rgb*(.89+.23*patch)*tile_detail(world_pos,vec3(0.,1.,0.));
 ALBEDO=mix(grass,vec3(.20,.16,.10),max(wear*.65,root_wear*.78));ROUGHNESS=.97;
}
