void vertex() {
#ifdef CUT
	VERTEX = made_tall(VERTEX, MODEL_MATRIX, CUT);
#endif
	w_place = to_plan(VERTEX);
	w_normal = to_plan(NORMAL);
	w_eye = eye_place(MODEL_MATRIX, INV_VIEW_MATRIX);
	lamp_light = CUSTOM0;
	lamp_tan = CUSTOM1.x;
}
