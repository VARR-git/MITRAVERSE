extends MeshInstance3D

const CAR := preload("res://assets/vehicles/car_sedan.glb")
const SPEED := 9.0

var _road_length: float
var _eastbound: Array[Node3D] = []
var _westbound: Array[Node3D] = []


func _ready() -> void:
	var road_size := (mesh as BoxMesh).size
	_road_length = road_size.x
	for direction in [1.0, -1.0]:
		var lane := _eastbound if direction > 0.0 else _westbound
		for car_index in range(2):
			var car := CAR.instantiate() as Node3D
			add_child(car)
			var start := 0.1 + car_index * 0.5 if direction > 0.0 else 0.35 + car_index * 0.5
			# Keep left: eastbound uses the north lane, westbound the south lane.
			car.position = Vector3((start - 0.5) * _road_length, road_size.y * 0.5, -direction * road_size.z * 0.25)
			car.rotation.y = direction * PI * 0.5
			lane.append(car)


func _process(delta: float) -> void:
	var half_length := _road_length * 0.5
	var distance := SPEED * delta
	for car in _eastbound:
		car.position.x = wrapf(car.position.x + distance, -half_length, half_length)
	for car in _westbound:
		car.position.x = wrapf(car.position.x - distance, -half_length, half_length)
