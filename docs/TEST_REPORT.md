# Phase 1.5 verification

## Reproduce

```powershell
& $godot --headless --editor --import
& $godot --headless --fixed-fps 60 res://tests/run_tests.tscn -- --verify-navigation
```

Use the installed Godot 4.8 executable for `$godot`. Check stderr as well as the suite exit code: the inherited suite reported 21 passes while producing four script exceptions and shutdown leak output.

## Results

- Gameplay suite: **71 passed, 0 failed**, exit 0. Covered the two day outcomes, 06:44 and exactly 06:45 arrival, the real gate and courtyard collisions, jump/landing, clock pause, morning and afternoon attendance, departure before the end of assembly, both breaks, and restart. The optional route checks verified all 22 scheduled student/teacher agents reached destinations across nine phases, students carried backpacks in the morning, dropped them at their desks on arrival, and collected them before walking home. Added checks verify the sky uses the cloud shader, cloud colour follows the in-game time, sprinting into each of the four invisible map-edge walls stops the player while staying on the floor, the six walkway strips are an editable Node3D model (green slabs, yellow edges, arrow meshes) with external materials, NPC routes follow the west/east strips, and the four front-road cars loop in both directions.
- GPU captures reviewed the cloud sky at 05:15, 06:45, 08:00, 10:15, 12:00, 15:15, 15:45, and 16:00, including courtyard views and `06-courtyard.png` in the README (recaptured at 06:45). Walkway/backpack captures reviewed the morning walkway, desks with dropped backpacks, empty desks during collection, and dismissal at the south walkway; the headless result still prints shutdown leak warnings for two audio resources and some ObjectDB instances.
- Headless resource load: **98 loaded, 0 failed** (first-party scripts, scenes, GLBs, textures, WAV, and audio bus resource). Editor import completed; MCP logged editor-only teardown warnings.
- Actual GPU-rendered review: 14 requested views captured, including bedroom and HUD, character, house and street, school gate/courtyard, both assemblies, classroom, corridor, cafeteria, return home, and daily report. Debug cameras and clock controls set the viewpoints and phase times; they did not constitute a manual playthrough.
- At 1280×720, verified the menu's initial keyboard focus and inspected the schedule and report overlays after moving the gameplay HUD out of modal screens. The temporary review captures are under `%TEMP%/opencode/mitra-review/`.
- Tools confirmed: Godot 4.8 Mono executable, Godot CLI 0.39.1, Godot-MCP live viewport capture, PowerShell, Git, Python 3.14, and GPU rendering with Godot runtime statistics. Blender, a Blender MCP connection, and Windows export templates were not found in the local workflow.
- Unverified: full manual traversal and animation checklist, accessibility across more display sizes, hearing/volume validation, disconnected-network startup, and packaged Windows release. See [Known issues](KNOWN_ISSUES.md).
