shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define TINT_1 vec3(0.5, 0.47, 0.42)
#define AMOUNT_1 0.11
#define AMOUNT_2 0.21
#define TINT_2 vec3(1.0, 0.765, 0.505)
#define AMOUNT_3 0.55
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/mc_lit.gdshaderinc"
