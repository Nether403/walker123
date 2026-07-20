# Walking Machine Management Sim

A management simulation set entirely inside an enormous, continuously walking machine. You are the
command deck: keep a colony of crew alive while the machine's own locomotion constantly reshapes
every onboard system — fluids slosh with the tilt, cargo slides, crew stagger, and damaged legs
change which way "down" is. Guide the walker across six terrain bands to the safe anchorage before
power, hull, or morale gives out.

Built with **Godot 4.3** (GDScript). Fully deterministic, physics-coupled simulation with a unit
test suite (GUT).

---

## The idea

Everything happens on one moving vehicle. There is no separate "world map" and "base" — the base
*is* the vehicle, and moving it is what makes running it hard:

- Walking creates a gait that pitches and rolls the interior in real time.
- That tilt makes water flow between tanks, unsecured cargo slide and topple, and crew stagger or fall.
- Damaged legs bias the tilt and slow you down, feeding back into all of the above.
- Speed and halting change your noise footprint, which draws hostiles.

You manage the machine and the society inside it through a single unified Command Deck.

## Features

### Simulation
- Moving reference frame: gait + leg damage produce live pitch/roll and a local gravity vector.
- Fluid network: water shifts between connected tanks by tilt, conserving volume.
- Cargo physics: unsecured crates slide/topple under acceleration; secured crates stay put.
- Crew agents: soft/hard acceleration thresholds cause stagger then falls, interrupting work.
- Terrain: six biomes (Plains, Forest, Hills, Swamp, Ruins, Ash Wastes) modulate speed, gather
  rates, noise, and leg wear.
- Hostiles: noise attracts scavengers, flyers, and burrowers that home in and can board you.
- Power & structure: fuel-fed generator, battery buffer, hull integrity, and six independent legs.

### Player decisions
- **Route choice** — each leg offers two terrains with different speed / noise / gather / wear
  tradeoffs. Pick your path.
- **Power allocation** — split surplus reactor power between **Move** (speed), **Repair** (mend hull
  and legs while under way, spending materials), and **Farm** (more food and water).
- **Build / upgrade rooms** — spend materials to level rooms: bigger Barracks ease crowding (morale),
  Reactor raises the power ceiling, Farm Bay raises gather yield.
- **Crew & logistics** — reassign jobs, rebalance room occupancy, secure cargo, and halt for fast
  repairs (which drains stores, raises unrest, and draws enemies).

### Quality of life
- Onboarding tutorial overlay (and a `?` button to reopen it).
- Run-end score screen (survivors, hull, morale, distance, time).
- Save / load the full run to disk.
- Procedural sound effects for key events.

## Requirements

- [Godot 4.3+](https://godotengine.org/download) with `godot` on your `PATH`.

No other dependencies — GUT (the test framework) is vendored in `addons/gut`.

## Run

```bash
godot --path .
```

The Command Deck opens with a short how-to-play overlay; click **Start Run** to begin.

## Controls

| Input | Action |
|-------|--------|
| `Space` | Pause / resume |
| `1` / `2` / `3` | Simulation speed (1x / 2x / 3x) |
| `H` | Halt / resume locomotion |
| `R` | Start a new run |

On-screen: speed-request slider, **Halt for Repairs**, **Secure Cargo**, **Save** / **Load**, and the
tabbed panels below.

## The Command Deck

| Tab | What you do |
|-----|-------------|
| **Bridge** | Watch stores (food/materials/water/fuel) and morale; choose the next leg's route. |
| **Systems** | Monitor power, hull, per-leg durability, tilt, and tanks; set the power allocation. |
| **Society** | Review crew and tasks; cycle jobs, rebalance rooms, and upgrade rooms with materials. |
| **Interior** | Read the live schematic on the right (rooms, tanks, cargo, crew, tilt indicator). |

## Win / lose

- **Win:** reach the anchorage at world distance **1200** with population **≥ 5** and the hull intact.
- **Lose:** total power failure, hull collapse, morale collapse (mutiny), or population below the floor.

## Tests

The suite runs headless with GUT:

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

If you hit `Identifier "X" not declared` parse errors (e.g. after adding a script with a new
`class_name`), import the project once so the global class cache regenerates:

```bash
godot --headless --path . --import
```

## Project structure

```
scripts/
  core/      SimWorld autoload, clock, signals, static game data, job roles
  frame/     walking machine, leg integrity, interior reference frame
  physics/   water tanks, fluid network, cargo items, cargo bay
  world/     terrain, route choice, hostiles, halt & scenario controllers
  society/   rooms, jobs, scheduler, society director, crew agents
  vehicle/   power / locomotion / structure subsystems
  ui/        main, command deck, interior view, procedural SFX
scenes/      main scene + command deck scene
tests/       GUT unit/integration tests
addons/gut/  vendored test framework
prd/         product requirements
```

Autoloads: `SimWorld` (the whole simulation) and `Sfx` (sound). The simulation logic lives in
`SimWorld.step(dt)`, which the same GUT tests drive directly — so gameplay is testable without the UI.

## Technical notes

- Rendering uses the `gl_compatibility` (OpenGL) backend, set in `project.godot`.
- Saves are written to Godot's `user://` directory as `savegame.json`.
- Sound effects are synthesized at runtime (no audio assets committed).

## License

Uses [GUT](https://github.com/bitwes/Gut) for testing (see `addons/gut/LICENSE.md`).
