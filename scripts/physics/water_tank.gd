class_name WaterTank
extends RefCounted

var id: String
var capacity: float
var volume: float
var height_offset: float  # relative height in machine for tilt


func _init(p_id: String = "tank", p_capacity: float = 100.0, p_volume: float = 50.0, p_height: float = 0.0) -> void:
	id = p_id
	capacity = p_capacity
	volume = clampf(p_volume, 0.0, capacity)
	height_offset = p_height


func fill_ratio() -> float:
	return volume / maxf(capacity, 0.001)


func free_capacity() -> float:
	return maxf(0.0, capacity - volume)
