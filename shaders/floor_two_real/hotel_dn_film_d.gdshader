shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define TINT vec3(0.0622, 0.056, 0.0538)
#define AMOUNT_1 0.765
#define AMOUNT_2 0.21
#define AMOUNT_3 0.39
#define AMOUNT_4 0.374
#define AMOUNT_5 0.15
#define AMOUNT_6 0.175
#include "res://shaders/hotel_kinds/door_film.gdshaderinc"
