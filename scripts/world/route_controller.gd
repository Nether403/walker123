class_name RouteController
extends RefCounted
## Segmented route: each leg offers two terrain options with different
## speed / noise / gather / wear tradeoffs. The player commits the next leg.

const SEGMENT_LENGTH := 200.0

var anchorage_x: float = 1200.0
var _selected: Dictionary = {}   # segment index -> terrain id
var _seed: int = 42
var _terrain_ids: Array = []


func setup(terrain_ids: Array, seed_value: int = 42) -> void:
	_terrain_ids = terrain_ids.duplicate()
	_seed = seed_value
	_selected.clear()


func segment_index(x: float) -> int:
	return maxi(0, int(x / SEGMENT_LENGTH))


func next_segment(x: float) -> int:
	return segment_index(x) + 1


func total_segments() -> int:
	return int(ceil(anchorage_x / SEGMENT_LENGTH))


## Deterministic pair of distinct terrain options for a segment.
## Segment 0 is always a gentle Plains intro.
func options_for(seg: int) -> Array:
	if seg <= 0:
		return ["plains", "plains"]
	var pool: Array = []
	for id in _terrain_ids:
		if id != "plains":
			pool.append(id)
	if pool.size() < 2:
		return ["forest", "hills"]
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed * 1000 + seg
	var a: int = rng.randi() % pool.size()
	var b: int = rng.randi() % pool.size()
	while b == a:
		b = (b + 1) % pool.size()
	return [pool[a], pool[b]]


func selected_id(seg: int) -> String:
	if _selected.has(seg):
		return _selected[seg]
	return options_for(seg)[0]


func choose(seg: int, id: String) -> void:
	_selected[seg] = id


func terrain_id_at(x: float) -> String:
	return selected_id(segment_index(x))
