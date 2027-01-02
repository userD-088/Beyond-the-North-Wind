// Shared by everything that shows the season, the time of day or the sky.
global uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable; // r clouds, g cracks, b wood grain, a grit
global uniform sampler2DArray made_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;     // things made by hands: colour / 3, a: where the mesh gives the colour
global uniform sampler2DArray made_shape : filter_linear_mipmap_anisotropic, repeat_enable;                 // rg normal, b roughness
global uniform sampler2DArray ground_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // soils, a height
global uniform sampler2DArray ground_shape : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform sampler2D plants_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;       // cut-out twigs, leaves and blades
global uniform float world_time;
global uniform float eye_reach;       // from the camera to what it looks at, 0 = leave the trees alone
global uniform vec3 eye_spot;         // what it looks at
global uniform vec2 blow;             // where a strong wind pushes, 0 = it only breathes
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
global uniform float cloud_shade;     // how dark the shadows of the clouds are

// Shadows of clouds wander over the land. Multiplied into the colour: close enough to dimming the sun, and nearly free.
float clouded(vec2 p) {
	float c = textureLod(noise_tex, p * 0.0021 + world_time * vec2(0.0016, 0.0009), 0.0).r;
	return 1.0 - cloud_shade * smoothstep(0.47, 0.66, c);
}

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

// Tilts a view-space normal by a normal map, without needing tangents in the mesh.
vec3 bent(vec3 n, vec3 pos, vec2 uv, vec2 dent) {
	vec3 px = dFdx(pos), py = dFdy(pos);
	vec2 ux = dFdx(uv), uy = dFdy(uv);
	vec3 a = cross(py, n), b = cross(n, px);
	vec3 t = a * ux.x + b * uy.x;
	vec3 v = a * ux.y + b * uy.y;
	float k = inversesqrt(max(max(dot(t, t), dot(v, v)), 1e-20)) * sign(dot(px, a));
	return normalize(n * sqrt(max(1.0 - dot(dent, dent), 0.04)) + (t * dent.x - v * dent.y) * k);
}

// Where the shadows of the moment come from.
vec3 lamp_of_heaven() {
	return sun_dir.y > -0.026 ? sun_dir : moon_dir;
}

// Sky without stars. The river calls it as well, so water and ice mirror the real sky; soft blurs the clouds as waves do.
vec3 sky_base(vec3 d, float soft) {
	float h = max(d.y, 0.0);
	vec3 c = mix(sky_low, sky_high, 1.0 - exp(-h * 4.2));
	float s = max(dot(d, sun_dir), 0.0);
	float low = 1.0 - smoothstep(0.0, 0.5, h);
	c += sun_glow * (0.35 * pow(s, 3.0) * low + 0.35 * pow(s, 24.0) + 0.9 * pow(s, 260.0));
	// two decks of cloud, lit from where the sun stands
	vec2 at = d.xz / (h + 0.16) * 0.050 + world_time * vec2(0.0006, 0.0002);
	float blur = soft * 4.0;
	float puff = textureLod(noise_tex, at, blur).r * 0.60 + textureLod(noise_tex, at * 2.9 + 0.31, blur + soft).r * 0.28 + textureLod(noise_tex, at * 8.3 + 0.13, blur + soft * 2.0).r * 0.12;
	vec2 towards = normalize(sun_dir.xz + 0.0001) * 0.012;
	float ahead = textureLod(noise_tex, at + towards, blur).r * 0.60 + textureLod(noise_tex, (at + towards) * 2.9 + 0.31, blur + soft).r * 0.28 + 0.06;
	float cloud = smoothstep(0.50 - 0.10 * soft, 0.74 + 0.10 * soft, puff) * smoothstep(0.015, 0.16, h);
	float lit = clamp(0.55 + (puff - ahead) * 4.5, 0.0, 1.0);
	vec3 dark = mix(sky_low, sky_high, 0.45) * 0.80;
	vec3 bright = sky_low * 0.75 + vec3(dot(sky_low, vec3(0.33))) * 0.45 + sun_glow * (0.22 + 0.7 * s * s);
	c = mix(c, mix(dark, bright, lit), cloud * 0.85 * (1.0 - 0.7 * star_amount) * (1.0 - 0.65 * soft));
	float veil = smoothstep(0.45, 0.8, textureLod(noise_tex, d.xz / (h + 0.3) * vec2(0.021, 0.055) + 0.6 + world_time * 0.0002, 0.0).r) * smoothstep(0.05, 0.3, h);
	return mix(c, bright, veil * 0.22 * (1.0 - star_amount) * (1.0 - soft));
}

const vec4 WAGON[7] = {
	vec4(0.2978, 0.6896, -0.6601, 1.00),
	vec4(0.3045, 0.6033, -0.7371, 0.80),
	vec4(0.1438, 0.5923, -0.7927, 0.75),
	vec4(0.0950, 0.6623, -0.7431, 0.50),
	vec4(-0.0221, 0.6764, -0.7362, 1.00),
	vec4(-0.1143, 0.6867, -0.7179, 0.85),
	vec4(-0.2408, 0.6244, -0.7430, 0.95) };

// Another animal has seven stars as well. Where they are on its picture: antlers, forehead, shoulder, back and two hooves; x to the right, y up.
const vec2 ELK[7] = { vec2(0.67, 0.92), vec2(0.93, 0.90), vec2(0.82, 0.69), vec2(0.60, 0.66), vec2(0.22, 0.58), vec2(0.645, 0.13), vec2(0.27, 0.12) };

// p: a place on the picture, wide: how many radians the picture covers, awake: one bit for each star that burns, pixel: the angle of one pixel.
vec3 elk_stars(vec2 p, vec2 wide, int awake, float pixel) {
	float s = 0.0;
	for (int i = 0; i < 7; i++) {
		if (((awake >> i) & 1) == 1) {
			float away = length((p - ELK[i]) * wide);
			s += 5.0 * smoothstep(max(0.0042, pixel * 2.2), 0.0, away) + 0.34 * exp(-away * 85.0);
		}
	}
	return vec3(0.80, 0.90, 1.0) * s * (0.86 + 0.14 * sin(world_time * 1.7));
}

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
