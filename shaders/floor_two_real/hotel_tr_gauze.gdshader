shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE_1 t_canvas_t
#define PICTURE_2 t_canvas_n
#define TINT_1 vec3(15.625, 15.625, 1.0)
#define TINT_2 vec3(0.8, 0.785, 0.74)
#define AMOUNT_1 2.2
#define AMOUNT_2 0.97
#define AMOUNT_3 1.02
#define AMOUNT_4 1.3
#define TINT_3 vec3(0.8944272, 0.8860022, 0.8602325)
#define AMOUNT_5 0.25
#define AMOUNT_6 0.1
#define AMOUNT_7 0.95
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/ph_linen.gdshaderinc"
