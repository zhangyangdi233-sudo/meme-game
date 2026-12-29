shader_type spatial;
render_mode unshaded, shadows_disabled;
// For a part of a model that is not to be there: every corner of it lies outside the picture.

void vertex() {
	POSITION = vec4(2.0, 2.0, 2.0, 1.0);
}
