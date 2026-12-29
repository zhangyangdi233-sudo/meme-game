shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE t_marks
#define TINT vec3(0.012, 0.024, 0.075)
#define AMOUNT_1 0.12
#define AMOUNT_2 0.1
#define AMOUNT_3 0.08
#define AMOUNT_4 0.12
#define AMOUNT_5 0.0
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/tr_pp.gdshaderinc"
