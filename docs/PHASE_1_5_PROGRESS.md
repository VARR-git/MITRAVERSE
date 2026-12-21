# Phase 1.5 progress

Checkpoint: `checkpoint/phase-1-before-optimization` (`d85d56d`). The original project remains the base.

1. [Audit](PHASE_1_AUDIT.md): captured the inherited test result and its runtime exceptions, verified menu/world startup, and reviewed the rendered world.
2. Fixed the schedule boundary dispatch, preparation and break credit, gate arrival, assembly attendance, marker consistency, and in-place day reset.
3. Fixed runtime NPC route assignments and replaced assembly snaps with physical traversal. Rebaked against static collision, lowered the climb limit to reject the flagpole base, and corrected inaccessible destinations.
4. Tuned outdoor exposure and dawn household lighting; added lamp fades. Refined the player and four student backpacks in the existing GLB pipeline. Improved the HUD, daily report, menu focus, and audio routing/transitions.
5. [Tests](TEST_REPORT.md) and [performance](OPTIMIZATION_REPORT.md) document what was measured. [Known issues](KNOWN_ISSUES.md) separates what remains.

Phase 2 feature development was not started. See [handover](PHASE_2_HANDOVER.md) for extension points.
