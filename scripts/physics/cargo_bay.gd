class_name CargoBay
extends RefCounted

var items: Array = []
const SLIDE_FRICTION := 3.5
const TOPPLE_ANGLE := 0.55


func tick(dt: float, frame: Dictionary) -> void:
	var slide: Vector2 = frame.get("slide_accel", Vector2.ZERO)
	var g: Vector2 = frame.get("gravity_vector", Vector2(0, -9.81))
	var pitch: float = frame.get("pitch", 0.0)
	var roll: float = frame.get("roll", 0.0)
	var tilt := sqrt(pitch * pitch + roll * roll)

	for item in items:
		var c: CargoItem = item
		if c.secured:
			c.velocity = Vector2.ZERO
			continue
		# Slide along floor from tilt-induced acceleration
		var force := slide / maxf(c.mass, 0.1)
		c.velocity += force * dt
		# Friction
		var spd := c.velocity.length()
		if spd > 0.0:
			var decel := minf(spd, SLIDE_FRICTION * dt)
			c.velocity = c.velocity.move_toward(Vector2.ZERO, decel)
		c.position += c.velocity * dt
		# Bound cargo hold
		c.position.x = clampf(c.position.x, 320.0, 480.0)
		c.position.y = clampf(c.position.y, 320.0, 440.0)
		# Topple when projected CoM leaves support
		var lateral_g := absf(g.x)
		var com_shift := lateral_g / maxf(absf(g.y), 0.1) * 10.0
		if tilt > TOPPLE_ANGLE or com_shift > c.support_half_width():
			c.toppled = true
			c.velocity *= 0.5
