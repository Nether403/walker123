## Simulation signal bus and shared constants.
class_name SimSignals
extends Node

signal tick(delta: float, sim_time: float)
signal frame_updated(frame: Dictionary)
signal halt_changed(halted: bool)
signal morale_changed(morale: float)
signal raid_started(enemy_type: String)
signal game_over(won: bool, reason: String)
signal resources_changed(stockpile: Dictionary)
signal log_message(text: String)
