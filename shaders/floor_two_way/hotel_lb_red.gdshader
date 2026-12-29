shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.93
#define AMOUNT_2 1.04
#define TINT vec3(0.33, 0.022, 0.016)
#define AMOUNT_3 0.34
#define AMOUNT_4 0.8
#include "res://shaders/hotel_kinds/lb_red.gdshaderinc"
