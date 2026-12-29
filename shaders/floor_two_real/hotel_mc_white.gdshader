shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE_1 t_mc_marks
#define PICTURE_2 t_mc_grain_n
#define AMOUNT_1 0.97
#define AMOUNT_2 1.02
#define TINT vec3(0.67, 0.64, 0.585)
#define AMOUNT_3 0.12
#define AMOUNT_4 0.1
#define AMOUNT_5 0.14
#define AMOUNT_6 0.36
#define AMOUNT_7 0.25
#define AMOUNT_8 0.5
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/mc_bin.gdshaderinc"
