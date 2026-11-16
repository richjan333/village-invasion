shader_type spatial;
render_mode cull_disabled;
uniform float wind = 1.0;
uniform vec3 chars[3];
varying float vH;
void vertex() {
    vH = UV.y;
    vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    float hh = vH * vH, t = TIME, ph = wp.x * .31 + wp.z * .23;
    float gust = max(sin(t * .5 - wp.x * .08 + wp.z * .04), 0.); gust *= gust;
    float sw = sin(t * 1.7 + ph) * .06 + sin(t * 2.9 + ph * 2.3 + 1.3) * .03 + gust * wind * .16 + wind * .02;
    wp.x += sw * hh; wp.z += sw * hh * .35 + sin(t * 2.1 + ph * 1.7) * .015 * hh;
    for (int i = 0; i < 3; i++) {
        vec2 d = wp.xz - chars[i].xy; float dist = length(d);
        float f = 1. - smoothstep(0., chars[i].z, dist); f *= f;
        wp.xz += d / (dist + .001) * f * .42 * hh; wp.y -= f * .14 * hh;
    }
    VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
}
void fragment() {
    float gg = vH > .97 ? .92 : smoothstep(0., 1., vH);
    vec3 c = COLOR.rgb * mix(vec3(.52, .62, .40), vec3(1.12, 1.14, .84), gg);
    ALBEDO = c;
    ROUGHNESS = .82;
    EMISSION = c * vec3(.55, .5, .18) * (vH > .97 ? 0. : vH * vH) * .20;
    if (!FRONT_FACING) NORMAL = -NORMAL;
}
