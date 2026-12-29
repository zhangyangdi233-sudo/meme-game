shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"
#define AMOUNT_1 500.0
#define AMOUNT_2 0.12
#define AMOUNT_3 0.94
#define TINT vec3(0.43, 0.415, 0.375)
#define AMOUNT_4 0.25
#define AMOUNT_5 4e-05
#define AMOUNT_6 0.42
#include "res://shaders/hotel_kinds/vertex_2.gdshaderinc"
#include "res://shaders/hotel_kinds/sash_cover.gdshaderinc"
