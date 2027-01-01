shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "common.gdshaderinc"

// A bird on its way. INSTANCE_CUSTOM.x: where in its stroke it is, y: how fast it beats.

void vertex() {
	float aside = max(abs(VERTEX.x) - 0.10, 0.0);
	float beat = world_time * INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.x * 6.28;
	VERTEX.y += aside * (0.62 * sin(beat) + 0.10) + aside * aside * 0.25 * sin(beat - 1.1);
	VERTEX.y += 0.05 * sin(beat + 2.6);
}

void fragment() {
	ALBEDO = linear(COLOR.rgb) * (FRONT_FACING ? 1.0 : 0.7);
	ROUGHNESS = 0.9;
}
