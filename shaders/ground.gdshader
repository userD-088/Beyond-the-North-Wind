shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "common.gdshaderinc"

uniform sampler2D mask : filter_linear, repeat_disable;     // r trodden, g built over, b tilled, a scorched; one pixel per metre
uniform sampler2D worn : filter_linear, repeat_disable;     // ways of the people, one pixel per metre
uniform sampler2D lie : filter_linear, repeat_disable;      // at the corners of the cells: height, metres from the water, bog (stone below 0), forest
uniform vec4 map;                                           // north-west corner, 1 / size
uniform vec4 looks = vec4(0.0);                             // steppe, heath, white chalk, red clay
uniform float beach = 1.0;                                  // how wide the banks are
varying vec3 world;
varying vec3 up;

struct Soil { vec3 c; vec3 push; float rough; float h; };

// One photographed ground over the others. Two shifted copies fade into each other, so no pattern repeats; what stands higher wins the seam.
void lay(inout Soil s, float layer, vec2 uv, vec2 dx, vec2 dy, float w, vec3 right, vec3 down) {
	if (w < 0.01) {
		return;
	}
	float k = textureLod(noise_tex, uv * 0.083 + layer * 0.171, 0.0).r * 9.0;
	float i = floor(k), f = smoothstep(0.25, 0.75, k - i);
	vec2 a = uv + sin(vec2(3.0, 7.0) * i), b = uv + sin(vec2(3.0, 7.0) * (i + 1.0));
	vec4 t = mix(textureGrad(ground_tex, vec3(a, layer), dx, dy), textureGrad(ground_tex, vec3(b, layer), dx, dy), f);
	vec3 n = textureGrad(ground_shape, vec3(f < 0.5 ? a : b, layer), dx, dy).rgb;
	float seam = 1.0 - abs(w * 2.0 - 1.0);
	w = smoothstep(0.0, 1.0, clamp(w + (t.a - s.h) * seam * 1.3, 0.0, 1.0));
	s.c = mix(s.c, t.rgb, w);
	s.push = mix(s.push, right * (n.r * 2.0 - 1.0) + down * (n.g * 2.0 - 1.0), w);
	s.rough = mix(s.rough, n.b, w);
	s.h = mix(s.h, t.a, w);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
}

void fragment() {
	vec2 p = world.xz;
	vec2 at = (p - map.xy) * map.zw;
	vec4 m = texture(mask, at);
	m.r = max(m.r, texture(worn, at).r);
	vec4 l = vec4(world.y, UV.x, UV.y, UV2.x);          // beyond the map the mesh knows
	if (at.x > 0.0 && at.y > 0.0 && at.x < 1.0 && at.y < 1.0) {
		l = texture(lie, (at * vec2(textureSize(lie, 0) - 1) + 0.5) / vec2(textureSize(lie, 0)));
	} else {
		m = vec4(0.0);
	}
	float shore = l.y, bog = clamp(l.z, 0.0, 1.0), stony = clamp(-l.z, 0.0, 1.0), wood = l.w;
	float big = texture(noise_tex, p * 0.0047 + 0.3).r;
	float mid = texture(noise_tex, p * 0.021).r;
	float fine = texture(noise_tex, p * 0.13).r;
	vec3 n = normalize(up);
	float slope = 1.0 - n.y;

	vec2 uv = p / 2.3;
	vec2 dx = dFdx(uv), dy = dFdy(uv);
	const vec3 X = vec3(1.0, 0.0, 0.0), Z = vec3(0.0, 0.0, -1.0);
	Soil s = Soil(vec3(0.1), vec3(0.0), 0.9, 0.5);
	float bank = smoothstep((2.4 + mid * 2.6) * beach, (0.5 + fine * 1.2) * beach, shore) * (1.0 - bog * 0.8);
	float trod = m.r + (fine - 0.5) * 0.45 * step(0.02, m.r);      // what feet leave
	float furrow = smoothstep(0.4, 0.6, m.b);
	float steep = smoothstep(0.20, 0.36, slope + (fine - 0.5) * 0.12 + stony * 0.06);
	float cold = snow_amount * 1.35 - (fine * 0.40 + mid * 0.35) - smoothstep(0.3, 0.9, trod) * 0.42 - m.a * 1.2 - bank * 0.12 - steep * 0.55;
	bool hidden = cold > 0.475 || shore < -9.0;       // deep under snow or under water: whatever lies there, nobody sees it
	if (!hidden && trod < 0.85 && m.b < 0.6) {        // nor what has been trodden or ploughed away
		float dry = max(smoothstep(0.42, 0.86, mid * 0.45 + big * 0.55 + stony * 0.4 + slope * 0.5 - bog * 0.3), looks.x);
		float lush = smoothstep(0.52, 0.36, mid * 0.6 + big * 0.4);
		lay(s, 0.0, uv, dx, dy, 1.0, X, Z);
		lay(s, 1.0, uv * 0.9 + 0.3, dx * 0.9, dy * 0.9, lush * (1.0 - dry), X, Z);
		lay(s, 2.0, uv * 0.8 + 0.6, dx * 0.8, dy * 0.8, dry * 0.72, X, Z);
		s.c = mix(s.c, s.c * vec3(0.80, 0.98, 0.72), dry * 0.8);
		s.c *= mix(vec3(0.80, 0.88, 0.84), vec3(1.22, 1.14, 1.0), smoothstep(0.25, 0.75, fine * 0.35 + mid * 0.65));
		// autumn bleaches the meadows, and the steppe is hay all summer long
		float light = dot(s.c, vec3(0.3, 0.55, 0.15));
		s.c = mix(s.c, linear(vec3(0.74, 0.62, 0.33)) * light * 3.4, max(autumn_amount, looks.x * leaf_amount * 1.1) * (0.35 + 0.45 * mid));
		// heath: heather, lichens and low berries between the grass
		float heath = looks.y * smoothstep(0.40, 0.58, texture(noise_tex, p * 0.034 + 0.15).r + (fine - 0.5) * 0.35);
		s.c = mix(s.c, mix(vec3(0.115, 0.066, 0.056), vec3(0.150, 0.152, 0.098), smoothstep(0.42, 0.78, fine)) * (0.60 + light * 4.0), heath * 0.62);
		lay(s, 14.0, uv * 0.85, dx * 0.85, dy * 0.85, smoothstep(0.2, 0.75, bog + (fine - 0.5) * 0.4), X, Z);
		lay(s, 3.0, uv * 0.95 + 0.1, dx * 0.95, dy * 0.95, smoothstep(0.10, 0.75, wood + (mid - 0.5) * 0.5) * 0.92, X, Z);
		lay(s, 4.0, uv * 1.1 + 0.2, dx * 1.1, dy * 1.1, smoothstep(0.15, 0.7, wood + fine * 0.3) * autumn_amount * 0.75, X, Z);
		// banks: mud under water, sand, pebbles, then grass
		lay(s, mid + big > 0.98 ? 8.0 : 9.0, uv * 0.8, dx * 0.8, dy * 0.8, bank, X, Z);
		lay(s, 6.0, uv * 0.7, dx * 0.7, dy * 0.7, smoothstep(0.1, -1.2, shore) * 0.9, X, Z);
	}
	if (!hidden) {
		// what feet, ploughs and fires leave
		lay(s, 15.0, uv * 0.9, dx * 0.9, dy * 0.9, smoothstep(0.08, 0.45, trod), X, Z);
		lay(s, 5.0, uv, dx, dy, smoothstep(0.38, 0.85, trod), X, Z);
		lay(s, 7.0, uv * 1.1, dx * 1.1, dy * 1.1, furrow, X, Z);
		float earth = max(max(smoothstep(0.08, 0.45, trod), bank), furrow);
		s.c = mix(s.c, s.c * vec3(1.75, 1.02, 0.66), looks.w * max(earth, smoothstep(0.08, 0.20, slope)) * 0.9);
		lay(s, 13.0, uv, dx, dy, smoothstep(0.25, 0.75, m.a + (fine - 0.5) * 0.4), X, Z);
		// stone breaks through where the ground is steep
		lay(s, 10.0, uv * 0.6, dx * 0.6, dy * 0.6, max(smoothstep(0.10, 0.24, slope + (mid - 0.5) * 0.1 + stony * 0.07), stony * 0.5 * smoothstep(0.45, 0.65, fine)), X, Z);
		if (steep > 0.01) {
			bool east = abs(n.x) > abs(n.z);
			vec2 wall = (east ? world.zy : world.xy) / 4.2;
			lay(s, 11.0, wall, dFdx(wall), dFdy(wall), steep, east ? vec3(0.0, 0.0, 1.0) : X, vec3(0.0, 1.0, 0.0));
		}
		float chalk = looks.z * max(steep, max(smoothstep(0.10, 0.24, slope + (mid - 0.5) * 0.1 + stony * 0.07), max(stony, bank * 0.7)));
		s.c = mix(s.c, vec3(0.66, 0.59, 0.45) * (0.50 + dot(s.c, vec3(0.33)) * 2.2), clamp(chalk, 0.0, 1.0) * 0.85);
	}
	s.push.x += cos(p.x * 7.0) * 0.55 * furrow;
	s.c *= 1.0 - furrow * 0.35 * (0.5 - 0.5 * sin(p.x * 7.0));
	s.c *= mix(1.0, 0.72, smoothstep(0.35, 0.95, wood));            // little light reaches the ground there
	float wet = max(smoothstep(0.9, -0.1, shore), bog * smoothstep(0.55, 0.35, s.h) * 0.8 * (1.0 - snow_amount));
	s.c *= mix(1.0, 0.50, wet);
	s.rough = mix(s.rough, 0.35, wet * 0.7);
	// brown pools stand in the bog and show the sky
	float pool = smoothstep(0.55, 0.85, bog) * smoothstep(0.535, 0.56, texture(noise_tex, p * 0.036 + 0.7).r + (fine - 0.5) * 0.06) * (1.0 - ice_amount);
	if (pool > 0.01) {
		s.c = mix(s.c, vec3(0.020, 0.015, 0.010), pool);
		s.push *= 1.0 - pool;
		s.rough = mix(s.rough, 0.10, pool);
		vec3 look = normalize(world - CAMERA_POSITION_WORLD);
		vec3 up_ish = normalize(vec3((texture(noise_tex, p * 0.21 + world_time * 0.012).r - 0.5) * 0.05, 1.0, (texture(noise_tex, p * 0.23 - world_time * 0.010).r - 0.5) * 0.05));
		vec3 r = reflect(look, up_ish);
		EMISSION += sky_base(vec3(r.x, max(r.y, 0.01), r.z), 0.6) * pool * (0.10 + 0.90 * pow(1.0 - clamp(-look.y, 0.0, 1.0), 4.0));
	}

	// snow settles in patches first, then everywhere except on trodden lanes and around the fire
	float cover = smoothstep(0.0, 0.35, cold - (s.h - 0.5) * 0.25);
	if (cover > 0.01) {
		vec2 q = p / 3.4;
		vec4 t = texture(ground_tex, vec3(q, 12.0));
		vec3 d = texture(ground_shape, vec3(q, 12.0)).rgb;
		vec3 white = mix(vec3(0.80, 0.86, 0.95), vec3(0.93, 0.95, 0.98), mid) * (0.72 + 0.34 * t.b);
		white = mix(white, vec3(0.56, 0.60, 0.70), smoothstep(0.3, 0.9, trod) * 0.75);
		float e = 0.8;
		float h0 = texture(noise_tex, p * 0.03).r;
		vec3 drift = vec3(h0 - texture(noise_tex, (p + vec2(e, 0.0)) * 0.03).r, 0.0, h0 - texture(noise_tex, (p + vec2(0.0, e)) * 0.03).r) * 1.1;
		s.c = mix(s.c, white, cover);
		s.push = mix(s.push, (X * (d.r * 2.0 - 1.0) + Z * (d.g * 2.0 - 1.0)) * 0.5 + drift, cover);
		s.rough = mix(s.rough, 0.7, cover);
		float spark = step(0.985, texture(noise_tex, p * 1.7 + CAMERA_POSITION_WORLD.xz * 0.02).a) * step(0.6, texture(noise_tex, p * 0.53).a);
		EMISSION = white * spark * cover * 0.10 * smoothstep(90.0, 20.0, length(VERTEX));
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + s.push * 0.85), 0.0)).xyz);
	ALBEDO = s.c * clouded(p);
	ROUGHNESS = clamp(s.rough, 0.2, 1.0);
	SPECULAR = mix(0.06, 0.40, wet);          // dry earth and grass do not shine, not even against the sun
	AO = mix(1.0, 0.70, wood) * mix(0.75, 1.0, smoothstep(0.2, 0.6, mix(s.h, 0.45, cover)));
	AO_LIGHT_AFFECT = 0.35;
}
