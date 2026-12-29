shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE_1 t_mc_marks
#define PICTURE_2 t_mc_grain_n
#define TINT vec3(0.026, 0.026, 0.027)
#define AMOUNT_1 0.1
#define AMOUNT_2 0.1
#define AMOUNT_3 0.12
#define AMOUNT_4 0.44
#define AMOUNT_5 0.9
#define AMOUNT_6 0.5
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/mc_bar.gdshaderinc"
