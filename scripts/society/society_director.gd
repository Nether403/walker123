class_name SocietyDirector
extends RefCounted

var morale: float = 0.75
var unrest: float = 0.0
var raid_pressure: float = 0.0
var production_bonus: float = 0.0
var population_lost: int = 0


func recalculate(agents: Array, rooms: Array, stockpile: Dictionary, halted: bool) -> void:
	_allocate_rooms(agents, rooms)
	tick(0.0, agents, rooms, stockpile, halted, false)


func _allocate_rooms(agents: Array, rooms: Array) -> void:
	# Only auto-fill Barracks if no rooms have assignments yet
	var any_assigned := false
	for r in rooms:
		if r.assigned > 0:
			any_assigned = true
			break
	if any_assigned:
		return
	for r in rooms:
		r.assigned = 0
	var barracks = null
	for r in rooms:
		if r.room_type == "Barracks":
			barracks = r
			break
	if barracks == null:
		return
	for a in agents:
		if a.alive:
			barracks.assigned += 1


func tick(dt: float, agents: Array, rooms: Array, stockpile: Dictionary, halted: bool, raid_active: bool) -> void:
	if dt > 0.0:
		_allocate_rooms(agents, rooms)

	var living := 0
	var need_sum := 0.0
	for a in agents:
		if not a.alive:
			continue
		living += 1
		# Consume food
		if dt > 0.0 and stockpile.get("food", 0.0) > 0.0:
			var eat := 0.05 * dt
			stockpile["food"] = maxf(0.0, stockpile["food"] - eat)
			a.food_need = maxf(0.0, a.food_need - eat * 2.0)
		elif dt > 0.0:
			a.food_need = minf(1.0, a.food_need + 0.04 * dt)
		need_sum += (a.food_need + a.rest_need + a.safety_need) / 3.0
		if a.food_need >= 1.0 and dt > 0.0:
			a.alive = false
			population_lost += 1

	var avg_need := need_sum / maxf(float(living), 1.0)
	var crowding := 0.0
	for r in rooms:
		if r.room_type == "Barracks":
			crowding = maxf(0.0, r.crowding_ratio() - 1.0)

	var target := 0.85 - avg_need * 0.5 - crowding * 0.25 - unrest * 0.4
	if raid_active:
		target -= 0.15
	if halted:
		unrest = minf(1.0, unrest + 0.03 * dt)
		target -= unrest * 0.2
	else:
		unrest = maxf(0.0, unrest - 0.01 * dt)

	if dt <= 0.0:
		morale = clampf(target, 0.0, 1.0)
	else:
		morale = move_toward(morale, clampf(target, 0.0, 1.0), 0.15 * dt)

	raid_pressure = maxf(0.0, raid_pressure - 0.02 * dt)


func living_count(agents: Array) -> int:
	var n := 0
	for a in agents:
		if a.alive:
			n += 1
	return n
