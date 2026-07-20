extends GutTest

func test_damaged_legs_change_tilt_bias():
	var legs := LegIntegrity.new(6)
	assert_eq(legs.tilt_bias(), Vector2.ZERO)
	legs.damage_leg(0, 0.9)
	legs.damage_leg(1, 0.9)
	var bias: Vector2 = legs.tilt_bias()
	assert_ne(bias, Vector2.ZERO, "Asymmetric damage should tilt chassis")
	assert_lt(bias.y, 0.0, "Left-side damage produces negative roll bias")


func test_reference_frame_gravity_follows_roll():
	var legs := LegIntegrity.new(4)
	var walker := WalkingMachine.new()
	walker.legs = legs
	walker.pitch = 0.0
	walker.roll = 0.3
	walker.linear_accel = Vector2(2.0, 0.0)
	var frame := InteriorReferenceFrame.new()
	var out: Dictionary = frame.compute(walker, legs, 0.016)
	assert_gt(absf(out.gravity_vector.x), 0.5, "Roll tilts gravity laterally")
	assert_almost_eq(out.linear_accel.x, 2.0, 0.001)
	assert_true(out.has("floor_normal"))
	assert_true(out.has("slide_accel"))


func test_gait_advances_phase_while_moving():
	var legs := LegIntegrity.new(6)
	var walker := WalkingMachine.new()
	walker.legs = legs
	walker.speed_request = 10.0
	var terrain := TerrainType.new()
	walker.tick(0.5, 1.0, terrain)
	assert_gt(walker.speed, 1.0)
	assert_gt(walker.stride_phase, 0.0)
	assert_gt(walker.distance_traveled, 0.0)


func test_leg_damage_reduces_speed_multiplier():
	var legs := LegIntegrity.new(6)
	var healthy := legs.speed_multiplier()
	for i in 6:
		legs.damage_leg(i, 0.8)
	assert_lt(legs.speed_multiplier(), healthy)
