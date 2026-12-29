shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE t_prints
#define TINT vec3(0.9, 0.84, 0.74)
#define AMOUNT_1 0.75
#define AMOUNT_2 0.85
#define AMOUNT_3 0.25
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/ph_tag.gdshaderinc"
