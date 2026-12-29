shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.11
#define AMOUNT_2 0.5
#define AMOUNT_3 0.05
#define TINT vec3(0.43, 0.405, 0.365)
#define AMOUNT_4 0.1
#define AMOUNT_5 0.13
#define AMOUNT_6 0.36
#define AMOUNT_7 0.3
#include "res://shaders/hotel_kinds/lb_door_in.gdshaderinc"
