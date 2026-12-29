shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define TINT vec3(0.6, 0.575, 0.515)
#include "res://shaders/hotel_kinds/soffit.gdshaderinc"
