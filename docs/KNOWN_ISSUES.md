# Known issues and unverified areas

- The school day works in automated simulation. Manual input and camera review over the entire home–school–home route, slopes, jumping and landing, and every interior is still pending.
- Students walk to formation when preparation starts. The default clock gives five real seconds from 06:45 to 06:50, which is shorter than crossing the campus on foot. NPCs continue into formation after the bell. Navigation tests allow up to 30 simulated real seconds per transition. Dynamic crowd spacing and clipping during traffic remain unverified.
- Models remain stylized and procedural. Student backpacks were revised; full-body deformation, seated contact, shoe placement while walking, and every animation transition have not been individually signed off. Some destinations use aisle standing/rest positions and the background rooms and neighbor houses remain simplified.
- The project includes no release export preset or packaged Windows build. Audio uses synthesized assets; recorded ambience and announcements are not included. Listening on speakers/headphones and platform volume tests remain unverified.
- The runtime uses local resources. An explicit disconnected-network run and redistribution permission for school marks/reference material have not been independently confirmed.
- Blender/Blender Python and a Blender MCP integration were not available in the discovered local workflow. Godot-MCP editor import can report a disconnect timeout at shutdown; gameplay runs separately.
