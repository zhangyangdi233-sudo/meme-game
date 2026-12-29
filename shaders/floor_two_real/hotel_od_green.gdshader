shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define TINT_1 vec3(0.08, 1.0, 0.3)
#define AMOUNT_1 0.55
#define TINT_2 vec3(0.0, 0.05, 0.01)
#define AMOUNT_2 0.4
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/mc_back.gdshaderinc"
