shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define TINT vec3(0.006, 0.006, 0.007)
#define AMOUNT_1 9.0
#define AMOUNT_2 0.09
#define AMOUNT_3 0.14
#define AMOUNT_4 0.5
#define AMOUNT_5 0.0
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/rm_red.gdshaderinc"
