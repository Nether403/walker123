extends GutTest
## Save / load round-trip of run state.

func _fresh_world():
	var sw = load("res://scripts/core/sim_world.gd").new()
	add_child_autofree(sw)
	return sw


func test_save_dict_round_trips_core_state():
	var sw = _fresh_world()
	# Mutate a bunch of state.
	sw.walker.world_position.x = 456.0
	sw.walker.speed_request = 11.0
	sw.stockpile["food"] = 42.0
	sw.vehicle.hull_integrity = 0.6
	sw.clock.sim_time = 99.0
	if sw.rooms.size() > 0:
		sw.rooms[0].upgrade()
	if sw.cargo_items.size() > 0:
		sw.cargo_items[0].secured = true
	sw.route.choose(2, "ruins")

	var snapshot: Dictionary = sw.to_save_dict()

	# Wipe to defaults, then restore.
	var sw2 = _fresh_world()
	sw2.apply_save_dict(snapshot)

	assert_almost_eq(sw2.walker.world_position.x, 456.0, 0.001)
	assert_almost_eq(sw2.walker.speed_request, 11.0, 0.001)
	assert_almost_eq(float(sw2.stockpile["food"]), 42.0, 0.001)
	assert_almost_eq(sw2.vehicle.hull_integrity, 0.6, 0.001)
	assert_almost_eq(sw2.clock.sim_time, 99.0, 0.001)
	assert_eq(sw2.rooms[0].level, sw.rooms[0].level)
	assert_true(sw2.cargo_items[0].secured)
	assert_eq(sw2.route.selected_id(2), "ruins")


func test_save_and_load_from_disk():
	var sw = _fresh_world()
	sw.walker.world_position.x = 333.0
	sw.stockpile["materials"] = 7.0
	var path := "user://test_savegame.json"
	assert_true(sw.save_game(path), "save should succeed")

	var sw2 = _fresh_world()
	assert_true(sw2.load_game(path), "load should succeed")
	assert_almost_eq(sw2.walker.world_position.x, 333.0, 0.001)
	assert_almost_eq(float(sw2.stockpile["materials"]), 7.0, 0.001)

	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_load_missing_file_returns_false():
	var sw = _fresh_world()
	assert_false(sw.load_game("user://does_not_exist_12345.json"))
