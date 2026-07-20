class_name FluidNetwork
extends RefCounted

var tanks: Array = []  # WaterTank
var connections: Array = []  # Dictionary {a, b, flow_rate}
var total_spilled: float = 0.0
const VALVE_THRESHOLD := 0.02


func setup_default_tanks() -> void:
	tanks.clear()
	connections.clear()
	tanks.append(WaterTank.new("port", 100.0, 70.0, 1.0))
	tanks.append(WaterTank.new("starboard", 100.0, 70.0, 1.0))
	tanks.append(WaterTank.new("keel", 120.0, 40.0, -1.0))
	tanks.append(WaterTank.new("header", 80.0, 50.0, 2.0))
	connect_tanks(0, 2, 25.0)
	connect_tanks(1, 2, 25.0)
	connect_tanks(3, 0, 18.0)
	connect_tanks(3, 1, 18.0)


func connect_tanks(a: int, b: int, flow_rate: float) -> void:
	connections.append({"a": a, "b": b, "flow_rate": flow_rate})


func total_volume() -> float:
	var s := 0.0
	for t in tanks:
		s += t.volume
	return s


## Effective relative height of a tank under current tilt.
func effective_height(tank: WaterTank, pitch: float, roll: float) -> float:
	# Map height_offset onto tilted axis; port/starboard use roll via index convention
	return tank.height_offset * cos(pitch) * cos(roll)


func tick(dt: float, frame: Dictionary) -> void:
	var pitch: float = frame.get("pitch", 0.0)
	var roll: float = frame.get("roll", 0.0)
	# Port/starboard lateral offset from roll
	for i in tanks.size():
		var t: WaterTank = tanks[i]
		if t.id == "port":
			t.height_offset = 1.0 - roll * 3.0
		elif t.id == "starboard":
			t.height_offset = 1.0 + roll * 3.0
		elif t.id == "header":
			t.height_offset = 2.0 + pitch * 2.0
		elif t.id == "keel":
			t.height_offset = -1.0 - absf(pitch) - absf(roll)

	for c in connections:
		var a: WaterTank = tanks[c.a]
		var b: WaterTank = tanks[c.b]
		var ha := effective_height(a, pitch, roll)
		var hb := effective_height(b, pitch, roll)
		var delta_h := ha - hb
		if absf(delta_h) < VALVE_THRESHOLD:
			continue
		# Flow from higher to lower
		var direction := 1.0 if delta_h > 0.0 else -1.0
		var magnitude := minf(absf(delta_h) * c.flow_rate * dt, a.volume if direction > 0.0 else b.volume)
		magnitude = minf(magnitude, b.free_capacity() if direction > 0.0 else a.free_capacity())
		if direction > 0.0:
			a.volume -= magnitude
			b.volume += magnitude
		else:
			b.volume -= magnitude
			a.volume += magnitude
		# Spill if over capacity (shouldn't happen due to free_capacity clamp)
		for t in [a, b]:
			if t.volume > t.capacity:
				total_spilled += t.volume - t.capacity
				t.volume = t.capacity
