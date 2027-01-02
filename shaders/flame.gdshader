shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "common.gdshaderinc"

instance uniform float hearth : hint_range(0.0, 1.0) = 1.0;
varying float seed;

void vertex() {
	seed = hash1(MODEL_MATRIX[3].xz + float(VERTEX_ID / 6));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	mat4 face = mat4(vec4(side * length(MODEL_MATRIX[0].xyz), 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz) * (0.25 + 0.75 * hearth), 0.0, 0.0),
			vec4(cross(side, vec3(0.0, 1.0, 0.0)), 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
}

void fragment() {
	float t = world_time * 0.9 + seed * 10.0;
	float n = texture(noise_tex, vec2(UV.x * 0.22 + seed, UV.y * 0.16 + t * 0.42)).r;
	float n2 = texture(noise_tex, vec2(UV.x * 0.5 - seed, UV.y * 0.33 + t * 0.7)).r;
	float x = (UV.x - 0.5) * 2.0 + (n - 0.5) * 1.1 * (1.0 - UV.y);
	float h = 1.0 - UV.y;
	float body = smoothstep(1.0, 0.25, abs(x) / (0.95 - 0.75 * h) + h * 0.55 - (n2 - 0.35) * 0.9);
	body *= smoothstep(0.0, 0.08, h) * smoothstep(1.0, 0.8, h);
	vec3 c = mix(linear(vec3(1.0, 0.30, 0.05)), linear(vec3(1.0, 0.78, 0.36)), body * body);
	ALBEDO = c * body * 2.6 * step(0.01, hearth);
}
