shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define TINT vec3(0.0585, 0.0512, 0.048)
#define AMOUNT_1 0.27
#define AMOUNT_2 0.042
#define AMOUNT_3 0.415
#define AMOUNT_4 0.132
#define AMOUNT_5 0.03
#define AMOUNT_6 0.115
#include "res://shaders/hotel_kinds/door_film.gdshaderinc"
