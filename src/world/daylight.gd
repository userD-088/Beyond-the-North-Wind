class_name Daylight extends Node3D
## Sun, moon, sky and season for any minute of the year. The whole year is one long arc of light,
## so that the raid falls into the starry night and the ice breaks up at sunrise.

## sun colour, sun, moon, ambient colour, ambient, sky high, sky low, glow, haze colour, haze, mist, lamps, stars
const MOODS := {
	"dawn": [Color(1.0, 0.77, 0.54), 2.0, 0.0, Color(0.64, 0.68, 0.84), 0.95, Color(0.36, 0.50, 0.72), Color(0.98, 0.79, 0.64), Color(0.85, 0.50, 0.28), Color(0.84, 0.80, 0.80), 0.0032, 1.0, 0.3, 0.0],
	"day": [Color(1.0, 0.94, 0.84), 2.3, 0.0, Color(0.62, 0.72, 0.90), 0.90, Color(0.22, 0.43, 0.74), Color(0.72, 0.83, 0.93), Color(0.34, 0.31, 0.24), Color(0.70, 0.79, 0.88), 0.0012, 0.0, 0.0, 0.0],
	"golden": [Color(1.0, 0.72, 0.42), 3.1, 0.0, Color(0.66, 0.63, 0.80), 0.95, Color(0.30, 0.41, 0.66), Color(1.0, 0.73, 0.45), Color(1.0, 0.56, 0.22), Color(0.96, 0.77, 0.58), 0.0018, 0.2, 0.45, 0.0],
	"dusk": [Color(1.0, 0.46, 0.28), 1.6, 0.05, Color(0.52, 0.48, 0.72), 0.85, Color(0.15, 0.18, 0.40), Color(0.90, 0.46, 0.40), Color(0.95, 0.36, 0.16), Color(0.52, 0.40, 0.54), 0.0025, 0.35, 1.0, 0.12],
	"night": [Color(1.0, 0.46, 0.28), 0.0, 0.75, Color(0.36, 0.42, 0.66), 0.62, Color(0.055, 0.085, 0.20), Color(0.16, 0.21, 0.36), Color.BLACK, Color(0.16, 0.21, 0.34), 0.0022, 0.4, 1.0, 0.9],
	"cold day": [Color(1.0, 0.85, 0.68), 1.7, 0.0, Color(0.58, 0.66, 0.90), 0.72, Color(0.33, 0.49, 0.75), Color(0.93, 0.84, 0.83), Color(0.75, 0.48, 0.32), Color(0.84, 0.84, 0.90), 0.0018, 0.1, 0.25, 0.0],
	"cold dusk": [Color(1.0, 0.48, 0.32), 1.2, 0.08, Color(0.46, 0.46, 0.80), 0.62, Color(0.14, 0.17, 0.42), Color(0.95, 0.52, 0.48), Color(1.0, 0.38, 0.20), Color(0.55, 0.44, 0.60), 0.0022, 0.15, 1.0, 0.2],
	"cold night": [Color(1.0, 0.48, 0.32), 0.0, 0.50, Color(0.34, 0.41, 0.66), 0.36, Color(0.040, 0.070, 0.18), Color(0.13, 0.19, 0.36), Color.BLACK, Color(0.13, 0.18, 0.33), 0.0016, 0.12, 1.0, 1.0],
}
## minute, mood, where the sun stands: degrees from north clockwise, degrees above the horizon
const YEAR := [
	[0.0, "dawn", 84.0, 9.0], [1.3, "day", 118.0, 26.0], [3.0, "day", 210.0, 34.0], [3.9, "golden", 262.0, 13.0], [4.4, "dusk", 284.0, 2.0], [4.75, "night", 310.0, -9.0],
	[4.98, "dusk", 40.0, -1.0], [5.3, "dawn", 62.0, 8.0], [6.3, "day", 110.0, 36.0], [8.3, "day", 236.0, 40.0], [9.5, "golden", 296.0, 15.0], [10.5, "golden", 312.0, 7.0], [10.9, "dusk", 322.0, 1.0],
	[11.02, "dusk", 80.0, -1.0], [11.3, "dawn", 92.0, 9.0], [12.0, "day", 140.0, 25.0], [13.1, "golden", 228.0, 17.0], [14.1, "golden", 252.0, 8.0], [14.5, "dusk", 264.0, 1.0], [14.8, "night", 282.0, -9.0],
	[15.1, "night", 112.0, -9.0], [15.3, "cold dusk", 122.0, 2.0], [15.6, "cold day", 145.0, 12.0], [16.2, "cold day", 205.0, 13.0], [16.5, "cold dusk", 228.0, 3.0], [16.8, "cold night", 246.0, -9.0],
	[19.3, "cold night", 94.0, -9.0], [19.65, "cold dusk", 100.0, 1.0], [20.0, "dawn", 104.0, 8.0], [30.0, "dawn", 108.0, 11.0] ]
const MOON := Vector2(236.0, 38.0)
const USUAL := 62.0

static var reach := USUAL        # metres from the eye to what it looks at: haze and shadows make room for it

var env := Environment.new()
var sun := DirectionalLight3D.new()
var moon := DirectionalLight3D.new()
var dome := DirectionalLight3D.new()     # the light of the whole sky, from above
var fog := ShaderMaterial.new()
var bank := FogVolume.new()     # morning mist on the river
var minute := 0.0
var lamps := 0.0
var stars := 0.0
var snow := 0.0                 # these five run from 0 to 1 and go to the shaders as well
var leaves := 0.0
var autumn := 0.0
var ice := 0.0
var thaw := 0.0
var after_winter := false       # the river is still full of ice when this spring begins
var sun_from := -1.0            # set for the title picture, where the sun stands where it looks best
var storm := 0.0
var flakes := GPUParticles3D.new()


func _init() -> void:
	var node := WorldEnvironment.new()
	node.environment = env
	add_child(node)
	var sky := Sky.new()
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/sky.gdshader")
	sky.sky_material = material
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.12
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.04
	env.adjustment_contrast = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.2
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 90.0
	env.fog_depth_end = 900.0
	env.fog_depth_curve = 0.9
	env.fog_light_energy = 0.7
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.0
	env.fog_sun_scatter = 0.05
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0
	env.volumetric_fog_length = 220.0
	env.volumetric_fog_ambient_inject = 0.5
	for light: DirectionalLight3D in [sun, moon]:
		light.shadow_enabled = true
		light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		light.directional_shadow_blend_splits = true
		light.directional_shadow_max_distance = 220.0
		light.shadow_blur = 1.3
		light.light_angular_distance = 0.6
		add_child(light)
	dome.rotation = Vector3(-PI / 2, 0, 0)
	dome.light_specular = 0.0
	add_child(dome)
	moon.light_color = Color(0.70, 0.79, 1.0)
	moon.rotation = _turn(MOON.x, MOON.y)
	fog.shader = preload("res://shaders/mist.gdshader")
	bank.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	bank.size = Vector3(900, 9, 74)
	bank.position = Vector3(0, 3.4, -34)
	bank.material = fog
	add_child(bank)
	_make_snowfall()
	add_to_group("quality")
	set_quality(Game.quality())


func set_quality(level: int) -> void:
	env.volumetric_fog_enabled = level > 0
	env.ssao_enabled = level > 0
	env.glow_enabled = level > 0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if level > 0 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_mode = sun.directional_shadow_mode


## Flakes drift in a box in front of the camera and move with it.
func _make_snowfall() -> void:
	var way := ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(34, 5, 34)
	way.direction = Vector3(-0.35, -1, 0.1)
	way.spread = 12.0
	way.initial_velocity_min = 1.4
	way.initial_velocity_max = 2.6
	way.gravity = Vector3.ZERO
	way.scale_min = 0.6
	way.scale_max = 1.5
	way.turbulence_enabled = true
	way.turbulence_noise_strength = 0.35
	way.turbulence_noise_scale = 3.0
	var flake := QuadMesh.new()
	flake.size = Vector2(0.075, 0.075)
	flakes.draw_pass_1 = flake
	flakes.material_override = ShaderMaterial.new()
	flakes.material_override.shader = preload("res://shaders/snowflake.gdshader")
	flakes.process_material = way
	flakes.amount = 1800
	flakes.lifetime = 12.0
	flakes.preprocess = 12.0
	flakes.local_coords = false
	flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flakes.visibility_aabb = AABB(Vector3(-60, -50, -60), Vector3(120, 80, 120))
	flakes.emitting = false
	add_child(flakes)


## Light from this side: a rotation for a directional light.
static func _turn(azimuth: float, elevation: float) -> Vector3:
	return Vector3(deg_to_rad(-elevation), deg_to_rad(180.0 - azimuth), 0.0)


static func towards(azimuth: float, elevation: float) -> Vector3:
	var a := deg_to_rad(azimuth)
	var e := deg_to_rad(elevation)
	return Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e))


static func _curve(points: Array, x: float) -> float:
	for i in range(1, points.size()):
		if x < points[i][0]:
			return lerpf(points[i - 1][1], points[i][1], smoothstep(points[i - 1][0], points[i][0], x))
	return points[-1][1]


## Sets the whole scene to a minute of the year (0..20, a little more once the ice is breaking).
func show_minute(m: float) -> void:
	minute = m
	var i := 1
	while i < YEAR.size() - 1 and YEAR[i][0] <= m:
		i += 1
	var a: Array = YEAR[i - 1]
	var b: Array = YEAR[i]
	var t := clampf((m - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	var mix := []
	for k in 13:
		var from: Variant = MOODS[a[1]][k]
		var to: Variant = MOODS[b[1]][k]
		mix.append((from as Color).lerp(to, t) if from is Color else lerpf(from, to, t))
	var azimuth: float = lerpf(a[2], b[2], t) if absf(a[2] - b[2]) < 180.0 else (a[2] if t < 0.5 else b[2])
	var elevation: float = lerpf(a[3], b[3], t)
	if sun_from >= 0.0:
		azimuth = sun_from
	if a[1] in ["night", "cold night"] and b[1] in ["night", "cold night"]:
		elevation = -9.0
	sun.rotation = _turn(azimuth, maxf(elevation, 3.0))
	sun.light_color = mix[0]
	sun.light_energy = mix[1] * smoothstep(-1.5, 4.0, elevation)
	sun.visible = sun.light_energy > 0.01
	moon.light_energy = mix[2]
	moon.visible = not sun.visible and moon.light_energy > 0.01
	env.ambient_light_color = mix[3]
	env.ambient_light_energy = mix[4] * 0.62
	dome.light_color = (mix[5] as Color).lerp(mix[6], 0.55).lerp(Color.WHITE, 0.15)
	dome.light_energy = mix[4] * 0.42
	env.fog_light_color = mix[8]
	env.fog_density = clampf(mix[9] * 260.0, 0.0, 0.95)
	env.fog_depth_begin = _clear()
	env.fog_depth_end = _blind()
	var g := func(key: String, value: Variant) -> void: RenderingServer.global_shader_parameter_set(key, value)
	var rgb := func(c: Color) -> Vector3:
		c = c.srgb_to_linear()
		return Vector3(c.r, c.g, c.b)
	g.call("sky_high", rgb.call(mix[5]))
	g.call("sky_low", rgb.call(mix[6]))
	g.call("sun_glow", rgb.call(mix[7]) * smoothstep(-8.0, 3.0, elevation))
	g.call("sun_dir", towards(azimuth, elevation))
	g.call("moon_dir", towards(MOON.x, MOON.y))
	g.call("cloud_shade", 0.34 * smoothstep(4.0, 22.0, elevation))
	lamps = mix[11]
	stars = mix[12]
	g.call("lamp_amount", mix[11])
	g.call("star_amount", mix[12])
	snow = _curve([[0.0, 0.42], [1.1, 0.0], [14.3, 0.0], [15.15, 1.0], [19.6, 1.0], [20.5, 0.75]], m)
	leaves = _curve([[0.4, 0.0], [2.6, 1.0], [12.9, 1.0], [14.9, 0.0], [20.0, 0.0]], m)
	autumn = _curve([[2.0, 0.0], [10.8, 0.0], [12.3, 1.0], [15.5, 1.0], [15.6, 0.0]], m)
	ice = _curve([[14.9, 0.0], [15.24, 1.0], [30.0, 1.0]], m)
	thaw = _curve([[19.98, 0.0], [21.2, 1.0]], m)
	if after_winter and m < 1.6:
		snow = _curve([[0.0, 0.85], [1.4, 0.0]], m)
		ice = _curve([[1.15, 1.0], [1.5, 0.0]], m)
		thaw = _curve([[0.0, 0.0], [1.15, 1.0]], m)
	g.call("snow_amount", snow)
	g.call("leaf_amount", leaves)
	g.call("autumn_amount", autumn)
	g.call("ice_amount", ice)
	g.call("thaw_amount", thaw)
	fog.set_shader_parameter("amount", mix[10])
	# it snows until the ice bears, then the sky clears for the long night
	show_snowfall(maxf(_curve([[14.5, 0.0], [15.0, 1.0], [15.9, 0.8], [16.5, 0.0]], m), storm))


## Metres to where the haze begins, and to where one sees nothing else.
static func _clear() -> float:
	return maxf(90.0, reach * 0.86)


static func _blind() -> float:
	return _clear() + 810.0 + maxf(reach - 150.0, 0.0) * 1.4


## Shadows are sharpest where there is something to see: between the nearest and the farthest ground in the picture.
func _spread_shadows(eye: Camera3D) -> void:
	var pitch := asin(clampf(eye.global_basis.z.y, 0.05, 1.0))
	var half := deg_to_rad(eye.fov * 0.5)
	var high := reach * sin(pitch)
	var near := high / sin(minf(pitch + half, PI / 2))
	var end := clampf(high / sin(maxf(pitch - half, 0.03)), maxf(220.0, near * 2.5), maxf(260.0, reach * 2.3))
	var step := pow(end / near, 0.25)
	for light: DirectionalLight3D in [sun, moon]:
		light.directional_shadow_max_distance = end
		if light.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS:
			light.directional_shadow_split_1 = near * step * step / end
		else:
			light.directional_shadow_split_1 = near * step / end
			light.directional_shadow_split_2 = near * step * step / end
			light.directional_shadow_split_3 = near * step * step * step / end


## A storm hides the sky and everything beyond a stone's throw. Comes after show_minute().
func show_storm(share: float) -> void:
	env.fog_depth_begin = lerpf(_clear(), 3.0, share)
	env.fog_depth_end = lerpf(_blind(), 95.0, sqrt(share))
	env.fog_density = lerpf(env.fog_density, 1.0, smoothstep(0.0, 0.9, share))
	env.fog_sky_affect = share
	env.fog_light_color = env.fog_light_color.lerp(Color(0.30, 0.34, 0.46), share)
	stars *= 1.0 - share
	RenderingServer.global_shader_parameter_set("star_amount", stars)
	storm = share                  # show_minute() lets it snow
	flakes.speed_scale = 1.0 + 2.2 * share


func show_snowfall(share: float) -> void:
	flakes.emitting = share > 0.02
	flakes.amount_ratio = clampf(share, 0.02, 1.0)


func _process(_dt: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye:
		_spread_shadows(eye)
	if eye and flakes.emitting:
		flakes.global_position = eye.global_position - eye.global_basis.z * 22.0 + Vector3(0, 12, 0)
	RenderingServer.global_shader_parameter_set("world_time", fmod(Time.get_ticks_msec() / 1000.0, 3600.0))
