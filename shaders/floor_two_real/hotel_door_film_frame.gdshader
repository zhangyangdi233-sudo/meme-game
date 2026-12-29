shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define TINT vec3(0.098, 0.0914, 0.095)
#define AMOUNT 0.36
#include "res://shaders/hotel_kinds/dn_frame.gdshaderinc"
