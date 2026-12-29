shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"
#define AMOUNT_1 1500.0
#define AMOUNT_2 0.3
#define AMOUNT_3 0.85
#define TINT vec3(0.018, 0.018, 0.018)
#define AMOUNT_4 0.1
#define AMOUNT_5 2e-05
#define AMOUNT_6 0.46
#include "res://shaders/hotel_kinds/vertex_2.gdshaderinc"
#include "res://shaders/hotel_kinds/sash_cover.gdshaderinc"
