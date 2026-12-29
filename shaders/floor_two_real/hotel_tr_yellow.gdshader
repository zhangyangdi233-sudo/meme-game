shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE_1 t_marks
#define PICTURE_2 t_grain_n
#define AMOUNT_1 0.96
#define AMOUNT_2 1.03
#define TINT vec3(0.56, 0.37, 0.045)
#define AMOUNT_3 0.08
#define AMOUNT_4 0.08
#define AMOUNT_5 0.08
#define AMOUNT_6 0.34
#define AMOUNT_7 0.4
#define AMOUNT_8 0.5
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/mc_bin.gdshaderinc"
