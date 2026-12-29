shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define TINT vec3(0.066, 0.0584, 0.0552)
#define AMOUNT_1 0.45
#define AMOUNT_2 0.14
#define AMOUNT_3 0.37
#define AMOUNT_4 0.22
#define AMOUNT_5 0.1
#define AMOUNT_6 0.15
#include "res://shaders/hotel_kinds/door_film.gdshaderinc"
