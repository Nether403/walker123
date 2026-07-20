extends GutTest

func test_halt_repairs_and_drains_and_raises_risk():
	var vehicle := VehicleSubsystems.new()
	var legs := LegIntegrity.new(6)
	vehicle.legs_ref = legs
	for i in 6:
		legs.damage_leg(i, 0.4)
	vehicle.hull_integrity = 0.6
	var society := SocietyDirector.new()
	var hostiles := HostileDirector.new()
	hostiles.encounter_risk = 1.0
	var stock := {"food": 50.0, "materials": 50.0, "water": 50.0, "fuel": 50.0}
	var agents := [PedestrianAgent.new("E", JobRole.ENGINEER)]
	var halt := HaltController.new()
	var food_before: float = stock.food
	var hull_before: float = vehicle.hull_integrity
	var unrest_before: float = society.unrest
	var risk_before: float = hostiles.encounter_risk
	for i in 20:
		halt.tick(0.5, true, vehicle, society, stock, hostiles, agents)
	assert_gt(vehicle.hull_integrity, hull_before, "Halt repairs durability")
	assert_lt(stock.food, food_before, "Halt drains resources")
	assert_gt(society.unrest, unrest_before, "Halt raises unrest")
	assert_gt(hostiles.spawn_accumulator, 0.0, "Halt boosts encounter pressure")
	assert_gte(hostiles.encounter_risk, risk_before)


func test_scenario_win_at_anchorage():
	var sc := ScenarioController.new()
	var v := VehicleSubsystems.new()
	var result := sc.evaluate_state(1200.0, 10, 0.7, v)
	assert_eq(result, "win")


func test_scenario_lose_on_hull():
	var sc := ScenarioController.new()
	var v := VehicleSubsystems.new()
	v.hull_integrity = 0.0
	assert_eq(sc.evaluate_state(100.0, 10, 0.7, v), "lose_hull")


func test_scenario_lose_on_morale():
	var sc := ScenarioController.new()
	var v := VehicleSubsystems.new()
	assert_eq(sc.evaluate_state(100.0, 10, 0.01, v), "lose_morale")


func test_integrated_sim_step_runs():
	# Exercise SimWorld bootstrap path without relying on scene tree when possible
	var legs := LegIntegrity.new(6)
	var walker := WalkingMachine.new()
	walker.legs = legs
	var frame_sys := InteriorReferenceFrame.new()
	var fluids := FluidNetwork.new()
	fluids.setup_default_tanks()
	var vol0 := fluids.total_volume()
	walker.speed_request = 8.0
	var terrain := TerrainType.new()
	for i in 10:
		walker.tick(0.1, 1.0, terrain)
		var frame = frame_sys.compute(walker, legs, 0.1)
		fluids.tick(0.1, frame)
	assert_almost_eq(fluids.total_volume(), vol0, 0.1)
	assert_gt(walker.world_position.x, 0.0)
