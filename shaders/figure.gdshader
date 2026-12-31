shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
#include "common.gdshaderinc"

// INSTANCE_CUSTOM: x = stride (turns of the walk), y = action, z = what is in hand, w = progress of the action or of falling.
// The number in z counts hands up to 16 and dresses above.
// Actions: 0 stand, 1 walk, 2 run, 3 chop or strike, 4 brace, 5 shoot, 6 fallen, 7 work bent over, 8 sit
// In hand: 0 nothing, 1 spear and shield, 2 axe, 3 sack, 4 bow, 5 torch, 6 spear alone, 7 sledge collar, 8 rider lost
const vec3 COATS[14] = {
	vec3(0.80, 0.72, 0.58), vec3(0.42, 0.50, 0.62), vec3(0.66, 0.42, 0.28), vec3(0.48, 0.52, 0.36), vec3(0.72, 0.62, 0.42), vec3(0.55, 0.36, 0.40), vec3(0.60, 0.60, 0.62), vec3(0.36, 0.44, 0.50),
	vec3(0.42, 0.25, 0.15), vec3(0.24, 0.18, 0.15), vec3(0.62, 0.58, 0.54), vec3(0.66, 0.50, 0.30),
	vec3(0.42, 0.43, 0.46), vec3(0.25, 0.25, 0.28) };
const vec3 TRIMS[4] = { vec3(0.66, 0.16, 0.12), vec3(0.16, 0.55, 0.54), vec3(0.85, 0.60, 0.20), vec3(0.30, 0.32, 0.52) };
varying flat vec3 paint;
varying float glow;
varying float hide;

vec3 turn_x(vec3 p, vec3 joint, float a) {
	p -= joint;
	float c = cos(a), s = sin(a);
	return vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c) + joint;
}

vec3 turn_z(vec3 p, vec3 joint, float a) {
	p -= joint;
	float c = cos(a), s = sin(a);
	return vec3(p.x * c - p.y * s, p.x * s + p.y * c, p.z) + joint;
}

void vertex() {
	int limb = int(UV2.x + 0.5);
	int own = int(UV2.y + 0.5);
	float stride = INSTANCE_CUSTOM.x * 6.2832;
	int act = int(INSTANCE_CUSTOM.y + 0.5);
	int hand = int(INSTANCE_CUSTOM.z + 0.5) % 16;
	int dress = int(INSTANCE_CUSTOM.z + 0.5) / 16;
	float t = INSTANCE_CUSTOM.w;
	vec3 joint = CUSTOM0.xyz;
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	bool beast = limb >= 12 && limb <= 17;
	hide = 0.0;
	if ((limb == 6 && hand != 1 && hand != 6) || (limb == 11 && hand != 1) || (limb == 7 && hand != 2) || (limb == 8 && hand != 3) || (limb == 9 && hand != 4) || (limb == 10 && hand != 5)) {
		hide = 1.0;
	}
	if (hand == 8 && (limb == 17 || limb == 4)) {
		hide = 1.0;
	}
	if (own == 5 && hand != 7) {
		hide = 1.0;
	}
	float swing = act == 1 ? 0.55 : (act == 2 ? 0.95 : 0.0);
	float a = 0.0;
	float s = sin(stride);
	if (limb == 1) a = s * swing;
	else if (limb == 2) a = -s * swing;
	else if (limb == 3 || limb == 9) a = -s * swing * 0.8;
	else if (limb == 4 || limb == 6 || limb == 7 || limb == 10) a = s * swing * (hand == 1 || hand == 6 ? 0.15 : 0.8);
	else if (limb == 12) a = sin(stride) * swing;
	else if (limb == 13) a = sin(stride + (act == 2 ? 0.6 : 3.14)) * swing;
	else if (limb == 14) a = sin(stride + (act == 2 ? 3.0 : 4.71)) * swing;
	else if (limb == 15) a = sin(stride + (act == 2 ? 3.5 : 1.57)) * swing;
	else if (limb == 16) a = 0.35 * swing + 0.12 * sin(stride * 0.5 + world_time);
	bool right = limb == 4 || limb == 6 || limb == 7 || limb == 10;
	if (act == 3) {
		float blow = t < 0.45 ? smoothstep(0.0, 0.45, t) : 1.0 - smoothstep(0.45, 0.62, t);
		if (right) a = hand == 2 ? -2.4 * blow - 0.3 : -0.9 - 0.7 * blow;
		if (limb == 3 && hand == 2) a = -2.4 * blow - 0.3;
		if (limb == 0 || limb == 5 || limb == 11) a = 0.22 * (1.0 - blow);
	} else if (act == 4) {
		if (right) a = -0.55;
		if (limb == 1) a = -0.5;
		if (limb == 2) a = 0.45;
	} else if (act == 5) {
		if (limb == 3 || limb == 9) a = -1.5;
		if (limb == 4) a = -1.35 + 0.25 * smoothstep(0.6, 1.0, t);
	} else if (act == 7) {
		float bend = 0.55 + 0.15 * sin(world_time * 2.2 + stride);
		if (limb == 0 || limb == 5 || limb == 8) a = bend;
		if (limb == 3 || right) a = -0.7 + 0.5 * sin(world_time * 2.2 + stride);
	} else if (act == 8) {
		if (limb == 1 || limb == 2) a = -1.35;
		if (limb == 3 || limb == 4) a = -0.7;
	}
	if (a != 0.0) {
		p = turn_x(p, joint, a);
		n = turn_x(n, vec3(0.0), a);
	}
	// the spear comes down against riders and thrusts in a strike
	if (limb == 6 && (act == 3 || act == 4)) {
		vec3 grip = vec3(0.32, 0.95, 0.10);
		float low = 1.15;
		p = turn_x(VERTEX, grip, low);
		n = turn_x(NORMAL, vec3(0.0), low);
		float push = act == 3 ? (t < 0.45 ? -0.35 * smoothstep(0.0, 0.45, t) : 0.75 * (1.0 - smoothstep(0.62, 1.0, t)) - 0.35 * (1.0 - smoothstep(0.45, 0.6, t))) : 0.0;
		p += vec3(0.0, 0.05, push);
	}
	if (limb == 11) {        // the shield faces forward
		p = turn_x(p, joint, 1.45);
		n = turn_x(n, vec3(0.0), 1.45);
	}
	if (act == 8) {
		p.y -= 0.42;
	}
	p.y += abs(cos(stride)) * swing * 0.07;
	if (act == 6) {          // sinks down, then fades into the snow
		float k = smoothstep(0.0, 0.12, t);
		p = turn_x(p, vec3(0.0, 0.1, -0.2), -1.45 * k);
		n = turn_x(n, vec3(0.0), -1.45 * k);
		p.y += 0.12 * k;
		p.y -= smoothstep(0.6, 1.0, t) * 0.7;
	}
	VERTEX = hide > 0.5 ? vec3(0.0, -30.0, 0.0) : p;
	NORMAL = n;
	paint = own == 1 ? COATS[dress % 14] : (own == 2 ? TRIMS[(dress + dress / 4) % 4] : COLOR.rgb);
	glow = own == 3 ? 1.0 : 0.0;
}

void fragment() {
	vec3 c = linear(paint);
	float grain = texture(noise_tex, UV2 + VERTEX.xy * 0.4).b;
	c *= 0.85 + 0.25 * grain;
	ALBEDO = c;
	EMISSION = glow * linear(vec3(1.0, 0.55, 0.15)) * 5.0;
	ROUGHNESS = 0.9;
}
