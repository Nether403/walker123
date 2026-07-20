class_name LegIntegrity
extends RefCounted

var leg_count: int = 6
var durability: Array = []  # 0..1 per leg
var max_durability: float = 1.0


func _init(count: int = 6) -> void:
	leg_count = count
	durability.clear()
	for i in leg_count:
		durability.append(1.0)


func average_health() -> float:
	if durability.is_empty():
		return 0.0
	var s := 0.0
	for d in durability:
		s += d
	return s / float(durability.size())


func speed_multiplier() -> float:
	return clampf(0.35 + average_health() * 0.65, 0.2, 1.0)


## Returns Vector2(pitch_bias, roll_bias) in radians from asymmetric damage.
func tilt_bias() -> Vector2:
	if durability.is_empty():
		return Vector2.ZERO
	var left := 0.0
	var right := 0.0
	var front := 0.0
	var rear := 0.0
	var half := int(leg_count / 2.0)
	for i in leg_count:
		var loss := 1.0 - float(durability[i])
		if i < half:
			left += loss
		else:
			right += loss
		if i % 2 == 0:
			front += loss
		else:
			rear += loss
	var roll_bias := (right - left) / float(leg_count) * 0.45
	var pitch_bias := (rear - front) / float(leg_count) * 0.35
	return Vector2(pitch_bias, roll_bias)


func apply_wear(amount: float) -> void:
	for i in durability.size():
		durability[i] = maxf(0.0, durability[i] - amount * (0.7 + 0.6 * sin(i + 1.0)) / float(leg_count))


func damage_leg(index: int, amount: float) -> void:
	if index < 0 or index >= durability.size():
		return
	durability[index] = maxf(0.0, durability[index] - amount)


func repair(amount: float) -> void:
	for i in durability.size():
		durability[i] = minf(max_durability, durability[i] + amount)


func damage_noise() -> float:
	return (1.0 - average_health()) * 8.0
