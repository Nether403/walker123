extends GutTest
## Build / upgrade rooms: capacity growth, materials cost, functional bonuses.

func test_upgrade_increases_capacity_and_level():
	var r := Room.new("Barracks", Vector2.ZERO, 4)
	var cap0 := r.capacity
	r.upgrade()
	assert_eq(r.level, 2)
	assert_gt(r.capacity, cap0)


func test_upgrade_cost_scales_with_level():
	var r := Room.new("Workshop", Vector2.ZERO, 4)
	var c1 := r.upgrade_cost()
	r.upgrade()
	assert_gt(r.upgrade_cost(), c1)


func test_reactor_bonus_and_farm_bonus_from_levels():
	var reactor := Room.new("Reactor", Vector2.ZERO, 3)
	var farm := Room.new("Farm Bay", Vector2.ZERO, 8)
	reactor.upgrade()
	farm.upgrade()
	farm.upgrade()
	# 1 reactor level above base -> +15 ceiling; 2 farm levels above base -> +0.5 mult
	var reactor_bonus := float(reactor.level - 1) * 15.0
	var farm_bonus := float(farm.level - 1) * 0.25
	assert_almost_eq(reactor_bonus, 15.0, 0.001)
	assert_almost_eq(farm_bonus, 0.5, 0.001)


func test_generator_ceiling_lifts_output():
	var v := VehicleSubsystems.new()
	var w := WalkingMachine.new()
	w.legs = LegIntegrity.new(6)
	v.generator_output = 100.0
	v.generator_ceiling = 130.0
	var stock := {"fuel": 100.0, "materials": 0.0}
	for i in 30:
		v.tick(0.2, w, w.legs, stock)
	assert_gt(v.generator_output, 100.0, "Higher ceiling should raise generator output")
