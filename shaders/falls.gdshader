shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_schlick_ggx;
#include "common.gdshaderinc"

// Water that falls or runs down a slope. UV = across 0..1, seconds it has been under way; COLOR.r = how white it is.
void fragment() {
	float still = smoothstep(0.35, 0.75, ice_amount);
	float t = UV.y - world_time * (1.0 - still);
	float a = texture(noise_tex, vec2(UV.x * 0.21, t * 0.23)).r;
	float b = texture(noise_tex, vec2(UV.x * 0.67 + 0.3, t * 0.55)).r;
	float c = texture(noise_tex, vec2(UV.x * 1.7 + 0.7, t * 0.31)).a;
	float streaks = a * 0.55 + b * 0.35 + c * 0.25;
	float white = smoothstep(0.78 - COLOR.r * 0.62, 1.05 - COLOR.r * 0.45, streaks + 0.10);
	white = mix(white, 0.55 + 0.45 * b, still);
	float edge = smoothstep(0.0, 0.16, UV.x + (b - 0.5) * 0.16) * smoothstep(1.0, 0.84, UV.x + (a - 0.5) * 0.16);
	vec3 deep = linear(vec3(0.13, 0.20, 0.19)) * (0.7 + 0.6 * b);
	ALBEDO = mix(deep, mix(linear(vec3(0.84, 0.91, 0.94)), linear(vec3(0.66, 0.82, 0.93)), still * (1.0 - b)), white);
	ROUGHNESS = mix(0.10, 0.55, white * (1.0 - still));
	SPECULAR = 0.6;
	vec2 dent = (vec2(a, b) - 0.5) * 0.7;
	NORMAL = bent(NORMAL, VERTEX, UV * vec2(1.0, 1.5), dent);
	ALPHA = edge * COLOR.a * mix(0.62 + 0.38 * white, 1.0, still);
}
