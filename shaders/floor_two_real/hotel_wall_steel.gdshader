shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.985
#define AMOUNT_2 1.01
#define TINT vec3(0.65, 0.596, 0.527)
#define AMOUNT_3 0.36
#define AMOUNT_4 0.35
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/navy.gdshaderinc"
