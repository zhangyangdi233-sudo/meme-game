shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.96
#define AMOUNT_2 1.03
#define TINT vec3(0.4, 0.385, 0.35)
#define AMOUNT_3 0.34
#define AMOUNT_4 0.8
#define AMOUNT_5 0.0008
#include "res://shaders/hotel_kinds/lb_cabinet.gdshaderinc"
