shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.3
#define AMOUNT_2 30.0
#define AMOUNT_3 0.05
#define AMOUNT_4 0.975
#define TINT vec3(0.03, 0.029, 0.028)
#define AMOUNT_5 0.1
#define AMOUNT_6 0.7
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/od_gate.gdshaderinc"
