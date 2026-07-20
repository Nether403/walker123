class_name CargoItem
extends RefCounted

var id: String
var position: Vector2
var velocity: Vector2 = Vector2.ZERO
var secured: bool = false
var mass: float = 1.0
var toppled: bool = false
var width: float = 24.0
var friction: float = 4.0


func _init(p_id: String = "cargo", pos: Vector2 = Vector2.ZERO, p_secured: bool = false, p_mass: float = 1.0) -> void:
	id = p_id
	position = pos
	secured = p_secured
	mass = p_mass


func support_half_width() -> float:
	return width * 0.5
