shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "common.gdshaderinc"

// The golden mountain: cliffs with gold in them that go on shining when the sun has left the land.
uniform float awake : hint_range(0.0, 1.0) = 0.0;      // the fire burns on the top
uniform float high = 230.0;                            // metres to the top
varying vec3 world;
varying vec3 up;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
}

float cliff(vec3 q, vec3 w) {       // how bright the rock is there, 1 on average
	vec3 c = texture(ground_tex, vec3(q.zy, 11.0)).rgb * w.x + texture(ground_tex, vec3(q.xz, 11.0)).rgb * w.y + texture(ground_tex, vec3(q.xy, 11.0)).rgb * w.z;
	return dot(c, vec3(0.33)) * 6.6;
}

// Where the gold runs: lines that wander through the rock, so many metres wide. Far away they get fainter instead of thinner than a pixel.
float vein(vec2 at, float size, float metres) {
	float n = texture(noise_tex, at * size).r * 0.9 + texture(noise_tex, at * size * 4.3 + 0.3).r * 0.1;
	float pixel = max(length(fwidth(at)), 1e-4);
	float across = metres / pixel;
	float away = abs(n - 0.5) / max(fwidth(n), 2.0 * size * pixel);      // in pixels; where the noise is flat there would be a lake of gold
	return smoothstep(1.0 + 0.5 * max(across, 1.0), 0.5 * max(across, 1.0) - 0.5, away) * min(across, 1.0);
}

void fragment() {
	vec3 n = normalize(up);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	float fine = cliff(world / 9.0, w), wide = cliff(world / 61.0, w);
	float bed = texture(noise_tex, vec2(world.y * 0.011 + 0.25 * texture(noise_tex, world.xz * 0.0016).r, 0.37 + (world.x + world.z) * 0.0004)).r;      // layer upon layer
	float grain = mix(1.0, fine, 0.75) * mix(1.0, wide, 0.40) * (0.70 + 0.60 * bed);
	vec2 dent = (texture(ground_shape, vec3(world.xy / 61.0, 11.0)).rg * 2.0 - 1.0) * w.z + (texture(ground_shape, vec3(world.zy / 61.0, 11.0)).rg * 2.0 - 1.0) * w.x;
	n = normalize(n + vec3(dent.x * w.z, dent.y, dent.x * w.x) * 0.8);
	float rise = clamp(world.y / high, 0.0, 1.0);
	vec2 wall = vec2(world.x - world.z * 0.35, world.y * 0.8);
	float rich = clamp(vein(wall, 0.0011, 1.1) + 0.7 * vein(wall + 90.0, 0.0027, 0.35) + 0.5 * vein(wall + 31.0, 0.014, 0.05), 0.0, 1.0)
			* smoothstep(0.25, 0.75, texture(noise_tex, wall * 0.0017 + 0.6).r) * smoothstep(0.02, 0.35, rise);
	vec3 gold = linear(vec3(1.0, 0.72, 0.26));
	vec3 stone = mix(linear(vec3(0.33, 0.29, 0.27)), linear(vec3(0.66, 0.50, 0.28)), smoothstep(0.1, 0.9, rise));
	float snow = snow_amount * smoothstep(0.52, 0.72, n.y + 0.10 * (fine - 1.0));
	ALBEDO = mix(mix(stone, gold, 0.75 * rich) * grain, linear(vec3(0.90, 0.92, 0.97)), snow);
	METALLIC = 0.5 * rich * (1.0 - snow);
	ROUGHNESS = mix(0.72, 0.45, rich);
	float deep = smoothstep(0.0, 1.0, rise);
	float shine = deep * deep * (0.10 + 0.16 * grain * bed) + rich * (0.35 + 0.95 * rise) + awake * smoothstep(0.45, 1.0, rise) * (0.22 * grain + 0.9 * rich);
	EMISSION = gold * shine * (1.0 - 0.6 * snow) * (0.92 + 0.08 * sin(world_time * 0.8 + world.y * 0.05 + wide));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
