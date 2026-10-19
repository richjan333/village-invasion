shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Opaque interior approximation avoids sorting one transparent surface across
// every floor and seeing opposite windows or obsolete silhouettes through it.
uniform vec4 tint : source_color = vec4(.22,.30,.32,1);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment() {
    vec2 uv = fract(vec2(wp.x / 2.4, (wp.y-.9) / 3.0));
    float curtain = smoothstep(.11,.16,uv.x) * (1.0-smoothstep(.28,.32,uv.x));
    vec3 room = mix(tint.rgb * .60, vec3(.38,.36,.29), curtain * .45);
    float sky = smoothstep(.02,.42,uv.y);
    ALBEDO = mix(room, tint.rgb, sky * .35);
    ROUGHNESS = .28;
    SPECULAR = .6;
    METALLIC = .05;
}
