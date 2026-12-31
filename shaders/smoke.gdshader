shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"

// One soft puff per instance; INSTANCE_CUSTOM = phase, height, width, strength.
varying float strength;
varying float seed;

void vertex() {
	seed = hash1(MODEL_MATRIX[3].xz + INSTANCE_CUSTOM.x * 7.0);
	float t = fract(world_time * 0.045 + INSTANCE_CUSTOM.x);
	float wide = INSTANCE_CUSTOM.z * (0.35 + 1.9 * t);
	vec3 wind = vec3(1.0, 0.0, -0.35) * t * t * INSTANCE_CUSTOM.y * 0.75;
	wind.x += sin(t * 7.0 + seed * 6.0) * 0.35 * t;
	vec3 centre = MODEL_MATRIX[3].xyz + vec3(0.0, sqrt(t) * INSTANCE_CUSTOM.y, 0.0) + wind;
	strength = INSTANCE_CUSTOM.w * smoothstep(0.0, 0.12, t) * pow(1.0 - t, 1.6);
	float turn = seed * 6.28 + t;
	vec2 corner = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy * wide;
	VERTEX = (VIEW_MATRIX * vec4(centre, 1.0)).xyz + vec3(corner, 0.0);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float n = texture(noise_tex, UV * 0.23 + seed).r;
	vec3 light = mix(sky_low, sky_high, 0.4) * 0.75 + sun_glow * 0.22;
	ALBEDO = light + linear(vec3(1.0, 0.45, 0.15)) * lamp_amount * 0.03;
	ALPHA = strength * smoothstep(1.0, 0.2, r + (n - 0.5) * 0.9);
}
