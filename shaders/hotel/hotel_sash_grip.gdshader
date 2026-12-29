shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"
#define AMOUNT_1 0.5
#define TINT vec3(0.3, 0.303, 0.28)
#define AMOUNT_2 0.35
#define AMOUNT_3 0.5
#include "res://shaders/hotel_kinds/vertex_2.gdshaderinc"
#include "res://shaders/hotel_kinds/sash_grip.gdshaderinc"
