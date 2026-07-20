extends Control
## Main scenario boot — mounts Command Deck UI.

func _ready() -> void:
	SimWorld.paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_SPACE:
				SimWorld.paused = not SimWorld.paused
			KEY_1:
				SimWorld.speed_mult = 1.0
			KEY_2:
				SimWorld.speed_mult = 2.0
			KEY_3:
				SimWorld.speed_mult = 3.0
			KEY_H:
				SimWorld.set_halted(not SimWorld.walker.halted)
			KEY_R:
				SimWorld.reset_scenario(42)
