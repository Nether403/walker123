# Walking Machine Management Sim

Godot 4 management simulation set inside an enormous walking machine.

## Requirements

- Godot 4.3+ (`godot` on PATH)

## Run

```bash
godot --path . 
```

## Tests

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

## Controls

| Key | Action |
|-----|--------|
| Space | Pause |
| 1 / 2 / 3 | Sim speed |
| H | Halt / resume |
| R | Reset scenario |

Command Deck UI: speed slider, halt for repairs, secure cargo, Bridge / Systems / Society / Interior tabs.

## Win

Reach world x ≥ 1200 (anchorage) with population ≥ 5 and hull intact.

## Lose

Power failure, hull collapse, morale mutiny, or population below floor.
