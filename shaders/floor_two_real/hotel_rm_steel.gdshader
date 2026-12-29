shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.14
#define TINT vec3(0.56, 0.555, 0.545)
#define AMOUNT_2 0.1
#define AMOUNT_3 0.3
#define AMOUNT_4 0.025
#define AMOUNT_5 0.05
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/rm_steel.gdshaderinc"
