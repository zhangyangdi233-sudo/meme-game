shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.25
#define AMOUNT_2 60.0
#define AMOUNT_3 0.1
#define AMOUNT_4 0.95
#define TINT vec3(0.56, 0.5, 0.415)
#define AMOUNT_5 0.1
#define AMOUNT_6 0.37
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/od_gate.gdshaderinc"
