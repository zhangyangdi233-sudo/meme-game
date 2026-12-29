shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.92
#define AMOUNT_2 1.0599999
#define TINT vec3(0.046, 0.066, 0.13)
#define AMOUNT_3 0.45
#define AMOUNT_4 0.9
#include "res://shaders/hotel_kinds/vertex_4.gdshaderinc"
#include "res://shaders/hotel_kinds/navy.gdshaderinc"
