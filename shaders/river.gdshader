shader_type spatial;
render_mode depth_draw_always, diffuse_lambert, specular_schlick_ggx;
#include "common.gdshaderinc"

uniform sampler2D holes : filter_linear, repeat_disable;       // chopped ice, one pixel per cell
uniform sampler2D elk : filter_linear, repeat_disable;
uniform int awake = 0;                                         // which of his stars burn
uniform float sleeps = 1.0;                                    // 0 while he is not down there
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform int steps = 26;
uniform vec4 map;                                              // north-west corner, 1 / size
uniform float swell = 0.0;                                     // 1 on the open sea
varying vec3 world;
varying float flow;                                            // 1 in the river, next to nothing in the lake

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	flow = UV2.x;
}

const float TALL = 70.0;       // nothing in the valley stands higher above the water

// eye: the four numbers of the inverse projection that turn a depth into metres
float scene_z(vec2 uv, vec4 eye) {
	float d = textureLod(depth, uv, 0.0).r;
	return (eye.x * d + eye.y) / (eye.z * d + eye.w);
}

// Plants are painted only after this picture of the screen was taken, and it is black where they stand. So the water thinks up its woods:
// dark between the trunks, light in the crowns, in the colours of the season.
vec3 woods(vec3 p) {
	float tree = textureLod(noise_tex, p.xz * 0.045, 0.0).r * 0.55 + textureLod(noise_tex, vec2(p.x + p.z, p.y) * 0.11, 0.0).r * 0.45;
	float leafy = smoothstep(0.42, 0.60, tree);
	vec3 c = mix(linear(vec3(0.34, 0.39, 0.20)), linear(vec3(0.50, 0.57, 0.20)), leafy);
	c = mix(c, linear(vec3(0.74, 0.50, 0.15)), autumn_amount * leafy);
	c = mix(c, linear(vec3(0.30, 0.26, 0.24)), (1.0 - leaf_amount) * leafy);
	c = mix(c, vec3(0.60, 0.68, 0.80), 0.5 * snow_amount);
	return c * mix(0.18, 1.0, smoothstep(0.5, 7.0, p.y + (tree - 0.5) * 6.0)) * (sky_low * 0.55 + dot(sky_low, vec3(0.33)) * 0.45);
}

// Follows the mirrored ray over what is already on the screen: banks, trees, houses, people.
vec4 mirror(vec3 from, vec3 dir, float rise, mat4 proj, mat4 inv, mat4 to_world) {
	vec4 eye = vec4(inv[2].z, inv[3].z, inv[2].w, inv[3].w);
	vec4 start = proj * vec4(from, 1.0), on = proj * vec4(dir, 0.0);      // on the screen the ray is a straight line too
	float stride = 0.6;
	float t = 0.0, end = TALL / rise;
	vec4 passed = vec4(0.0);          // the last thing beyond the water the ray went behind: woods have no holes one could see the sky through
	for (int i = 0; i < steps && t < end; i++) {
		float next = t + stride;
		vec4 c = start + on * next;
		vec2 uv = c.xy / c.w * 0.5 + 0.5;
		if (c.w <= 0.0 || uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
			return passed;
		}
		float gap = scene_z(uv, eye) - (from.z + dir.z * next);
		if (gap > 0.0 && gap < stride * 2.0 + 3.0) {
			float a = t, b = next;
			for (int k = 0; k < 5; k++) {
				float half_way = (a + b) * 0.5;
				vec4 h = start + on * half_way;
				uv = h.xy / h.w * 0.5 + 0.5;
				if (scene_z(uv, eye) > from.z + dir.z * half_way) { b = half_way; } else { a = half_way; }
			}
			vec4 e = start + on * b;
			uv = e.xy / e.w * 0.5 + 0.5;
			float there = scene_z(uv, eye);
			vec2 edge = smoothstep(vec2(0.0), vec2(0.06), uv) * smoothstep(vec2(1.0), vec2(0.94), uv);
			vec4 found = vec4(textureLod(screen, uv, 0.0).rgb, edge.x * edge.y);
			if (found.r + found.g + found.b < 1e-5) {
				found.rgb = woods((to_world * vec4(from + dir * b, 1.0)).xyz);
			}
			if (there - (from.z + dir.z * b) < 0.7 + stride * 0.15) {      // else the ray only passed behind something
				return found;
			}
			if (there < from.z - 2.0) {
				passed = found;
			}
		}
		t = next;
		stride *= 1.17;
	}
	return passed;
}

void fragment() {
	vec2 p = world.xz;
	float s = UV.y;                         // metres from the bank, negative on the water
	vec2 along = flow < 0.3 ? p + world_time * vec2(0.10, 0.05) : vec2(UV.x - world_time * 0.9 * flow, s);
	float n1 = texture(noise_tex, along * vec2(0.022, 0.05)).r;
	float n2 = texture(noise_tex, along * vec2(0.05, 0.11) + vec2(world_time * 0.011, 0.37)).r;
	float n3 = texture(noise_tex, (along + vec2(world_time * 0.5 * flow, 0.0)) * vec2(0.13, 0.24)).r;
	float n4 = texture(noise_tex, along * vec2(0.41, 0.62) + vec2(world_time * 0.06, world_time * 0.021)).r;
	float n5 = texture(noise_tex, along * vec2(0.62, 0.45) - vec2(world_time * 0.035, world_time * 0.05)).r;
	float calm = mix(0.55, 1.0, smoothstep(0.35, 0.65, n1)) * mix(0.35, 1.0, max(flow, swell)) * (1.0 + 0.5 * swell);
	float distance_blur = mix(1.0, smoothstep(330.0, 60.0, -VERTEX.z), swell);        // or the pattern would repeat out to the horizon
	n1 = mix(texture(noise_tex, along * 0.0031 + 0.2).r, n1, distance_blur);
	n2 = mix(n1, n2, distance_blur);
	vec2 ripple = (vec2(n2 - n3, n1 - n2) * 0.035 + (vec2(n4, n5) - 0.5) * 0.12 * smoothstep(150.0, 20.0, -VERTEX.z)) * calm;

	float fine = texture(noise_tex, p * 0.13).r;
	float wide = texture(noise_tex, p * 0.021 + 0.4).r;
	// ice grows in from the banks; when it breaks up it drifts away in floes
	vec2 drift = vec2(UV.x - thaw_amount * thaw_amount * 26.0 * flow, s + sin(UV.x * 0.05) * thaw_amount);
	float plate = texture(noise_tex, drift * 0.0165).g + (fine - 0.5) * 0.10;
	float ice = step(0.001, ice_amount) * smoothstep(0.0, 0.05, ice_amount * 1.3 - clamp(-s / 13.0, 0.0, 1.0) * 0.8 - (fine + wide) * 0.2);
	ice *= smoothstep(-0.02, 0.02, plate - thaw_amount * 1.05 + 0.03 * step(thaw_amount, 0.001));
	float chopped = texture(holes, (p - map.xy) * map.zw).r;
	float hole = smoothstep(0.46, 0.5, chopped + (fine - 0.5) * 0.45);
	float rim = smoothstep(0.30, 0.46, chopped + (fine - 0.5) * 0.45) * (1.0 - hole);
	ice *= 1.0 - hole;

	float blown = textureLod(noise_tex, p * vec2(0.012, 0.027) + 0.4, 2.0).r * 0.8 + textureLod(noise_tex, p * vec2(0.05, 0.12), 2.5).r * 0.2;
	float drifts = smoothstep(0.60, 0.80, blown + smoothstep(-3.5, 0.5, s) * 0.45) * smoothstep(0.5, 1.0, snow_amount);
	drifts = max(drifts, rim * 0.8) * ice;
	float crack = smoothstep(0.055, 0.0, texture(noise_tex, p * 0.0165 + fine * 0.012).g) + 0.5 * smoothstep(0.05, 0.0, texture(noise_tex, p * 0.043 + 0.2).g);

	vec3 deep = linear(vec3(0.105, 0.165, 0.160));
	vec3 shallow = linear(vec3(0.24, 0.25, 0.17));
	vec3 water = mix(shallow, deep, smoothstep(0.2, -5.0, s));
	vec3 black_ice = mix(linear(vec3(0.17, 0.26, 0.32)), linear(vec3(0.05, 0.11, 0.17)), smoothstep(0.0, -4.0, s));
	black_ice = mix(black_ice, linear(vec3(0.55, 0.68, 0.78)), clamp(crack, 0.0, 1.0) * 0.35);
	vec3 body = mix(water, black_ice, ice);
	float foam = smoothstep(-0.55, 0.0, s + (n3 - 0.5) * 0.8) * 0.35;
	if (swell > 0.0) {       // waves run up the beach
		float wave = fract(s * 0.16 - world_time * 0.09 + n1 * 1.6);
		foam = max(foam, swell * smoothstep(0.70, 0.96, wave) * smoothstep(1.0, 0.97, wave) * smoothstep(-15.0, -3.0, s) * smoothstep(0.34, 0.56, n3 * 0.6 + n4 * 0.4) * 0.75);
	}
	foam *= 1.0 - ice;
	body = mix(body, vec3(0.7), foam);

	vec2 tilt = mix(ripple, (vec2(textureLod(noise_tex, p * 0.017, 4.0).r, textureLod(noise_tex, p * 0.017 + 0.5, 4.0).r) - 0.5) * 0.03, ice);
	vec3 n = normalize(vec3(tilt.x, 1.0, tilt.y));
	vec3 look = normalize(world - CAMERA_POSITION_WORLD);
	vec3 r = reflect(look, n);
	r = normalize(vec3(r.x, max(r.y, 0.01), r.z));
	float pixel = clamp(length(fwidth(look)) * 0.7, 0.0004, 0.006);
	vec3 sky = sky_base(r, 1.0 - 0.6 * ice) + stars(r, mix(1.4, 1.1, ice), pixel) * mix(0.8, 1.6, ice);
	// something stands behind the stars, but only the ice shows it
	vec2 shadow = vec2(atan(r.x, -r.z) - 0.62, asin(r.y) - 0.62) / vec2(0.62, 0.52) + 0.5;
	float seen = textureLod(elk, vec2(shadow.x, 1.0 - shadow.y), 2.0).r * step(0.0, shadow.x) * step(shadow.x, 1.0) * step(0.0, shadow.y) * step(shadow.y, 1.0);
	sky *= 1.0 - 0.72 * seen * ice * star_amount * sleeps;
	if (awake > 0) {
		sky += elk_stars(shadow, vec2(0.62, 0.52), awake, pixel) * ice * star_amount * sleeps * smoothstep(64.0, 34.0, eye_reach);
	}
	float fresnel = 0.04 + 0.96 * pow(1.0 - clamp(dot(n, -look), 0.0, 1.0), 5.0);
	float shine = mix(mix(0.07, 1.0, fresnel), mix(0.55, 1.0, fresnel), ice) * (1.0 - drifts) * (1.0 - foam);
	vec4 hit = vec4(0.0);
	if (shine > 0.02) {       // snow on the ice shows nothing
		hit = mirror(VERTEX, (VIEW_MATRIX * vec4(r, 0.0)).xyz, r.y, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	}
	vec3 image = mix(sky, hit.rgb, hit.a) * mix(1.0, mix(0.78, 1.16, smoothstep(0.32, 0.66, n1 * 0.55 + n2 * 0.45)), 1.0 - ice);     // lanes of wind

	ALBEDO = mix(body * (1.0 - shine * 0.6), vec3(0.88, 0.92, 0.97), drifts);
	EMISSION = image * shine;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = mix(mix(0.12, 0.16, ice), 0.95, drifts);
	SPECULAR = mix(mix(0.15, 0.5, ice), 0.1, drifts);      // open water mirrors the sky above by itself, not once more through the engine
	// through shallow water one sees the bed, stained by the peat
	float murk = 1.0 - exp(-2.6 * smoothstep(0.0, -10.0, s) * 2.1 / max(-look.y, 0.25) - 0.35 * smoothstep(0.1, -0.6, s));
	ALPHA = smoothstep(0.35, -0.15, s + (fine - 0.5) * 0.6 * ice) * max(max(murk, ice), max(shine, foam * 2.0));
}
