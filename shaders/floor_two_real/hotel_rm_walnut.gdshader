shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE t_oak_even
#define TINT vec3(0.27, 0.225, 0.2)
#define AMOUNT_1 0.07
#define AMOUNT_2 0.01
#define AMOUNT_3 1.0
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/rm_ebony.gdshaderinc"
