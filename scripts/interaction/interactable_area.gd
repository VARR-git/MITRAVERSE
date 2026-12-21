class_name InteractableArea
extends Area3D
## Reusable interaction point for house prep, assembly skip, classroom, cafeteria, doors, and NPCs.

signal interacted(actor: Node3D)

@export var interaction_id: String = ""
@export var prompt_text: String = "Berinteraksi"
@export var one_shot: bool = false
@export var enabled: bool = true

var _used: bool = false


func _ready() -> void:
	collision_layer = 4 # Interactable layer
	collision_mask = 0
	monitoring = false
	monitorable = true


func can_interact() -> bool:
	return enabled and not (one_shot and _used)


func get_prompt() -> String:
	return prompt_text


func trigger_interaction(actor: Node3D) -> void:
	if not can_interact():
		return
	if one_shot:
		_used = true
	AudioManager.play_sfx("ui_click", -8.0)
	interacted.emit(actor)


func reset_interactable() -> void:
	_used = false
