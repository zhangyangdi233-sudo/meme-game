shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define TINT_1 vec3(1.0, 0.622, 0.33)
#define AMOUNT_1 14.8392735
#define TINT_2 vec3(0.5, 0.49, 0.46)
#define AMOUNT_2 0.25
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/mc_back.gdshaderinc"
