shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE_1 t_weave
#define PICTURE_2 t_weave_normal
#define TINT_1 vec3(15.625, 15.625, 1.0)
#define AMOUNT_1 0.95
#define AMOUNT_2 1.04
#define TINT_2 vec3(0.125, 0.104, 0.078)
#define AMOUNT_3 1.0
#define AMOUNT_4 0.35
#define AMOUNT_5 0.9
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/rm_easy.gdshaderinc"
