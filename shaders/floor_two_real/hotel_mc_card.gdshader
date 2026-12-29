shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define TINT_1 vec3(0.8, 0.74, 0.64)
#define AMOUNT_1 0.37
#define AMOUNT_2 0.47
#define TINT_2 vec3(1.0, 0.765, 0.505)
#define AMOUNT_3 0.1
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/mc_lit.gdshaderinc"
