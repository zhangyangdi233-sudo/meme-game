shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define TINT vec3(0.0735, 0.0655, 0.0622)
#define AMOUNT_1 0.45
#define AMOUNT_2 0.294
#define AMOUNT_3 0.34
#define AMOUNT_4 0.22
#define AMOUNT_5 0.21
#define AMOUNT_6 0.205
#include "res://shaders/hotel_kinds/door_film.gdshaderinc"
