shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "common.gdshaderinc"

uniform sampler2D mask : filter_linear, repeat_disable; // r trodden, g forest, b tilled, a scorched; one pixel per metre
varying vec3 world;

void vertex() {
	world = VERTEX;
}

void fragment() {
	vec2 p = world.xz;
	vec4 m = texture(mask, p / 240.0 + 0.5);
	float shore = UV.x;                // metres from the water, negative in the river bed
	float wood = max(m.g, UV.y);
	float mid = texture(noise_tex, p * 0.047).r;
	float fine = texture(noise_tex, p * 0.21).r;
	float grit = texture(noise_tex, p * 0.9).r;

	vec3 grass = meadow(p, fine);
	grass = mix(grass, linear(vec3(0.82, 0.55, 0.14)), smoothstep(0.62, 0.7, grit) * wood * 0.7 * autumn_amount);
	vec3 litter = mix(linear(vec3(0.24, 0.25, 0.12)), linear(vec3(0.38, 0.30, 0.17)), fine);
	litter = mix(litter, linear(vec3(0.74, 0.49, 0.15)), autumn_amount * smoothstep(0.4, 0.75, grit) * 0.75);
	vec3 c = mix(grass, litter, wood * 0.75);
	vec3 sand = mix(linear(vec3(0.55, 0.48, 0.36)), linear(vec3(0.40, 0.36, 0.30)), fine);
	float bank = smoothstep(2.6 + mid * 2.0, 0.6 + mid, shore);
	c = mix(c, sand, bank);
	c *= mix(0.45, 1.0, smoothstep(-0.6, 0.5, shore));
	vec3 dirt = mix(linear(vec3(0.44, 0.33, 0.21)), linear(vec3(0.56, 0.45, 0.31)), fine);
	float trod = smoothstep(0.25, 0.75, m.r + (fine - 0.5) * 0.5);
	c = mix(c, dirt, trod * 0.9);
	float rows = 0.5 + 0.5 * sin(p.x * 5.2);
	c = mix(c, mix(linear(vec3(0.24, 0.17, 0.11)), linear(vec3(0.40, 0.29, 0.18)), rows * 0.8 + fine * 0.2), smoothstep(0.4, 0.6, m.b));
	c = mix(c, vec3(0.018, 0.015, 0.013), smoothstep(0.3, 0.8, m.a + (fine - 0.5) * 0.4) * 0.9);

	// snow settles in patches first, then everywhere except on trodden lanes and around the fire
	float cover = smoothstep(0.0, 0.35, snow_amount * 1.35 - (fine * 0.45 + mid * 0.35) - trod * 0.42 - m.a * 1.2 - bank * 0.12);
	vec3 white = mix(vec3(0.80, 0.86, 0.95), vec3(0.93, 0.95, 0.98), mid);
	white = mix(white, vec3(0.60, 0.66, 0.78), trod * 0.75);
	c = mix(c, white, cover);

	// drifts and tussocks
	float e = 0.7;
	float h0 = texture(noise_tex, p * 0.03).r, hx = texture(noise_tex, (p + vec2(e, 0.0)) * 0.03).r, hz = texture(noise_tex, (p + vec2(0.0, e)) * 0.03).r;
	float f0 = grit, fx = texture(noise_tex, (p + vec2(0.06, 0.0)) * 0.9).r, fz = texture(noise_tex, (p + vec2(0.0, 0.06)) * 0.9).r;
	vec3 bump = vec3(h0 - hx, 0.0, h0 - hz) * mix(0.5, 0.9, cover) + vec3(f0 - fx, 0.0, f0 - fz) * mix(1.0, 0.12, cover) * smoothstep(110.0, 30.0, -VERTEX.z);
	bump.x += cos(p.x * 5.2) * 0.45 * smoothstep(0.4, 0.6, m.b) * (1.0 - cover * 0.6);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump, 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = 0.95;
	AO = mix(1.0, 0.72, wood);
	AO_LIGHT_AFFECT = 0.4;
	float spark = step(0.985, texture(noise_tex, p * 1.7 + CAMERA_POSITION_WORLD.xz * 0.02).a) * step(0.6, texture(noise_tex, p * 0.53).a);
	EMISSION = white * spark * cover * 0.10 * smoothstep(90.0, 20.0, length(VERTEX));
}
