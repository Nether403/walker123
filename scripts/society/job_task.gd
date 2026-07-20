class_name JobTask
extends RefCounted

enum Priority {
	IDLE = 0,
	PRODUCTION = 10,
	HAUL = 20,
	MEDICAL = 30,
	GUARD = 40,
	REPAIR = 50,
	CRITICAL = 60,
}

var kind: String
var priority: int
var target_label: String
var work_required: float


func _init(p_kind: String = "idle", p_priority: int = Priority.IDLE, p_target: String = "", p_work: float = 1.0) -> void:
	kind = p_kind
	priority = p_priority
	target_label = p_target
	work_required = p_work
