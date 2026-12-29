shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE t_marks
#define TINT vec3(0.6, 0.59, 0.57)
#define AMOUNT_1 0.02
#define AMOUNT_2 0.05
#define AMOUNT_3 0.024
#define AMOUNT_4 0.23
#define AMOUNT_5 1.0
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/tr_pp.gdshaderinc"
