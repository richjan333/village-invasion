shader_type spatial;
uniform vec4 color:source_color=vec4(.40,.28,.16,1);
varying vec3 p;
void vertex(){p=VERTEX;}
float h(vec2 q){return fract(sin(dot(q,vec2(127.1,311.7)))*43758.5453);}
void fragment(){
 float grain=sin(p.x*5.+sin(p.z*310.+p.y*260.)*1.6)*.035;
 float fibre=sin(p.z*950.+p.y*820.+sin(p.x*7.))*.025;
 float worn=smoothstep(.91,.99,sin(p.x*25.+p.z*78.)*.5+.5)*.06;
 ALBEDO=color.rgb*(1.+grain+fibre)+vec3(worn);ROUGHNESS=.87;
}
