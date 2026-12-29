shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#define PICTURE_1 t_walnut_base
#define PICTURE_2 t_walnut_orm
#define PICTURE_3 t_walnut_normal
#define AMOUNT 0.5
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"
#include "res://shaders/hotel_kinds/monkey_felt.gdshaderinc"
