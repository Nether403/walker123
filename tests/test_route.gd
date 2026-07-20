extends GutTest
## Route choice: segmented legs with two terrain options each.

func _route() -> RouteController:
	var r := RouteController.new()
	r.setup(["plains", "forest", "hills", "swamp", "ruins", "ash"], 42)
	return r


func test_segment_index_and_next():
	var r := _route()
	assert_eq(r.segment_index(0.0), 0)
	assert_eq(r.segment_index(250.0), 1)
	assert_eq(r.next_segment(250.0), 2)


func test_intro_segment_is_plains():
	var r := _route()
	assert_eq(r.options_for(0), ["plains", "plains"])
	assert_eq(r.terrain_id_at(50.0), "plains")


func test_options_are_two_distinct_non_plains():
	var r := _route()
	var opts := r.options_for(2)
	assert_eq(opts.size(), 2)
	assert_ne(opts[0], opts[1])
	assert_ne(opts[0], "plains")
	assert_ne(opts[1], "plains")


func test_options_are_deterministic():
	var a := _route()
	var b := _route()
	assert_eq(a.options_for(3), b.options_for(3))


func test_default_selection_is_first_option_until_chosen():
	var r := _route()
	var opts := r.options_for(2)
	assert_eq(r.selected_id(2), opts[0])
	r.choose(2, opts[1])
	assert_eq(r.selected_id(2), opts[1])


func test_terrain_id_reflects_choice():
	var r := _route()
	var opts := r.options_for(1)
	r.choose(1, opts[1])
	# x in segment 1 -> uses the chosen option
	assert_eq(r.terrain_id_at(250.0), opts[1])
