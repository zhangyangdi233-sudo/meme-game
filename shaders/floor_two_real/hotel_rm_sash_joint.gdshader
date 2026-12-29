shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define TINT vec3(0.33, 0.322, 0.3)
#define AMOUNT_1 120.0
#define AMOUNT_2 0.38
#define AMOUNT_3 0.46
#define AMOUNT_4 0.4
#define AMOUNT_5 0.0
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/rm_red.gdshaderinc"
