shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.95
#define AMOUNT_2 1.03
#define TINT vec3(0.35, 0.335, 0.305)
#define AMOUNT_3 0.4
#define AMOUNT_4 0.6
#include "res://shaders/hotel_kinds/lb_red.gdshaderinc"
