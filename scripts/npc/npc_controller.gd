class_name NPCController
extends "res://scripts/core/walking_character.gd"
## Reusable NPC character using NavigationAgent3D + waypoint queue and compatible 20-bone AnimationPlayer.
## Properly rotates glTF (+Z forward) models by 180 deg so forward matches Godot -Z (no moonwalk!).

enum BehaviorState {
	IDLE,
	WALKING,
	MOVING_TO_CLASSROOM,
	SITTING,
	MOVING_TO_ASSEMBLY,
	ASSEMBLY_STANDING,
	MOVING_TO_CAFETERIA,
	RESTING,
	CHATTING,
	RETURNING_TO_CLASSROOM,
	LEAVING_SCHOOL
}

@export var npc_name: String = "Siswa"
@export var npc_role: String = "student" # student, teacher, security, cafeteria, staff
@export var move_speed: float = 3.2

var state: int = BehaviorState.IDLE
var target_position: Vector3 = Vector3.ZERO
var target_facing_yaw: float = 0.0
var has_target: bool = false
var _waypoints: Array[Vector3] = []
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var _anim_player: AnimationPlayer = null
var _current_anim: String = ""
var _arrival_state: int = BehaviorState.IDLE
var _chat_timer: float = 0.0
var _stuck_timer: float = 0.0
var _last_pos: Vector3 = Vector3.ZERO
var _nav_ready: bool = false

@onready var model_pivot: Node3D = $ModelPivot
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D


func _ready() -> void:
	if nav_agent:
		# Match the height of the floor polygons from the static-collider bake.
		nav_agent.path_height_offset = 0.15
		nav_agent.path_desired_distance = 0.36
		nav_agent.target_desired_distance = 0.40
		nav_agent.max_speed = move_speed
		nav_agent.avoidance_enabled = false # Avoid stalls in narrow doorways/corridors
		nav_agent.radius = 0.34
	_last_pos = global_position
	call_deferred("_mark_nav_ready")


func _mark_nav_ready() -> void:
	await get_tree().physics_frame
	_nav_ready = true
	if has_target and nav_agent:
		nav_agent.target_position = target_position


func setup_model(glb_scene: PackedScene, display_name: String, role: String) -> void:
	npc_name = display_name
	npc_role = role
	if not model_pivot:
		return
	for c in model_pivot.get_children():
		c.queue_free()
	var inst := glb_scene.instantiate() as Node3D
	# Critical fix: glTF characters face +Z; rotate 180 deg so forward matches Godot -Z (fixes moonwalk!)
	inst.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	model_pivot.add_child(inst)
	_anim_player = null
	_find_anim(inst)
	if _anim_player:
		for anim_name in ["idle", "walk", "jog", "run", "sit", "assembly_stand"]:
			if _anim_player.has_animation(anim_name):
				_anim_player.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
		_play_anim("idle")


func _find_anim(node: Node) -> void:
	for c in node.get_children():
		if c is AnimationPlayer:
			_anim_player = c
			return
		_find_anim(c)


func navigate_path(points: Array[Vector3], moving_state: int, arrival_state: int, facing_yaw_rad: float = 0.0, speed_override: float = -1.0) -> void:
	if points.is_empty():
		return
	if speed_override > 0.0:
		move_speed = speed_override
		if nav_agent:
			nav_agent.max_speed = move_speed
	_waypoints = points.duplicate()
	target_position = _waypoints.pop_front()
	target_facing_yaw = facing_yaw_rad
	state = moving_state
	_arrival_state = arrival_state
	has_target = true
	_stuck_timer = 0.0
	_last_pos = global_position
	if nav_agent and _nav_ready:
		nav_agent.target_position = target_position


func navigate_to(dest: Vector3, moving_state: int, arrival_state: int, facing_yaw_rad: float = 0.0, speed_override: float = -1.0) -> void:
	navigate_path([dest], moving_state, arrival_state, facing_yaw_rad, speed_override)


func snap_to(pos: Vector3, arrival_state: int, facing_yaw_rad: float = 0.0) -> void:
	has_target = false
	_waypoints.clear()
	global_position = pos
	velocity = Vector3.ZERO
	state = arrival_state
	_arrival_state = arrival_state
	target_facing_yaw = facing_yaw_rad
	if model_pivot:
		model_pivot.rotation.y = facing_yaw_rad
	_update_animation()


func _physics_process(delta: float) -> void:
	if not has_target and is_on_floor() and state != BehaviorState.CHATTING \
			and is_zero_approx(velocity.x) and is_zero_approx(velocity.z):
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta

	if has_target:
		var flat_dist := Vector2(target_position.x - global_position.x, target_position.z - global_position.z).length()
		if flat_dist < 0.72:
			if not _waypoints.is_empty():
				target_position = _waypoints.pop_front()
				if nav_agent and _nav_ready:
					nav_agent.target_position = target_position
				_stuck_timer = 0.0
			else:
				has_target = false
				state = _arrival_state
				velocity.x = 0.0
				velocity.z = 0.0
				if model_pivot:
					model_pivot.rotation.y = target_facing_yaw
		else:
			velocity.x = 0.0
			velocity.z = 0.0
			if nav_agent and _nav_ready:
				var next := nav_agent.get_next_path_position()
				if not nav_agent.is_navigation_finished():
					var dir := next - global_position
					dir.y = 0.0
					_apply_horiz_velocity(dir.normalized() * minf(move_speed, dir.length() / delta), delta)
			# Retry in place if temporarily blocked; never bypass wall collision.
			if global_position.distance_squared_to(_last_pos) < 0.0004:
				_stuck_timer += delta
				if _stuck_timer > 2.0 and nav_agent and _nav_ready:
					nav_agent.target_position = target_position
					_stuck_timer = 0.0
			else:
				_stuck_timer = 0.0
			_last_pos = global_position
	else:
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
		if state == BehaviorState.CHATTING:
			_chat_timer -= delta
			if _chat_timer <= 0.0:
				_chat_timer = randf_range(2.2, 4.5)
				if randf() < 0.45:
					_play_anim("greet")
				else:
					_play_anim("idle")

	move_with_thresholds(delta)
	if has_target or state != BehaviorState.CHATTING:
		_update_animation()


func _apply_horiz_velocity(v: Vector3, delta: float) -> void:
	velocity.x = v.x
	velocity.z = v.z
	var spd := Vector2(v.x, v.z).length()
	if spd > 0.15 and model_pivot:
		var yaw := atan2(-v.x, -v.z)
		model_pivot.rotation.y = lerp_angle(model_pivot.rotation.y, yaw, 9.0 * delta)


func _update_animation() -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	if spd > 4.2:
		_play_anim("jog")
	elif spd > 0.25:
		_play_anim("walk")
	else:
		match state:
			BehaviorState.ASSEMBLY_STANDING:
				_play_anim("assembly_stand")
			BehaviorState.SITTING:
				_play_anim("sit")
			BehaviorState.CHATTING:
				if _current_anim != "greet":
					_play_anim("idle")
			_:
				_play_anim("idle")


func _play_anim(anim_name: String) -> void:
	if not _anim_player or _current_anim == anim_name:
		return
	if _anim_player.has_animation(anim_name):
		_current_anim = anim_name
		_anim_player.play(anim_name, 0.18)


func get_state_name() -> String:
	return BehaviorState.keys()[state]
