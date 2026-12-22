extends MeshInstance3D
## Looping two-way front-road traffic with player-only collision (layer 16)
## and smooth pedestrian safety braking.

const CAR := preload("res://assets/vehicles/car_sedan.glb")
const SPEED := 9.0
const BRAKE_DECEL := 18.0
const ACCEL := 8.0
const YIELD_DISTANCE := 7.5
const LANE_HALF_WIDTH := 1.75
const TRAFFIC_COLLISION_LAYER := 16

var _road_length: float
var _eastbound: Array[Node3D] = []
var _westbound: Array[Node3D] = []
var _speeds: Dictionary = {} # Node3D -> float
var _player: Node3D = null


func _ready() -> void:
	var road_size := (mesh as BoxMesh).size
	_road_length = road_size.x
	for direction in [1.0, -1.0]:
		var lane := _eastbound if direction > 0.0 else _westbound
		for car_index in range(2):
			var car := CAR.instantiate() as Node3D
			var body := StaticBody3D.new()
			body.name = "TrafficBody"
			body.collision_layer = TRAFFIC_COLLISION_LAYER
			body.collision_mask = 0
			var col := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(1.82, 1.45, 4.15)
			col.shape = box
			col.position = Vector3(0.0, 0.725, 0.0)
			body.add_child(col)
			car.add_child(body)
			add_child(car)

			var start := 0.1 + car_index * 0.5 if direction > 0.0 else 0.35 + car_index * 0.5
			# Keep left: eastbound uses the north lane, westbound the south lane.
			car.position = Vector3((start - 0.5) * _road_length, road_size.y * 0.5, -direction * road_size.z * 0.25)
			car.rotation.y = direction * PI * 0.5
			lane.append(car)
			_speeds[car] = SPEED


func _find_player() -> Node3D:
	if is_instance_valid(_player):
		return _player
	var root := get_tree().current_scene
	if root:
		_player = root.get_node_or_null("Player") as Node3D
	return _player


func _should_yield(car: Node3D, direction: float) -> bool:
	var p := _find_player()
	if not is_instance_valid(p):
		return false
	var local_p := to_local(p.global_position)
	var dz := absf(local_p.z - car.position.z)
	if dz > LANE_HALF_WIDTH:
		return false
	var ahead := (local_p.x - car.position.x) * direction
	return ahead > -1.2 and ahead < YIELD_DISTANCE


func _process(delta: float) -> void:
	var half_length := _road_length * 0.5
	for direction in [1.0, -1.0]:
		var lane := _eastbound if direction > 0.0 else _westbound
		for car in lane:
			var cur_speed: float = _speeds.get(car, SPEED)
			if _should_yield(car, direction):
				cur_speed = move_toward(cur_speed, 0.0, BRAKE_DECEL * delta)
			else:
				cur_speed = move_toward(cur_speed, SPEED, ACCEL * delta)
			_speeds[car] = cur_speed
			car.position.x = wrapf(car.position.x + direction * cur_speed * delta, -half_length, half_length)
