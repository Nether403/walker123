class_name WalkingMachine
extends RefCounted

var world_position: Vector2 = Vector2.ZERO
var speed: float = 0.0
var speed_request: float = 8.0
var max_speed: float = 14.0
var halted: bool = false
var stride_phase: float = 0.0
var cadence: float = 1.2
var pitch: float = 0.0
var roll: float = 0.0
var linear_accel: Vector2 = Vector2.ZERO
var angular_rate: float = 0.0
var legs: LegIntegrity
var distance_traveled: float = 0.0

var _prev_velocity: Vector2 = Vector2.ZERO


func set_halted(value: bool) -> void:
	halted = value
	if halted:
		speed_request = 0.0


func tick(dt: float, available_power_ratio: float, terrain: TerrainType) -> void:
	var safe_max := max_speed * legs.speed_multiplier() * terrain.speed_multiplier
	var target := 0.0 if halted else minf(speed_request, safe_max) * clampf(available_power_ratio, 0.0, 1.0)
	var prev_speed := speed
	speed = move_toward(speed, target, 6.0 * dt)
	world_position.x += speed * dt
	distance_traveled += speed * dt

	if not halted and speed > 0.05:
		stride_phase = fposmod(stride_phase + cadence * (speed / maxf(max_speed, 0.01)) * dt * TAU, TAU)
	else:
		stride_phase = 0.0

	# Gait bob + leg damage bias
	var gait_pitch := sin(stride_phase) * 0.04 * (speed / maxf(max_speed, 0.01))
	var gait_roll := cos(stride_phase * 0.5) * 0.03 * (speed / maxf(max_speed, 0.01))
	var bias := legs.tilt_bias()
	pitch = gait_pitch + bias.x
	roll = gait_roll + bias.y

	var velocity := Vector2(speed, 0.0)
	linear_accel = (velocity - _prev_velocity) / maxf(dt, 0.0001)
	# Include gait lateral jolt approximated from phase derivative
	linear_accel.y += cos(stride_phase) * cadence * speed * 0.15
	angular_rate = (pitch + roll) * cadence
	_prev_velocity = velocity

	# Wear on legs while walking
	if not halted and speed > 1.0:
		legs.apply_wear(dt * 0.15 * (speed / max_speed) * terrain.wear_multiplier)


func noise_volume(terrain: TerrainType) -> float:
	if halted:
		return 2.0 * terrain.noise_multiplier
	return (4.0 + speed * 1.5 + legs.damage_noise()) * terrain.noise_multiplier
