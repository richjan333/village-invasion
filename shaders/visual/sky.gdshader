shader_type sky;
// Part 1 late-afternoon sky: two cloud layers drifting right at different speeds (parallax), lit warm from the
// low sun and shaded lavender underneath, plus alien flashes glowing inside them (shaders/sky_clouds.gdshaderinc,
// driven by scripts/sky_life.gd).
uniform bool night = false;
#include "res://shaders/sky_clouds.gdshaderinc"

float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}

void sky(){
    vec3 d=normalize(EYEDIR);
    float h=max(d.y,0.0);
    vec3 horizon=night?vec3(.075,.12,.20):vec3(.66,.37,.19);
    vec3 top=night?vec3(.006,.014,.035):vec3(.10,.23,.40);
    vec3 col=mix(horizon,top,smoothstep(0.0,.48,h));
    vec3 sd=normalize(vec3(-.5,.12,-1));
    float s=max(dot(d,sd),0.0);
    if(!night)col+=vec3(.85,.45,.16)*pow(s,24.0)*.3;
    int oct=AT_CUBEMAP_PASS?3:5;
    float fade=smoothstep(.004,.06,h);
    // far, high layer: slow, wide and thin
    vec2 hi=sc_layer(d,sd,TIME,.30,vec2(.45,.32),.0035,.55,3.1,oct);
    // near, low layer: faster, puffier, darker bellies
    vec2 lo=sc_layer(d,sd,TIME,.12,vec2(.8,.42),.0095,.6,11.7,oct);
    vec3 warm=mix(vec3(.98,.66,.46),vec3(1.0,.86,.66),pow(s,3.0));
    vec3 shade=night?vec3(.03,.05,.08):vec3(.30,.24,.34);
    vec3 cool=night?vec3(.05,.07,.11):vec3(.62,.55,.60);
    vec3 hi_col=mix(cool,warm,hi.y);
    vec3 lo_col=mix(shade,warm*1.05,lo.y*lo.y);
    lo_col+=vec3(1.0,.62,.35)*pow(s,6.0)*(1.0-lo.x)*.6*float(!night);   // thin edges glow against the sun
    col=mix(col,hi_col,hi.x*fade*.6);
    col=mix(col,lo_col,lo.x*fade*.9);
    // alien flash: lights the clouds from inside, a faint glow in clear sky
    float fl=sc_flash(d)*fade;
    col+=flash_color*fl*(.18+1.4*max(lo.x,hi.x*.6));
    if(night){
        float stars=step(.9988,hash(floor(d.xz*650.0/max(h+.6,.1))));
        col+=vec3(stars*.35)*smoothstep(.12,.55,h)*(1.0-lo.x);
    }
    if(d.y<0.0)col=mix(col,night?vec3(.012,.018,.02):vec3(.12,.13,.10),smoothstep(0.0,.3,-d.y));
    COLOR=col;
}
