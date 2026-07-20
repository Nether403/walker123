# PRD: Walking Machine Management Sim

## Vision

A management simulation set exclusively inside an enormous walking machine. Continuous locomotion dynamically alters every onboard system. The player oversees vehicle subsystems and the society inside through unified interfaces.

## Core Mechanics (acceptance)

1. **Fluid tilt spill** — Water shifts and spills between connected tanks according to tilt angle; volume is conserved.
2. **Cargo physics** — Unsecured cargo slides or topples; secured cargo remains static under the same forces.
3. **Pedestrian stagger/fall** — Soft and hard acceleration thresholds cause stagger then fall, interrupting tasks.
4. **Damaged legs** — Alter floor slope and gravity direction (`g_local`) in real time via the moving reference frame.
5. **Terrain gathering** — External terrain type modulates resource gathering rates.
6. **Noise attraction** — Noise volume draws hostile entities toward the machine.
7. **Halt for repairs** — Restores durability but triggers resource drain, enemy encounters, and internal unrest.

## Vehicle subsystems

- Power (generator, battery, load)
- Locomotion (speed vs power and leg health)
- Structure integrity (hull HP)

## Society systems

- Population needs (food, rest, safety)
- Work schedules and job roles: Engineer, Hauler, Farmer/Gatherer, Medic, Guard, Cook
- Morale and spatial allocation across rooms

## Rooms (slice)

Barracks, Mess, Workshop, Farm Bay, Bridge, Medbay, Cargo Hold, Reactor

## Terrains (slice)

Plains, Forest, Hills, Swamp, Ruins, Ash Wastes

## Hostiles (slice)

Scavengers, Flyers, Burrowers

## Win / Lose

- **Win:** Reach safe anchorage with population above floor and hull intact
- **Lose:** Total power failure, hull collapse, or morale collapse (mutiny)

## Technical requirements

Interconnected physics, real-time systems design, AI task scheduling, and moving reference-frame calculations are core, testable features (GUT).
