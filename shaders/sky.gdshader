shader_type sky;
#include "common.gdshaderinc"

void sky() {
	if (AT_CUBEMAP_PASS) {
		COLOR = sky_low;
	} else {
		vec3 d = normalize(EYEDIR);
		float disc = smoothstep(0.99985, 0.99992, dot(d, sun_dir));
		COLOR = sky_base(d) + stars(d, 1.0, length(fwidth(d)) * 0.7) + sun_glow * disc * 6.0;
	}
}
