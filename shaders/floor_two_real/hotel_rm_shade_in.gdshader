shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define TINT_1 vec3(1.0, 0.6, 0.28)
#define AMOUNT_1 1.5
#define TINT_2 vec3(0.7, 0.62, 0.5)
#define AMOUNT_2 0.9
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/mc_back.gdshaderinc"
