extends GutTest

func test_overcrowding_lowers_morale():
	var society := SocietyDirector.new()
	var rooms := [Room.new("Barracks", Vector2.ZERO, 2)]
	var agents := []
	for i in 8:
		agents.append(PedestrianAgent.new("C%d" % i, JobRole.HAULER))
	var stock := {"food": 100.0, "materials": 10.0, "water": 10.0, "fuel": 10.0}
	society.recalculate(agents, rooms, stock, false)
	assert_lt(society.morale, 0.85)


func test_no_food_raises_need_and_can_kill():
	var society := SocietyDirector.new()
	var rooms := [Room.new("Barracks", Vector2.ZERO, 20)]
	var agent := PedestrianAgent.new("Hungry", JobRole.COOK)
	agent.food_need = 0.95
	var stock := {"food": 0.0}
	for i in 40:
		society.tick(0.5, [agent], rooms, stock, false, false)
	assert_false(agent.alive)


func test_terrain_modulates_gather_rates():
	var map := TerrainMap.new()
	map.setup_scenario_bands()
	var plains: TerrainType = map.catalog.plains
	var ash: TerrainType = map.catalog.ash
	var g_plains: Dictionary = map.gather_rate(plains, 0.0, true)
	var g_ash: Dictionary = map.gather_rate(ash, 0.0, true)
	assert_gt(g_plains.food, g_ash.food)
	assert_gt(map.catalog.ruins.gather_materials, plains.gather_materials)


func test_noise_spawns_hostiles():
	var hostiles := HostileDirector.new()
	var society := SocietyDirector.new()
	var terrain := TerrainType.new("ash", "Ash", 0.2, 0.6, 0.2, 2.0, 1.0, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var walker_pos := Vector2(100, 0)
	for i in 100:
		hostiles.tick(0.5, walker_pos, 30.0, terrain, society, [], rng)
	assert_gt(hostiles.hostiles.size(), 0, "High noise should attract hostiles")


func test_hostiles_move_toward_walker():
	var hostiles := HostileDirector.new()
	hostiles.force_spawn_near(Vector2(100, 0), "scavenger")
	var h: HostileEntity = hostiles.hostiles[0]
	h.position = Vector2(0, 0)
	var society := SocietyDirector.new()
	var terrain := TerrainType.new()
	var rng := RandomNumberGenerator.new()
	var before := h.position.distance_to(Vector2(100, 0))
	hostiles.tick(1.0, Vector2(100, 0), 1.0, terrain, society, [], rng)
	var after := h.position.distance_to(Vector2(100, 0))
	assert_lt(after, before)
