shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "common.gdshaderinc"

// Everything made by hands. The mesh says what it is made of (UV2.x) and in which order it was put up (UV2.y).
instance uniform float built : hint_range(0.0, 1.0) = 1.0;
instance uniform float hearth : hint_range(0.0, 1.0) = 1.0;
varying flat int stuff;                 // see Kit.Stuff
varying vec3 at;
varying vec3 up;

void vertex() {
	stuff = int(UV2.x + 0.5);
	float since = built * 1.03 - UV2.y;
	if (since <= 0.0 || (stuff == 2 && snow_amount < 0.02) || (stuff == 8 && (snow_amount < 0.5 || COLOR.a > snow_amount))) {
		VERTEX = vec3(0.0, -9.0, 0.0);
	} else {
		VERTEX.y += (1.0 - smoothstep(0.0, 0.05, since)) * 1.4 * step(built, 0.999);
		if (stuff == 2) {
			VERTEX.y += COLOR.a * snow_amount;
		}
	}
	at = VERTEX;
	up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

vec3 bump(vec3 n, vec3 pos, float h) {
	vec3 dx = dFdx(pos), dy = dFdy(pos);
	vec3 r1 = cross(dy, n), r2 = cross(n, dx);
	float det = dot(dx, r1);
	return normalize(abs(det) * n - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
}

void fragment() {
	vec3 c = linear(COLOR.rgb);
	float near = smoothstep(75.0, 15.0, -VERTEX.z);
	float rough = 0.85;
	float cloud = texture(noise_tex, at.xz * 0.09 + at.y * 0.05).r;
	if (stuff == 0 || stuff == 6) {
		float g = texture(noise_tex, UV * vec2(0.16, 0.55)).b;
		float g2 = texture(noise_tex, UV * vec2(0.5, 2.3) + 0.37).b;
		c *= 0.50 + 0.52 * g + 0.34 * g2;
		NORMAL = bump(NORMAL, VERTEX, (g * 0.010 + g2 * 0.006) * near);
		c *= mix(0.70, 1.0, smoothstep(0.0, 1.1, at.y + cloud * 0.5));
		rough = 0.72;
	} else if (stuff == 1) {
		float flicker = 0.92 + 0.08 * sin(world_time * 7.0 + at.x * 5.0) * sin(world_time * 4.3 + at.z * 3.0);
		EMISSION = linear(vec3(1.0, 0.66, 0.27)) * 3.4 * lamp_amount * hearth * flicker;
		c = mix(c, vec3(0.02), 0.3);
		rough = 0.25;
	} else if (stuff == 2) {
		c = mix(vec3(0.80, 0.86, 0.95), vec3(0.94, 0.96, 0.99), cloud);
		rough = 0.95;
	} else if (stuff == 3) {
		c *= 0.65 + 0.6 * texture(noise_tex, (at.xy + at.z) * 0.35).r;
		rough = 0.95;
	} else if (stuff == 4) {
		c *= 0.8 + 0.35 * texture(noise_tex, UV * 0.8).b;
		rough = 1.0;
	} else if (stuff == 5) {
		float glow = texture(noise_tex, at.xz * 0.9 + vec2(0.0, world_time * 0.05)).r;
		EMISSION = linear(vec3(1.0, 0.36, 0.08)) * (1.5 + 5.0 * glow) * hearth;
		c *= 0.1;
	} else if (stuff == 7) {
		METALLIC = 0.6;
		rough = 0.45;
	} else if (stuff == 8) {
		c = vec3(0.75, 0.88, 0.97);
		rough = 0.08;
	}
	if (stuff != 1 && stuff != 2 && stuff != 5 && stuff != 8) {
		float cover = smoothstep(0.35, 0.75, normalize(up).y + (cloud - 0.5) * 0.4) * smoothstep(0.05, 0.6, snow_amount);
		c = mix(c, vec3(0.86, 0.90, 0.97), cover);
		rough = mix(rough, 0.95, cover);
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
