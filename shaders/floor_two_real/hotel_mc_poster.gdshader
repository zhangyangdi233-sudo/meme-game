shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE t_mc_prints
#define TINT vec3(0.8, 0.74, 0.64)
#define AMOUNT_1 0.07
#define AMOUNT_2 0.13
#define AMOUNT_3 0.5
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/ph_tag.gdshaderinc"
