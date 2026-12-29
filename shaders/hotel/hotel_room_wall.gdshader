shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"
#define TINT vec3(0.52, 0.5, 0.443)
#include "res://shaders/hotel_kinds/paper_2.gdshaderinc"
