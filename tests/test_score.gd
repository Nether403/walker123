extends GutTest
## Run-end summary + scoring.

func _fresh_world():
	var sw = load("res://scripts/core/sim_world.gd").new()
	add_child_autofree(sw)
	return sw


func test_run_summary_has_expected_fields():
	var sw = _fresh_world()
	var s: Dictionary = sw.run_summary()
	for key in ["won", "reason", "survivors", "hull", "morale", "distance", "time", "materials", "score"]:
		assert_true(s.has(key), "summary should include %s" % key)
	assert_gte(s["survivors"], 0)


func test_win_scores_higher_than_loss():
	var sw = _fresh_world()
	sw.walker.world_position.x = 1200.0
	sw.scenario.won = true
	var win_score: int = sw.run_summary()["score"]
	sw.scenario.won = false
	var loss_score: int = sw.run_summary()["score"]
	assert_gt(win_score, loss_score, "A win should award a higher score than a loss")


func test_more_survivors_scores_higher():
	var sw = _fresh_world()
	var full: int = sw.run_summary()["score"]
	if sw.agents.size() > 0:
		sw.agents[0].alive = false
	var fewer: int = sw.run_summary()["score"]
	assert_lt(fewer, full, "Losing crew should lower the score")
