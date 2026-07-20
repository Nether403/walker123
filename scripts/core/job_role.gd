class_name JobRole
extends Object

const ENGINEER := 0
const HAULER := 1
const FARMER := 2
const MEDIC := 3
const GUARD := 4
const COOK := 5

const NAMES := ["Engineer", "Hauler", "Farmer", "Medic", "Guard", "Cook"]


static func name_of(job: int) -> String:
	if job >= 0 and job < NAMES.size():
		return NAMES[job]
	return "Unknown"
