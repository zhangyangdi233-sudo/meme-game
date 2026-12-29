shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.308
#define TINT vec3(0.43, 0.435, 0.462)
#define AMOUNT_2 0.22
#define AMOUNT_3 0.37
#define AMOUNT_4 0.025
#define AMOUNT_5 0.05
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/rm_steel.gdshaderinc"
