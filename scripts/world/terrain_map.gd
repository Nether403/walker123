class_name TerrainMap
extends RefCounted

var bands: Array = []  # {start_x, end_x, terrain: TerrainType}
var catalog: Dictionary = {}


func setup_scenario_bands() -> void:
	catalog = {
		"plains": TerrainType.new("plains", "Plains", 1.2, 0.4, 0.9, 0.9, 1.0, 0.8),
		"forest": TerrainType.new("forest", "Forest", 1.5, 0.8, 1.0, 1.1, 0.85, 1.0),
		"hills": TerrainType.new("hills", "Hills", 0.7, 1.2, 0.6, 1.2, 0.7, 1.3),
		"swamp": TerrainType.new("swamp", "Swamp", 0.9, 0.3, 1.6, 0.8, 0.55, 1.4),
		"ruins": TerrainType.new("ruins", "Ruins", 0.4, 1.8, 0.4, 1.5, 0.75, 1.2),
		"ash": TerrainType.new("ash", "Ash Wastes", 0.2, 0.6, 0.2, 1.8, 0.9, 1.6),
	}
	bands = [
		{"start_x": 0.0, "end_x": 200.0, "terrain": catalog.plains},
		{"start_x": 200.0, "end_x": 400.0, "terrain": catalog.forest},
		{"start_x": 400.0, "end_x": 600.0, "terrain": catalog.hills},
		{"start_x": 600.0, "end_x": 800.0, "terrain": catalog.swamp},
		{"start_x": 800.0, "end_x": 1000.0, "terrain": catalog.ruins},
		{"start_x": 1000.0, "end_x": 1400.0, "terrain": catalog.ash},
	]


func terrain_at(x: float) -> TerrainType:
	for b in bands:
		if x >= b.start_x and x < b.end_x:
			return b.terrain
	return catalog.ash


## Gathering rates scale with slow speed / halt.
func gather_rate(terrain: TerrainType, speed: float, halted: bool) -> Dictionary:
	var speed_factor := 1.0 if halted else clampf(1.0 - speed / 14.0, 0.15, 1.0)
	if halted:
		speed_factor = 1.35
	return {
		"food": terrain.gather_food * speed_factor,
		"materials": terrain.gather_materials * speed_factor,
		"water": terrain.gather_water * speed_factor,
	}
