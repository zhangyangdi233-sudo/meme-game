shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE t_mc_marks
#define AMOUNT_1 0.96
#define TINT vec3(0.66, 0.645, 0.62)
#define AMOUNT_2 0.15
#define AMOUNT_3 0.3
#define AMOUNT_4 0.25
#define AMOUNT_5 0.1
#define AMOUNT_6 0.1
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/ph_brass.gdshaderinc"
