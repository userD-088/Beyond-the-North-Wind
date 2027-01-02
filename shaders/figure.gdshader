shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "common.gdshaderinc"

// People and animals. CUSTOM0: three bones and the piece the vertex belongs to. CUSTOM1: weight of the first two bones, how open it lies to the sky,
// and what it is made of (layer of made_tex + 32 * place in the palette).
// INSTANCE_CUSTOM: x row of the bone sheet with the part between two rows, y which pieces are worn (bits), z row of the palette,
// w for people the pieces from the 24th on, for a horse the row of whoever rides it.
uniform sampler2D bones : filter_nearest, repeat_disable;
uniform sampler2D palette : filter_nearest, repeat_disable;
uniform sampler2DArray skin_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool person = true;
varying vec3 at;
varying vec3 way;
varying vec3 tint;
varying vec3 second;
varying flat int what;
varying flat int armour;       // 1 rings, 2 plates, 3 rings below a coat of cloth
varying float open;
varying float dim;
varying float lies;

const int COAT = 1, SKIN = 7, FUR = 15, COVER = 22, FLAME = 30;

void vertex() {
	int piece = int(CUSTOM0.a * 255.0 + 0.5);
	what = int(CUSTOM1.a * 255.0 + 0.5);
	armour = (int(INSTANCE_CUSTOM.y + 0.5) >> 21) & 3;
	open = CUSTOM1.b;
	at = VERTEX;
	way = NORMAL;
	int row = int(INSTANCE_CUSTOM.z + 0.5);
	tint = texelFetch(palette, ivec2(what / 32, row), 0).rgb;
	second = texelFetch(palette, ivec2(2, row), 0).rgb;
	if (!person && what % 32 == COVER) {
		tint = texelFetch(palette, ivec2(1, int(INSTANCE_CUSTOM.w + 0.5)), 0).rgb;
		second = texelFetch(palette, ivec2(2, int(INSTANCE_CUSTOM.w + 0.5)), 0).rgb;
	}
	int worn = piece < 24 ? int(INSTANCE_CUSTOM.y + 0.5) >> piece : int(INSTANCE_CUSTOM.w + 0.5) >> (piece - 24);
	if (piece > 0 && (worn & 1) == 0) {
		VERTEX = vec3(0.0, -9.0, 0.0);
	} else {
		ivec3 b = ivec3(CUSTOM0.xyz * 255.0 + 0.5) * 3;
		vec3 w = vec3(CUSTOM1.xy, max(1.0 - CUSTOM1.x - CUSTOM1.y, 0.0));
		int now = int(INSTANCE_CUSTOM.x);
		float k = fract(INSTANCE_CUSTOM.x);
		vec4 m0 = vec4(0.0), m1 = vec4(0.0), m2 = vec4(0.0);
		for (int i = 0; i < 3; i++) {
			if (w[i] > 0.004) {
				m0 += w[i] * mix(texelFetch(bones, ivec2(b[i], now), 0), texelFetch(bones, ivec2(b[i], now + 1), 0), k);
				m1 += w[i] * mix(texelFetch(bones, ivec2(b[i] + 1, now), 0), texelFetch(bones, ivec2(b[i] + 1, now + 1), 0), k);
				m2 += w[i] * mix(texelFetch(bones, ivec2(b[i] + 2, now), 0), texelFetch(bones, ivec2(b[i] + 2, now + 1), 0), k);
			}
		}
		vec4 p = vec4(VERTEX, 1.0);
		VERTEX = vec3(dot(m0, p), dot(m1, p), dot(m2, p));
		NORMAL = normalize(vec3(dot(m0.xyz, NORMAL), dot(m1.xyz, NORMAL), dot(m2.xyz, NORMAL)));
	}
	lies = NORMAL.y;
	dim = clouded(MODEL_MATRIX[3].xz);
}

// Cloth and fur wrap around the body: the picture is laid on from three sides, as the thing hung before anybody moved.
vec4 wrapped(sampler2DArray pictures, vec3 p, vec3 blend, float layer) {
	return texture(pictures, vec3(p.zy, layer)) * blend.x + texture(pictures, vec3(p.xz, layer)) * blend.y + texture(pictures, vec3(p.xy, layer)) * blend.z;
}

void fragment() {
	int layer = what % 32, place = what / 32;
	vec3 c;
	float rough = 0.9;
	float cloud = texture(noise_tex, at.xy * 0.35 + at.z * 0.2 + dim).r;
	if (layer == FLAME) {
		c = vec3(0.02);
		float lick = 0.7 + 0.3 * sin(world_time * 17.0 + at.y * 30.0);
		EMISSION = mix(linear(vec3(1.0, 0.75, 0.35)), linear(vec3(1.0, 0.35, 0.08)), smoothstep(0.42, 0.60, at.y)) * 6.0 * lick;
	} else if (person && place == SKIN) {
		c = texture(skin_tex, vec3(UV, floor(tint.r * 255.0 + 0.5))).rgb;
		c *= vec3(1.02, 0.94, 0.90);
		rough = 0.55;
		SSS_STRENGTH = 0.0;
		BACKLIGHT = vec3(0.10, 0.03, 0.02);
	} else if (!person && layer == COVER && armour != 2) {       // cloth from breast to tail: a hem in the second colour and lozenges woven in
		vec2 q = vec2(at.z + 0.3 * at.x, at.y) / 0.19;
		float woven = smoothstep(0.44, 0.50, abs(fract(q.x + q.y) - 0.5)) + smoothstep(0.44, 0.50, abs(fract(q.x - q.y) - 0.5));
		float hem = at.y < 1.0 ? step(at.y, 0.69 + 0.30 * smoothstep(0.35, 0.95, (at.z + 0.085) / 0.925)) : 0.0;
		vec3 blend = pow(abs(normalize(way)), vec3(4.0));
		vec4 t = wrapped(made_tex, at / 0.55, blend / (blend.x + blend.y + blend.z), 14.0);
		c = t.rgb * 3.0 * mix(linear(tint) * (1.0 - 0.22 * min(woven, 1.0)), linear(second), hem) * mix(0.82, 1.12, cloud);
		c *= mix(vec3(0.66, 0.60, 0.52), vec3(1.0), smoothstep(0.50, 0.95, at.y + cloud * 0.15));
	} else if (armour > 0 && (person ? place == COAT && at.y > (armour == 2 ? 0.78 : 0.64) && abs(at.x) < (armour == 3 ? 0.50 : 0.46) && (armour != 3 || abs(at.x) > 0.245) : layer == COVER)) {      // iron over the coat, down to elbows and thighs
		vec2 q = (abs(way.z) > abs(way.x) ? at.xy : at.zy) / (armour != 2 ? vec2(0.017, 0.013) : vec2(0.030, 0.052)) * (person ? 1.0 : 0.62);
		float row = floor(q.y);
		vec2 f = fract(vec2(q.x + 0.5 * mod(row, 2.0), q.y));
		float seen = clamp(1.4 - max(fwidth(q.x), fwidth(q.y)) * 1.6, 0.0, 1.0);       // from afar only the shimmer is left
		if (armour != 2) {
			float ring = smoothstep(0.20, 0.06, abs(length(f - 0.5) - 0.34));
			c = vec3(0.30, 0.31, 0.33) * mix(0.62, mix(0.16, 1.15, ring), seen);
		} else {
			float gap = smoothstep(0.0, 0.10, f.x) * smoothstep(1.0, 0.90, f.x) * smoothstep(0.0, 0.10, f.y);
			float lace = smoothstep(0.16, 0.10, length((f - vec2(0.5, 0.80)) * vec2(1.0, 1.7)));
			c = mix(vec3(0.42, 0.37, 0.29) * mix(0.72, (0.55 + 0.6 * f.y) * mix(0.18, 1.0, gap), seen), linear(second) * 0.8, lace * seen);
			NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, (f.y - 0.5) * 0.7 * seen, 0.0, 0.0)).xyz);
		}
		c *= mix(0.80, 1.16, cloud);
		METALLIC = 0.75;
		rough = 0.40;
	} else {
		vec3 blend = pow(abs(normalize(way)), vec3(4.0));
		blend /= blend.x + blend.y + blend.z;
		vec3 dye = linear(tint);
		vec3 p = at / (layer == FUR ? (person ? 0.30 : 0.55) : (layer == 13 ? 0.5 : 0.55));
		if (person && layer == FUR) {
			p.y *= 0.35;                 // locks hang down
		}
		if (person && place == COAT && UV.y < 0.042) {        // woven bands along hem, cuffs and throat
			vec4 t = texture(made_tex, vec3(UV / 0.084, 21.0));
			float stitched = clamp(1.25 - t.a * 1.25, 0.0, 1.0);
			c = mix(t.rgb * 3.0 * linear(second), linear(vec3(0.88, 0.80, 0.62)), stitched);
		} else {
			vec4 t = wrapped(made_tex, p, blend, float(layer));
			vec3 s = wrapped(made_shape, p, blend, float(layer)).rgb;
			float dyed = clamp(t.a * 1.25 - 0.25, 0.0, 1.0);
			c = t.rgb * 3.0 * mix(vec3(1.0), dye, layer == FUR ? 1.0 : dyed);
			rough = s.b;
			vec2 dent = (s.rg * 2.0 - 1.0) * (layer == FUR ? 0.9 : 0.6);
			NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(dent.x, dent.y, -dent.x * 0.5, 0.0)).xyz * 0.7);
			METALLIC = layer == 13 ? 0.8 : 0.0;
			if (layer == 13) {
				rough = 0.42;
			}
		}
		c *= mix(0.82, 1.14, cloud);
		if (person && place != 4) {      // hems and shoes gather dust
			c *= mix(vec3(0.62, 0.57, 0.50), vec3(1.0), smoothstep(0.0, 0.45, at.y + cloud * 0.12));
		}
	}
	if (at.y > (person ? 1.2 : 0.4) && layer != FLAME && !(person && place == SKIN)) {      // flakes on caps, shoulders and backs
		c = mix(c, linear(vec3(0.90, 0.93, 0.98)), smoothstep(0.70, 1.0, lies + (cloud - 0.5) * 0.6) * smoothstep(0.35, 0.9, snow_amount) * 0.40);
	}
	ALBEDO = c * dim;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	AO = open;
	AO_LIGHT_AFFECT = 0.35;
}
