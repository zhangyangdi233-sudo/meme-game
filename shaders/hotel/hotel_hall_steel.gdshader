shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.09
#define TINT vec3(0.555, 0.548, 0.53)
#define AMOUNT_2 0.008
#define AMOUNT_3 0.3
#include "res://shaders/hotel_kinds/hall_rail.gdshaderinc"
