shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define AMOUNT_1 60.0
#define AMOUNT_2 0.05
#define AMOUNT_3 0.975
#define TINT vec3(0.055, 0.052, 0.048)
#define AMOUNT_4 0.1
#define AMOUNT_5 0.25
#define AMOUNT_6 0.5
#define AMOUNT_7 0.0
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/od_brown.gdshaderinc"
