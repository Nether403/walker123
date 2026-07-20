# Walking Machine Management Sim

Godot 4 (4.3) 2D management simulation. Single project, no external package manager — the only
dependency is the Godot 4.3 engine binary. Tests use the vendored GUT addon (`addons/gut`).

## Cursor Cloud specific instructions

### Engine binary
- The Godot 4.3 engine lives at `tools/Godot_v4.3-stable_linux.x86_64` (gitignored; provided by the
  startup update script). `run_tests.sh` auto-detects and uses this path, or honors a `GODOT` env var.

### Class cache / imports
- Headless test/script runs (`-s ...`) need the project imported first so `class_name` globals
  (`JobRole`, `PedestrianAgent`, `CargoItem`, GUT classes, …) register; otherwise you get
  `Identifier "X" not declared` parse errors. The update script runs
  `Godot ... --headless --path . --import` for this. If you ever hit those errors, re-run the import.
  Parse/import output doubles as the lint check — there is no separate GDScript linter in this repo.

### Tests
- `GODOT=tools/Godot_v4.3-stable_linux.x86_64 bash run_tests.sh` (25 GUT tests, <1s). Invoke via
  `bash` — `run_tests.sh` is not marked executable in git, so `./run_tests.sh` fails with exit 126.

### Running the game (GUI)
- A VNC desktop is available on `DISPLAY=:1`. Run: `DISPLAY=:1 tools/Godot_v4.3-stable_linux.x86_64 --path .`
- Use only the default `gl_compatibility` renderer (what the project pins). `mobile`/`forward_plus`
  need Vulkan, which is unavailable in this VM (`VK_KHR_surface not found`).
- Audio falls back to the dummy driver (no sound card / ALSA errors) — harmless.
- Display caveat: under llvmpipe software OpenGL over VNC the Command Deck `Control` chrome (title,
  toolbar, tabs, side panels) does not expand to fill the window; only the interior schematic renders
  at the top-left. This is a headless-VM rendering limitation, not a code bug. To verify gameplay
  reliably, prefer the GUT tests and/or a short throwaway `-s` script that drives the `SimWorld`
  autoload (e.g. `set_speed_request`, `toggle_cargo_secure`, `step(dt)`), which exercises the full
  live simulation headlessly.
