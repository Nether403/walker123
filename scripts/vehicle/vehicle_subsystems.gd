class_name VehicleSubsystems
extends RefCounted

const LIFE_SUPPORT_DRAW := 15.0
const PUMP_DRAW := 8.0

var generator_output: float = 100.0
## Max generator output; raised by upgrading Reactor rooms.
var generator_ceiling: float = 100.0
var battery: float = 80.0
var battery_capacity: float = 100.0
var load: float = 0.0
var hull_integrity: float = 1.0
var legs_ref: LegIntegrity = null

## Player-controlled split of surplus generator power across three systems.
## Stored as raw weights; consumers use the normalized shares.
var power_alloc: Dictionary = {"locomotion": 0.5, "repairs": 0.2, "farming": 0.3}
## Materials spent on the last maintenance tick (for UI/feedback).
var last_repair_draw: float = 0.0


func set_power_alloc(locomotion: float, repairs: float, farming: float) -> void:
	power_alloc = {
		"locomotion": maxf(0.0, locomotion),
		"repairs": maxf(0.0, repairs),
		"farming": maxf(0.0, farming),
	}


func normalized_alloc() -> Dictionary:
	var s: float = power_alloc.locomotion + power_alloc.repairs + power_alloc.farming
	if s <= 0.0:
		return {"locomotion": 1.0 / 3.0, "repairs": 1.0 / 3.0, "farming": 1.0 / 3.0}
	return {
		"locomotion": power_alloc.locomotion / s,
		"repairs": power_alloc.repairs / s,
		"farming": power_alloc.farming / s,
	}


## Surplus generator power available to split after fixed reserves.
func power_budget() -> float:
	return maxf(0.0, generator_output - LIFE_SUPPORT_DRAW - PUMP_DRAW)


## Multiplier applied to food/water gathering from the farming allocation.
func farming_gather_multiplier() -> float:
	return 0.4 + normalized_alloc()["farming"] * 1.6


func tick(dt: float, walker: WalkingMachine, legs: LegIntegrity, stockpile: Dictionary) -> void:
	legs_ref = legs
	var locomotion_load := 0.0 if walker.halted else (20.0 + walker.speed_request * 3.0)
	load = locomotion_load + PUMP_DRAW + LIFE_SUPPORT_DRAW
	var net := generator_output - load
	battery = clampf(battery + net * dt * 0.1, 0.0, battery_capacity)

	# Fuel consumption for generator
	if stockpile.get("fuel", 0.0) > 0.0:
		stockpile["fuel"] = maxf(0.0, stockpile["fuel"] - 0.08 * dt)
		generator_output = move_toward(generator_output, generator_ceiling, 20.0 * dt)
	else:
		generator_output = move_toward(generator_output, 20.0, 15.0 * dt)

	# Structural stress from speed + bad legs
	if not walker.halted and walker.speed > 5.0:
		var stress := (walker.speed / walker.max_speed) * (1.0 - legs.average_health()) * 0.01 * dt
		hull_integrity = maxf(0.0, hull_integrity - stress)

	# Power-allocated maintenance: repair hull/legs under way, consuming materials.
	last_repair_draw = 0.0
	var repair_power: float = power_budget() * normalized_alloc()["repairs"]
	var mats: float = stockpile.get("materials", 0.0)
	var needs_work := hull_integrity < 1.0 or (legs != null and legs.average_health() < 1.0)
	if dt > 0.0 and repair_power > 0.0 and mats > 0.0 and needs_work:
		var amt: float = repair_power * 0.0008 * dt
		repair(amt)
		var cost: float = minf(mats, amt * 25.0)
		stockpile["materials"] = maxf(0.0, mats - cost)
		last_repair_draw = cost


func available_locomotion_power() -> float:
	if battery <= 0.0 and generator_output < load:
		return 0.0
	var loco_share: float = normalized_alloc()["locomotion"]
	var supply := generator_output * (0.3 + loco_share * 1.2) + battery * 0.4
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
