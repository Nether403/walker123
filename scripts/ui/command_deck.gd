extends Control
## Unified Command Deck — Bridge / Systems / Society / Interior

@onready var tab_bridge: VBoxContainer = %BridgePanel
@onready var tab_systems: VBoxContainer = %SystemsPanel
@onready var tab_society: VBoxContainer = %SocietyPanel
@onready var tab_interior: VBoxContainer = %InteriorPanel

@onready var speed_slider: HSlider = %SpeedSlider
@onready var halt_btn: Button = %HaltButton
@onready var status_label: Label = %StatusLabel
@onready var log_label: RichTextLabel = %LogLabel
@onready var interior_view: Control = %InteriorView
@onready var game_over_label: Label = %GameOverLabel
@onready var game_over_panel: PanelContainer = %GameOverPanel

var _log_lines: PackedStringArray = PackedStringArray()


func _ready() -> void:
	speed_slider.value = SimWorld.walker.speed_request
	speed_slider.value_changed.connect(_on_speed_changed)
	halt_btn.pressed.connect(_on_halt_pressed)
	%PauseButton.pressed.connect(func(): SimWorld.paused = not SimWorld.paused)
	%Speed1.pressed.connect(func(): SimWorld.speed_mult = 1.0)
	%Speed2.pressed.connect(func(): SimWorld.speed_mult = 2.0)
	%Speed3.pressed.connect(func(): SimWorld.speed_mult = 3.0)
	%SecureCargoButton.pressed.connect(_secure_first_unsecured)
	%CycleJobButton.pressed.connect(_cycle_selected_job)
	%AssignBedsButton.pressed.connect(_rebalance_rooms)
	%SelectRoomButton.pressed.connect(_cycle_selected_room)
	%UpgradeRoomButton.pressed.connect(_upgrade_selected_room)
	%ChooseRouteAButton.pressed.connect(func(): SimWorld.choose_next_leg(0); Sfx.play("notify"))
	%ChooseRouteBButton.pressed.connect(func(): SimWorld.choose_next_leg(1); Sfx.play("notify"))
	%SaveButton.pressed.connect(func(): SimWorld.save_game(); Sfx.play("success"))
	%LoadButton.pressed.connect(_on_load_pressed)
	%SecureCargoButton.pressed.connect(func(): Sfx.play("notify"))
	%HelpButton.pressed.connect(_show_tutorial)
	%StartButton.pressed.connect(_hide_tutorial)
	%LocoAllocSlider.value_changed.connect(_on_power_alloc_changed)
	%RepairAllocSlider.value_changed.connect(_on_power_alloc_changed)
	%FarmAllocSlider.value_changed.connect(_on_power_alloc_changed)
	SimWorld.signals.log_message.connect(_on_log)
	SimWorld.signals.game_over.connect(_on_game_over)
	game_over_panel.visible = false
	_selected_agent = 0
	_selected_room = 0
	_refresh_room_buttons()
	_on_log("Command deck online. Cross six terrain bands to anchorage.")
	# Show onboarding after Main._ready runs (it unpauses the sim).
	_show_tutorial.call_deferred()


func _show_tutorial() -> void:
	%TutorialPanel.visible = true
	SimWorld.paused = true


func _hide_tutorial() -> void:
	%TutorialPanel.visible = false
	SimWorld.paused = false
	Sfx.play("success")


var _selected_agent: int = 0
var _selected_room: int = 0


func _cycle_selected_room() -> void:
	if SimWorld.rooms.is_empty():
		return
	_selected_room = (_selected_room + 1) % SimWorld.rooms.size()
	_refresh_room_buttons()


func _upgrade_selected_room() -> void:
	var mats_before: float = SimWorld.stockpile.get("materials", 0.0)
	SimWorld.upgrade_room(_selected_room)
	Sfx.play("success" if SimWorld.stockpile.get("materials", 0.0) < mats_before else "notify")
	_refresh_room_buttons()


func _refresh_room_buttons() -> void:
	if SimWorld.rooms.is_empty():
		return
	_selected_room = clampi(_selected_room, 0, SimWorld.rooms.size() - 1)
	var r: Room = SimWorld.rooms[_selected_room]
	%SelectRoomButton.text = "Room: %s (Lvl %d, cap %d)" % [r.room_type, r.level, r.capacity]
	%UpgradeRoomButton.text = "Upgrade %s  (%d mat)" % [r.room_type, r.upgrade_cost()]


func _cycle_selected_job() -> void:
	if SimWorld.agents.is_empty():
		return
	_selected_agent = (_selected_agent + 1) % SimWorld.agents.size()
	var a: PedestrianAgent = SimWorld.agents[_selected_agent]
	if not a.alive:
		return
	a.job = (a.job + 1) % JobRole.NAMES.size()
	a.current_task = null
	%CycleJobButton.text = "Cycle Job: %s → %s" % [a.id, JobRole.name_of(a.job)]
	_on_log("Assigned %s as %s" % [a.id, JobRole.name_of(a.job)])


func _rebalance_rooms() -> void:
	# Spread living crew across Barracks / Mess / Farm for less crowding pressure
	for r in SimWorld.rooms:
		r.assigned = 0
	var living: Array = []
	for a in SimWorld.agents:
		if a.alive:
			living.append(a)
	var targets: Array = []
	for r in SimWorld.rooms:
		if r.room_type in ["Barracks", "Mess", "Farm Bay", "Workshop"]:
			targets.append(r)
	if targets.is_empty():
		return
	for i in living.size():
		var room: Room = targets[i % targets.size()]
		room.assigned += 1
	SimWorld.society.recalculate(SimWorld.agents, SimWorld.rooms, SimWorld.stockpile, SimWorld.walker.halted)
	_on_log("Rebalanced spatial allocation across %d rooms." % targets.size())


func _process(_delta: float) -> void:
	if game_over_panel.visible and not SimWorld.scenario.is_finished():
		game_over_panel.visible = false
	_refresh_bridge()
	_refresh_systems()
	_refresh_society()
	interior_view.queue_redraw()


func _on_speed_changed(v: float) -> void:
	if not SimWorld.walker.halted:
		SimWorld.set_speed_request(v)


func _on_power_alloc_changed(_v: float) -> void:
	SimWorld.vehicle.set_power_alloc(
		%LocoAllocSlider.value, %RepairAllocSlider.value, %FarmAllocSlider.value)


func _on_load_pressed() -> void:
	if not SimWorld.load_game():
		return
	# Sync controls to the loaded state.
	speed_slider.set_value_no_signal(SimWorld.walker.speed_request)
	var a := SimWorld.vehicle.normalized_alloc()
	%LocoAllocSlider.set_value_no_signal(a["locomotion"] * 100.0)
	%RepairAllocSlider.set_value_no_signal(a["repairs"] * 100.0)
	%FarmAllocSlider.set_value_no_signal(a["farming"] * 100.0)
	_refresh_room_buttons()


func _on_halt_pressed() -> void:
	SimWorld.set_halted(not SimWorld.walker.halted)
	halt_btn.text = "Resume Locomotion" if SimWorld.walker.halted else "Halt for Repairs"


func _secure_first_unsecured() -> void:
	for i in SimWorld.cargo_items.size():
		if not SimWorld.cargo_items[i].secured:
			SimWorld.toggle_cargo_secure(i)
			_on_log("Secured %s" % SimWorld.cargo_items[i].id)
			return
	_on_log("All cargo already secured.")


func _on_log(text: String) -> void:
	_log_lines.append(text)
	if _log_lines.size() > 40:
		_log_lines = _log_lines.slice(_log_lines.size() - 40)
	log_label.text = "\n".join(_log_lines)


func _on_game_over(won: bool, _reason: String) -> void:
	var s := SimWorld.run_summary()
	game_over_panel.visible = true
	game_over_label.text = "%s\n%s\n\nScore %d\nSurvivors %d   Hull %.0f%%   Morale %.0f%%\nDistance %.0f   Time %.0fs\n\nPress R to start a new run" % [
		"VICTORY" if won else "DEFEAT",
		s["reason"],
		s["score"], s["survivors"], s["hull"] * 100.0, s["morale"] * 100.0,
		s["distance"], s["time"],
	]
	SimWorld.paused = true


func _refresh_bridge() -> void:
	var t := SimWorld.current_terrain()
	var noise := SimWorld.walker.noise_volume(t)
	status_label.text = "Pos %.0f | Speed %.1f | Terrain %s | Noise %.1f | Hostiles %d | Risk %.2f | Time %.0fs" % [
		SimWorld.walker.world_position.x,
		SimWorld.walker.speed,
		t.display_name,
		noise,
		SimWorld.hostiles.hostiles.size(),
		SimWorld.hostiles.encounter_risk,
		SimWorld.clock.sim_time,
	]
	%FoodLabel.text = "Food: %.0f" % SimWorld.stockpile.food
	%MatsLabel.text = "Materials: %.0f" % SimWorld.stockpile.materials
	%WaterLabel.text = "Water: %.0f" % SimWorld.stockpile.water
	%FuelLabel.text = "Fuel: %.0f" % SimWorld.stockpile.fuel
	%MoraleLabel.text = "Morale: %.0f%%" % (SimWorld.society.morale * 100.0)
	halt_btn.text = "Resume Locomotion" if SimWorld.walker.halted else "Halt for Repairs"
	_refresh_route()


func _terrain_brief(t: TerrainType) -> String:
	return "%s (spd x%.2f, noise x%.2f, food %.1f, mats %.1f, wear x%.2f)" % [
		t.display_name, t.speed_multiplier, t.noise_multiplier,
		t.gather_food, t.gather_materials, t.wear_multiplier]


func _refresh_route() -> void:
	var opts := SimWorld.next_leg_options()
	var sel := SimWorld.next_leg_selected_id()
	%ChooseRouteAButton.text = "Take A: " + opts[0].display_name + (" ✓" if opts[0].id == sel else "")
	%ChooseRouteBButton.text = "Take B: " + opts[1].display_name + (" ✓" if opts[1].id == sel else "")
	%RouteLabel.text = "A: %s\nB: %s" % [_terrain_brief(opts[0]), _terrain_brief(opts[1])]


func _refresh_systems() -> void:
	var v := SimWorld.vehicle
	%PowerLabel.text = "Generator: %.0f | Battery: %.0f | Load: %.0f" % [v.generator_output, v.battery, v.load]
	%HullLabel.text = "Hull: %.0f%%" % (v.hull_integrity * 100.0)
	var legs_txt := "Legs: "
	for i in SimWorld.legs.durability.size():
		legs_txt += "%d:%.0f%% " % [i + 1, SimWorld.legs.durability[i] * 100.0]
	%LegsLabel.text = legs_txt
	var frame_pitch = SimWorld.ref_frame.compute(SimWorld.walker, SimWorld.legs, 0.016)
	%TiltLabel.text = "Pitch: %.2f°  Roll: %.2f°  |g|: %.2f" % [
		rad_to_deg(frame_pitch.pitch),
		rad_to_deg(frame_pitch.roll),
		frame_pitch.gravity_vector.length(),
	]
	var fluid_txt := "Tanks: "
	for tank in SimWorld.fluids.tanks:
		fluid_txt += "%s %.0f%%  " % [tank.id, tank.fill_ratio() * 100.0]
	%FluidsLabel.text = fluid_txt
	var na := v.normalized_alloc()
	%AllocLabel.text = "Move %.0f%% · Repair %.0f%% · Farm %.0f%%   (budget %.0f | repair mats/s %.2f | farm x%.2f)" % [
		na["locomotion"] * 100.0, na["repairs"] * 100.0, na["farming"] * 100.0,
		v.power_budget(), v.last_repair_draw / maxf(get_process_delta_time(), 0.0001), v.farming_gather_multiplier(),
	]


func _refresh_society() -> void:
	var living := SimWorld.society.living_count(SimWorld.agents)
	%PopLabel.text = "Population: %d  Unrest: %.0f%%  Raid: %s" % [
		living,
		SimWorld.society.unrest * 100.0,
		"ACTIVE" if SimWorld.hostiles.raid_active else "clear",
	]
	var lines: PackedStringArray = PackedStringArray()
	for a in SimWorld.agents:
		if not a.alive:
			continue
		var task := "-"
		if a.current_task:
			task = a.current_task.kind
		var state := "ok"
		if a.fallen:
			state = "FALLEN"
		elif a.staggering:
			state = "stagger"
		lines.append("%s [%s] task:%s %s" % [a.id, JobRole.name_of(a.job), task, state])
	%CrewList.text = "\n".join(lines)
	var room_lines: PackedStringArray = PackedStringArray()
	for r in SimWorld.rooms:
		room_lines.append("%s Lvl%d cap %d assigned %d (%.0f%%)" % [r.room_type, r.level, r.capacity, r.assigned, r.crowding_ratio() * 100.0])
	%RoomsLabel.text = "\n".join(room_lines)
