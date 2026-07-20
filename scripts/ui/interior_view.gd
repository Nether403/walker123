extends Control
## Schematic top-down interior with tilt overlay, tanks, cargo, agents.

func _draw() -> void:
	if SimWorld == null or SimWorld.walker == null:
		return
	var frame: Dictionary = SimWorld.ref_frame.compute(SimWorld.walker, SimWorld.legs, 0.016)
	# Deck background
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.16, 0.2))
	draw_rect(Rect2(20, 20, size.x - 40, size.y - 40), Color(0.18, 0.22, 0.28), false, 2.0)

	# Rooms
	for r in SimWorld.rooms:
		var col := Color(0.25, 0.35, 0.4, 0.8)
		match r.room_type:
			"Reactor":
				col = Color(0.45, 0.25, 0.15, 0.85)
			"Barracks":
				col = Color(0.2, 0.3, 0.45, 0.85)
			"Cargo Hold":
				col = Color(0.35, 0.3, 0.2, 0.85)
			"Farm Bay":
				col = Color(0.2, 0.4, 0.25, 0.85)
		var rect := Rect2(r.position, Vector2(120, 100))
		draw_rect(rect, col)
		draw_rect(rect, Color(0.7, 0.75, 0.7), false, 1.0)
		draw_string(ThemeDB.fallback_font, r.position + Vector2(6, 16), r.room_type, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)

	# Water tanks
	var tx := 520.0
	var ty := 40.0
	for tank in SimWorld.fluids.tanks:
		var h: float = 50.0
		var fill_h: float = h * tank.fill_ratio()
		draw_rect(Rect2(tx, ty, 36, h), Color(0.15, 0.2, 0.25))
		draw_rect(Rect2(tx, ty + h - fill_h, 36, fill_h), Color(0.25, 0.55, 0.85))
		draw_string(ThemeDB.fallback_font, Vector2(tx, ty + h + 14), tank.id.substr(0, 4), HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
		tx += 44

	# Cargo
	for c in SimWorld.cargo_items:
		var col := Color(0.6, 0.45, 0.2) if not c.toppled else Color(0.7, 0.2, 0.2)
		if c.secured:
			col = Color(0.3, 0.55, 0.35)
		draw_rect(Rect2(c.position, Vector2(c.width, c.width * 0.7)), col)

	# Agents
	for a in SimWorld.agents:
		if not a.alive:
			continue
		var col := Color(0.85, 0.8, 0.55)
		if a.fallen:
			col = Color(0.9, 0.3, 0.3)
		elif a.staggering:
			col = Color(0.95, 0.7, 0.2)
		draw_circle(a.position, 5.0, col)

	# Tilt arrow
	var slide: Vector2 = frame.get("slide_accel", Vector2.ZERO)
	var origin := Vector2(size.x - 80, 60)
	draw_circle(origin, 28, Color(0.1, 0.1, 0.12, 0.7))
	var dir: Vector2 = slide
	if dir.length() < 0.05:
		dir = Vector2(frame.get("roll", 0.0), -frame.get("pitch", 0.0))
	if dir.length() > 0.001:
		draw_line(origin, origin + dir.normalized() * 24.0, Color(0.95, 0.75, 0.3), 3.0)
	draw_string(ThemeDB.fallback_font, origin + Vector2(-20, 44), "TILT", HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
