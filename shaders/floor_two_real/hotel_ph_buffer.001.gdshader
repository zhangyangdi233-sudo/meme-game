shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE_1 t_marks
#define PICTURE_2 t_grain_n
#define TINT vec3(0.036, 0.035, 0.034)
#define AMOUNT_1 0.06
#define AMOUNT_2 0.14
#define AMOUNT_3 0.2
#define AMOUNT_4 0.62
#define AMOUNT_5 0.9
#define AMOUNT_6 0.35
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/mc_bar.gdshaderinc"
