class_name HostileDirector
extends RefCounted

var hostiles: Array = []
var raid_active: bool = false
var raid_timer: float = 0.0
var spawn_accumulator: float = 0.0
var last_raid_kind: String = ""
var encounter_risk: float = 0.0


func tick(dt: float, walker_pos: Vector2, noise: float, terrain: TerrainType, society: SocietyDirector, agents: Array, rng: RandomNumberGenerator) -> void:
	encounter_risk = noise * 0.05
	spawn_accumulator += noise * dt * 0.08
	if spawn_accumulator >= 10.0:
		spawn_accumulator = 0.0
		_spawn(walker_pos, terrain, rng)

	for h in hostiles:
		var dir: Vector2 = (walker_pos - h.position)
		if dir.length() > 0.1:
			h.position += dir.normalized() * h.speed * dt

	# Boarding check
	var boarded := false
	var kind := ""
	for h in hostiles:
		if h.position.distance_to(walker_pos) < 8.0:
			boarded = true
			kind = h.kind
			break
	if boarded and not raid_active:
		_start_raid(kind, society, agents)
		hostiles = hostiles.filter(func(h): return h.position.distance_to(walker_pos) >= 8.0)

	if raid_active:
		raid_timer -= dt
		society.raid_pressure = minf(1.0, society.raid_pressure + 0.1 * dt)
		if raid_timer <= 0.0:
			raid_active = false


func _spawn(walker_pos: Vector2, terrain: TerrainType, rng: RandomNumberGenerator) -> void:
	var kinds := ["scavenger", "flyer", "burrower"]
	var weights: Array = [1.0, 0.7 * terrain.noise_multiplier, 0.5]
	var pick: String = _weighted(kinds, weights, rng)
	var offset := Vector2(rng.randf_range(-80, -40), rng.randf_range(-30, 30))
	hostiles.append(HostileEntity.new(pick, walker_pos + offset))


func _weighted(kinds: Array, weights: Array, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for w in weights:
		total += float(w)
	var r := rng.randf() * total
	var acc := 0.0
	for i in kinds.size():
		acc += float(weights[i])
		if r <= acc:
			return kinds[i]
	return kinds[0]


func _start_raid(kind: String, society: SocietyDirector, agents: Array) -> void:
	raid_active = true
	raid_timer = 8.0
	last_raid_kind = kind
	society.unrest = minf(1.0, society.unrest + 0.1)
	# Guards mitigate casualties
	var guards := 0
	for a in agents:
		if a.alive and a.job == JobRole.GUARD and not a.fallen:
			guards += 1
	if guards < 1 and agents.size() > 0:
		for a in agents:
			if a.alive:
				a.safety_need = minf(1.0, a.safety_need + 0.4)
				break


func force_spawn_near(walker_pos: Vector2, kind: String = "scavenger") -> void:
	hostiles.append(HostileEntity.new(kind, walker_pos + Vector2(-5, 0)))
