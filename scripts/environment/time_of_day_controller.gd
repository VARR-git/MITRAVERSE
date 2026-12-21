class_name TimeOfDayController
extends Node
## Smoothly updates DirectionalLight3D, Sky, WorldEnvironment, fog, and evening lamps
## from GameTimeManager (05:00 dawn -> 06:00 sunrise -> 08:00 morning -> 12:00 midday -> 16:00+ dusk).

@export var sun_light: DirectionalLight3D
@export var world_environment: WorldEnvironment
@export var night_lamps_group: String = "night_lights"

# Keyframe table: [minutes, sun_pitch_deg, sun_yaw_deg, sun_energy, sun_color, ambient_energy, sky_top, sky_horizon, fog_color, lamps_on]
var _keys: Array = [
	[300.0, -14.0, 118.0, 0.35, Color(0.58, 0.64, 0.88), 0.42, Color(0.16, 0.22, 0.42), Color(0.42, 0.38, 0.50), Color(0.30, 0.34, 0.46), true],  # 05:00 dawn
	[360.0, -24.0, 122.0, 1.05, Color(1.00, 0.80, 0.58), 0.65, Color(0.28, 0.50, 0.82), Color(0.95, 0.74, 0.54), Color(0.76, 0.72, 0.70), false], # 06:00 sunrise
	[480.0, -44.0, 128.0, 1.55, Color(1.00, 0.96, 0.90), 0.85, Color(0.26, 0.56, 0.90), Color(0.74, 0.86, 0.96), Color(0.76, 0.86, 0.94), false], # 08:00 morning
	[720.0, -72.0, 150.0, 1.70, Color(1.00, 0.99, 0.96), 0.92, Color(0.24, 0.58, 0.94), Color(0.78, 0.90, 0.98), Color(0.78, 0.88, 0.96), false], # 12:00 midday
	[915.0, -34.0,  -55.0, 1.32, Color(1.00, 0.86, 0.68), 0.74, Color(0.30, 0.50, 0.82), Color(0.92, 0.78, 0.60), Color(0.80, 0.76, 0.70), false], # 15:15 warm afternoon
	[960.0, -22.0,  -62.0, 1.05, Color(1.00, 0.72, 0.46), 0.58, Color(0.24, 0.40, 0.70), Color(0.95, 0.64, 0.44), Color(0.74, 0.62, 0.58), false], # 16:00 golden afternoon
	[1080.0, -8.0,  -70.0, 0.25, Color(0.45, 0.50, 0.76), 0.32, Color(0.10, 0.14, 0.28), Color(0.36, 0.28, 0.38), Color(0.22, 0.22, 0.32), true],  # 18:00 evening
]

var _sky_mat: ProceduralSkyMaterial = null
var _last_lamps_on: bool = true


func _ready() -> void:
	if world_environment and world_environment.environment and world_environment.environment.sky:
		var mat := world_environment.environment.sky.sky_material
		if mat is ProceduralSkyMaterial:
			_sky_mat = mat
	GameTimeManager.time_changed.connect(_on_time_changed)
	_apply_for_minutes(GameTimeManager.total_minutes)


func _on_time_changed(total_minutes: float, _h: int, _m: int) -> void:
	_apply_for_minutes(total_minutes)


func _apply_for_minutes(m: float) -> void:
	var k0: Array = _keys[0]
	var k1: Array = _keys[_keys.size() - 1]
	for i in range(_keys.size() - 1):
		if m >= _keys[i][0] and m <= _keys[i + 1][0]:
			k0 = _keys[i]
			k1 = _keys[i + 1]
			break
	var span: float = maxf(float(k1[0]) - float(k0[0]), 1.0)
	var t: float = clampf((m - float(k0[0])) / span, 0.0, 1.0)

	if sun_light:
		sun_light.rotation_degrees = Vector3(
			lerpf(k0[1], k1[1], t),
			lerpf(k0[2], k1[2], t),
			0.0
		)
		sun_light.light_energy = lerpf(k0[3], k1[3], t)
		sun_light.light_color = (k0[4] as Color).lerp(k1[4], t)

	if world_environment and world_environment.environment:
		var env := world_environment.environment
		env.ambient_light_energy = lerpf(k0[5], k1[5], t)
		env.fog_light_color = (k0[8] as Color).lerp(k1[8], t)

	if _sky_mat:
		_sky_mat.sky_top_color = (k0[6] as Color).lerp(k1[6], t)
		_sky_mat.sky_horizon_color = (k0[7] as Color).lerp(k1[7], t)
		_sky_mat.ground_horizon_color = (k0[7] as Color).lerp(k1[7], t) * 0.85

	var lamps_on: bool = m < 375.0 or m >= 1020.0
	if lamps_on != _last_lamps_on:
		_last_lamps_on = lamps_on
		for lamp in get_tree().get_nodes_in_group(night_lamps_group):
			if lamp is Light3D:
				(lamp as Light3D).visible = lamps_on
