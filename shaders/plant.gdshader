shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
#include "common.gdshaderinc"

// UV2.x: 0 bark, 1 birch bark, 2 fir skirts, 3 leaves, 4 needles, 5 grass, 6 fireweed, 7 stone, 8 berries, 9 rye, 10 twigs
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform float grown : hint_range(0.0, 1.0) = 1.0;    // rye only
varying flat int stuff;
varying vec3 at;
varying vec3 up;
varying flat float luck;
varying float size;
varying flat vec2 place;
varying flat float veil;

void vertex() {
	stuff = int(UV2.x + 0.5);
	vec3 root = MODEL_MATRIX[3].xyz;
	luck = hash1(root.xz);
	place = root.xz;
	at = VERTEX;
	size = 1.0;
	float rnd = UV2.y;                    // each spray of leaves has its own luck
	if (stuff == 3 || stuff == 8) {
		size = smoothstep(rnd * 0.7, rnd * 0.7 + 0.3, leaf_amount + (luck - 0.5) * 0.15 * step(0.01, leaf_amount) * step(leaf_amount, 0.99));
	} else if (stuff == 5 || stuff == 6 || stuff == 9) {
		size = 1.0 - smoothstep(0.25, 0.7, snow_amount + rnd * 0.2);
		if (stuff == 6) {
			size *= smoothstep(0.75, 1.0, leaf_amount) * (1.0 - smoothstep(0.3, 0.9, autumn_amount));
		}
	}
	if (stuff == 9) {
		size *= 0.12 + 0.88 * grown;
	}
	VERTEX -= CUSTOM0.xyz * (1.0 - size);
	float sway = stuff >= 5 && stuff <= 9 && stuff != 8 ? VERTEX.y * 0.10 : VERTEX.y * VERTEX.y * 0.0011;
	float gust = 0.6 + 0.4 * sin(world_time * 0.37 + root.x * 0.03);
	if (stuff != 7) {
		VERTEX.x += sway * gust * sin(world_time * (1.1 + luck * 0.5) + root.x * 0.21 + root.z * 0.17 + rnd * 3.0);
		VERTEX.z += sway * gust * 0.6 * cos(world_time * (0.9 + luck * 0.4) + root.z * 0.23 + rnd * 5.0);
	}
	if (size < 0.01) {
		VERTEX = vec3(0.0, -5.0, 0.0);
	}
	up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	// from close up, trees between the camera and what it looks at step aside
	veil = 0.0;
	if (eye_reach > 0.0 && (stuff <= 4 || stuff == 8 || stuff == 10)) {
		vec3 heart = (VIEW_MATRIX * vec4(root + vec3(0.0, 5.0, 0.0), 1.0)).xyz;
		float side = length(heart.xy);
		veil = max(1.0 - smoothstep(10.0, 13.0, -heart.z), (1.0 - smoothstep(6.0, 7.5, side)) * smoothstep(5.0, 7.0, eye_reach + heart.z) * (1.0 - smoothstep(46.0, 50.0, eye_reach)));
	}
}

void fragment() {
	if (!IN_SHADOW_PASS && veil * 1.02 > fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))))) {
		discard;
	}
	vec3 c = linear(COLOR.rgb);
	vec3 n = normalize(up);
	float cloud = texture(noise_tex, at.xz * 0.23 + luck * 7.0).r;
	float cover = smoothstep(0.05, 0.7, snow_amount);
	if (stuff == 0) {
		c *= 0.55 + 0.7 * texture(noise_tex, vec2(at.y * 0.12, UV.x * 1.5 + luck)).b;
		c = mix(c, vec3(0.88, 0.92, 0.98), cover * smoothstep(0.3, 0.7, n.y));
	} else if (stuff == 1) {
		float marks = texture(noise_tex, vec2(UV.x * 0.55 + luck, at.y * 0.42 + luck * 3.0)).b;
		float eyes = smoothstep(0.80, 0.90, marks);
		c = mix(vec3(0.72, 0.70, 0.64), vec3(0.05, 0.045, 0.04), max(eyes, smoothstep(1.1, 0.1, at.y + marks) * 0.85));
	} else if (stuff == 2) {
		c *= 0.72 + 0.55 * texture(noise_tex, UV * vec2(1.6, 0.5) + luck).r;
		c = mix(c, c * vec3(1.35, 1.12, 0.75), luck * 0.55);
		float load = smoothstep(0.35, 0.75, n.y * 0.75 + UV.y * 0.30 + (cloud - 0.5) * 0.7);
		c = mix(c, vec3(0.86, 0.91, 0.98), cover * load);
	} else if (stuff == 7) {
		c *= 0.7 + 0.5 * texture(noise_tex, at.xz * 0.6 + at.y * 0.3).r;
		c = mix(c, vec3(0.88, 0.92, 0.98), cover * smoothstep(0.35, 0.7, n.y));
	} else if (stuff == 8) {
		c = linear(vec3(0.78, 0.13, 0.08));
	} else {
		int tile = stuff == 9 ? 2 : (stuff == 10 ? 4 : stuff - 3);
		vec2 uv = vec2((UV.x + float(tile)) * 0.2, UV.y);
		vec4 t = texture(sheet, uv);
		float lod = textureQueryLod(sheet, uv).x;
		ALPHA = t.a * (1.0 + max(lod, 0.0) * (stuff == 10 ? 0.35 : 0.28));
		if (stuff == 10) {
			ALPHA *= 1.0 - smoothstep(0.1, 0.6, leaf_amount);      // hidden by the leaves
		}
		ALPHA_SCISSOR_THRESHOLD = 0.42;
		if (stuff == 3) {
			vec3 gold = mix(linear(vec3(0.93, 0.68, 0.13)), linear(vec3(0.86, 0.42, 0.10)), luck * luck);
			float turn = smoothstep(0.0, 1.0, autumn_amount * 1.5 - luck * 0.5 + (UV2.y - 0.5) * 0.3 * autumn_amount);
			c = mix(c, gold, turn) * (0.45 + 0.75 * t.r);
			BACKLIGHT = c * 0.75;
		} else if (stuff == 4) {
			c *= 0.4 + 0.8 * t.r;
			c = mix(c, vec3(0.86, 0.91, 0.98), cover * smoothstep(0.35, 0.8, n.y * 0.6 + cloud * 0.5));
			BACKLIGHT = c * 0.25;
		} else if (stuff == 10) {
			c = mix(c * t.r, vec3(0.74, 0.79, 0.90), cover * 0.55);      // hoarfrost
		} else if (stuff == 6) {
			float bloom = smoothstep(0.08, 0.25, t.r - t.g);
			c = mix(c * (0.4 + 0.8 * t.r), t.rgb, bloom);
			BACKLIGHT = c * 0.4;
		} else {
			if (stuff == 5) {
				c *= meadow(place, 0.4) * 2.6;
			} else {
				c = mix(linear(vec3(0.42, 0.56, 0.22)), linear(vec3(0.90, 0.72, 0.34)), smoothstep(0.55, 1.0, grown + luck * 0.1));
			}
			c *= mix(0.55, 1.15, smoothstep(1.0, 0.2, UV.y)) * (0.6 + 0.5 * t.r);
			BACKLIGHT = c * 0.45;
		}
	}
	ALBEDO = c;
	ROUGHNESS = 0.95;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;    // the engine turns the back sides round, but these normals are meant as given
	}
}
