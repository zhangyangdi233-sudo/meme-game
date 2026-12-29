shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE_1 t_terry_t
#define PICTURE_2 t_terry_n
#define TINT_1 vec3(7.8125, 7.8125, 1.0)
#define TINT_2 vec3(0.83, 0.805, 0.75)
#define AMOUNT_1 5.0
#define AMOUNT_2 0.93
#define AMOUNT_3 1.03
#define AMOUNT_4 1.0
#define TINT_3 vec3(0.9110433, 0.8972179, 0.8660254)
#define AMOUNT_5 0.45
#define AMOUNT_6 0.12
#define AMOUNT_7 0.96
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/ph_linen.gdshaderinc"
