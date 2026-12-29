shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.1
#define TINT vec3(0.59, 0.58, 0.558)
#define AMOUNT_2 0.016
#define AMOUNT_3 0.19
#include "res://shaders/hotel_kinds/hall_rail.gdshaderinc"
