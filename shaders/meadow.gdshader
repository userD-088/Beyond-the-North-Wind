shader_type spatial;
render_mode cull_disabled, alpha_to_coverage, world_vertex_coords, diffuse_lambert_wrap, specular_disabled;
#include "common.gdshaderinc"
#include "season.gdshaderinc"

// A carpet of tufts that moves with the eye. Every tuft looks up what grows where it stands: grass, reeds, ferns, flowers or nothing.
uniform sampler2D mask : filter_linear, repeat_disable;     // r trodden, g built over, b tilled, a scorched
uniform sampler2D worn : filter_linear, repeat_disable;
uniform sampler2D lie : filter_linear, repeat_disable;      // height, metres from the water, bog (stone below 0), forest
uniform vec4 map;
uniform vec4 looks = vec4(0.0);                             // steppe, heath, white chalk, red clay
uniform float side = 60.0;                                  // metres of the carpet
uniform vec2 fade = vec2(60.0, 80.0);                       // metres from the camera over which it sinks into the ground
uniform vec4 cards[17];
uniform vec2 sizes[17];
varying flat vec3 soil;
varying flat vec2 luck;
varying flat int kind;
varying float tall;
varying flat float shade;
varying flat float dim;

const int DRY = 3, SEDGE = 4, REED = 5, FERN = 7, FIREWEED = 9, DAISY = 11, HEATHER = 14, BERRY = 15, DOCK = 16;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xz;
	vec2 p = root + side * round((eye_spot.xz - root) / side);
	vec2 at = (p - map.xy) * map.zw;
	vec4 r = INSTANCE_CUSTOM;
	float size = 0.0;
	float sunk = 0.0;
	kind = 0;
	dim = clouded(p);
	vec4 l = vec4(0.0);
	if (at.x > 0.01 && at.y > 0.01 && at.x < 0.99 && at.y < 0.99) {
		l = textureLod(lie, (at * vec2(textureSize(lie, 0) - 1) + 0.5) / vec2(textureSize(lie, 0)), 0.0);
		vec4 m = textureLod(mask, at, 0.0);
		m.r = max(m.r, textureLod(worn, at, 0.0).r);
		float patch_a = textureLod(noise_tex, p * 0.017 + 0.2, 0.0).r;
		float patch_b = textureLod(noise_tex, p * 0.043, 0.0).r;
		float bog = max(l.z, 0.0), stony = max(-l.z, 0.0);
		float summer = step(0.9, leaf_amount) * step(autumn_amount, 0.45);
		// blades show where the ground shader leaves the snow out
		float white = snow_amount * 1.35 - textureLod(noise_tex, p * 0.13, 0.0).r * 0.40 - textureLod(noise_tex, p * 0.021, 0.0).r * 0.35;
		float cold = smoothstep(-0.02, 0.22, white + r.y * 0.05) * step(0.01, snow_amount);
		kind = int(r.x * 2.99);
		size = 0.45 + 0.75 * patch_b + 0.35 * r.z;
		if (l.y < 1.9) {
			size = 0.0;
			if (patch_b > 0.47 && l.y > -1.0 - 1.5 * bog && r.x < 0.75) {
				kind = r.y < 0.5 ? REED : REED + 1;
				size = 0.75 + 0.5 * r.z;
			} else if (l.y > 0.7) {
				kind = SEDGE;
				size = 0.6 + 0.5 * r.z;
			}
		} else if (looks.x > 0.4 && l.w < 0.3 && bog < 0.35) {       // feather grass as far as one sees
			kind = r.x < 0.72 ? DRY : (r.x < 0.80 ? HEATHER : 0);
			size = (0.75 + 0.75 * patch_b + 0.45 * r.z) * (0.8 + 0.3 * looks.x);
		} else if (looks.y > 0.0 && l.w < 0.5 && bog < 0.35 && textureLod(noise_tex, p * 0.034 + 0.15, 0.0).r > 0.62 - 0.14 * looks.y) {
			kind = r.x < 0.62 ? HEATHER : BERRY;
			size = r.y > 0.75 ? 0.0 : 0.6 + 0.6 * r.z;
		} else if (bog > 0.35) {
			kind = r.x < 0.55 ? SEDGE : (r.x < 0.72 ? HEATHER : DRY);
			size = r.y < 0.25 || (bog > 0.55 && textureLod(noise_tex, p * 0.036 + 0.7, 0.0).r > 0.535) ? 0.0 : 0.6 + 0.6 * r.z;
		} else if (l.w > 0.55) {
			kind = r.x < 0.40 ? FERN + int(r.y * 1.99) : (r.x < 0.62 ? BERRY : 0);
			size = r.x > 0.80 || patch_a < 0.40 ? 0.0 : 0.6 + 0.6 * r.z;
		} else if (l.w > 0.02) {
			if (patch_b + patch_a * 0.5 > 0.76 && r.x < 0.62) {
				kind = summer > 0.5 ? FIREWEED + int(r.y * 1.99) : DRY;
				size = 0.75 + 0.5 * r.z;
			}
		} else if (stony > 0.05 && r.x < 0.35) {
			kind = HEATHER;
			size = 0.7 + 0.5 * r.z;
		} else if (r.y > 0.80 && summer > 0.5 && fract(patch_a * 7.0) < 0.42) {
			kind = DAISY + int(fract(patch_a * 7.0) * 7.1);
			size = 0.8 + 0.4 * r.z;
		} else if (patch_a * 0.6 + patch_b * 0.4 > 0.56 && r.x > 0.45) {
			kind = DRY;
		}
		float trod = max(m.r, m.g);
		if (trod > 0.12 && r.x > 0.93) {
			kind = DOCK;
			size = 0.9;
		}
		size *= 1.0 - smoothstep(0.10, 0.38, trod + (r.y - 0.5) * 0.12);
		size *= 1.0 - step(0.25, max(m.b, m.a));
		bool stiff = kind == DRY || kind == REED || kind == REED + 1 || kind == HEATHER;      // these stand through the winter
		size *= stiff ? mix(1.0, 0.85, cold) : 1.0 - cold;
		if (kind == DRY || kind == HEATHER) {
			float blown = smoothstep(0.55, 0.85, textureLod(noise_tex, p * 0.05 + 0.6, 0.0).r);       // stalks only reach through where the wind has taken the snow
			size *= 1.0 - cold * step((0.60 - 0.38 * looks.x) * blown, r.w);
			sunk = cold * (0.48 + 0.24 * r.z);
			kind = cold > 0.5 ? DRY : kind;
		} else if (stiff) {       // reeds
			size *= 1.0 - cold * step(0.65, r.w);
			sunk = cold * (0.22 + 0.24 * r.z);
		}
		size *= mix(1.0, 0.55, step(leaf_amount, 0.35) * step(autumn_amount, 0.1) * (stiff ? 0.0 : 1.0));   // spring is still short
		size *= 1.0 - smoothstep(fade.x, fade.y, distance(vec3(p.x, l.x, p.y), MAIN_CAM_INV_VIEW_MATRIX[3].xyz) + (r.z - 0.5) * 8.0);
		// the ground below, roughly as its shader mixes it
		float big = textureLod(noise_tex, p * 0.0047 + 0.3, 0.0).r;
		float mid = textureLod(noise_tex, p * 0.021, 0.0).r;
		float dry = max(smoothstep(0.42, 0.86, mid * 0.45 + big * 0.55 + stony * 0.4 - bog * 0.3), looks.x);
		soil = mix(vec3(0.080, 0.101, 0.029), vec3(0.150, 0.160, 0.052), dry * 0.72) * mix(vec3(0.80, 0.88, 0.84), vec3(1.22, 1.14, 1.0), smoothstep(0.25, 0.75, mid));
		soil = mix(soil, linear(vec3(0.74, 0.62, 0.33)) * dot(soil, vec3(0.3, 0.55, 0.15)) * 3.4, max(autumn_amount, looks.x * leaf_amount * 1.1) * (0.35 + 0.45 * mid));
		shade = 1.0 - 0.30 * l.w;
	}
	vec3 off = VERTEX - vec3(root.x, 0.0, root.y);
	tall = UV.y;                                    // 1 at the root
	if (size <= 0.05) {
		VERTEX = vec3(0.0, -99.0, 0.0);
	} else {
		vec2 s = sizes[kind] * size;
		off *= vec3(s.x, s.y, s.x);
		float gust = textureLod(noise_tex, p * 0.012 + world_time * vec2(0.021, 0.013), 0.0).r;
		float bend = off.y * (0.10 + 0.30 * gust * gust) * (1.0 - tall);
		off.xz += bend * vec2(0.8 + 0.5 * sin(world_time * 2.3 + p.x * 0.7 + r.x * 3.0), 0.45 + 0.4 * sin(world_time * 1.9 + p.y * 0.8 + r.y * 3.0));
		if (blow != vec2(0.0)) {       // waves run through it with the wind
			float push = length(blow) * (0.75 + 0.45 * sin(dot(p, blow / length(blow)) * 0.42 - world_time * 4.2)) * (1.0 - tall);
			off.xz += blow / length(blow) * off.y * push;
			off.y *= 1.0 - 0.35 * push;
		}
		VERTEX = vec3(p.x, l.x - 0.03 - sunk * s.y, p.y) + off;
	}
	NORMAL = normalize(vec3(off.x * 0.25, 1.0, off.z * 0.25));
	luck = r.zw;
	vec4 card = cards[kind];
	UV = card.xy + UV * card.zw;
}

void fragment() {
	vec4 t = texture(plants_tex, UV);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ALPHA_ANTIALIASING_EDGE = 0.13;
	ALPHA_TEXTURE_COORDINATE = vec2(0.0);
	vec3 c = t.rgb;
	float light = dot(c, vec3(0.3, 0.55, 0.15));
	bool bloom = kind >= FIREWEED && kind <= HEATHER;
	float petal = bloom ? smoothstep(0.02, 0.12, max(c.r, c.b) - c.g) + smoothstep(0.35, 0.6, light) : 0.0;
	bool reed = kind == REED || kind == REED + 1;
	// blades take on the colour of the meadow they stand in
	float own = reed || (kind >= FERN && kind < FIREWEED) || kind >= HEATHER ? 0.35 : 0.72;
	vec3 grass = soil * clamp(light / 0.085, 0.35, 2.6) * (0.85 + 0.4 * luck.x);
	c = mix(c * 1.35, grass * 1.12, own * (1.0 - clamp(petal, 0.0, 1.0)));
	if (kind == HEATHER) {       // the flowers are long gone
		c = mix(c, linear(vec3(0.36, 0.27, 0.20)) * (0.5 + 0.5 * luck.x), smoothstep(0.3, 0.9, snow_amount));
	}
	float fall = kind == DRY ? smoothstep(0.3, 0.9, snow_amount) : kind >= FERN && kind < FIREWEED ? autumn_amount : (reed ? smoothstep(0.7, 0.0, leaf_amount) + autumn_amount * 0.8 : 0.0);
	c = mix(c, linear(vec3(0.70, 0.52, 0.26)) * light * 4.2, clamp(fall, 0.0, 1.0) * 0.85);
	c = mix(soil * 0.8, c, smoothstep(1.0, 0.72, tall));
	c = mix(c, SNOW, smoothstep(0.3, 0.9, snow_amount) * (0.10 + 0.55 * smoothstep(0.55, 0.0, tall)));
	ALBEDO = c * dim * mix(0.62, 1.0, smoothstep(1.0, 0.6, tall));
	BACKLIGHT = c * 0.34;
	ROUGHNESS = 0.95;
	AO = shade * mix(0.6, 1.0, smoothstep(1.0, 0.5, tall));
	AO_LIGHT_AFFECT = 0.4;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
