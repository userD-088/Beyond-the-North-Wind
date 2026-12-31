shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled, fog_disabled;
#include "common.gdshaderinc"

void vertex() {
	// turned to the viewer, but never larger than a few pixels
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0]), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1]), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = mix(sky_low, vec3(1.0), 0.35) * 0.95;
	ALPHA = (1.0 - smoothstep(0.35, 1.0, r)) * 0.8 * COLOR.a;
}
