shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform float wind_flex = 1.0;
#include "res://shaders/wind.gdshaderinc"
void vertex() {
    VERTEX += wind_local(MODEL_MATRIX, VERTEX, wind_flex, TIME);
}
void fragment() {
    // Instance tint is linear; mesh color darkens the roots and warms the tips.
    ALBEDO=COLOR.rgb;
    ROUGHNESS=0.94;
    if (!FRONT_FACING) NORMAL=-NORMAL;
    BACKLIGHT=COLOR.rgb*0.5;
}
