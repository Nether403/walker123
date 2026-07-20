class_name Room
extends RefCounted

var room_type: String
var position: Vector2
var capacity: int
var assigned: int = 0
var level: int = 1


func _init(p_type: String = "Barracks", pos: Vector2 = Vector2.ZERO, cap: int = 4) -> void:
	room_type = p_type
	position = pos
	capacity = cap


func crowding_ratio() -> float:
	if capacity <= 0:
		return 1.0
	return float(assigned) / float(capacity)


## Materials required to raise this room to the next level.
func upgrade_cost() -> int:
	return 20 * level


## Extra housing capacity gained per upgrade (larger for living/functional space).
func capacity_gain() -> int:
	return 3 if room_type in ["Barracks", "Mess", "Farm Bay"] else 2


func upgrade() -> void:
	capacity += capacity_gain()
	level += 1
