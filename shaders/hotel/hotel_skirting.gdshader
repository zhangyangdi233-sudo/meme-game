shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"
#define TINT vec3(0.068, 0.0625, 0.0565)
#include "res://shaders/hotel_kinds/vertex_2.gdshaderinc"
#include "res://shaders/hotel_kinds/skirting.gdshaderinc"
