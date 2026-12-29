shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE t_marks
#define TINT vec3(0.68, 0.67, 0.65)
#define AMOUNT_1 0.03
#define AMOUNT_2 0.05
#define AMOUNT_3 0.03
#define AMOUNT_4 0.3
#define AMOUNT_5 1.0
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/tr_pp.gdshaderinc"
