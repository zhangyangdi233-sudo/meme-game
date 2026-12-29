shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"
#define AMOUNT_1 900.0
#define AMOUNT_2 0.06
#define AMOUNT_3 0.97
#define TINT vec3(0.4, 0.396, 0.378)
#define AMOUNT_4 0.15
#define AMOUNT_5 1e-05
#define AMOUNT_6 0.4
#include "res://shaders/hotel_kinds/vertex_2.gdshaderinc"
#include "res://shaders/hotel_kinds/sash_cover.gdshaderinc"
