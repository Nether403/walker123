class_name ScenarioController
extends RefCounted

var finished: bool = false
var won: bool = false
var reason: String = ""
var anchorage_x: float = 1200.0
var pop_floor: int = 5


func is_finished() -> bool:
	return finished


func tick(_dt: float, walker: WalkingMachine, society: SocietyDirector, vehicle: VehicleSubsystems, agents: Array) -> void:
	if finished:
		return
	var living := society.living_count(agents)
	var result := evaluate_state(walker.world_position.x, living, society.morale, vehicle)
	if result == "ongoing":
		return
	var p_won := result == "win"
	var reasons := {
		"win": "Reached safe anchorage",
		"lose_power": "Total power failure",
		"lose_hull": "Hull collapse",
		"lose_morale": "Morale collapse — mutiny",
		"lose_population": "Population below survival floor",
	}
	_end(p_won, reasons.get(result, result))


func _end(p_won: bool, p_reason: String) -> void:
	finished = true
	won = p_won
	reason = p_reason
	if Engine.get_main_loop() != null and Engine.get_main_loop().root.has_node("SimWorld"):
		var sw = Engine.get_main_loop().root.get_node("SimWorld")
		if sw.signals:
			sw.signals.game_over.emit(won, reason)
			sw.signals.log_message.emit(("VICTORY: " if won else "DEFEAT: ") + reason)


## Test helper without relying on autoload living count.
func evaluate_state(walker_x: float, living: int, morale: float, vehicle: VehicleSubsystems) -> String:
	if vehicle.is_power_failed():
		return "lose_power"
	if vehicle.is_hull_collapsed():
		return "lose_hull"
	if morale <= 0.05:
		return "lose_morale"
	if living < pop_floor:
		return "lose_population"
	if walker_x >= anchorage_x and living >= pop_floor and vehicle.hull_integrity > 0.0:
		return "win"
	return "ongoing"
