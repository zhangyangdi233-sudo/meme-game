shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.6
#define AMOUNT_2 40.0
#define TINT vec3(0.56, 0.555, 0.54)
#define AMOUNT_3 1.0
#define AMOUNT_4 0.12
#define AMOUNT_5 0.16
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/od_nosing.gdshaderinc"
