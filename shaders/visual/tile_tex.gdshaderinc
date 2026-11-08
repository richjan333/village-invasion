// Tileable matte albedo laid on in world space (triplanar), so one repeat always spans `tile_metres` metres
// no matter how big the box is or how its UVs were authored. The texture only adds structure: it is divided by its
// own mean colour, so the colour of the material stays what the level/model asked for.
uniform sampler2D tile_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile_metres = 1.5;
uniform float tile_amount = 0.0;
uniform vec3 tile_mean = vec3(0.5);
varying vec3 tile_nrm;

vec3 tile_sample(vec3 wp, vec3 wn) {
    vec3 w = pow(abs(wn), vec3(6.0));
    w /= max(w.x + w.y + w.z, 0.0001);
    float s = 1.0 / max(tile_metres, 0.05);
    vec3 cx = texture(tile_tex, vec2(wp.z, -wp.y) * s).rgb;
    vec3 cy = texture(tile_tex, vec2(wp.x, wp.z) * s).rgb;
    vec3 cz = texture(tile_tex, vec2(wp.x, -wp.y) * s).rgb;
    return cx * w.x + cy * w.y + cz * w.z;
}

// multiplier for the base colour (1.0 where the texture is average)
vec3 tile_detail(vec3 wp, vec3 wn) {
    if (tile_amount <= 0.0) return vec3(1.0);
    vec3 mean = max(tile_mean, vec3(0.05));
    vec3 d = clamp(tile_sample(wp, wn) / mean, vec3(0.35), vec3(2.0));
    return max(mix(vec3(1.0), d, tile_amount), vec3(0.3));
}
