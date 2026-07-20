class_name SimClock
extends RefCounted

var sim_time: float = 0.0


func advance(dt: float) -> void:
	sim_time += dt


func reset() -> void:
	sim_time = 0.0
