shader_type sky;
#include "common.gdshaderinc"

uniform sampler2D shape : filter_linear_mipmap, repeat_disable;
uniform vec4 shape_at = vec4(0.0);        // azimuth, height, width in radians, and how clearly it shows

void sky() {
	if (AT_CUBEMAP_PASS) {
		COLOR = sky_low;
	} else {
		vec3 d = normalize(EYEDIR);
		float disc = smoothstep(0.99985, 0.99992, dot(d, sun_dir));
		COLOR = sky_base(d, 0.0) + stars(d, 1.0, length(fwidth(d)) * 0.7) + sun_glow * disc * 6.0;
		if (shape_at.w > 0.0) {
			// drawn into the clouds, with frayed edges
			vec2 p = vec2(atan(d.x, -d.z) - shape_at.x, asin(d.y) - shape_at.y) / shape_at.z;
			vec2 fray = vec2(textureLod(noise_tex, p * 0.5 + world_time * 0.002, 0.0).r, textureLod(noise_tex, p * 0.5 + 0.4 - world_time * 0.0015, 0.0).r) - 0.5;
			vec2 uv = p + 0.5 + fray * 0.028;
			float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
			float seen = textureLod(shape, vec2(uv.x, 1.0 - uv.y), 1.5).r * inside * smoothstep(0.0, 0.30, uv.y);
			seen *= 0.62 + 0.75 * textureLod(noise_tex, p * 0.9 + vec2(world_time * 0.003, 0.2), 0.0).r;
			COLOR = mix(COLOR, COLOR * vec3(0.50, 0.46, 0.66) + sky_high * 0.18, clamp(seen * shape_at.w, 0.0, 1.0));
		}
	}
}
