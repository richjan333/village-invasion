shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

uniform vec4 base_color : source_color = vec4(0.5,0.5,0.5,1.0);
uniform float flash = 0.0;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform bool use_texture = false;
uniform float rough = 0.85;
uniform float metal = 0.0;
uniform int kind = 0; // 0 plaster, 1 wood, 2 roof, 3 road, 4 soil, 5 cloth, 6 smooth
uniform bool vertex_color = false;
uniform bool vertex_linearize = false;
uniform float variation = 0.06;
uniform float bump_strength = 0.12;
uniform float wetness = 0.0;
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_power = 0.0;
uniform sampler2D foliage_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool alpha_leaves = false;
uniform float wind_flex = 0.25; // crowns, hedges and leafy props lean in the shared breeze (0 = still)
#include "res://shaders/wind.gdshaderinc"
varying vec3 world_pos;

float hash(vec3 p) { return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453); }
float noise3(vec3 p) {
    vec3 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
    return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex() {
    if (wind_flex > 0.0) VERTEX += wind_local(MODEL_MATRIX, VERTEX, wind_flex, TIME);
    world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
    vec3 p=world_pos;
    float broad=noise3(p*1.3);
    float grain=noise3(p*65.0);
    float detail=grain;
    if(kind==1) detail=0.6*noise3(p*vec3(28.0,1.6,28.0))+0.4*sin(p.y*8.0+noise3(p*3.0)*7.0);
    if(kind==2) detail=0.6*noise3(p*15.0)+0.4*grain;
    if(kind==3) detail=0.55*noise3(p*30.0)+0.45*grain;
    if(kind==4) detail=0.65*noise3(p*10.0)+0.35*grain;
    if(kind==5) detail=0.5+0.18*sin(p.y*430.0)*sin(p.x*420.0)+0.25*grain;
    if(kind==6) detail=0.5;
    vec3 vc=vertex_color ? COLOR.rgb : vec3(1.0);
    if(vertex_linearize) vc=pow(vc,vec3(2.2));
    vec3 col=base_color.rgb*vc*(use_texture ? texture(albedo_tex,UV).rgb : vec3(1.0))*(1.0+variation*(broad-0.5)*2.0+variation*(detail-0.5));
    // Subtle rain staining near the foot of masonry, at world scale.
    if(kind==0) col*=1.0-0.12*(1.0-smoothstep(0.2,0.65,p.y))*broad;
    float puddle=wetness*smoothstep(0.50,0.66,noise3(p*vec3(0.43,0.0,0.8)));
    vec4 leaf = texture(foliage_tex,UV);
    ALBEDO=col*mix(1.0,0.65,puddle)*(alpha_leaves?leaf.rgb:vec3(1.0));
    ALPHA=alpha_leaves?leaf.a:1.0;
    ALPHA_SCISSOR_THRESHOLD=0.35;
    BACKLIGHT=ALBEDO*0.08;
    ROUGHNESS=clamp(mix(rough+(grain-0.5)*0.10,0.095,puddle),0.06,1.0);
    METALLIC=metal;
    SPECULAR=0.5;
    ALBEDO=mix(ALBEDO,vec3(1.0),flash);
    EMISSION=emission_color*emission_power+vec3(flash);
    float height=detail*0.006;
    vec3 dx=dFdx(VERTEX), dy=dFdy(VERTEX);
    vec3 r1=cross(dy,NORMAL), r2=cross(NORMAL,dx);
    float determinant=dot(dx,r1);
    vec3 gradient=(dFdx(height)*r1+dFdy(height)*r2)*sign(determinant)/max(abs(determinant),0.00001);
    NORMAL=normalize(NORMAL-gradient*bump_strength*(1.0-puddle));
}
