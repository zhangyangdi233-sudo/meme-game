shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.04
#define AMOUNT_2 0.14
#define TINT vec3(0.02, 0.02, 0.021)
#define AMOUNT_3 30.0
#define AMOUNT_4 0.33
#define AMOUNT_5 0.43
#define AMOUNT_6 0.5
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/rm_black.gdshaderinc"
