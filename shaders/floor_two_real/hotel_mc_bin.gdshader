shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE_1 t_mc_marks
#define PICTURE_2 t_mc_grain_n
#define AMOUNT_1 0.96
#define AMOUNT_2 1.03
#define TINT vec3(0.05, 0.049, 0.048)
#define AMOUNT_3 0.05
#define AMOUNT_4 0.25
#define AMOUNT_5 0.2
#define AMOUNT_6 0.42
#define AMOUNT_7 0.6
#define AMOUNT_8 0.5
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/mc_bin.gdshaderinc"
