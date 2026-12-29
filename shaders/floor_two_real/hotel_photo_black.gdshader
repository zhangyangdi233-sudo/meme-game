shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.55
#define AMOUNT_2 26.0
#define AMOUNT_3 0.2
#define AMOUNT_4 0.9
#define TINT vec3(0.0165, 0.0155, 0.015)
#define AMOUNT_5 0.14
#define AMOUNT_6 0.33
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/photo_black.gdshaderinc"
