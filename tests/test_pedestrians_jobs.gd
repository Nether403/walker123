extends GutTest

func test_scheduler_picks_highest_priority():
	var sched := JobScheduler.new()
	sched.enqueue(JobTask.new("produce", JobTask.Priority.PRODUCTION, "farm", 1.0))
	sched.enqueue(JobTask.new("repair", JobTask.Priority.CRITICAL, "legs", 1.0))
	sched.enqueue(JobTask.new("haul", JobTask.Priority.HAUL, "crate", 1.0))
	var top: JobTask = sched.highest_priority()
	assert_eq(top.kind, "repair")
	assert_eq(top.priority, JobTask.Priority.CRITICAL)


func test_fall_interrupts_task():
	var agent := PedestrianAgent.new("A1", JobRole.HAULER)
	agent.current_task = JobTask.new("haul", JobTask.Priority.HAUL, "crate", 5.0)
	agent.work_progress = 2.0
	var frame := {"accel_magnitude": 12.0, "slide_accel": Vector2(1, 0)}
	agent.tick(0.1, frame, 4.5, 9.0)
	assert_true(agent.fallen)
	assert_eq(agent.current_task, null)
	assert_eq(agent.work_progress, 0.0)


func test_stagger_below_fall_threshold():
	var agent := PedestrianAgent.new("A2", JobRole.ENGINEER)
	var frame := {"accel_magnitude": 5.0, "slide_accel": Vector2(2, 0)}
	agent.tick(0.1, frame, 4.5, 9.0)
	assert_true(agent.staggering)
	assert_false(agent.fallen)


func test_engineer_claims_repair_task():
	var vehicle := VehicleSubsystems.new()
	vehicle.hull_integrity = 0.5
	var legs := LegIntegrity.new(4)
	vehicle.legs_ref = legs
	for i in 4:
		legs.damage_leg(i, 0.5)
	var fluids := FluidNetwork.new()
	fluids.setup_default_tanks()
	var cargo := CargoBay.new()
	cargo.items = []
	var society := SocietyDirector.new()
	var sched := JobScheduler.new()
	var eng := PedestrianAgent.new("E1", JobRole.ENGINEER)
	sched.register_agents([eng])
	sched.tick(0.5, [eng], vehicle, fluids, cargo, society, true)
	assert_not_null(eng.current_task)
	assert_eq(eng.current_task.kind, "repair")
