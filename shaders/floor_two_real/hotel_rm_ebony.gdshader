shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE t_ebony
#define TINT vec3(1.0, 1.0, 1.0)
#define AMOUNT_1 0.08
#define AMOUNT_2 0.02
#define AMOUNT_3 0.7
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/rm_ebony.gdshaderinc"
