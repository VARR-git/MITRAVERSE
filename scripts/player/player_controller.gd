class_name PlayerController
extends "res://scripts/core/walking_character.gd"
## Responsive third-person player controller with SpringArm3D camera, smooth acceleration,
## animation state driver, interaction ray/overlap detector, and fall respawn recovery.

signal interaction_target_changed(prompt: String)

@export var walk_speed: float = 4.2
@export var jog_speed: float = 5.8
@export var run_speed: float = 7.4
@export var acceleration: float = 16.0
@export var deceleration: float = 18.0
@export var jump_velocity: float = 5.4
@export var rotation_speed: float = 10.0
@export var fall_respawn_y: float = -8.0

var spawn_position: Vector3 = Vector3(-13.8, 0.25, 55.2)
var controls_enabled: bool = false
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var _was_on_floor: bool = true
var _action_anim_timer: float = 0.0
var _step_timer: float = 0.0
var _current_anim: String = ""
var _current_interactable: InteractableArea = null
var _seated: bool = false

@onready var model_pivot: Node3D = $ModelPivot
@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var interact_sensor: Area3D = $InteractSensor

var _anim_player: AnimationPlayer = null


func _ready() -> void:
	spawn_position = global_position
	_find_animation_player(model_pivot)
	if _anim_player:
		_set_looping_animations()
		_play_anim("idle")
	if interact_sensor:
		interact_sensor.area_entered.connect(_on_interact_area_changed)
		interact_sensor.area_exited.connect(_on_interact_area_changed)
	if spring_arm:
		spring_arm.margin = 0.25
	collision_mask |= 16 # Collide with front-road traffic cars without affecting NPCs


func _find_animation_player(node: Node) -> void:
	for child in node.get_children():
		if child is AnimationPlayer:
			_anim_player = child
			return
		_find_animation_player(child)


func _set_looping_animations() -> void:
	if not _anim_player:
		return
	for anim_name in ["idle", "walk", "jog", "run", "sit", "assembly_stand"]:
		if _anim_player.has_animation(anim_name):
			_anim_player.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR


func set_controls_active(active: bool) -> void:
	controls_enabled = active
	if active:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens: float = GameState.mouse_sensitivity
		camera_pivot.rotate_y(-event.relative.x * sens)
		spring_arm.rotation.x = clampf(spring_arm.rotation.x - event.relative.y * sens, deg_to_rad(-55), deg_to_rad(30))
	elif event.is_action_pressed("interact"):
		_try_interact()


func _physics_process(delta: float) -> void:
	if _seated:
		return
	# Gravity
	if not is_on_floor():
		velocity.y -= _gravity * delta

	# Movement input
	var move_dir := Vector3.ZERO
	var running := false
	if controls_enabled:
		var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var cam_basis: Basis = camera_pivot.global_transform.basis
		var forward := -Vector3(cam_basis.z.x, 0.0, cam_basis.z.z).normalized()
		var right := Vector3(cam_basis.x.x, 0.0, cam_basis.x.z).normalized()
		move_dir = (forward * (-input_vec.y) + right * input_vec.x)
		if move_dir.length() > 1.0:
			move_dir = move_dir.normalized()
		running = Input.is_action_pressed("sprint")

		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = jump_velocity
			_play_action_anim("jump", 0.45)

	var target_speed: float = run_speed if running else walk_speed
	var target_vel := move_dir * target_speed
	var accel: float = acceleration if move_dir.length() > 0.05 else deceleration
	velocity.x = move_toward(velocity.x, target_vel.x, accel * delta)
	velocity.z = move_toward(velocity.z, target_vel.z, accel * delta)

	move_with_thresholds(delta)
	var landed := is_on_floor() and not _was_on_floor
	_was_on_floor = is_on_floor()
	if landed:
		_play_action_anim("land", 0.30)

	# Smoothly rotate character toward movement direction
	var actual_velocity := get_real_velocity()
	var horiz_speed := Vector2(actual_velocity.x, actual_velocity.z).length()
	if move_dir.length() > 0.08:
		var target_yaw := atan2(-move_dir.x, -move_dir.z)
		model_pivot.rotation.y = lerp_angle(model_pivot.rotation.y, target_yaw, rotation_speed * delta)

	# Fall respawn recovery
	if global_position.y < fall_respawn_y:
		teleport_to(spawn_position)

	# Footstep audio
	if is_on_floor() and horiz_speed > 0.8:
		_step_timer -= delta * (1.45 if running else 1.0)
		if _step_timer <= 0.0:
			_step_timer = 0.44
			AudioManager.play_sfx("footstep_concrete", -16.0, randf_range(0.92, 1.08))
	else:
		_step_timer = 0.12

	# Animation state update
	if _action_anim_timer > 0.0:
		_action_anim_timer -= delta
	elif not is_on_floor():
		_play_anim("jump")
	elif horiz_speed > 5.9:
		_play_anim("run")
	elif horiz_speed > 4.6:
		_play_anim("jog")
	elif horiz_speed > 0.25:
		_play_anim("walk")
	else:
		_play_anim("idle")

	_refresh_best_interactable()


func _play_action_anim(anim_name: String, duration: float) -> void:
	_action_anim_timer = duration
	_play_anim(anim_name)


func _play_anim(anim_name: String) -> void:
	if not _anim_player or _current_anim == anim_name:
		return
	if _anim_player.has_animation(anim_name):
		_current_anim = anim_name
		_anim_player.play(anim_name, 0.16)


func sit_at(pos: Vector3, yaw_deg: float = 0.0) -> void:
	_seated = true
	controls_enabled = false
	velocity = Vector3.ZERO
	global_position = pos
	model_pivot.rotation.y = deg_to_rad(yaw_deg)
	camera_pivot.rotation.y = model_pivot.rotation.y
	spring_arm.rotation.x = deg_to_rad(14.0)
	_action_anim_timer = 0.0
	_step_timer = 0.12
	_current_interactable = null
	interaction_target_changed.emit("")
	_current_anim = ""
	_play_anim("sit")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func stand_up(pos: Vector3, yaw_deg: float = 0.0) -> void:
	_seated = false
	teleport_to(pos, yaw_deg)
	set_controls_active(true)


func teleport_to(pos: Vector3, yaw_deg: float = 0.0) -> void:
	_seated = false
	global_position = pos
	velocity = Vector3.ZERO
	model_pivot.rotation.y = deg_to_rad(yaw_deg)
	camera_pivot.rotation.y = model_pivot.rotation.y
	spring_arm.rotation.x = deg_to_rad(14.0)
	_action_anim_timer = 0.0
	_step_timer = 0.12
	_current_interactable = null
	interaction_target_changed.emit("")
	_play_anim("idle")


func _on_interact_area_changed(_area: Area3D) -> void:
	_refresh_best_interactable()


func _refresh_best_interactable() -> void:
	if not interact_sensor:
		return
	var best: InteractableArea = null
	var best_dist: float = INF
	for a in interact_sensor.get_overlapping_areas():
		if a is InteractableArea and (a as InteractableArea).can_interact():
			var d: float = global_position.distance_squared_to(a.global_position)
			if d < best_dist:
				best_dist = d
				best = a as InteractableArea
	if best != _current_interactable:
		_current_interactable = best
		interaction_target_changed.emit(best.get_prompt() if best else "")


func _try_interact() -> void:
	if _current_interactable and _current_interactable.can_interact():
		_play_action_anim("interact", 0.75)
		_current_interactable.trigger_interaction(self)
		_refresh_best_interactable()
