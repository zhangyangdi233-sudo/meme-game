shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"
#define TINT_1 vec3(2.8571429, 2.8571429, 1.0)
#define AMOUNT_1 2.8571429
#define AMOUNT_2 0.6
#define AMOUNT_3 0.003
#define AMOUNT_4 0.15
#define AMOUNT_5 0.35
#define TINT_2 vec3(0.052, 0.054, 0.061)
#define AMOUNT_6 0.72
#include "res://shaders/hotel_kinds/vertex_2.gdshaderinc"
#include "res://shaders/hotel_kinds/room_bag.gdshaderinc"
