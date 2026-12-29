shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE_1 t_linen
#define PICTURE_2 t_linen_normal
#define TINT_1 vec3(11.1111107, 11.1111107, 1.0)
#define AMOUNT_1 0.93
#define AMOUNT_2 1.0599999
#define TINT_2 vec3(0.25, 0.236, 0.182)
#define AMOUNT_3 0.5
#define AMOUNT_4 0.1
#define AMOUNT_5 0.9
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/rm_easy.gdshaderinc"
