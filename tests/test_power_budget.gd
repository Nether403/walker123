extends GutTest
## Power-budget allocation: locomotion / repairs / farming split.

func _walker() -> WalkingMachine:
	var legs := LegIntegrity.new(6)
	var w := WalkingMachine.new()
	w.legs = legs
	w.speed = 8.0
	w.speed_request = 8.0
	w.halted = false
	return w


func test_alloc_normalizes_to_one():
	var v := VehicleSubsystems.new()
	v.set_power_alloc(30.0, 10.0, 10.0)
	var n := v.normalized_alloc()
	assert_almost_eq(n["locomotion"] + n["repairs"] + n["farming"], 1.0, 0.0001)
	assert_gt(n["locomotion"], n["repairs"])


func test_zero_alloc_falls_back_to_even_split():
	var v := VehicleSubsystems.new()
	v.set_power_alloc(0.0, 0.0, 0.0)
	var n := v.normalized_alloc()
	assert_almost_eq(n["locomotion"], 1.0 / 3.0, 0.001)


func test_repair_allocation_mends_hull_while_moving_with_materials():
	var v := VehicleSubsystems.new()
	var w := _walker()
	v.hull_integrity = 0.5
	v.set_power_alloc(20.0, 80.0, 0.0)
	var stock := {"fuel": 100.0, "materials": 100.0}
	var before := v.hull_integrity
	for i in 40:
		w.speed = 8.0
		v.tick(0.2, w, w.legs, stock)
	assert_gt(v.hull_integrity, before, "High repair allocation should raise hull while moving")
	assert_lt(stock["materials"], 100.0, "Repairs should consume materials")


func test_repair_allocation_does_nothing_without_materials():
	var v := VehicleSubsystems.new()
	var w := _walker()
	v.hull_integrity = 0.5
	v.set_power_alloc(20.0, 80.0, 0.0)
	var stock := {"fuel": 100.0, "materials": 0.0}
	for i in 20:
		w.speed = 8.0
		v.tick(0.2, w, w.legs, stock)
	assert_almost_eq(v.hull_integrity, 0.5, 0.0001, "No materials -> no maintenance repair")


func test_farming_allocation_increases_gather_multiplier():
	var v := VehicleSubsystems.new()
	v.set_power_alloc(50.0, 0.0, 0.0)
	var low := v.farming_gather_multiplier()
	v.set_power_alloc(0.0, 0.0, 100.0)
	var high := v.farming_gather_multiplier()
	assert_gt(high, low)


func test_locomotion_allocation_matters_when_fuel_starved():
	var v_low := VehicleSubsystems.new()
	var v_high := VehicleSubsystems.new()
	v_low.generator_output = 50.0
	v_high.generator_output = 50.0
	v_low.battery = 0.0
	v_high.battery = 0.0
	v_low.load = 44.0
	v_high.load = 44.0
	v_low.set_power_alloc(15.0, 40.0, 45.0)
	v_high.set_power_alloc(80.0, 10.0, 10.0)
	assert_gt(v_high.available_locomotion_power(), v_low.available_locomotion_power())
