shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE_1 t_canvas_t
#define PICTURE_2 t_canvas_n
#define TINT_1 vec3(15.625, 15.625, 1.0)
#define TINT_2 vec3(0.43, 0.352, 0.24)
#define AMOUNT_1 3.0
#define AMOUNT_2 0.9
#define AMOUNT_3 1.0599999
#define AMOUNT_4 0.9
#define TINT_3 vec3(0.6557438, 0.5932959, 0.4898979)
#define AMOUNT_5 0.12
#define AMOUNT_6 0.2
#define AMOUNT_7 0.92
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/ph_linen.gdshaderinc"
