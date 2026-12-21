class_name TimeOfDayController
extends Node
## Smoothly updates DirectionalLight3D, Sky, WorldEnvironment, fog, and evening lamps
## from GameTimeManager (05:00 dawn -> 06:00 sunrise -> 08:00 morning -> 12:00 midday -> 16:00+ dusk).

@export var sun_light: DirectionalLight3D
@export var world_environment: WorldEnvironment
@export var night_lamps_group: String = "night_lights"

# [minutes, pitch, yaw, sun energy/color, ambient energy, sky top/horizon, fog color, cloud light/shadow]
var _keys: Array = [
	[300.0, -14.0, 118.0, 0.22, Color(0.58, 0.68, 0.90), 0.35, Color(0.14, 0.20, 0.37), Color(0.38, 0.39, 0.52), Color(0.30, 0.34, 0.46), Color(0.48, 0.48, 0.64), Color(0.27, 0.28, 0.44)],
	[405.0, -29.0, 124.0, 0.70, Color(1.00, 0.86, 0.69), 0.54, Color(0.28, 0.50, 0.80), Color(0.82, 0.73, 0.63), Color(0.76, 0.72, 0.70), Color(0.98, 0.84, 0.74), Color(0.58, 0.55, 0.68)],
	[480.0, -44.0, 128.0, 0.84, Color(1.00, 0.96, 0.90), 0.58, Color(0.26, 0.54, 0.85), Color(0.74, 0.84, 0.92), Color(0.76, 0.86, 0.94), Color(0.99, 0.97, 0.94), Color(0.66, 0.72, 0.84)],
	[720.0, -72.0, 150.0, 0.98, Color(1.00, 0.99, 0.96), 0.63, Color(0.24, 0.56, 0.88), Color(0.78, 0.87, 0.94), Color(0.78, 0.88, 0.96), Color(1.00, 0.99, 0.97), Color(0.70, 0.77, 0.88)],
	[915.0, -34.0, 305.0, 0.82, Color(1.00, 0.88, 0.74), 0.56, Color(0.30, 0.49, 0.76), Color(0.85, 0.76, 0.65), Color(0.80, 0.76, 0.70), Color(1.00, 0.92, 0.80), Color(0.64, 0.62, 0.72)],
	[960.0, -22.0, 298.0, 0.71, Color(1.00, 0.79, 0.60), 0.47, Color(0.25, 0.41, 0.68), Color(0.86, 0.66, 0.55), Color(0.74, 0.62, 0.58), Color(1.00, 0.77, 0.60), Color(0.55, 0.47, 0.58)],
	[1080.0, -8.0, 290.0, 0.22, Color(0.45, 0.50, 0.76), 0.32, Color(0.10, 0.14, 0.28), Color(0.36, 0.28, 0.38), Color(0.22, 0.22, 0.32), Color(0.22, 0.22, 0.34), Color(0.11, 0.12, 0.22)],
]

var _sky_mat: ProceduralSkyMaterial = null
var _sky_shader_mat: ShaderMaterial = null
var _last_lighting_step := -1
var _night_lamps: Array[Node]
var _lamp_energy: Array[float] = []


func _ready() -> void:
	if world_environment and world_environment.environment and world_environment.environment.sky:
		var mat := world_environment.environment.sky.sky_material
		if mat is ProceduralSkyMaterial:
			_sky_mat = mat
		elif mat is ShaderMaterial:
			_sky_shader_mat = mat
	GameTimeManager.time_changed.connect(_on_time_changed)
	_night_lamps = get_tree().get_nodes_in_group(night_lamps_group)
	for lamp: Light3D in _night_lamps:
		_lamp_energy.append(lamp.light_energy)
	_on_time_changed(GameTimeManager.total_minutes, 0, 0)


func _on_time_changed(total_minutes: float, _h: int, _m: int) -> void:
	var step := floori(total_minutes * 4.0)
	if step != _last_lighting_step:
		_last_lighting_step = step
		_apply_for_minutes(step / 4.0)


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

	if _sky_shader_mat:
		var top: Color = (k0[6] as Color).lerp(k1[6], t)
		var horizon: Color = (k0[7] as Color).lerp(k1[7], t)
		_sky_shader_mat.set_shader_parameter("sky_top_color", top)
		_sky_shader_mat.set_shader_parameter("sky_horizon_color", horizon)
		_sky_shader_mat.set_shader_parameter("ground_horizon_color", horizon * 0.85)
		_sky_shader_mat.set_shader_parameter("ground_bottom_color", top * 0.55)
		_sky_shader_mat.set_shader_parameter("cloud_color", (k0[9] as Color).lerp(k1[9], t))
		_sky_shader_mat.set_shader_parameter("cloud_shadow_color", (k0[10] as Color).lerp(k1[10], t))

	var lamp_strength := 1.0 - smoothstep(345.0, 390.0, m) + smoothstep(1000.0, 1040.0, m)
	for i in range(_night_lamps.size()):
		var lamp := _night_lamps[i] as Light3D
		lamp.visible = lamp_strength > 0.001
		lamp.light_energy = _lamp_energy[i] * lamp_strength
