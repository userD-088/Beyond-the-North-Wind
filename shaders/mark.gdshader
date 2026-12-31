shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Signs on the ground: 0 ring, 1 field, 2 arrow, 3 dot.
#include "common.gdshaderinc"

varying flat int kind;
varying flat vec4 paint;

void vertex() {
	kind = int(INSTANCE_CUSTOM.x + 0.5);
	paint = COLOR;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float soft = max(fwidth(r), 0.001) * 1.2;
	float a;
	if (kind == 0) {
		a = smoothstep(0.80 - soft, 0.80, r) * (1.0 - smoothstep(1.0 - soft, 1.0, r)) + 0.16 * (1.0 - smoothstep(0.80 - soft, 0.80, r));
	} else if (kind == 1) {
		float edge = max(abs(p.x), abs(p.y));
		a = 0.45 * (1.0 - smoothstep(0.86, 0.92, edge)) + 0.4 * smoothstep(0.72, 0.78, edge) * (1.0 - smoothstep(0.86, 0.92, edge));
	} else if (kind == 2) {
		float v = p.y + abs(p.x) * 0.8;
		a = smoothstep(-0.35, -0.28, v) * (1.0 - smoothstep(0.18, 0.25, v)) * (1.0 - smoothstep(0.75, 0.85, abs(p.x)));
	} else {
		a = 1.0 - smoothstep(0.55 - soft, 0.55, r);
	}
	ALBEDO = linear(paint.rgb);
	ALPHA = a * paint.a;
}
