extends SceneTree
## Regenerates scenes/world/campus_walkway.tscn: editable Node3D walkway model
## (green slab, yellow edge strips, arrow meshes) with external materials.
## Usage: godot --headless --path . --script res://tools/build_walkway_model.gd

const SCENE_PATH := "res://scenes/world/campus_walkway.tscn"
const WIDTH := 2.4
const TOP_Y := 0.115
const ARROW_SPACING := 4.8
# [name, center, length, yaw_deg]. Local +Z is the arrow direction.
const STRIPS := [
	["WalkwayWest", Vector3(-12.7, TOP_Y, -16.4), 39.6, 0.0],
	["WalkwayEast", Vector3(10.7, TOP_Y, -16.4), 39.6, 0.0],
	["WalkwaySouthW", Vector3(-4.75, TOP_Y, 2.2), 13.5, -90.0],
	["WalkwaySouthE", Vector3(5.8, TOP_Y, 2.2), 7.6, 90.0],
	["WalkwayNorthW", Vector3(-4.75, TOP_Y, -35.0), 13.5, -90.0],
	["WalkwayNorthE", Vector3(5.8, TOP_Y, -35.0), 7.6, 90.0],
]


func _initialize() -> void:
	var root := Node3D.new()
	root.name = "CampusWalkway"
	var m_green: Material = load("res://assets/materials/walkway_green.tres")
	var m_yellow: Material = load("res://assets/materials/walkway_yellow.tres")
	var m_arrow: Material = load("res://assets/materials/walkway_arrow.tres")
	for spec in STRIPS:
		var strip := Node3D.new()
		strip.name = spec[0]
		strip.position = spec[1]
		strip.rotation_degrees = Vector3(0, spec[3], 0)
		root.add_child(strip)
		strip.owner = root
		var length: float = spec[2]
		_add_box(strip, root, "Surface", Vector3(WIDTH, 0.03, length), Vector3.ZERO, m_green)
		for side in [-1.0, 1.0]:
			_add_box(strip, root, "EdgeLeft" if side < 0.0 else "EdgeRight",
				Vector3(0.12, 0.004, length), Vector3(side * 1.1, 0.017, 0), m_yellow)
		var arrows := Node3D.new()
		arrows.name = "Arrows"
		strip.add_child(arrows)
		arrows.owner = root
		var count := int(floor(length / ARROW_SPACING))
		var margin := (length - count * ARROW_SPACING) * 0.5 + ARROW_SPACING * 0.5
		for i in range(count):
			_add_arrow(arrows, root, "Arrow_%d" % (i + 1), -length * 0.5 + margin + i * ARROW_SPACING, m_arrow)
	root.position = Vector3.ZERO
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err != OK:
		push_error("Failed to pack walkway: %s" % error_string(err))
		quit(1)
		return
	err = ResourceSaver.save(packed, SCENE_PATH)
	print("Saved ", SCENE_PATH, " err=", err)
	root.free()
	quit(0 if err == OK else 1)


func _add_box(parent: Node3D, owner_node: Node, nm: String, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.position = pos
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.owner = owner_node


func _add_arrow(parent: Node3D, owner_node: Node, nm: String, z: float, mat: Material) -> void:
	var arrow := Node3D.new()
	arrow.name = nm
	arrow.position = Vector3(0, 0.017, z)
	parent.add_child(arrow)
	arrow.owner = owner_node
	_add_box(arrow, owner_node, "Shaft", Vector3(0.14, 0.004, 0.62), Vector3(0, 0, -0.19), mat)
	# PrismMesh's triangle sits in XY and extrudes along Z; rotating +90° about X lays it flat pointing +Z.
	var head_mesh := PrismMesh.new()
	head_mesh.size = Vector3(0.56, 0.56, 0.004)
	var head := MeshInstance3D.new()
	head.name = "Head"
	head.position = Vector3(0, 0, 0.38)
	head.rotation_degrees = Vector3(90, 0, 0)
	head.mesh = head_mesh
	head.material_override = mat
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arrow.add_child(head)
	head.owner = owner_node
