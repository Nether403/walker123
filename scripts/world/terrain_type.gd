class_name TerrainType
extends RefCounted

var id: String
var gather_food: float
var gather_materials: float
var gather_water: float
var noise_multiplier: float
var speed_multiplier: float
var wear_multiplier: float
var display_name: String


func _init(
	p_id: String = "plains",
	p_name: String = "Plains",
	food: float = 1.0,
	mats: float = 0.5,
	water: float = 0.8,
	noise: float = 1.0,
	speed: float = 1.0,
	wear: float = 1.0
) -> void:
	id = p_id
	display_name = p_name
	gather_food = food
	gather_materials = mats
	gather_water = water
	noise_multiplier = noise
	speed_multiplier = speed
	wear_multiplier = wear
