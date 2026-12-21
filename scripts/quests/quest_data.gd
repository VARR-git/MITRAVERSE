class_name QuestData
extends Resource
## Reusable quest definition resource (separate from schedule events).

enum Status { LOCKED, AVAILABLE, ACTIVE, COMPLETED, MISSED }

@export var id: String = ""
@export var title: String = ""
@export var description: String = ""
@export var start_minutes: int = 300
@export var deadline_minutes: int = -1
@export var target_label: String = ""
@export var target_position: Vector3 = Vector3.ZERO
@export var completion_feedback: String = ""
@export var missed_feedback: String = ""
