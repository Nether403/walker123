class_name JobScheduler
extends RefCounted

var open_tasks: Array = []
var agents: Array = []


func register_agents(list: Array) -> void:
	agents = list


func enqueue(task: JobTask) -> void:
	open_tasks.append(task)
	open_tasks.sort_custom(func(a, b): return a.priority > b.priority)


func highest_priority() -> JobTask:
	if open_tasks.is_empty():
		return null
	return open_tasks[0]


func tick(dt: float, agent_list: Array, vehicle: VehicleSubsystems, fluids: FluidNetwork, cargo: CargoBay, society: SocietyDirector, halted: bool) -> void:
	agents = agent_list
	_ensure_tasks(vehicle, fluids, cargo, society, halted)
	for a in agents:
		var agent: PedestrianAgent = a
		if not agent.alive or agent.fallen or agent.staggering:
			continue
		if agent.current_task == null:
			agent.current_task = _claim_task_for(agent)
		if agent.current_task == null:
			continue
		var rate := 1.0
		if agent.food_need > 0.8 or agent.rest_need > 0.8:
			rate = 0.5
		agent.work_progress += rate * dt
		if agent.work_progress >= agent.current_task.work_required:
			_complete(agent, vehicle, society)
			agent.work_progress = 0.0
			agent.current_task = null


func _ensure_tasks(vehicle: VehicleSubsystems, _fluids: FluidNetwork, cargo: CargoBay, society: SocietyDirector, halted: bool) -> void:
	var has_repair := false
	var has_haul := false
	var has_guard := false
	for t in open_tasks:
		if t.kind == "repair":
			has_repair = true
		elif t.kind == "haul":
			has_haul = true
		elif t.kind == "guard":
			has_guard = true
	if halted or vehicle.hull_integrity < 0.85 or vehicle.legs_need_repair():
		if not has_repair:
			enqueue(JobTask.new("repair", JobTask.Priority.CRITICAL if halted else JobTask.Priority.REPAIR, "legs/hull", 4.0))
	if not has_haul:
		for item in cargo.items:
			if item.toppled or not item.secured:
				enqueue(JobTask.new("haul", JobTask.Priority.HAUL, item.id, 2.0))
				has_haul = true
				break
	if society.raid_pressure > 0.2 and not has_guard:
		enqueue(JobTask.new("guard", JobTask.Priority.GUARD, "perimeter", 3.0))
	if open_tasks.is_empty():
		enqueue(JobTask.new("produce", JobTask.Priority.PRODUCTION, "farm", 5.0))


func _claim_task_for(agent: PedestrianAgent) -> JobTask:
	for i in open_tasks.size():
		var t: JobTask = open_tasks[i]
		if _job_matches(agent.job, t.kind):
			open_tasks.remove_at(i)
			return t
	if open_tasks.is_empty():
		return null
	if agent.job == JobRole.ENGINEER or agent.job == JobRole.HAULER:
		return open_tasks.pop_front()
	return null


func _job_matches(job: int, kind: String) -> bool:
	match kind:
		"repair":
			return job == JobRole.ENGINEER
		"haul":
			return job == JobRole.HAULER
		"guard":
			return job == JobRole.GUARD
		"medical":
			return job == JobRole.MEDIC
		"produce":
			return job == JobRole.FARMER or job == JobRole.COOK
		_:
			return true


func _complete(agent: PedestrianAgent, vehicle: VehicleSubsystems, society: SocietyDirector) -> void:
	var t: JobTask = agent.current_task
	if t == null:
		return
	match t.kind:
		"repair":
			vehicle.repair(0.04)
		"guard":
			society.raid_pressure = maxf(0.0, society.raid_pressure - 0.15)
		"produce":
			society.production_bonus += 0.02
		"haul":
			pass
		"medical":
			agent.safety_need = maxf(0.0, agent.safety_need - 0.3)
