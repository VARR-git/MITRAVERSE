# Known issues and unverified areas

## Resolved in Opsi 2 polish pass
- **Stairwell & upstairs classroom visuals:** Verified via live Godot 4.8 GPU captures. Hidden the visual `BoxMesh` on `StairA1_Ramp..StairB2_Ramp` (keeping `StaticBody3D` colliders intact) to eliminate ramp/step z-fighting; added matte plaster ceilings and emissive LED light fixtures across `Kelas X-1`, `Kelas 2A/2B/3A/3B`, and 1F/2F corridors to remove glossy floor-tile specular streaks.
- **Morning assembly cutscene & whiteboard:** Verified GPU framing for `AssemblyCinematic`, repositioned `AssemblySpeaker` north of the podium so `BUDAYA & TANGGUNG JAWAB SEKOLAH` is unobstructed, added smooth shot fade transitions and progress bar, and synced `whiteboard_tex.png` to the actual `15:15` afternoon assembly schedule.
- **Front-road traffic safety:** Added player-only solid collision (layer 16, leaving NPC layer 1 unaffected) and smooth pedestrian yield braking when the player enters a car's lane.
- **Math worksheet tracking & UX:** `GameState` now records `math_score`, `math_correct`, `math_wrong`, and `math_history`, displays the score in the **Laporan Harian**, and supports pressing `Enter` to advance across answer fields.
- **Camera & shutdown cleanup:** Added `SpringArm3D.margin = 0.25` for smoother stairwell/interior camera clearance and `AudioManager._exit_tree()` cleanup.

## Remaining unverified / pending areas
- **Manual playthrough:** The school day and 62-agent navigation pass automated simulation, but a full manual playthrough with real keyboard/mouse input over the entire home–school–home route, stairwell camera comfort, and real-time crowding of 56 students is still pending.
- **Assembly gathering window:** On the default clock (1 game min = 1 real sec), 06:45–06:50 is 5 real seconds, shorter than crossing the campus on foot; NPCs continue walking into formation after the bell.
- **Procedural characters & background rooms:** Models remain stylized and procedural; full-body deformation, seated contact, shoe placement while walking, and every animation transition have not been individually signed off. In `Kelas X-1`, student 5 stands in the rear aisle during learning sessions so `Desk_5`/`Chair_5` stays free for the player.
- **Packaging, audio & permissions:** No release export preset or packaged Windows build is configured yet. Audio listening on physical speakers/headphones, explicit disconnected-network startup, and redistribution permissions for school marks/reference material remain unverified.
- **Blender:** Blender / Blender MCP is not installed in the local environment.
