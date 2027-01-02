class_name Ear extends Node3D
## What the valley sounds like: wind, water, birds and fire, depending on the season and on where the camera is.

const LOUDEST := {"wind": 0.42, "river": 0.30, "birds": 0.30, "crickets": 0.07, "fire": 0.55, "hooves": 0.85, "falls": 0.55, "stonesong": 0.75}

var land: Land
var light: Daylight
var fire := Vector2.INF            # where the great fire burns
var burning := 0.0                 # how high it burns, 0..1
var water := Vector2.INF           # where it falls from a rock
var stone := Vector2.INF           # where one sings
var singing := 0.0                 # 0..1
var blowing := 0.0                 # how much harder the wind blows than it always does
var riders := Vector2.INF          # the middle of all galloping horses
var galloping := 0.0               # 0..1

var _voices := {}                  # name -> player
var _owl := 20.0


func _init(valley: Land, day: Daylight) -> void:
	land = valley
	light = day


func _ready() -> void:
	for name: String in LOUDEST:
		_voices[name] = Sound.loop(self, name)


func _process(dt: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	var at := eye.global_position
	var high := smoothstep(12.0, 95.0, at.y - land.height(at.x, at.z))
	var night := smoothstep(0.1, 0.6, light.stars)
	var river := maxf(land.shore(at.x, at.z), 0.0) + 13.0 + at.y - land.height(at.x, at.z)
	var loud := {
		"wind": 0.22 + 0.35 * high + 0.35 * light.snow * (1.0 - 0.5 * night) + 0.12 * light.autumn + 0.6 * blowing,
		"river": (1.0 - light.ice * (1.0 - light.thaw)) / (1.0 + pow(river / 38.0, 2.0)),
		"birds": light.leaves * (1.0 - light.autumn) * (1.0 - night) * (1.0 - 0.5 * high),
		"crickets": light.leaves * (1.0 - 0.6 * light.autumn) * smoothstep(0.2, 0.7, light.lamps) * (1.0 - 0.8 * high),
		"fire": burning * _near(at, fire, 16.0),
		"hooves": galloping * _near(at, riders, 34.0),
		"falls": _near(at, water, 26.0) * (1.0 - light.ice),
		"stonesong": singing * _near(at, stone, 45.0),
	}
	for name: String in _voices:
		var p: AudioStreamPlayer = _voices[name]
		p.volume_linear = lerpf(p.volume_linear, clampf(loud[name], 0.0, 1.0) * LOUDEST[name], 1.0 - exp(-dt * 2.5))
	_owl -= dt
	if _owl < 0.0:
		_owl = randf_range(25.0, 70.0)
		if night > 0.8 and galloping == 0.0:
			Sound.ui("owl")


func _near(at: Vector3, place: Vector2, reach: float) -> float:
	return 1.0 / (1.0 + at.distance_squared_to(land.ground(place)) / (reach * reach)) if place.is_finite() else 0.0
