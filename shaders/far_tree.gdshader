shader_type spatial;
render_mode cull_disabled, world_vertex_coords, alpha_to_coverage, diffuse_lambert_wrap, specular_disabled;
#include "common.gdshaderinc"
#include "season.gdshaderinc"

// Trees in the distance: pictures of the near ones from eight sides and three heights (tools/far_trees.gd), always turned towards whoever looks.
// The sun looks at them too: they throw the shadows of all trees, near and far, for two triangles each.
uniform sampler2DArray looks : source_color, filter_linear_mipmap, repeat_disable;     // colour, a: outline
uniform sampler2DArray forms : filter_linear_mipmap, repeat_disable;                   // rg normal as seen, b leaves or needles, a light
uniform float from = 140.0;
uniform vec4 sizes[10];          // metres wide, metres tall, layer, kind of leaf (0 stays green)
varying flat float layer;
varying flat float bare;         // the layer with the empty twigs
varying flat vec2 frame;
varying flat vec3 right;
varying flat vec3 up;
varying flat vec3 back;
varying flat float own;
varying flat int leaf;
varying flat float dim;
varying vec3 out_of;             // from the middle of the crown to here

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	own = hash1(floor(root.xz * 4.0));
	dim = clouded(root.xz);
	vec4 s = sizes[int(INSTANCE_CUSTOM.x + 0.5)];
	layer = s.z;
	leaf = int(s.w + 0.5);
	bare = leaf > 0 ? layer + 1.0 : layer;
	float scale = length(MODEL_MATRIX[1].xyz);
	vec3 middle = root + vec3(0.0, (s.y * 0.5 - 0.5) * scale, 0.0);
	bool sun = PROJECTION_MATRIX[3][3] == 1.0;                      // drawn for the shadows: look from the light
	back = sun ? INV_VIEW_MATRIX[2].xyz : normalize(INV_VIEW_MATRIX[3].xyz - middle);
	right = normalize(cross(vec3(0.0, 1.0, 0.0), back));
	up = cross(back, right);
	vec2 near = MODEL_MATRIX[0].xz;                                 // the tree's own turn chooses the side
	float yaw = atan(back.x, back.z) - atan(-near.y, near.x);
	frame.x = mod(floor(yaw / TAU * 8.0 + 0.5 + (fract(own * 7.0) - 0.5) * 0.7), 8.0);
	frame.y = clamp(floor(asin(clamp(back.y, -1.0, 1.0)) / radians(24.0) - 0.13 + fract(own * 13.0) * 0.6), 0.0, 2.0);
	float away = distance(root, MAIN_CAM_INV_VIEW_MATRIX[3].xyz) + own * 9.0;
	vec2 q = vec2(UV.x - 0.5, 0.5 - UV.y) * s.xy * scale;
	VERTEX = away < from && !sun ? vec3(0.0, -99.0, 0.0) : middle + right * q.x + up * q.y + back * (sun ? 0.0 : 0.4 * scale);
	NORMAL = back;
	out_of = right * q.x + up * q.y;
}

void fragment() {
	vec2 uv = (frame + UV) / vec2(8.0, 3.0);
	bool leafy = leaf == 0 || leaf_amount > 0.12 + 0.76 * fract(own * 5.0 + floor(UV.y * 5.0) * 0.23);
	vec3 where = vec3(uv, leafy ? layer : bare);
	vec4 t = texture(looks, where);
	float lod = textureQueryLod(looks, uv).x;
	ALPHA = t.a * (1.0 + max(lod, 0.0) * 0.25);
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ALPHA_ANTIALIASING_EDGE = 0.10;
	ALPHA_TEXTURE_COORDINATE = vec2(0.0);
	vec4 f = texture(forms, where);
	vec2 d = f.rg * 2.0 - 1.0;
	vec3 n = normalize(right * d.x + up * d.y + back * sqrt(max(1.0 - dot(d, d), 0.03)));
	vec3 c = t.rgb;
	float green = f.b;
	float twig = fract(own * 3.0 + f.a * 2.0);
	if (leaf == 0) {
		c = mix(c, needles(c, own, 0.5), green);
	} else if (leafy) {
		c = mix(c, turned(c, leaf, own, twig), green);
	}
	float cover = smoothstep(0.05, 0.7, snow_amount);
	float load = cover * smoothstep(0.30, 0.80, n.y * 0.72 + (texture(noise_tex, UV * 0.6 + own * 7.0).r - 0.5) * 0.9 + (f.a - 0.6) * 0.5);
	load = leafy ? load : cover * 0.45;
	ALBEDO = mix(c, SNOW, load) * dim;
	BACKLIGHT = c * green * (leaf == 0 ? 0.35 : 0.85) * (1.0 - load);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz) * (FRONT_FACING ? 1.0 : -1.0);
	// the flat picture that throws the shadow must not cut this one in two; what others throw falls on a round, ragged crown
	vec3 light = lamp_of_heaven();
	LIGHT_VERTEX = VERTEX + mat3(VIEW_MATRIX) * (light * (max(-dot(out_of, light), 0.0) + 0.4 + 2.4 * f.a) + back * sqrt(max(1.0 - dot(d, d), 0.0)) * 2.2);
	ROUGHNESS = 0.9;
	AO = f.a;
	AO_LIGHT_AFFECT = 0.55;
}
