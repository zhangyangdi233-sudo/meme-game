shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"
#define TINT_1 vec3(0.05, 1.0, 0.25)
#define AMOUNT_1 0.12
#define TINT_2 vec3(0.0, 0.05, 0.01)
#define AMOUNT_2 0.4
#include "res://shaders/hotel_kinds/vertex_2.gdshaderinc"
#include "res://shaders/hotel_kinds/mc_back.gdshaderinc"
