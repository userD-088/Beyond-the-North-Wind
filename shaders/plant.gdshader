shader_type spatial;
render_mode cull_disabled, alpha_to_coverage, diffuse_lambert_wrap, specular_schlick_ggx;
#include "common.gdshaderinc"
#include "season.gdshaderinc"

uniform vec2 span = vec2(0.0, 99999.0);                       // metres from the camera between which this version shows
instance uniform float grown : hint_range(0.0, 1.0) = 1.0;    // how high the rye stands; 0 on a tree: it never steps aside
varying flat ivec2 what;     // stuff, kind of leaf
varying flat float own;
varying flat float twig;
varying flat float veil;
varying vec3 at;
varying vec3 up;
varying vec3 out_of;         // from the foot of the tree to here
varying flat float dim;

void vertex() {
	what = ivec2(CUSTOM0.xw + 0.5);
	vec3 root = MODEL_MATRIX[3].xyz;
	own = hash1(floor(root.xz * 4.0));
	twig = CUSTOM0.y;
	at = VERTEX;
	dim = clouded(root.xz);
	bool bark = what.x <= 1;
	float away = distance(root, MAIN_CAM_INV_VIEW_MATRIX[3].xyz) + own * 9.0;
	if (what.x == 2) {
		// one twig after the other gets its leaves and loses them
		if (leaf_amount * 1.02 < fract(twig * 7.31 + own)) {
			UV = UV2;
		}
	} else if (what.x == 4) {
		VERTEX *= vec3(0.6 + 0.4 * grown, 0.12 + 0.88 * grown, 0.6 + 0.4 * grown);
		if (grown * 1.1 < 0.55 + twig * 0.5) {
			UV = UV2;
		}
	}
	float gust = 0.55 + 0.45 * sin(world_time * 0.37 + root.x * 0.03 + root.z * 0.021);
	float sway = what.x == 4 ? VERTEX.y * 0.09 : VERTEX.y * VERTEX.y * 0.0010;
	VERTEX.x += sway * gust * sin(world_time * (1.0 + own * 0.5) + root.x * 0.21 + root.z * 0.17);
	VERTEX.z += sway * gust * 0.6 * cos(world_time * (0.9 + own * 0.4) + root.z * 0.23);
	if (!bark) {
		VERTEX += NORMAL * CUSTOM0.z * (what.x == 3 ? 0.03 : 0.055) * gust * sin(world_time * (2.1 + twig * 1.7) + twig * 40.0 + root.x);
	}
	if (away < span.x || away >= span.y || (!bark && UV.x <= 0.0)) {
		VERTEX = vec3(0.0, -9.0, 0.0);
	}
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	out_of = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - root;
	// from close up, trees between the camera and what it looks at step aside
	veil = 0.0;
	if (eye_reach > 0.0 && what.x < 4 && grown > 0.0) {
		vec3 heart = (VIEW_MATRIX * vec4(root + vec3(0.0, 5.0, 0.0), 1.0)).xyz;
		float side = length(heart.xy);
		veil = max(1.0 - smoothstep(10.0, 13.0, -heart.z), (1.0 - smoothstep(6.0, 7.5, side)) * smoothstep(5.0, 7.0, eye_reach + heart.z) * (1.0 - smoothstep(46.0, 50.0, eye_reach)));
	}
}

void fragment() {
	if (!IN_SHADOW_PASS && veil * 1.02 > fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))))) {
		discard;
	}
	ALPHA = 1.0;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ALPHA_ANTIALIASING_EDGE = 0.13;
	ALPHA_TEXTURE_COORDINATE = vec2(0.0);
	float cover = smoothstep(0.05, 0.7, snow_amount);
	float deep = COLOR.a;
	vec3 n = normalize(up);
	if (what.x <= 1) {
		vec3 layer = vec3(UV, what.x == 0 ? 16.0 : 18.0);
		vec4 t = texture(made_tex, layer);
		vec4 s = texture(made_shape, layer);
		vec3 c = t.rgb * 3.0 * linear(COLOR.rgb) * (what.x == 0 ? 0.55 : 0.72);
		c = mix(c, c * vec3(0.62, 0.72, 0.42), smoothstep(1.4, 0.1, at.y + (t.g - 0.25) * 2.0) * 0.75);
		c = mix(c, SNOW, cover * smoothstep(0.35, 0.75, n.y + (t.g - 0.25) * 0.8));
		if (what.x == 0) {     // the weather side carries snow
			c = mix(c, SNOW, cover * smoothstep(0.55, 0.9, dot(n, vec3(-0.75, 0.1, -0.65)) + (t.g - 0.3)) * 0.8);
		}
		ALBEDO = c * dim;
		NORMAL = bent(NORMAL, VERTEX, UV, (s.rg * 2.0 - 1.0) * 0.8);
		ROUGHNESS = 0.92;
		SPECULAR = 0.2;
	} else {
		vec4 t = texture(plants_tex, UV);
		bool empty = what.x == 2 && leaf_amount * 1.02 < fract(twig * 7.31 + own);
		// thin things would vanish in the smaller copies of the picture
		ALPHA = t.a * (1.0 + max(textureQueryLod(plants_tex, UV).x, 0.0) * (empty ? 0.60 : 0.12));
		vec3 c = t.rgb * COLOR.rgb * 2.0;
		float load = cover * smoothstep(0.30, 0.80, n.y * 0.72 + (texture(noise_tex, (at.xz + at.y * vec2(0.6, 0.8)) * 0.21 + own * 7.0).r - 0.5) * 0.9 + (deep - 0.6) * 0.5);
		if (what.x == 2) {
			if (!empty) {
				c = turned(c, what.y, own, twig);
				BACKLIGHT = c * 0.85;
				load *= 0.5;
			} else {
				load = cover * 0.45;
			}
		} else if (what.x == 3) {
			c = needles(c, own, twig);
			BACKLIGHT = c * 0.35;
			load *= mix(0.30, 1.0, smoothstep(0.04, 0.09, t.g));       // between the needles the bough stays dark
		} else {
			BACKLIGHT = c * 0.5;
			load *= 0.6;
		}
		ALBEDO = mix(c, SNOW, load) * dim;
		ROUGHNESS = 0.75;
		SPECULAR = 0.25;
		if (!FRONT_FACING) {
			NORMAL = -NORMAL;    // the engine turns the back sides round, but these normals are meant as given
		}
	}
	if (what.x < 4) {        // the shadow is thrown by a flat picture through the trunk (far_tree.gdshader): step out of the own one
		vec3 light = lamp_of_heaven();
		LIGHT_VERTEX = VERTEX + mat3(VIEW_MATRIX) * light * (max(-dot(vec3(out_of.x, 0.0, out_of.z), light), 0.0) + 0.5 + 1.5 * deep);
	}
	AO = deep;
	AO_LIGHT_AFFECT = 0.55;
}
