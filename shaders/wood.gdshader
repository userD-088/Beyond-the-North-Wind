shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "common.gdshaderinc"

// Everything made by hands. The mesh says what it is made of (UV2.x, see Kit.Stuff) and in which order it was put up (UV2.y).
instance uniform float built : hint_range(0.0, 1.0) = 1.0;
instance uniform float hearth : hint_range(0.0, 1.0) = 1.0;
instance uniform vec4 was = vec4(0.0);           // the owner has it painted: this colour gives way ...
instance uniform vec4 paint = vec4(0.0);         // ... to that one
instance uniform float signs : hint_range(0.0, 1.0) = 0.0;      // the old pictures in the stones light up, from the foot to the top
varying flat int stuff;
varying flat float own;                 // no two houses have quite the same wood
varying vec3 at;
varying vec3 up;
varying vec3 out_of;                    // the normal as the house itself sees it
varying float dim;

const int GLASS = 30, SNOW = 31, EMBER = 32, ICE = 33, WATER = 34;
// How many metres of the thing one picture shows. 1.0: the mesh already counts in pictures.
const float METRES[30] = float[](1.7, 2.6, 2.2, 1.0, 1.0, 1.0, 1.5, 1.0, 1.0, 2.6, 2.4, 2.4, 1.5, 1.2, 0.7, 0.55, 1.3, 1.0, 1.4, 1.6, 2.8, 0.9, 1.0, 3.2, 2.5, 2.5, 3.6, 1.0, 2.9, 2.2);

void vertex() {
	stuff = int(UV2.x + 0.5);
	own = hash1(MODEL_MATRIX[3].xz);
	float since = built * 1.03 - UV2.y;
	if (since <= 0.0 || (stuff == SNOW && snow_amount < 0.02) || (stuff == ICE && (snow_amount < 0.5 || COLOR.a > snow_amount))) {
		VERTEX = vec3(0.0, -9.0, 0.0);
	} else {
		VERTEX.y += (1.0 - smoothstep(0.0, 0.05, since)) * 1.4 * step(built, 0.999);
		if (stuff == SNOW) {
			VERTEX.y += COLOR.a * snow_amount;
		}
	}
	if (paint.a > 0.5 && ((stuff >= 6 && stuff <= 8) || stuff == 22) && dot(normalize(COLOR.rgb + 0.001), normalize(was.rgb)) > 0.985) {
		COLOR.rgb = paint.rgb * length(COLOR.rgb) / length(was.rgb);
	}
	at = VERTEX;
	dim = clouded((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz);
	up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	out_of = NORMAL;
}

void fragment() {
	vec3 c = linear(COLOR.rgb);
	float rough = 0.85;
	float cloud = texture(noise_tex, at.xz * 0.09 + at.y * 0.05 + own).r;
	vec3 lie = normalize(up);
	if (stuff < GLASS) {
		vec3 where = vec3(UV / METRES[stuff], float(stuff));
		vec4 t = texture(made_tex, where);
		vec3 s = texture(made_shape, where).rgb;
		vec2 dent = s.rg * 2.0 - 1.0;
		rough = s.b;
		if (stuff == 13) {       // the brighter the metal, the better it is polished
			float polish = smoothstep(0.35, 0.65, COLOR.g);
			dent *= 1.0 - 0.85 * polish;
			t = mix(t, vec4(vec3(0.36), 1.0), 0.8 * polish);
			rough = mix(rough, 0.32, polish);
		}
		float dyed = clamp(t.a * 1.25 - 0.25, 0.0, 1.0);
		if (stuff == 23) {
			EMISSION = linear(vec3(0.42, 0.92, 0.84)) * 2.6 * (1.0 - dyed) * smoothstep(0.0, 0.35, signs * 1.35 - at.y * 0.2) * (0.78 + 0.22 * sin(world_time * 1.7 + at.x * 0.9 + at.y * 1.3));
			dyed = 1.0;
		}
		vec3 bare = vec3(1.0);
		if ((stuff >= 6 && stuff <= 8) || stuff == 22) {       // under the paint is wood, and carvings wear bare on their ridges
			float worn = texture(noise_tex, vec2(at.x + at.z, at.y) * 0.31 + own * 7.0).r * 0.65 + texture(noise_tex, vec2(at.x + at.z, at.y) * 1.9 + own).r * 0.35;
			dyed = smoothstep(0.08, 0.60, dyed) * (1.0 - 0.62 * smoothstep(0.50, 0.70, worn));
			c = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, 0.90) * mix(0.80, 1.08, t.g * 3.0);
			bare = linear(mix(vec3(0.72, 0.57, 0.41), vec3(0.62, 0.52, 0.43), own));
		}
		c = t.rgb * 3.0 * mix(bare, c, dyed);
		vec3 n = bent(NORMAL, VERTEX, UV, dent);
		lie = normalize(mat3(INV_VIEW_MATRIX) * n);
		NORMAL = n;
		c *= mix(0.80, 1.18, cloud) * mix(0.86, 1.10, own);
		if (stuff == 0 || stuff == 1 || stuff == 2 || stuff == 11 || stuff == 20 || stuff == 24 || stuff == 25 || stuff == 28) {      // rain runs down the walls
			c *= mix(0.74, 1.06, texture(noise_tex, vec2((at.x + at.z) * 0.55, at.y * 0.05)).r);
		}
		float foot = smoothstep(-0.1, 1.0, at.y + cloud * 0.5);
		c *= mix(vec3(0.52, 0.54, 0.46), vec3(1.0), foot);
		if (stuff == 3 || stuff == 4 || stuff == 9 || stuff == 10 || stuff == 12 || stuff == 0 || stuff == 26 || stuff == 28) {
			float moss = smoothstep(0.56, 0.80, texture(noise_tex, at.xz * 0.19 + own * 3.0).r + (lie.y - 0.6) * 0.25) * smoothstep(-0.1, 0.5, lie.y) * smoothstep(0.14, 0.24, COLOR.g);       // none on coal
			c = mix(c, linear(vec3(0.27, 0.31, 0.12)) * (0.45 + t.g * 1.7), moss * 0.62);
			rough = mix(rough, 0.95, moss);
		}
		if (stuff == 13) {
			METALLIC = 0.75 * dyed;
		}
		AO = COLOR.a;
	} else if (stuff == GLASS) {
		float flicker = 0.92 + 0.08 * sin(world_time * 7.0 + at.x * 5.0) * sin(world_time * 4.3 + at.z * 3.0);
		float middle = 0.7 + 0.5 * texture(noise_tex, UV * 0.35).r;
		EMISSION = linear(vec3(1.0, 0.62, 0.25)) * 3.2 * lamp_amount * hearth * flicker * middle;
		vec2 lead = abs(fract(vec2(UV.x + UV.y, UV.x - UV.y) * 6.5) - 0.5);      // small panes set in lead
		float bar = smoothstep(0.40, 0.46, max(lead.x, lead.y));
		EMISSION *= 1.0 - 0.75 * bar;
		c = mix(mix(c * 0.10, vec3(0.035, 0.045, 0.055), 0.6 + 0.4 * hash1(floor(vec2(UV.x + UV.y, UV.x - UV.y) * 6.5))), vec3(0.03), bar);
		rough = mix(0.10, 0.5, bar);
	} else if (stuff == SNOW) {
		// the wind has carved it: broad waves, small ripples and the grain of the snow itself, measured along the slope it lies on
		vec3 side = abs(normalize(out_of));
		mat3 lay = side.y > 0.82 ? mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, 0.0, 1.0), vec3(0.0)) : (side.x > side.z ? mat3(vec3(0.0, 0.0, 1.0), vec3(0.0, 1.0, 0.0), vec3(0.0)) : mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, 1.0, 0.0), vec3(0.0)));
		vec2 on = vec2(dot(at, lay[0]), dot(at, lay[1]) * (side.y > 0.82 ? 1.0 : 1.25));
		vec3 s = texture(ground_shape, vec3(on * 0.45, 12.0)).rgb;
		vec2 q = on * 0.085 + own * 5.0;
		float h0 = texture(noise_tex, q).r, r0 = texture(noise_tex, q * 4.7).r;
		vec2 drift = vec2(h0 - texture(noise_tex, q + vec2(0.03, 0.0)).r, h0 - texture(noise_tex, q + vec2(0.0, 0.03)).r) * 0.7
				+ vec2(r0 - texture(noise_tex, q * 4.7 + vec2(0.03, 0.0)).r, r0 - texture(noise_tex, q * 4.7 + vec2(0.0, 0.03)).r) * 0.25 + (s.rg * 2.0 - 1.0) * 0.4;
		c = mix(linear(vec3(0.84, 0.89, 0.97)), linear(vec3(0.97, 0.98, 1.0)), smoothstep(0.30, 0.65, h0 * 0.6 + r0 * 0.4)) * mix(0.86, 1.04, s.b);
		NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * (lay * vec3(drift, 0.0))));
		SSS_STRENGTH = 0.0;
		rough = 0.9;
	} else if (stuff == EMBER) {
		float glow = texture(noise_tex, vec2(at.x + at.z, at.y + at.z * 0.7) * 1.1 + vec2(0.0, world_time * 0.04)).r;
		EMISSION = mix(linear(vec3(0.80, 0.10, 0.02)) * 0.5, linear(vec3(1.0, 0.48, 0.12)) * 5.0, smoothstep(0.42, 0.85, glow)) * hearth;
		c = vec3(0.02);
	} else if (stuff == WATER) {       // ponds and basins; they freeze over
		float frozen = smoothstep(0.35, 0.60, snow_amount);
		vec2 q = at.xz * 0.35 + vec2(world_time * 0.021, -world_time * 0.016);
		vec2 wave = vec2(texture(noise_tex, q).r - texture(noise_tex, q + vec2(0.02, 0.0)).r, texture(noise_tex, q).r - texture(noise_tex, q + vec2(0.0, 0.02)).r);
		NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(wave.x, 0.0, wave.y) * mix(0.9, 0.15, frozen));
		c = mix(c * 0.45, linear(vec3(0.72, 0.82, 0.88)) * mix(0.75, 1.1, cloud), frozen);
		rough = mix(0.05, 0.32, frozen);
	} else if (COLOR.r > 0.9) {
		c = vec3(0.75, 0.88, 0.97);
		rough = 0.08;
	} else {       // cut in blocks, with its depth and its cracks
		vec2 on = vec2(at.x + at.z, at.y);
		float deep = texture(noise_tex, on * 0.11 + own).r * 0.6 + texture(noise_tex, on * vec2(0.5, 0.9)).r * 0.4;
		c = mix(linear(vec3(0.34, 0.60, 0.72)), linear(vec3(0.78, 0.90, 0.96)), smoothstep(0.38, 0.64, deep));
		c = mix(c, vec3(0.85, 0.93, 0.97), 0.55 * smoothstep(0.06, 0.0, texture(noise_tex, on * 0.19).g));
		float joint = smoothstep(0.035, 0.0, min(abs(fract(at.y / 0.62) - 0.5), abs(fract(on.x / 1.7 + 0.5 * step(0.5, fract(at.y / 1.24))) - 0.5)) * 1.0);
		c *= 1.0 - 0.35 * joint;
		rough = mix(0.12, 0.5, smoothstep(0.4, 0.7, deep));
	}
	if (stuff < GLASS) {
		float cover = smoothstep(0.38, 0.72, lie.y + (cloud - 0.5) * 0.5) * smoothstep(0.05, 0.6, snow_amount);
		c = mix(c, linear(vec3(0.93, 0.95, 0.99)), cover);
		rough = mix(rough, 0.92, cover);
	}
	ALBEDO = c * dim;
	ROUGHNESS = rough;
	SPECULAR = stuff == GLASS || stuff >= ICE ? 0.7 : 0.3;
}
