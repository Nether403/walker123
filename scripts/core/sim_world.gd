## Central simulation world — autoload singleton.
extends Node

const STAGGER_ACCEL := 4.5
const FALL_ACCEL := 9.0
const BASE_GRAVITY := 9.81
const POP_FLOOR := 5
const ANCHORAGE_DISTANCE := 1200.0

var signals: SimSignals
var clock: SimClock
var walker: WalkingMachine
var legs: LegIntegrity
var ref_frame: InteriorReferenceFrame
var fluids: FluidNetwork
var cargo_bay: CargoBay
var scheduler: JobScheduler
var society: SocietyDirector
var vehicle: VehicleSubsystems
var terrain_map: TerrainMap
var route: RouteController
var hostiles: HostileDirector
var halt_controller: HaltController
var scenario: ScenarioController

var stockpile: Dictionary = {
	"food": 80.0,
	"materials": 60.0,
	"water": 100.0,
	"fuel": 70.0,
}

var agents: Array = []
var rooms: Array = []
var cargo_items: Array = []
var paused: bool = true
var speed_mult: float = 1.0
var rng: RandomNumberGenerator
var bootstrapped: bool = false
var _prev_raid_active: bool = false


func _ready() -> void:
	rng = RandomNumberGenerator.new()
	rng.seed = 42
	signals = SimSignals.new()
	add_child(signals)
	_bootstrap()
	bootstrapped = true


func _bootstrap() -> void:
	clock = SimClock.new()
	legs = LegIntegrity.new(6)
	walker = WalkingMachine.new()
	walker.legs = legs
	ref_frame = InteriorReferenceFrame.new()
	fluids = FluidNetwork.new()
	fluids.setup_default_tanks()
	cargo_bay = CargoBay.new()
	scheduler = JobScheduler.new()
	society = SocietyDirector.new()
	vehicle = VehicleSubsystems.new()
	terrain_map = TerrainMap.new()
	terrain_map.setup_scenario_bands()
	route = RouteController.new()
	route.setup(GameData.terrain_ids(), rng.seed)
	hostiles = HostileDirector.new()
	halt_controller = HaltController.new()
	scenario = ScenarioController.new()
	_spawn_default_rooms()
	_spawn_default_crew()
	_spawn_default_cargo()
	society.recalculate(agents, rooms, stockpile, false)


func reset_scenario(seed_value: int = 42) -> void:
	rng.seed = seed_value
	agents.clear()
	rooms.clear()
	cargo_items.clear()
	stockpile = {"food": 80.0, "materials": 60.0, "water": 100.0, "fuel": 70.0}
	_bootstrap()
	paused = false
	speed_mult = 1.0


func _spawn_default_rooms() -> void:
	var defs := [
		["Bridge", Vector2(200, 80), 4],
		["Barracks", Vector2(80, 200), 12],
		["Mess", Vector2(220, 200), 10],
		["Workshop", Vector2(360, 200), 6],
		["Farm Bay", Vector2(80, 340), 8],
		["Medbay", Vector2(220, 340), 4],
		["Cargo Hold", Vector2(360, 340), 8],
		["Reactor", Vector2(520, 200), 3],
	]
	for d in defs:
		rooms.append(Room.new(d[0], d[1], d[2]))


func _spawn_default_crew() -> void:
	var jobs := [
		JobRole.ENGINEER, JobRole.ENGINEER, JobRole.HAULER, JobRole.HAULER,
		JobRole.FARMER, JobRole.FARMER, JobRole.MEDIC, JobRole.GUARD,
		JobRole.GUARD, JobRole.COOK, JobRole.ENGINEER, JobRole.HAULER,
		JobRole.FARMER, JobRole.COOK, JobRole.GUARD, JobRole.MEDIC,
	]
	for i in jobs.size():
		var a := PedestrianAgent.new("Crew-%02d" % (i + 1), jobs[i])
		a.position = Vector2(100 + (i % 8) * 40, 120 + int(i / 8) * 40)
		agents.append(a)
	scheduler.register_agents(agents)


func _spawn_default_cargo() -> void:
	cargo_items.append(CargoItem.new("Crate-A", Vector2(360, 360), false, 1.0))
	cargo_items.append(CargoItem.new("Crate-B", Vector2(400, 360), true, 1.0))
	cargo_items.append(CargoItem.new("Barrel", Vector2(380, 400), false, 0.6))
	cargo_bay.items = cargo_items


func _process(delta: float) -> void:
	if paused or scenario == null or scenario.is_finished():
		return
	var dt := delta * speed_mult
	step(dt)


## Advance the full simulation by dt seconds (also used by tests).
func step(dt: float) -> void:
	clock.advance(dt)
	var halted := walker.halted
	halt_controller.tick(dt, halted, vehicle, society, stockpile, hostiles, agents)

	# Vehicle power / locomotion (Reactor upgrades raise generator ceiling)
	vehicle.generator_ceiling = 100.0 + reactor_power_bonus()
	vehicle.tick(dt, walker, legs, stockpile)

	# External motion (terrain comes from the chosen route)
	var terrain := current_terrain()
	walker.tick(dt, vehicle.available_locomotion_power(), terrain)

	# Reference frame from gait + legs
	var frame := ref_frame.compute(walker, legs, dt)
	signals.frame_updated.emit(frame)

	# Interior physics
	fluids.tick(dt, frame)
	cargo_bay.tick(dt, frame)
	for a in agents:
		a.tick(dt, frame, STAGGER_ACCEL, FALL_ACCEL)

	# Gathering (farming power allocation boosts food/water yield)
	var gather := terrain_map.gather_rate(terrain, walker.speed, halted)
	var farm_mult := vehicle.farming_gather_multiplier() + farm_room_bonus()
	stockpile["food"] = minf(stockpile["food"] + gather.food * farm_mult * dt, 500.0)
	stockpile["materials"] = minf(stockpile["materials"] + gather.materials * dt, 500.0)
	stockpile["water"] = minf(stockpile["water"] + gather.water * farm_mult * dt, 500.0)

	# Noise -> hostiles
	var noise := walker.noise_volume(terrain)
	hostiles.tick(dt, walker.world_position, noise, terrain, society, agents, rng)
	if hostiles.raid_active and not _prev_raid_active:
		signals.raid_started.emit(hostiles.last_raid_kind)
		signals.log_message.emit("Hostiles boarding! (%s)" % hostiles.last_raid_kind)
	_prev_raid_active = hostiles.raid_active

	# Jobs + society
	scheduler.tick(dt, agents, vehicle, fluids, cargo_bay, society, halted)
	society.tick(dt, agents, rooms, stockpile, halted, hostiles.raid_active)
	signals.resources_changed.emit(stockpile)
	signals.morale_changed.emit(society.morale)

	scenario.tick(dt, walker, society, vehicle, agents)
	signals.tick.emit(dt, clock.sim_time)


func set_speed_request(speed: float) -> void:
	walker.speed_request = clampf(speed, 0.0, walker.max_speed)


func set_halted(halted: bool) -> void:
	walker.set_halted(halted)
	signals.halt_changed.emit(halted)
	signals.log_message.emit("Halt for repairs" if halted else "Resuming locomotion")


func toggle_cargo_secure(index: int) -> void:
	if index >= 0 and index < cargo_items.size():
		cargo_items[index].secured = not cargo_items[index].secured


const SAVE_PATH := "user://savegame.json"
const SAVE_VERSION := 1


## Serialize the current run to a JSON-safe dictionary.
func to_save_dict() -> Dictionary:
	var room_data: Array = []
	for r in rooms:
		room_data.append({"type": r.room_type, "x": r.position.x, "y": r.position.y,
			"capacity": r.capacity, "assigned": r.assigned, "level": r.level})
	var cargo_data: Array = []
	for c in cargo_items:
		cargo_data.append({"id": c.id, "x": c.position.x, "y": c.position.y,
			"secured": c.secured, "toppled": c.toppled, "width": c.width, "mass": c.mass})
	var agent_data: Array = []
	for a in agents:
		agent_data.append({"id": a.id, "job": a.job, "x": a.position.x, "y": a.position.y,
			"food": a.food_need, "rest": a.rest_need, "safety": a.safety_need, "alive": a.alive})
	var route_sel: Dictionary = {}
	for k in route._selected.keys():
		route_sel[str(k)] = route._selected[k]
	return {
		"version": SAVE_VERSION,
		"sim_time": clock.sim_time,
		"stockpile": stockpile.duplicate(),
		"walker": {"x": walker.world_position.x, "y": walker.world_position.y,
			"speed": walker.speed, "speed_request": walker.speed_request,
			"halted": walker.halted, "distance": walker.distance_traveled},
		"legs": legs.durability.duplicate(),
		"vehicle": {"generator": vehicle.generator_output, "ceiling": vehicle.generator_ceiling,
			"battery": vehicle.battery, "hull": vehicle.hull_integrity,
			"alloc": vehicle.power_alloc.duplicate()},
		"society": {"morale": society.morale, "unrest": society.unrest,
			"raid_pressure": society.raid_pressure, "production_bonus": society.production_bonus,
			"population_lost": society.population_lost},
		"rooms": room_data,
		"cargo": cargo_data,
		"agents": agent_data,
		"route": {"seed": route._seed, "selected": route_sel},
		"scenario": {"finished": scenario.finished, "won": scenario.won, "reason": scenario.reason},
	}


## Restore run state from a dictionary produced by to_save_dict().
func apply_save_dict(d: Dictionary) -> void:
	clock.sim_time = float(d.get("sim_time", 0.0))
	var sp: Dictionary = d.get("stockpile", {})
	for key in sp.keys():
		stockpile[key] = float(sp[key])
	var wk: Dictionary = d.get("walker", {})
	walker.world_position = Vector2(float(wk.get("x", 0.0)), float(wk.get("y", 0.0)))
	walker.speed = float(wk.get("speed", 0.0))
	walker.speed_request = float(wk.get("speed_request", 8.0))
	walker.halted = bool(wk.get("halted", false))
	walker.distance_traveled = float(wk.get("distance", 0.0))
	var legdur: Array = d.get("legs", [])
	for i in mini(legs.durability.size(), legdur.size()):
		legs.durability[i] = float(legdur[i])
	var vh: Dictionary = d.get("vehicle", {})
	vehicle.generator_output = float(vh.get("generator", 100.0))
	vehicle.generator_ceiling = float(vh.get("ceiling", 100.0))
	vehicle.battery = float(vh.get("battery", 80.0))
	vehicle.hull_integrity = float(vh.get("hull", 1.0))
	var al: Dictionary = vh.get("alloc", {})
	vehicle.set_power_alloc(float(al.get("locomotion", 0.5)), float(al.get("repairs", 0.2)), float(al.get("farming", 0.3)))
	var soc: Dictionary = d.get("society", {})
	society.morale = float(soc.get("morale", 0.75))
	society.unrest = float(soc.get("unrest", 0.0))
	society.raid_pressure = float(soc.get("raid_pressure", 0.0))
	society.production_bonus = float(soc.get("production_bonus", 0.0))
	society.population_lost = int(soc.get("population_lost", 0))
	rooms.clear()
	for rd in d.get("rooms", []):
		var r := Room.new(str(rd.get("type", "Barracks")), Vector2(float(rd.get("x", 0.0)), float(rd.get("y", 0.0))), int(rd.get("capacity", 4)))
		r.assigned = int(rd.get("assigned", 0))
		r.level = int(rd.get("level", 1))
		rooms.append(r)
	cargo_items.clear()
	for cd in d.get("cargo", []):
		var c := CargoItem.new(str(cd.get("id", "cargo")), Vector2(float(cd.get("x", 0.0)), float(cd.get("y", 0.0))), bool(cd.get("secured", false)), float(cd.get("mass", 1.0)))
		c.toppled = bool(cd.get("toppled", false))
		c.width = float(cd.get("width", 24.0))
		cargo_items.append(c)
	cargo_bay.items = cargo_items
	agents.clear()
	for ad in d.get("agents", []):
		var a := PedestrianAgent.new(str(ad.get("id", "crew")), int(ad.get("job", 1)))
		a.position = Vector2(float(ad.get("x", 0.0)), float(ad.get("y", 0.0)))
		a.food_need = float(ad.get("food", 0.3))
		a.rest_need = float(ad.get("rest", 0.2))
		a.safety_need = float(ad.get("safety", 0.0))
		a.alive = bool(ad.get("alive", true))
		agents.append(a)
	scheduler.register_agents(agents)
	var rt: Dictionary = d.get("route", {})
	route.setup(GameData.terrain_ids(), int(rt.get("seed", 42)))
	var sel: Dictionary = rt.get("selected", {})
	for k in sel.keys():
		route.choose(int(k), str(sel[k]))
	var scn: Dictionary = d.get("scenario", {})
	scenario.finished = bool(scn.get("finished", false))
	scenario.won = bool(scn.get("won", false))
	scenario.reason = str(scn.get("reason", ""))
	society.recalculate(agents, rooms, stockpile, walker.halted)
	signals.resources_changed.emit(stockpile)


## Write the current run to disk. Returns true on success.
func save_game(path: String = SAVE_PATH) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		signals.log_message.emit("Save failed.")
		return false
	f.store_string(JSON.stringify(to_save_dict()))
	f.close()
	signals.log_message.emit("Run saved.")
	return true


## Load a run from disk. Returns true on success.
func load_game(path: String = SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		signals.log_message.emit("No save file found.")
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var txt := f.get_as_text()
	f.close()
	var data = JSON.parse_string(txt)
	if typeof(data) != TYPE_DICTIONARY:
		signals.log_message.emit("Save file corrupt.")
		return false
	apply_save_dict(data)
	paused = false
	signals.log_message.emit("Run loaded (t=%.0fs, pos %.0f)." % [clock.sim_time, walker.world_position.x])
	return true


## End-of-run summary stats and a headline score.
func run_summary() -> Dictionary:
	var survivors := society.living_count(agents)
	var hull := vehicle.hull_integrity
	var morale := society.morale
	var pos := walker.world_position.x
	var reached: float = minf(pos, scenario.anchorage_x)
	var won := scenario.won
	var score := int(
		survivors * 120
		+ int(hull * 250.0)
		+ int(morale * 120.0)
		+ int(reached)
		+ (800 if won else 0)
	)
	return {
		"won": won,
		"reason": scenario.reason,
		"survivors": survivors,
		"hull": hull,
		"morale": morale,
		"distance": pos,
		"time": clock.sim_time,
		"materials": stockpile.get("materials", 0.0),
		"score": score,
	}


## Terrain under the walker right now, per the chosen route.
func current_terrain() -> TerrainType:
	return terrain_map.catalog[route.terrain_id_at(walker.world_position.x)]


## The two TerrainType options for the upcoming leg.
func next_leg_options() -> Array:
	var seg := route.next_segment(walker.world_position.x)
	var ids := route.options_for(seg)
	return [terrain_map.catalog[ids[0]], terrain_map.catalog[ids[1]]]


## The terrain id currently selected for the upcoming leg.
func next_leg_selected_id() -> String:
	return route.selected_id(route.next_segment(walker.world_position.x))


## Commit one of the two options (0 or 1) for the upcoming leg.
func choose_next_leg(option_index: int) -> void:
	var seg := route.next_segment(walker.world_position.x)
	var ids := route.options_for(seg)
	var idx := clampi(option_index, 0, ids.size() - 1)
	route.choose(seg, ids[idx])
	signals.log_message.emit("Route set: next leg -> %s" % terrain_map.catalog[ids[idx]].display_name)


## Extra generator ceiling from upgraded Reactor rooms.
func reactor_power_bonus() -> float:
	var bonus := 0.0
	for r in rooms:
		if r.room_type == "Reactor":
			bonus += float(r.level - 1) * 15.0
	return bonus


## Additive food/water gather bonus from upgraded Farm Bay rooms.
func farm_room_bonus() -> float:
	var bonus := 0.0
	for r in rooms:
		if r.room_type == "Farm Bay":
			bonus += float(r.level - 1) * 0.25
	return bonus


## Spend materials to upgrade a room. Returns true on success.
func upgrade_room(index: int) -> bool:
	if index < 0 or index >= rooms.size():
		return false
	var room: Room = rooms[index]
	var cost: int = room.upgrade_cost()
	if stockpile.get("materials", 0.0) < float(cost):
		signals.log_message.emit("Not enough materials to upgrade %s (need %d)." % [room.room_type, cost])
		return false
	stockpile["materials"] -= float(cost)
	room.upgrade()
	society.recalculate(agents, rooms, stockpile, walker.halted)
	signals.resources_changed.emit(stockpile)
	signals.log_message.emit("Upgraded %s to Lvl %d (cap %d)." % [room.room_type, room.level, room.capacity])
	return true


func assign_agent_job(agent_index: int, job: int) -> void:
	if agent_index >= 0 and agent_index < agents.size():
		agents[agent_index].job = job
		agents[agent_index].current_task = null
