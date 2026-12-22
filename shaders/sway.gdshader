shader_type canvas_item;
// Plants swaying in the wind. "hanging" moves the bottom instead of the top.
uniform float strength = 6.0;
uniform bool hanging = false;

void vertex() {
	float loose = hanging ? UV.y : 1.0 - UV.y;
	float phase = MODEL_MATRIX[3].x * 0.013;
	VERTEX.x += (sin(TIME * 1.7 + phase) + 0.4 * sin(TIME * 3.9 + phase * 2.0)) * loose * loose * strength * 0.15;
}
