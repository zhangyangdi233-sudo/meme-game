shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.04
#define AMOUNT_2 0.35
#define AMOUNT_3 0.015
#define TINT vec3(0.335, 0.385, 0.335)
#define AMOUNT_4 0.03
#define AMOUNT_5 0.03
#define AMOUNT_6 0.52
#define AMOUNT_7 0.12
#include "res://shaders/hotel_kinds/lb_door_in.gdshaderinc"
