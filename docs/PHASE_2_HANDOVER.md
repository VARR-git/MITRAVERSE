# Phase 2 handover

The daily loop is ready for integration work. For competition release, resolve the remaining art, manual QA, packaging, and distribution checks in [Known issues](KNOWN_ISSUES.md).

- Start with [architecture](PROJECT_ARCHITECTURE.md) and [schedule](GAME_DESIGN.md). `main_menu.tscn` enters `game_world.tscn`; `GameWorldController.start_new_day()` resets the live day.
- Use `GameTimeManager.set_time_scale()` to change acceleration. Schedule transitions come from `event_triggered` at their boundary minutes, even on fast-forward. Restart the day to rewind. `DailyScheduleManager.afternoon_assembly_start_minutes` defaults to `0`: optional confirmed starts are strictly between 15:15 and 16:00. Set the value before resetting the day.
- To add a learning activity, place an `InteractableArea` or use the existing class-desk interaction, gate it by phase, and report the player's result to `QuestManager`. Keep the three class windows and attendance rules. Verify restart and users skipping or missing the activity.
- To add a location, place it in `game_world.tscn`, keep simplified architecture collision on layer 1, and use detection masks for the player (layer 2) or interactables (layer 4). NPCs use layer 8. Update destination slots where needed, rebake static navigation, and run route tests. Preserve the navigation map's 0.08 m cell height and check capsule clearance at doors.
- Import rigged actors as `.glb`; the existing controller expects `AnimationPlayer` clips including `idle`, `walk`, `jog`, `run`, `sit`, and `assembly_stand`. Use [the manifest](ASSET_MANIFEST.md) for provenance and record any new asset's license. Sign artwork is supplied by project PNG textures; replace those with approved artwork if required.
- Use [test commands](TEST_REPORT.md) before changes to movement or time. Do not use the batch world builder as an asset importer; it overwrites the generated world scene.
