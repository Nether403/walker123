class_name Room
extends RefCounted

var room_type: String
var position: Vector2
var capacity: int
var assigned: int = 0


func _init(p_type: String = "Barracks", pos: Vector2 = Vector2.ZERO, cap: int = 4) -> void:
	room_type = p_type
	position = pos
	capacity = cap


func crowding_ratio() -> float:
	if capacity <= 0:
		return 1.0
	return float(assigned) / float(capacity)
