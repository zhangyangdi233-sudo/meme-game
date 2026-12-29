shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE t_marks
#define AMOUNT_1 0.97
#define TINT vec3(0.8, 0.608, 0.292)
#define AMOUNT_2 0.03
#define AMOUNT_3 0.13
#define AMOUNT_4 0.06
#define AMOUNT_5 0.1
#define AMOUNT_6 0.115
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/ph_brass.gdshaderinc"
