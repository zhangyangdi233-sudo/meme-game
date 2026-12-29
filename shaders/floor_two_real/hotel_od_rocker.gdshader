shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define AMOUNT_1 55.0
#define AMOUNT_2 0.04
#define AMOUNT_3 0.98
#define TINT vec3(0.73, 0.672, 0.57)
#define AMOUNT_4 0.14
#define AMOUNT_5 0.2
#define AMOUNT_6 0.5
#define AMOUNT_7 0.0
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/od_brown.gdshaderinc"
