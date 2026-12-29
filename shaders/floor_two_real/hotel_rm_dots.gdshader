shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define TINT_1 vec3(1.0, 0.07, 0.02)
#define AMOUNT_1 0.35
#define TINT_2 vec3(0.05, 0.004, 0.003)
#define AMOUNT_2 0.3
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/mc_back.gdshaderinc"
