shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE_1 t_marks
#define PICTURE_2 t_grain_n
#define TINT vec3(0.25, 0.255, 0.255)
#define AMOUNT_1 0.08
#define AMOUNT_2 0.08
#define AMOUNT_3 0.12
#define AMOUNT_4 0.55
#define AMOUNT_5 0.8
#define AMOUNT_6 0.5
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/mc_bar.gdshaderinc"
