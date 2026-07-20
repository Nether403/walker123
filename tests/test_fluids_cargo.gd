extends GutTest

func test_fluid_flows_downhill_and_conserves_volume():
	var net := FluidNetwork.new()
	net.tanks.clear()
	net.connections.clear()
	net.tanks.append(WaterTank.new("high", 100.0, 80.0, 2.0))
	net.tanks.append(WaterTank.new("low", 100.0, 10.0, -2.0))
	net.connect_tanks(0, 1, 40.0)
	var before := net.total_volume()
	var frame := {"pitch": 0.2, "roll": 0.0}
	for i in 20:
		net.tick(0.1, frame)
	var after := net.total_volume()
	assert_almost_eq(after, before, 0.05, "Volume conserved")
	assert_lt(net.tanks[0].volume, 80.0, "High tank should lose water")
	assert_gt(net.tanks[1].volume, 10.0, "Low tank should gain water")


func test_roll_shifts_port_starboard_levels():
	var net := FluidNetwork.new()
	net.setup_default_tanks()
	var port_before: float = net.tanks[0].volume
	var star_before: float = net.tanks[1].volume
	# Strong roll toward starboard (positive) raises starboard height_offset logic
	var frame := {"pitch": 0.0, "roll": 0.4}
	for i in 30:
		net.tick(0.1, frame)
	assert_ne(net.tanks[0].volume, net.tanks[1].volume, "Port/starboard should diverge under roll")
	var total := net.total_volume()
	assert_almost_eq(total, port_before + star_before + 40.0 + 50.0, 0.15, "Volume conserved under roll")


func test_secured_cargo_does_not_slide():
	var bay := CargoBay.new()
	var secured := CargoItem.new("safe", Vector2(400, 360), true, 1.0)
	var loose := CargoItem.new("loose", Vector2(400, 360), false, 1.0)
	bay.items = [secured, loose]
	var frame := {
		"slide_accel": Vector2(20.0, 0.0),
		"gravity_vector": Vector2(5.0, -8.0),
		"pitch": 0.1,
		"roll": 0.2,
	}
	var sx := secured.position.x
	for i in 10:
		bay.tick(0.1, frame)
	assert_eq(secured.position.x, sx, "Secured cargo stays put")
	assert_ne(loose.position.x, 400.0, "Unsecured cargo slides")


func test_unsecured_cargo_topples_under_steep_tilt():
	var bay := CargoBay.new()
	var loose := CargoItem.new("tip", Vector2(400, 360), false, 1.0)
	bay.items = [loose]
	var frame := {
		"slide_accel": Vector2(30.0, 0.0),
		"gravity_vector": Vector2(8.0, -2.0),
		"pitch": 0.7,
		"roll": 0.7,
	}
	bay.tick(0.1, frame)
	assert_true(loose.toppled, "Steep tilt should topple unsecured cargo")
