shader_type spatial;
render_mode cull_disabled;
void fragment() {
    ALBEDO=COLOR.rgb;
    ROUGHNESS=0.96;
    BACKLIGHT=COLOR.rgb*0.25;
}

