shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define TINT vec3(0.069, 0.0598, 0.0548)
#define AMOUNT_1 0.18
#define AMOUNT_2 0.084
#define AMOUNT_3 0.355
#define AMOUNT_4 0.088
#define AMOUNT_5 0.06
#define AMOUNT_6 0.13
#include "res://shaders/hotel_kinds/door_film.gdshaderinc"
