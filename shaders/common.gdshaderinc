// Shared by everything that shows the season, the time of day or the sky.
global uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable; // r clouds, g cracks, b wood grain, a grit
global uniform float world_time;
global uniform float eye_reach;       // from the camera to what it looks at, 0 = leave the trees alone
global uniform float snow_amount;
global uniform float leaf_amount;
global uniform float autumn_amount;
global uniform float lamp_amount;
global uniform float ice_amount;
global uniform float thaw_amount;
global uniform float star_amount;
global uniform vec3 sun_dir;
global uniform vec3 sun_glow;
global uniform vec3 moon_dir;
global uniform vec3 sky_high;
global uniform vec3 sky_low;

float hash1(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

vec2 hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

vec3 linear(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));    // at antialiased edges vertex colours can slip below zero
}

// Meadow colour of a place, shared by the ground and the tufts growing on it.
vec3 meadow(vec2 p, float fine) {
	float big = textureLod(noise_tex, p * 0.011, 0.0).r;
	float mid = textureLod(noise_tex, p * 0.047, 0.0).r;
	vec3 grass = mix(linear(vec3(0.33, 0.42, 0.16)), linear(vec3(0.56, 0.58, 0.24)), smoothstep(0.25, 0.8, big * 0.6 + mid * 0.4));
	grass = mix(grass, linear(vec3(0.25, 0.35, 0.15)), smoothstep(0.55, 0.9, fine) * 0.6);
	vec3 fall = mix(linear(vec3(0.66, 0.52, 0.22)), linear(vec3(0.47, 0.36, 0.17)), mid);
	return mix(grass, fall, autumn_amount * 0.85);
}

// Sky without stars. The river calls it as well, so water and ice mirror the real sky.
vec3 sky_base(vec3 d) {
	float h = max(d.y, 0.0);
	vec3 c = mix(sky_low, sky_high, 1.0 - exp(-h * 4.2));
	float s = max(dot(d, sun_dir), 0.0);
	float low = 1.0 - smoothstep(0.0, 0.5, h);
	c += sun_glow * (0.35 * pow(s, 3.0) * low + 0.35 * pow(s, 24.0) + 0.9 * pow(s, 260.0));
	vec2 at = d.xz / (h + 0.22) * 0.055 + vec2(world_time * 0.0006, 0.0);
	float puff = textureLod(noise_tex, at, 0.0).r * 0.62 + textureLod(noise_tex, at * 2.7 + 0.31, 0.0).r * 0.38;
	float cloud = smoothstep(0.55, 0.82, puff) * smoothstep(0.02, 0.2, h);
	vec3 rim = mix(mix(sky_low, sky_high, 0.35) * 1.1, sky_low * 0.8 + sun_glow * (0.25 + 0.6 * s * s), 0.75);
	return mix(c, rim, cloud * 0.75 * (1.0 - 0.7 * star_amount));
}

const vec4 WAGON[7] = {
	vec4(0.2978, 0.6896, -0.6601, 1.00),
	vec4(0.3045, 0.6033, -0.7371, 0.80),
	vec4(0.1438, 0.5923, -0.7927, 0.75),
	vec4(0.0950, 0.6623, -0.7431, 0.50),
	vec4(-0.0221, 0.6764, -0.7362, 1.00),
	vec4(-0.1143, 0.6867, -0.7179, 0.85),
	vec4(-0.2408, 0.6244, -0.7430, 0.95) };

float star_layer(vec2 uv, float cells, float share, float size) {
	vec2 g = uv * cells;
	vec2 c = floor(g);
	vec2 h = hash2(c);
	if (hash1(c + 7.7) > share) {
		return 0.0;
	}
	float mag = 0.25 + 0.75 * pow(hash1(c + 3.1), 5.0);
	float twinkle = 0.8 + 0.2 * sin(world_time * (1.5 + 3.0 * h.x) + h.y * 40.0);
	return mag * twinkle * smoothstep(size * cells * (0.6 + mag), 0.0, length(g - c - 0.15 - 0.7 * h));
}

// Stars only. soft widens them where the ice is dull, pixel is the angle one pixel covers.
vec3 stars(vec3 d, float soft, float pixel) {
	if (star_amount <= 0.001) {
		return vec3(0.0);
	}
	vec3 a = abs(d);
	vec2 uv = a.y >= max(a.x, a.z) ? d.xz / a.y : (a.x >= a.z ? d.zy / a.x + sign(d.x) * 5.0 : d.xy / a.z + sign(d.z) * 11.0);
	float size = max(0.0019, pixel * 0.95) * soft;
	float band = exp(-pow(dot(d, normalize(vec3(0.62, 0.42, 0.66))) * 3.4, 2.0));
	float dust = textureLod(noise_tex, d.xy * 0.35 + d.z * 0.2, 1.0).r;
	float s = star_layer(uv, 11.0, 0.6, size * 1.35) * 2.6 + star_layer(uv + 3.3, 31.0, 0.5 + 0.4 * band, size) * 1.2
			+ star_layer(uv + 9.1, 66.0, 0.35 + 0.6 * band, size * 0.85) * 0.55;
	vec3 c = mix(vec3(0.72, 0.84, 1.0), vec3(1.0, 0.90, 0.78), pow(hash1(floor(uv * 11.0)), 3.0)) * s / soft;
	c += vec3(0.12, 0.15, 0.25) * band * smoothstep(0.2, 0.9, dust) * 0.6;
	for (int i = 0; i < 7; i++) {
		float away = acos(clamp(dot(d, normalize(WAGON[i].xyz)), -1.0, 1.0));
		c += vec3(0.85, 0.92, 1.0) * WAGON[i].w * (4.5 * smoothstep(size * 2.0, 0.0, away) / soft + 0.22 * exp(-away * 150.0 / soft));
	}
	float moon = acos(clamp(dot(d, moon_dir), -1.0, 1.0));
	c += vec3(1.0, 0.95, 0.85) * (1.6 * smoothstep(0.021, 0.018, moon) + 0.10 * exp(-moon * 9.0));
	return c * star_amount * smoothstep(-0.02, 0.18, d.y);
}
