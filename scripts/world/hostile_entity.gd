class_name HostileEntity
extends RefCounted

var kind: String
var position: Vector2
var speed: float = 6.0
var strength: float = 1.0


func _init(p_kind: String = "scavenger", pos: Vector2 = Vector2.ZERO) -> void:
	kind = p_kind
	position = pos
	match kind:
		"flyer":
			speed = 10.0
			strength = 0.8
		"burrower":
			speed = 4.0
			strength = 1.4
		_:
			speed = 6.0
			strength = 1.0
