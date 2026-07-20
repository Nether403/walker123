class_name HaltController
extends RefCounted

var repair_rate: float = 0.05
var drain_food: float = 0.12
var drain_materials: float = 0.18
var drain_fuel: float = 0.05
var encounter_boost: float = 2.5


func tick(dt: float, halted: bool, vehicle: VehicleSubsystems, society: SocietyDirector, stockpile: Dictionary, hostiles: HostileDirector, agents: Array) -> void:
	if not halted:
		return
	# Engineers amplify repair
	var engineers := 0
	for a in agents:
		if a.alive and a.job == JobRole.ENGINEER and not a.fallen:
			engineers += 1
	var rate := repair_rate * (1.0 + engineers * 0.25)
	vehicle.repair(rate * dt)

	stockpile["food"] = maxf(0.0, stockpile["food"] - drain_food * dt)
	stockpile["materials"] = maxf(0.0, stockpile["materials"] - drain_materials * dt)
	stockpile["fuel"] = maxf(0.0, stockpile["fuel"] - drain_fuel * dt)

	# Stationary target: boost hostile attraction metric
	hostiles.encounter_risk *= encounter_boost
	hostiles.spawn_accumulator += encounter_boost * dt

	society.unrest = minf(1.0, society.unrest + 0.04 * dt)
