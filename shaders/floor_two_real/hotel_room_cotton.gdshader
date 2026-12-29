shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define TINT_1 vec3(2.0, 2.0, 1.0)
#define AMOUNT_1 2.0
#define AMOUNT_2 0.35
#define AMOUNT_3 0.0012
#define AMOUNT_4 0.12
#define AMOUNT_5 0.25
#define TINT_2 vec3(0.78, 0.785, 0.79)
#define AMOUNT_6 0.88
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/room_bag.gdshaderinc"
