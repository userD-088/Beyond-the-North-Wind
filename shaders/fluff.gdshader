shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled, fog_disabled, skip_vertex_transform;
#include "common.gdshaderinc"

// Seeds of the feather grass: the wind carries them past, and when it rests they only hang in the air.
uniform vec2 drift;             // metres it has carried them so far
uniform vec3 middle;
uniform float side = 64.0;
varying float thin;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	vec2 p = fract(own.xy + drift * (0.75 + 0.5 * own.z) / side) - 0.5;
	thin = 1.0 - smoothstep(0.36, 0.5, max(abs(p.x), abs(p.y)));
	vec3 at = middle + vec3(p.x * side, 0.3 + 7.5 * own.w * own.w + 0.35 * sin(world_time * (0.7 + own.z) + own.x * 40.0), p.y * side);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	thin *= smoothstep(3.0, 8.0, -VERTEX.z);
	vec2 way = (VIEW_MATRIX * vec4(blow.x, 0.0, blow.y, 0.0)).xy;
	way = length(way) > 0.02 ? normalize(way) : vec2(1.0, 0.0);
	VERTEX.xy += way * (UV.x - 0.5) * (0.05 + 0.34 * length(blow) * own.z) + vec2(-way.y, way.x) * (UV.y - 0.5) * 0.045;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	ALBEDO = mix(sky_low, vec3(1.0), 0.4) + sun_glow * 0.35;
	ALPHA = (1.0 - smoothstep(0.2, 1.0, length(UV * 2.0 - 1.0))) * 0.6 * thin;
}
