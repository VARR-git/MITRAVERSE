# Performance

Windows, Godot 4.8 Mono, GL Compatibility, Jolt, RTX 3050 Laptop 6 GB. A/B at an actual 1920×1080 borderless window, VSync disabled and unlocked FPS. Same fixed camera per scene. Each recorded sample used 120 warm-up frames and 360 measured frames. Baseline is `d85d56d`; its courtyard run emitted the inherited teacher-route error, so NPC work is not identical.

| View | Frame median, ms | Frame p95, ms | Physics monitor median, ms | Render draw calls, mean |
|---|---:|---:|---:|---:|
| Bedroom, near 05:00 | 6.972 → 6.953 | 7.951 → 7.804 | 0.857 → 0.630 | 2,049 → 2,049 |
| Courtyard, near 06:45 | 5.252 → 5.318 | 6.282 → 6.369 | 1.038 → 0.899 | 1,346 → 1,412 |

The engine physics monitor fell in both snapshots. Frame times were broadly unchanged; courtyard draw calls increased with the revised routing and lighting. The measured views met the 16.7 ms frame budget at p95 on this laptop; this is not a full-day or hardware-wide guarantee.

- Load plus ready, single observed sample: 305 → 310 ms. Godot static memory monitors were approximately 142 MB; reported video memory was 35.1 MB at the bedroom and 37.4 MB in the courtyard after the changes.
- Stationary grounded NPCs skip movement work. Audio reuses players, lighting updates at quarter-minute resolution, and the daytime lamp fade removes inactive street lights. The renderer and physics backend were retained.
- Unmeasured: isolated GPU timings and utilization, OS process RSS, processor utilization, repeated cold-start distribution, thermal throttling, and full-day or other hardware performance. Draw-call counts include engine render passes.
