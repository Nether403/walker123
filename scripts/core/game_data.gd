class_name GameData
extends RefCounted
## Static catalog for terrains, jobs, rooms, enemies used by UI and scenario.


static func terrain_ids() -> PackedStringArray:
	return PackedStringArray(["plains", "forest", "hills", "swamp", "ruins", "ash"])


static func room_types() -> PackedStringArray:
	return PackedStringArray(["Barracks", "Mess", "Workshop", "Farm Bay", "Bridge", "Medbay", "Cargo Hold", "Reactor"])


static func enemy_kinds() -> PackedStringArray:
	return PackedStringArray(["scavenger", "flyer", "burrower"])


static func job_names() -> PackedStringArray:
	return PackedStringArray(JobRole.NAMES)
