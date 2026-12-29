shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define TINT_1 vec3(0.3, 0.3, 0.3)
#define AMOUNT_1 0.09
#define AMOUNT_2 0.15
#define TINT_2 vec3(1.0, 0.8, 0.6)
#define AMOUNT_3 1.1
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/mc_lit.gdshaderinc"
