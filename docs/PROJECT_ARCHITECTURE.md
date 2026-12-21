# Project architecture

MITRAVERSE runs on Godot 4.8 Mono, using GDScript, GL Compatibility, and Jolt. Game content and audio load from the project. The C# Godot-MCP addon is editor tooling.

| Entry point | Responsibility |
|---|---|
| `scenes/main/main_menu.tscn` | Indonesian menu and controls guide. |
| `scenes/main/game_world.tscn` | Playable campus and neighborhood, static colliders, baked `NavigationRegion3D`, lights, trigger zones, interactables, NPCs, and HUD. Most building and interior nodes live directly in this scene. |
| `scenes/characters/player.tscn` | Player capsule, rigged GLB, camera spring arm and interaction sensor. |
| `scenes/characters/npc_character.tscn` | NPC capsule and navigation agent; model variants are assigned by `NPCManager`. |
| `scripts/time/game_time_manager.gd` | Authoritative clock. Starts at 300 minutes (05:00), defaults to one game minute per real second, and evaluates skipped boundaries in chronological order. |
| `scripts/scheduling/daily_schedule_manager.gd` | Translates clock events into phases, quest transitions and school bells. See [the schedule](GAME_DESIGN.md). |
| `scripts/core/game_world_controller.gd` | Connects gameplay zones to attendance and interactions; ends/restarts the day. |
| `scripts/quests/quest_manager.gd` | Owns Q001–Q012 definitions and statuses and synchronizes the beacon with the active objective. `quest_data.gd` is unused resource scaffolding. |
| `scripts/core/game_state.gd` | Session settings, preparation flags, attendance and report data. No persistent save system. |
| `scripts/npc/npc_manager.gd` | Assigns unique destination slots by phase. NPC agents request paths when assigned, at waypoints or after stalling. |
| `scripts/core/walking_character.gd` | Shared collision-checked traversal for low thresholds. Player and NPCs use `CharacterBody3D`. |
| `scripts/core/audio_manager.gd`, `default_bus_layout.tres` | Offline WAV playback, ambience transitions, and separate SFX/UI buses. |
| `scripts/environment/time_of_day_controller.gd`, `scripts/ui/hud_controller.gd` | Time-of-day presentation, HUD, schedule, settings, notifications, and daily report. |

`tools/build_world.gd` is a batch generator, not a startup dependency. It rebuilds the entire scene; avoid running it over hand-edited scene work. Bake navigation from the static colliders after changing walkable geometry.
