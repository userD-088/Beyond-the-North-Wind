// What the year does to leaves and needles. Near trees and their far pictures share it, so nobody sees them change.

const vec3 GOLD[6] = { vec3(1.0), vec3(0.93, 0.66, 0.10), vec3(0.84, 0.30, 0.08), vec3(0.62, 0.38, 0.13), vec3(0.80, 0.68, 0.20), vec3(0.80, 0.60, 0.16) };

// leaf: 1 birch, 2 rowan, 3 oak, 4 willow, 5 hazel; own and twig are the luck of the tree and of the twig
vec3 turned(vec3 c, int leaf, float own, float twig) {
	float light = dot(c, vec3(0.30, 0.55, 0.15));
	float red = smoothstep(1.7, 3.0, c.r / max(c.g, 0.001));                  // berries stay red
	float t = smoothstep(0.0, 1.0, autumn_amount * 1.7 - own * 0.5 - twig * 0.25);
	vec3 gold = linear(mix(GOLD[leaf], GOLD[leaf] * vec3(1.0, 0.72, 0.8), own * own)) * light * 3.6;
	c = mix(c, c * vec3(1.18, 1.02, 0.80), twig * 0.35);
	return mix(c, gold, t * (1.0 - red));
}

vec3 needles(vec3 c, float own, float twig) {
	c *= mix(vec3(0.92, 1.02, 1.0), vec3(1.10, 1.02, 0.84), own);
	return c * (0.86 + 0.28 * twig);
}

const vec3 SNOW = vec3(0.80, 0.86, 0.95);
