shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
#include "common.gdshaderinc"

// A strip of linen tied to a pole: it hangs down as long as nothing blows, and flies wherever the wind goes.
instance uniform vec3 dye = vec3(0.40, 0.045, 0.03);
const float LONG = 3.6, WIDE = 0.36;

void vertex() {
	float own = MODEL_MATRIX[3].x * 1.7 + MODEL_MATRIX[3].y + MODEL_MATRIX[3].z;
	float force = length(blow);
	vec2 way = force > 0.01 ? blow / force : vec2(1.0, 0.0);
	float flies = smoothstep(0.08, 0.70, force);
	float lean = mix(0.10, 1.40, flies) + (0.05 + 0.10 * flies) * sin(world_time * 2.3 + own);      // from straight down
	float phase = UV.x * 8.0 - world_time * (3.0 + 7.0 * force) + own;
	float wave = sin(phase) * (0.05 + 0.24 * flies) * UV.x;
	vec3 ahead = vec3(way.x * sin(lean), -cos(lean), way.y * sin(lean));
	vec3 up = vec3(way.x * cos(lean), sin(lean), way.y * cos(lean));
	vec3 aside = vec3(-way.y, 0.0, way.x);
	VERTEX = ahead * UV.x * LONG + up * (UV.y - 0.5) * WIDE * (1.0 - 0.4 * UV.x) + aside * wave;
	NORMAL = normalize(cross(ahead * LONG + aside * cos(phase) * 8.0 * (0.05 + 0.24 * flies) * UV.x, up));
}

void fragment() {
	vec3 c = mix(dye, vec3(0.62, 0.55, 0.40), step(0.78, UV.x) * step(0.5, fract(UV.x * 22.0)));      // stripes woven in at the end
	c *= 0.82 + 0.36 * texture(noise_tex, UV * vec2(5.0, 0.5)).a;
	ALBEDO = c;
	BACKLIGHT = c * 0.5;
	ROUGHNESS = 0.95;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
