shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.9
#define TINT vec3(0.56, 0.55, 0.53)
#define AMOUNT_2 0.27
#define AMOUNT_3 0.1
#include "res://shaders/hotel_kinds/vertex_2.gdshaderinc"
#include "res://shaders/hotel_kinds/sash_grip.gdshaderinc"
