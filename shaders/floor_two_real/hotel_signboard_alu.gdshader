shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.75
#define AMOUNT_2 22.0
#define AMOUNT_3 0.04
#define AMOUNT_4 0.98
#define TINT vec3(0.69, 0.68, 0.645)
#define AMOUNT_5 0.12
#define AMOUNT_6 0.31
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/photo_black.gdshaderinc"
