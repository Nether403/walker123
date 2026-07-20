class_name InteriorReferenceFrame
extends RefCounted

const BASE_G := 9.81


## Compute moving-reference-frame outputs for interior systems.
## Returns Dictionary with gravity_vector, floor_normal, linear_accel, angular_rate, pitch, roll.
func compute(walker: WalkingMachine, legs: LegIntegrity, _dt: float) -> Dictionary:
	var pitch: float = walker.pitch
	var roll: float = walker.roll
	# Local gravity from chassis orientation (pitch about Y, roll about X in interior plane)
	var g := Vector2(
		sin(roll) * BASE_G,
		-cos(pitch) * cos(roll) * BASE_G
	)
	# Damaged legs warp floor normal away from "up"
	var bias := legs.tilt_bias()
	var floor_normal := Vector2(-sin(roll + bias.y), cos(pitch + bias.x)).normalized()
	# Project gravity onto floor for sliding component
	var along_floor := g - floor_normal * g.dot(floor_normal)
	return {
		"gravity_vector": g,
		"floor_normal": floor_normal,
		"slide_accel": along_floor,
		"linear_accel": walker.linear_accel,
		"angular_rate": walker.angular_rate,
		"pitch": pitch,
		"roll": roll,
		"accel_magnitude": walker.linear_accel.length(),
	}
