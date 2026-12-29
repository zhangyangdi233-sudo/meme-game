shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE_1 t_cotton_t
#define PICTURE_2 t_cotton_n
#define TINT_1 vec3(20.0, 20.0, 1.0)
#define TINT_2 vec3(0.78, 0.775, 0.745)
#define AMOUNT_1 4.0
#define AMOUNT_2 0.97
#define AMOUNT_3 1.02
#define AMOUNT_4 0.7
#define TINT_3 vec3(0.8831761, 0.8803408, 0.8631338)
#define AMOUNT_5 0.12
#define AMOUNT_6 0.18
#define AMOUNT_7 0.86
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/ph_linen.gdshaderinc"
