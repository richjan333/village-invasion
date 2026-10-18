shader_type spatial;
render_mode blend_mix, depth_prepass_alpha;
uniform vec4 tint:source_color=vec4(.22,.30,.32,1);
void fragment(){ALBEDO=tint.rgb;ROUGHNESS=.22;SPECULAR=.65;METALLIC=.05;ALPHA=.27;}
