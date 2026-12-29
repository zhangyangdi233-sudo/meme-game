shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.5
#define AMOUNT_2 9.0
#define AMOUNT_3 0.05
#define AMOUNT_4 0.975
#define TINT vec3(0.64, 0.632, 0.606)
#define AMOUNT_5 0.12
#define AMOUNT_6 0.36
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/od_gate.gdshaderinc"
