shader_type fog;
global uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float world_time;
uniform float amount = 0.0;

void fog() {
	vec3 p = WORLD_POSITION;
	float n = textureLod(noise_tex, p.xz * 0.012 + vec2(world_time * 0.0022, 0.0), 0.0).r * 0.65 + textureLod(noise_tex, p.xz * 0.041 - vec2(world_time * 0.004, p.y * 0.02), 0.0).r * 0.35;
	float low = 1.0 - smoothstep(-0.2, 6.5, p.y);
	float side = 1.0 - smoothstep(0.6, 1.0, abs(UVW.z * 2.0 - 1.0));
	DENSITY = amount * low * side * smoothstep(0.35, 0.85, n) * 0.055;
	ALBEDO = vec3(1.0);
}
