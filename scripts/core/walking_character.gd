extends CharacterBody3D
## Walk over the shallow ground-floor thresholds used by the school and house.

const STEP_HEIGHT := 0.22

var _step_landing := KinematicCollision3D.new()


func move_with_thresholds(delta: float) -> void:
	var forward := Vector3(velocity.x, 0.0, velocity.z) * delta
	if is_on_floor() and velocity.y <= 0.0 and forward.length_squared() > 0.000001 \
			and test_move(global_transform, forward):
		var lift := Vector3.UP * STEP_HEIGHT
		var raised := global_transform.translated(lift)
		var step_probe := forward.normalized() * 0.22
		if not test_move(global_transform, lift) and not test_move(raised, step_probe) \
				and test_move(raised.translated(step_probe), -lift, _step_landing) \
				and _step_landing.get_normal().dot(Vector3.UP) >= cos(floor_max_angle):
			move_and_collide(lift)
	move_and_slide()
