class_name VehicleSubsystems
extends RefCounted

var generator_output: float = 100.0
var battery: float = 80.0
var battery_capacity: float = 100.0
var load: float = 0.0
var hull_integrity: float = 1.0
var legs_ref: LegIntegrity = null


func tick(dt: float, walker: WalkingMachine, legs: LegIntegrity, stockpile: Dictionary) -> void:
	legs_ref = legs
	var locomotion_load := 0.0 if walker.halted else (20.0 + walker.speed_request * 3.0)
	var pump_load := 8.0
	var life_support := 15.0
	load = locomotion_load + pump_load + life_support
	var net := generator_output - load
	battery = clampf(battery + net * dt * 0.1, 0.0, battery_capacity)

	# Fuel consumption for generator
	if stockpile.get("fuel", 0.0) > 0.0:
		stockpile["fuel"] = maxf(0.0, stockpile["fuel"] - 0.08 * dt)
		generator_output = move_toward(generator_output, 100.0, 20.0 * dt)
	else:
		generator_output = move_toward(generator_output, 20.0, 15.0 * dt)

	# Structural stress from speed + bad legs
	if not walker.halted and walker.speed > 5.0:
		var stress := (walker.speed / walker.max_speed) * (1.0 - legs.average_health()) * 0.01 * dt
		hull_integrity = maxf(0.0, hull_integrity - stress)


func available_locomotion_power() -> float:
	if battery <= 0.0 and generator_output < load:
		return 0.0
	var supply := generator_output + battery * 0.5
	return clampf(supply / maxf(load, 1.0), 0.0, 1.2)


func legs_need_repair() -> bool:
	if legs_ref == null:
		return false
	return legs_ref.average_health() < 0.75


func repair(amount: float) -> void:
	hull_integrity = minf(1.0, hull_integrity + amount)
	if legs_ref:
		legs_ref.repair(amount * 1.5)


func is_power_failed() -> bool:
	return generator_output < 5.0 and battery <= 0.0


func is_hull_collapsed() -> bool:
	return hull_integrity <= 0.0
