# Phase 1 audit

Checkpoint: `checkpoint/phase-1-before-optimization` (`d85d56d`).

| ID | Severity | Location | Finding | Change and verification |
|---|---|---|---|---|
| A01 | P1 | `scripts/npc/npc_manager.gd` | Untyped fallback arrays throw at assembly preparation and breaks, skipping teacher orders. | Use typed paths; exercise both transitions and check stderr. |
| A02 | P1 | `scripts/scheduling/daily_schedule_manager.gd` | Inherited afternoon prep starts at 15:10 and assigns an unconfirmed official start. | Start prep at 15:15; verify default and configurable start. |
| A03 | P1 | `scripts/core/game_world_controller.gd` | Entering the field early awards attendance; entering or staying in zones across boundaries gives inconsistent credit. | Use zone occupancy and active schedule phase; test early exit, remaining in the zone and explicit interactions. |
| A04 | P1 | `scripts/quests/quest_manager.gd` and schedule | Preparation and break objectives can succeed without the required actions; marker can disagree with the active objective. | Require action and keep marker tied to selected active objective. |
| A05 | P1 | `scripts/npc/` | NPCs teleport into formation and move through collision when stuck. | Keep navigating through the assembly transition; retry stalled paths without moving the body directly. |
| A06 | P2 | `scripts/time/game_time_manager.gd` | Callbacks see the final clock value during a multi-boundary jump. | Set the clock to each crossed event time before emitting; exercise large jumps. |
| A07 | P2 | `tests/phase1_verification.gd` | Assertions pass despite runtime errors, and some destination checks only read slot definitions. | Assert actual issued orders and check the engine log. |
| A08 | P1 | `scenes/main/game_world.tscn`, NPC controller | Rendered traversal stalled at shallow floor lips, and a physics trace located stalled routes against the flagpole base. | Add capsule-safe threshold traversal and rebake with a lower climb limit; verify physical arrival for all 22 scheduled NPCs. |
| A09 | P2 | `scripts/player/player_controller.gd`, HUD | Landing transition could never run as written; restart retained transient camera, toast and prompt state. | Detect actual landing after movement and reset transient state. |
| A10 | P2 | Time-of-day controller, world scene | Bright school surfaces clipped in rendered review; night lamp group membership was absent in the packed scene. | Lower direct light, restore serialized groups and fade lamps. Compare rendered views. |
| A11 | P2 | HUD | Top-center notifications overlapped the objective card in the rendered review. | Move notifications above the bottom prompt, increase text readability and expose destination/deadline. |
| A12 | P2 | Audio manager | Each sound allocated a new player; fast-forward could overlap many bells and notifications. | Reuse players and buses, fade ambience, and test repeated phase transitions. |
| A13 | P2 | Player and student GLBs | Backpack had a flat exposed slab over an oval shell in close-up. | Keep the existing skeleton and remodel the bag as a shaped fabric shell and rounded zip pocket. |
| A14 | P1 | `scenes/main/game_world.tscn` | The school arrival trigger covered a wide area rather than the main gate shown in the objective. | Move the trigger to the gate opening and verify using player input. |
