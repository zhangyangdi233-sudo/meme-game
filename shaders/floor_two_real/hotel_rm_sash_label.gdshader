shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE t_sash_label
#define AMOUNT 0.38
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/rm_print.gdshaderinc"
