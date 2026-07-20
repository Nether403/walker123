extends GutTest

func test_power_limits_locomotion_when_battery_empty():
	var v := VehicleSubsystems.new()
	v.battery = 0.0
	v.generator_output = 0.0
	v.load = 50.0
	assert_lte(v.available_locomotion_power(), 0.01)


func test_walking_stresses_damaged_hull():
	var v := VehicleSubsystems.new()
	var legs := LegIntegrity.new(6)
	for i in 6:
		legs.damage_leg(i, 0.7)
	var walker := WalkingMachine.new()
	walker.legs = legs
	walker.speed = 12.0
	walker.speed_request = 12.0
	walker.halted = false
	var stock := {"fuel": 50.0}
	var before := v.hull_integrity
	for i in 50:
		walker.speed = 12.0
		v.tick(0.2, walker, legs, stock)
	assert_lt(v.hull_integrity, before)


func test_repair_restores_hull_and_legs():
	var v := VehicleSubsystems.new()
	var legs := LegIntegrity.new(4)
	v.legs_ref = legs
	v.hull_integrity = 0.5
	legs.damage_leg(0, 0.5)
	var before_leg: float = legs.durability[0]
	v.repair(0.1)
	assert_gt(v.hull_integrity, 0.5)
	assert_gt(legs.durability[0], before_leg)
