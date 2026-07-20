class_name PedestrianAgent
extends RefCounted

var id: String
var job: int = JobRole.HAULER
var position: Vector2 = Vector2.ZERO
var velocity: Vector2 = Vector2.ZERO
var food_need: float = 0.3
var rest_need: float = 0.2
var safety_need: float = 0.0
var morale: float = 0.7
var staggering: bool = false
var fallen: bool = false
var fall_timer: float = 0.0
var current_task = null  # JobTask or null
var work_progress: float = 0.0
var alive: bool = true


func _init(p_id: String = "crew", p_job: int = JobRole.HAULER) -> void:
	id = p_id
	job = p_job


func tick(dt: float, frame: Dictionary, stagger_thresh: float, fall_thresh: float) -> void:
	if not alive:
		return
	var accel: float = frame.get("accel_magnitude", 0.0)
	var slide: Vector2 = frame.get("slide_accel", Vector2.ZERO)

	if fallen:
		fall_timer -= dt
		if fall_timer <= 0.0:
			fallen = false
			staggering = false
		else:
			velocity = Vector2.ZERO
			return

	if accel >= fall_thresh:
		fallen = true
		staggering = false
		fall_timer = 2.5
		current_task = null
		work_progress = 0.0
		safety_need = minf(1.0, safety_need + 0.25)
		return

	staggering = accel >= stagger_thresh
	if staggering:
		position += slide.normalized() * 20.0 * dt * (accel / stagger_thresh)
		work_progress *= 0.5
		safety_need = minf(1.0, safety_need + 0.05 * dt)
		return

	# Needs drift
	food_need = minf(1.0, food_need + 0.01 * dt)
	rest_need = minf(1.0, rest_need + 0.008 * dt)
	safety_need = maxf(0.0, safety_need - 0.02 * dt)
