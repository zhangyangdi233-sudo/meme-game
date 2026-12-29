// The lit disc of a ceiling lamp. Its brightness is in the colour of each copy, in the light's own measure.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

instance uniform float light = 1.0;

void fragment() {
	ALBEDO = COLOR.rgb * light;
	if ((CAMERA_VISIBLE_LAYERS & 0x800000u) != 0u && CAMERA_VISIBLE_LAYERS != 0xFFFFFFFFu) {	// the elevator's security camera: see hotel_surface.gdshaderinc
		ALBEDO = min(ALBEDO, vec3(3.0));
	}
}
