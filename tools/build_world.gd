extends Node
## Headless builder for MITRAVERSE (Phase 1).
## Run with: godot --headless --path . res://tools/run_builder.tscn
## Creates real modular .tscn scenes with GLB models, PBR textures, collisions,
## NavigationRegion3D, lighting, zones, interactables, NPCs, HUD, and verification cameras.

var _tex_cache: Dictionary = {}
var _mat_cache: Dictionary = {}
var _glb_cache: Dictionary = {}


func _ready() -> void:
	call_deferred("_build_all")


func _build_all() -> void:
	print("=== MITRAVERSE World Builder Starting ===")
	_build_player_scene()
	_build_npc_scene()
	_build_main_menu_scene()
	_build_game_world_scene()
	print("=== MITRAVERSE World Builder Complete ===")
	get_tree().quit(0)


# ---------- HELPERS ----------
func _load_tex(name: String) -> Texture2D:
	if not _tex_cache.has(name):
		var path := "res://assets/textures/" + name
		if ResourceLoader.exists(path):
			_tex_cache[name] = load(path)
		else:
			_tex_cache[name] = null
	return _tex_cache[name]


func _mat_color(key: String, col: Color, rough: float = 0.72, metal: float = 0.0, alpha: float = 1.0, emission: Color = Color(0, 0, 0), em_energy: float = 0.0) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if em_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = em_energy
	_mat_cache[key] = m
	return m


func _mat_tex(key: String, albedo_file: String, uv_scale: Vector3 = Vector3.ONE, rough: float = 0.75, metal: float = 0.0, normal_file: String = "", rough_file: String = "", alpha_cut: bool = false, double_sided: bool = false) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _load_tex(albedo_file)
	m.uv1_scale = uv_scale
	m.roughness = rough
	m.metallic = metal
	if normal_file != "":
		var nt := _load_tex(normal_file)
		if nt:
			m.normal_enabled = true
			m.normal_texture = nt
	if rough_file != "":
		var rt := _load_tex(rough_file)
		if rt:
			m.roughness_texture = rt
	if alpha_cut:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.45
	if double_sided:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_cache[key] = m
	return m


func _add_box(parent: Node3D, owner_node: Node, nm: String, sz: Vector3, pos: Vector3, mat: Material, with_col: bool = true, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	mi.owner = owner_node
	if with_col:
		var sb := StaticBody3D.new()
		sb.name = nm + "_Col"
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sz
		cs.shape = bs
		sb.add_child(cs)
		mi.add_child(sb)
		sb.owner = owner_node
		cs.owner = owner_node
	return mi


func _add_cyl(parent: Node3D, owner_node: Node, nm: String, r_bot: float, r_top: float, h: float, pos: Vector3, mat: Material, with_col: bool = false, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var cm := CylinderMesh.new()
	cm.bottom_radius = r_bot
	cm.top_radius = r_top
	cm.height = h
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	mi.owner = owner_node
	if with_col:
		var sb := StaticBody3D.new()
		sb.name = nm + "_Col"
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = maxf(r_bot, r_top)
		sh.height = h
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
		sb.owner = owner_node
		cs.owner = owner_node
	return mi


func _add_pitched_roof(parent: Node3D, owner_node: Node, nm: String, width_x: float, depth_z: float, ridge_h: float, pos: Vector3, mat: Material, ridge_along_z: bool = true) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hx := width_x * 0.5
	var hz := depth_z * 0.5
	if ridge_along_z:
		var p := [
			Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(0, ridge_h, -hz),
			Vector3(-hx, 0, hz),  Vector3(hx, 0, hz),  Vector3(0, ridge_h, hz),
		]
		# Left slope
		_tri(st, p[0], p[3], p[5], Vector2(0, 0), Vector2(4, 0), Vector2(4, 2))
		_tri(st, p[0], p[5], p[2], Vector2(0, 0), Vector2(4, 2), Vector2(0, 2))
		# Right slope
		_tri(st, p[1], p[2], p[5], Vector2(0, 0), Vector2(0, 2), Vector2(4, 2))
		_tri(st, p[1], p[5], p[4], Vector2(0, 0), Vector2(4, 2), Vector2(4, 0))
		# Gable ends
		_tri(st, p[0], p[2], p[1], Vector2(0, 0), Vector2(0.5, 1), Vector2(1, 0))
		_tri(st, p[3], p[4], p[5], Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1))
	else:
		var p := [
			Vector3(-hx, 0, -hz), Vector3(-hx, 0, hz), Vector3(-hx, ridge_h, 0),
			Vector3(hx, 0, -hz),  Vector3(hx, 0, hz),  Vector3(hx, ridge_h, 0),
		]
		_tri(st, p[0], p[2], p[5], Vector2(0, 0), Vector2(0, 2), Vector2(4, 2))
		_tri(st, p[0], p[5], p[3], Vector2(0, 0), Vector2(4, 2), Vector2(4, 0))
		_tri(st, p[1], p[4], p[5], Vector2(0, 0), Vector2(4, 0), Vector2(4, 2))
		_tri(st, p[1], p[5], p[2], Vector2(0, 0), Vector2(4, 2), Vector2(0, 2))
		_tri(st, p[0], p[1], p[2], Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1))
		_tri(st, p[3], p[5], p[4], Vector2(0, 0), Vector2(0.5, 1), Vector2(1, 0))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	mi.owner = owner_node


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	st.set_uv(ua); st.add_vertex(a)
	st.set_uv(ub); st.add_vertex(b)
	st.set_uv(uc); st.add_vertex(c)


## Visible steps over a single smooth ramp collider so players and NPCs can climb it.
func _add_stair_flight(parent: Node3D, own: Node, nm: String, x_start: float, x_end: float, z_center: float, width: float, y_start: float, y_end: float, mat: Material) -> void:
	var run := absf(x_end - x_start)
	var dir := signf(x_end - x_start)
	var rise := y_end - y_start
	var angle := atan2(rise, x_end - x_start)
	var ramp_len := sqrt(run * run + rise * rise)
	var normal := Vector3(-sin(angle), cos(angle), 0.0)
	if normal.y < 0.0:
		normal = -normal
	var mid := Vector3((x_start + x_end) * 0.5, (y_start + y_end) * 0.5, z_center)
	_add_box(parent, own, nm + "_Ramp", Vector3(ramp_len, 0.18, width), mid - normal * 0.09, mat, true, Vector3(0, 0, rad_to_deg(angle)))
	var steps := 10
	for i in range(steps):
		var step_x := x_start + dir * (i + 0.5) * (run / steps)
		var step_y := y_start + rise * (i + 1) / steps - 0.05
		_add_box(parent, own, "%s_Step_%d" % [nm, i], Vector3(run / steps + 0.02, 0.10, width), Vector3(step_x, step_y, z_center), mat, false)


## Kelas X-1 layout reused at any floor: prefix keeps node names unique (empty for X-1 itself).
func _build_classroom_interior(parent: Node3D, own: Node, group_nm: String, prefix: String, floor_y: float, z_shift: float) -> Node3D:
	var cls := _add_group(parent, own, group_nm)
	var dy := floor_y - 0.16
	var pfx := prefix + "_" if prefix != "" else ""
	_add_sign_panel(cls, own, pfx + "Whiteboard", "whiteboard_tex.png", Vector2(3.8, 1.75), Vector3(-23.0, 1.75 + dy, -30.34 + z_shift), Vector3.ZERO)
	_add_sign_panel(cls, own, pfx + "ClassClock", "clock_face.png", Vector2(0.55, 0.55), Vector3(-23.0, 2.92 + dy, -30.34 + z_shift), Vector3.ZERO)
	_add_sign_panel(cls, own, pfx + "Poster5R", "poster_5s.png", Vector2(0.95, 1.26), Vector3(-27.62, 1.85 + dy, -24.5 + z_shift), Vector3(0, 90, 0))
	_add_sign_panel(cls, own, pfx + "PosterK3", "poster_k3.png", Vector2(0.95, 1.26), Vector3(-27.62, 1.85 + dy, -26.8 + z_shift), Vector3(0, 90, 0))
	_place_glb(cls, own, pfx + "TeacherDesk", "props/teacher_desk.glb", Vector3(-22.2, 0.16 + dy, -28.6 + z_shift), Vector3.ZERO, Vector3.ONE, Vector3(1.45, 0.78, 0.72))
	_place_glb(cls, own, pfx + "TeacherChair", "props/school_chair.glb", Vector3(-22.2, 0.16 + dy, -29.3 + z_shift), Vector3.ZERO)
	_place_glb(cls, own, pfx + "TeacherBooks", "props/books_stack.glb", Vector3(-22.5, 0.94 + dy, -28.6 + z_shift))
	var d_idx := 0
	for row in range(2):
		for col in range(3):
			var dx := -25.4 + col * 2.1
			var dz := -26.4 + row * 2.4
			_place_glb(cls, own, "%sDesk_%d" % [pfx, d_idx], "props/school_desk.glb", Vector3(dx, 0.16 + dy, dz + z_shift), Vector3(0, 180, 0), Vector3.ONE)
			_place_glb(cls, own, "%sChair_%d" % [pfx, d_idx], "props/school_chair.glb", Vector3(dx, 0.16 + dy, dz + 0.55 + z_shift), Vector3(0, 180, 0))
			if d_idx % 2 == 0:
				_place_glb(cls, own, "%sDeskBook_%d" % [pfx, d_idx], "props/books_stack.glb", Vector3(dx, 0.91 + dy, dz + z_shift))
			d_idx += 1
	for i in range(4):
		_place_glb(cls, own, "%sChair_%d" % [pfx, 6 + i], "props/school_chair.glb", Vector3(-25.8 + i * 1.8, 0.16 + dy, -20.8 + z_shift), Vector3(0, 180, 0))
	_place_glb(cls, own, pfx + "ClassCabinet", "props/cabinet_school.glb", Vector3(-26.8, 0.16 + dy, -19.2 + z_shift), Vector3(0, 90, 0), Vector3.ONE, Vector3(1.1, 1.85, 0.46))
	_place_glb(cls, own, pfx + "ClassBins", "props/waste_bin_pair.glb", Vector3(-19.2, 0.16 + dy, -19.2 + z_shift), Vector3(0, 180, 0))
	var cls_light := OmniLight3D.new()
	cls_light.name = pfx + "ClassCeilingLight"
	cls_light.position = Vector3(-22.8, 3.3 + dy, -24.5 + z_shift)
	cls_light.light_color = Color(1.0, 0.98, 0.92)
	cls_light.light_energy = 1.6
	cls_light.omni_range = 12.0
	cls.add_child(cls_light)
	cls_light.owner = own
	return cls


func _place_glb(parent: Node3D, owner_node: Node, nm: String, rel_path: String, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, col_box: Vector3 = Vector3.ZERO) -> Node3D:
	if not _glb_cache.has(rel_path):
		_glb_cache[rel_path] = load("res://assets/" + rel_path)
	var ps := _glb_cache[rel_path] as PackedScene
	if not ps:
		return null
	var inst := ps.instantiate() as Node3D
	inst.name = nm
	inst.position = pos
	inst.rotation_degrees = rot_deg
	inst.scale = scl
	parent.add_child(inst)
	inst.owner = owner_node
	if col_box != Vector3.ZERO:
		var sb := StaticBody3D.new()
		sb.name = nm + "_Col"
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = col_box
		cs.shape = bs
		cs.position = Vector3(0, col_box.y * 0.5, 0)
		sb.add_child(cs)
		inst.add_child(sb)
		sb.owner = owner_node
		cs.owner = owner_node
	return inst


func _add_group(parent: Node3D, owner_node: Node, nm: String, pos: Vector3 = Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.name = nm
	n.position = pos
	parent.add_child(n)
	n.owner = owner_node
	return n


func _add_sign_panel(parent: Node3D, owner_node: Node, nm: String, tex_name: String, sz: Vector2, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, alpha_cut: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var qm := QuadMesh.new()
	qm.size = sz
	mi.mesh = qm
	mi.material_override = _mat_tex("sign_" + tex_name, tex_name, Vector3.ONE, 0.45, 0.0, "", "", alpha_cut, true)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	mi.owner = owner_node
	return mi


func _add_zone(parent: Node3D, owner_node: Node, nm: String, sz: Vector3, pos: Vector3) -> Area3D:
	var a := Area3D.new()
	a.name = nm
	a.position = pos
	a.collision_layer = 0
	a.collision_mask = 2 # Player layer
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	a.add_child(cs)
	parent.add_child(a)
	a.owner = owner_node
	cs.owner = owner_node
	return a


func _add_interactable(parent: Node3D, owner_node: Node, nm: String, prompt: String, radius: float, pos: Vector3) -> Area3D:
	var a := Area3D.new()
	a.name = nm
	a.set_script(load("res://scripts/interaction/interactable_area.gd"))
	a.set("interaction_id", nm)
	a.set("prompt_text", prompt)
	a.position = pos
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = radius
	cs.shape = sh
	a.add_child(cs)
	parent.add_child(a)
	a.owner = owner_node
	cs.owner = owner_node
	return a


func _add_cam(parent: Node3D, owner_node: Node, nm: String, pos: Vector3, look_at_pt: Vector3, fov: float = 55.0) -> Camera3D:
	var cam := Camera3D.new()
	cam.name = nm
	cam.fov = fov
	parent.add_child(cam)
	cam.owner = owner_node
	cam.look_at_from_position(pos, look_at_pt, Vector3.UP)
	return cam


func _save_scene(root: Node, path: String) -> void:
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err != OK:
		push_error("Failed to pack " + path + ": " + str(err))
		return
	err = ResourceSaver.save(ps, path)
	if err != OK:
		push_error("Failed to save " + path + ": " + str(err))
	else:
		print("  [SCENE] Saved " + path)


# ---------- 1. PLAYER SCENE ----------
func _build_player_scene() -> void:
	var root := CharacterBody3D.new()
	root.name = "Player"
	root.set_script(load("res://scripts/player/player_controller.gd"))
	root.collision_layer = 2
	root.collision_mask = 1

	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.30
	cap.height = 1.66
	col.shape = cap
	col.position = Vector3(0, 0.83, 0)
	root.add_child(col)
	col.owner = root

	var mp := Node3D.new()
	mp.name = "ModelPivot"
	root.add_child(mp)
	mp.owner = root

	var glb := (load("res://assets/characters/player/player_student.glb") as PackedScene).instantiate() as Node3D
	glb.name = "PlayerMesh"
	glb.rotation_degrees = Vector3(0, 180, 0) # glTF +Z forward -> Godot -Z forward
	mp.add_child(glb)
	glb.owner = root

	var cp := Node3D.new()
	cp.name = "CameraPivot"
	cp.position = Vector3(0, 1.48, 0)
	root.add_child(cp)
	cp.owner = root

	var sa := SpringArm3D.new()
	sa.name = "SpringArm3D"
	sa.spring_length = 4.2
	sa.rotation_degrees = Vector3(-14, 0, 0)
	sa.collision_mask = 1
	cp.add_child(sa)
	sa.owner = root

	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.current = true
	cam.fov = 60.0
	sa.add_child(cam)
	cam.owner = root

	var sensor := Area3D.new()
	sensor.name = "InteractSensor"
	sensor.collision_layer = 0
	sensor.collision_mask = 4
	sensor.monitoring = true
	var scs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.9
	scs.shape = sph
	scs.position = Vector3(0, 0.9, 0)
	sensor.add_child(scs)
	root.add_child(sensor)
	sensor.owner = root
	scs.owner = root

	_save_scene(root, "res://scenes/characters/player.tscn")
	root.free()


# ---------- 2. NPC SCENE ----------
func _build_npc_scene() -> void:
	var root := CharacterBody3D.new()
	root.name = "NPCCharacter"
	root.set_script(load("res://scripts/npc/npc_controller.gd"))
	root.collision_layer = 8
	root.collision_mask = 1

	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.66
	col.shape = cap
	col.position = Vector3(0, 0.83, 0)
	root.add_child(col)
	col.owner = root

	var mp := Node3D.new()
	mp.name = "ModelPivot"
	root.add_child(mp)
	mp.owner = root

	var nav := NavigationAgent3D.new()
	nav.name = "NavigationAgent3D"
	root.add_child(nav)
	nav.owner = root

	_save_scene(root, "res://scenes/characters/npc_character.tscn")
	root.free()


# ---------- 3. MAIN MENU SCENE ----------
func _build_main_menu_scene() -> void:
	var root := Control.new()
	root.name = "MainMenu"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.set_script(load("res://scripts/ui/main_menu.gd"))
	_save_scene(root, "res://scenes/main/main_menu.tscn")
	root.free()


# ---------- 4. GAME WORLD SCENE ----------
func _build_game_world_scene() -> void:
	var root := Node3D.new()
	root.name = "GameWorld"
	root.set_script(load("res://scripts/core/game_world_controller.gd"))

	# Materials palette (cohesive Indonesian stylized PBR)
	var m_grass := _mat_tex("grass", "grass_albedo.png", Vector3(26, 26, 1), 0.92)
	var m_asphalt := _mat_tex("asphalt", "asphalt_road.png", Vector3(14, 14, 1), 0.86)
	var m_sidewalk := _mat_color("sidewalk", Color(0.68, 0.68, 0.66), 0.85)
	var m_white_line := _mat_color("white_line", Color(0.92, 0.92, 0.90), 0.8)
	var m_courtyard := _mat_tex("courtyard", "courtyard_markings.png", Vector3.ONE, 0.80, 0.0, "paving_block_normal.png")
	var m_corridor_tile := _mat_tex("corridor_tile", "corridor_tile_albedo.png", Vector3(4, 12, 1), 0.16, 0.05) # glossy cream tile from photo 1!
	var m_glass_blue := _mat_tex("glass_blue", "blue_curtain_wall.png", Vector3(3.2, 2.0, 1), 0.12, 0.48, "", "blue_curtain_wall_rough.png")
	var m_roof_blue := _mat_tex("roof_blue", "blue_corrugated_roof.png", Vector3(3, 2, 1), 0.48, 0.25, "blue_corrugated_roof_normal.png", "", false, true)
	var m_roof_silver := _mat_tex("roof_silver", "silver_corrugated_roof.png", Vector3(3, 2, 1), 0.46, 0.35, "", "", false, true)
	var m_roof_terra := _mat_tex("roof_terra", "roof_terracotta.png", Vector3(3, 2, 1), 0.78, 0.0, "", "", false, true)
	var m_red_pillar := _mat_color("red_pillar", Color(0.76, 0.15, 0.15), 0.42) # iconic SMK Mitra Industri red!
	var m_blue_rail := _mat_color("blue_rail", Color(0.11, 0.33, 0.58), 0.40, 0.35) # iconic blue balcony railing!
	var m_navy := _mat_color("navy", Color(0.09, 0.20, 0.42), 0.45, 0.25)
	var m_yellow_fin := _mat_color("yellow_fin", Color(0.92, 0.73, 0.16), 0.42) # iconic yellow vertical corner fin!
	var m_acp_beige := _mat_color("acp_beige", Color(0.84, 0.82, 0.77), 0.38, 0.15) # main entrance canopy!
	var m_wall_cream := _mat_tex("wall_cream", "wall_plaster_cream.png", Vector3(2, 1, 1), 0.82)
	var m_wall_grey := _mat_tex("wall_grey", "wall_plaster_grey.png", Vector3(2, 1, 1), 0.80)
	var m_concrete := _mat_tex("concrete", "wall_plaster_concrete.png", Vector3(4, 2, 1), 0.82)
	var m_win_dark := _mat_color("win_dark", Color(0.14, 0.20, 0.28), 0.16, 0.4)
	var m_win_frame := _mat_color("win_frame", Color(0.94, 0.95, 0.96), 0.45)
	var m_bath_tile := _mat_tex("bath_tile", "bathroom_tile.png", Vector3(2, 2, 1), 0.28)
	var m_wood := _mat_tex("wood", "wood_warm.png", Vector3(1, 1, 1), 0.62)
	var m_fence := _mat_color("fence", Color(0.24, 0.28, 0.34), 0.52, 0.55)
	var m_door_glass := _mat_color("door_glass", Color(0.32, 0.52, 0.68), 0.12, 0.25, 0.65)
	var m_lamp_glow := _mat_color("lamp_glow", Color(1.0, 0.94, 0.75), 0.2, 0.0, 1.0, Color(1.0, 0.88, 0.62), 2.5)
	var m_wall_blue := _mat_color("wall_blue", Color(0.16, 0.32, 0.52), 0.62)

	# --- ENVIRONMENT & LIGHTING ---
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var psky := ShaderMaterial.new()
	psky.shader = load("res://shaders/sky_clouds.gdshader")
	sky.sky_material = psky
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.88
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.76, 0.86, 0.95)
	env.fog_density = 0.0024
	env.fog_sky_affect = 0.0
	we.environment = env
	root.add_child(we)
	we.owner = root

	var sun := DirectionalLight3D.new()
	sun.name = "SunLight"
	sun.rotation_degrees = Vector3(-44, 128, 0) # Bright sunny East-Southeast morning light shining onto campus!
	sun.light_energy = 1.65
	sun.light_color = Color(1.0, 0.96, 0.90)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 85.0
	root.add_child(sun)
	sun.owner = root

	var tod := Node.new()
	tod.name = "TimeOfDayController"
	tod.set_script(load("res://scripts/environment/time_of_day_controller.gd"))
	tod.set("sun_light", sun)
	tod.set("world_environment", we)
	root.add_child(tod)
	tod.owner = root

	# --- NAVIGATION REGION ---
	var nav_region := NavigationRegion3D.new()
	nav_region.name = "NavigationRegion3D"
	var nav_mesh := NavigationMesh.new()
	nav_mesh.agent_radius = 0.34
	nav_mesh.agent_height = 1.7
	nav_mesh.cell_height = 0.08
	nav_mesh.agent_max_climb = 0.18
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_region.navigation_mesh = nav_mesh
	root.add_child(nav_region)
	nav_region.owner = root

	var world_grp := _add_group(nav_region, root, "StaticWorld")

	# Base ground plane (180x200m)
	_add_box(world_grp, root, "BaseGround", Vector3(180, 0.4, 200), Vector3(0, -0.2, 0), m_grass, true)

	# --- ROADS, SIDEWALKS & CROSSWALKS ---
	var roads := _add_group(world_grp, root, "Roads")
	# Main east-west neighborhood road (z = +36)
	var road_ew := _add_box(roads, root, "RoadEW", Vector3(110, 0.06, 6.2), Vector3(0, 0.03, 36.0), m_asphalt, true)
	road_ew.set_script(preload("res://scripts/environment/road_ew_traffic.gd"))
	_add_box(roads, root, "SidewalkEW_N", Vector3(110, 0.12, 1.8), Vector3(0, 0.06, 32.0), m_sidewalk, true)
	_add_box(roads, root, "SidewalkEW_S", Vector3(110, 0.12, 1.8), Vector3(0, 0.06, 40.0), m_sidewalk, true)
	# Main north-south avenue to school gate (x = +2, z = +16..+36)
	_add_box(roads, root, "RoadNS", Vector3(6.4, 0.06, 22.0), Vector3(2.0, 0.03, 25.0), m_asphalt, true)
	_add_box(roads, root, "SidewalkNS_W", Vector3(2.0, 0.12, 20.0), Vector3(-2.2, 0.06, 25.0), m_sidewalk, true)
	_add_box(roads, root, "SidewalkNS_E", Vector3(2.0, 0.12, 20.0), Vector3(6.2, 0.06, 25.0), m_sidewalk, true)
	# Outer east school service road (matching aerial photos 2, 5, 7!)
	_add_box(roads, root, "SchoolEastRoad", Vector3(9.5, 0.06, 78.0), Vector3(33.5, 0.03, -15.0), m_asphalt, true)
	_add_box(roads, root, "SchoolFrontRoad", Vector3(58.0, 0.06, 8.0), Vector3(4.0, 0.03, 10.5), m_asphalt, true)
	# Zebra crosswalks
	for i in range(6):
		_add_box(roads, root, "ZebraGate_%d" % i, Vector3(0.45, 0.08, 2.6), Vector3(-0.2 + i * 0.9, 0.04, 15.5), m_white_line, false)
		_add_box(roads, root, "ZebraEast_%d" % i, Vector3(2.6, 0.08, 0.42), Vector3(33.5, 0.04, 1.5 + i * 0.85), m_white_line, false)
		_add_box(roads, root, "ZebraEW_%d" % i, Vector3(0.45, 0.08, 2.8), Vector3(-12.0 + i * 0.9, 0.04, 36.0), m_white_line, false)
	# Center dashed road markings
	for i in range(-8, 9):
		_add_box(roads, root, "DashEW_%d" % i, Vector3(2.4, 0.08, 0.16), Vector3(i * 5.2, 0.04, 36.0), m_white_line, false)
	# Path from player's house porch to sidewalk
	_add_box(roads, root, "HomePath", Vector3(2.6, 0.08, 9.0), Vector3(-11.0, 0.04, 44.5), m_sidewalk, true)

	# --- PLAYER'S HOUSE (x: -17..-7, z: +49..+58) ---
	_build_player_house(world_grp, root, m_wall_cream, m_roof_terra, m_corridor_tile, m_bath_tile, m_wood, m_win_dark, m_win_frame, m_fence, m_lamp_glow)

	# --- RESIDENTIAL NEIGHBORHOOD ---
	_build_neighborhood(world_grp, root, m_wall_cream, m_wall_grey, m_roof_terra, m_roof_blue, m_win_dark, m_win_frame, m_fence, m_lamp_glow)

	# --- SMK MITRA INDUSTRI MM2100 CAMPUS ---
	var flag_pivot := _build_school_campus(
		world_grp, root,
		m_courtyard, m_corridor_tile, m_glass_blue, m_roof_blue, m_roof_silver,
		m_red_pillar, m_blue_rail, m_navy, m_yellow_fin, m_acp_beige,
		m_wall_grey, m_wall_cream, m_concrete, m_wall_blue, m_win_dark,
		m_win_frame, m_bath_tile, m_wood, m_fence, m_door_glass, m_asphalt
	)
	root.set("flag_mesh", flag_pivot)

	# --- CAMPUS WALKWAYS (editable model: green slab, yellow edges, arrow meshes) ---
	var walkway := (load("res://scenes/world/campus_walkway.tscn") as PackedScene).instantiate() as Node3D
	walkway.name = "CampusWalkway"
	world_grp.add_child(walkway)
	walkway.owner = root

	# --- PROPS, VEHICLES & VEGETATION ---
	_build_environment_dressing(world_grp, root, m_lamp_glow)

	# Invisible map-edge walls; the base plane spans x -90..90 and z -100..100.
	var bounds := StaticBody3D.new()
	bounds.name = "MapBoundaries"
	bounds.collision_mask = 0
	root.add_child(bounds)
	bounds.owner = root
	for spec in [
		["BoundaryEast", Vector3(2, 30, 204), Vector3(89, 14, 0)],
		["BoundaryWest", Vector3(2, 30, 204), Vector3(-89, 14, 0)],
		["BoundarySouth", Vector3(180, 30, 2), Vector3(0, 14, 99)],
		["BoundaryNorth", Vector3(180, 30, 2), Vector3(0, 14, -99)],
	]:
		var cs := CollisionShape3D.new()
		cs.name = spec[0]
		cs.position = spec[2]
		var shape := BoxShape3D.new()
		shape.size = spec[1]
		cs.shape = shape
		bounds.add_child(cs)
		cs.owner = root

	# --- DETECTION ZONES ---
	var zones := _add_group(root, root, "Zones")
	_add_zone(zones, root, "SchoolArrivalArea", Vector3(11, 4, 4), Vector3(2, 1.5, 14))
	_add_zone(zones, root, "AssemblyArea", Vector3(16, 4, 20), Vector3(-2.0, 1.5, -15.0))
	_add_zone(zones, root, "ClassroomArea", Vector3(9.5, 4, 10.5), Vector3(-22.5, 1.5, -24.5))
	_add_zone(zones, root, "CafeteriaArea", Vector3(12, 4, 18), Vector3(20.5, 1.5, -14.0))
	_add_zone(zones, root, "HomeArrivalArea", Vector3(12, 5, 13), Vector3(-12.0, 2.0, 52.0))

	# --- INTERACTABLES ---
	var ints := _add_group(root, root, "Interactables")
	_add_interactable(ints, root, "AlarmClockInteract", "Periksa Jam Weker", 1.8, Vector3(-15.5, 1.0, 55.8))
	_add_interactable(ints, root, "WardrobeInteract", "Ganti Seragam Sekolah", 2.0, Vector3(-15.6, 1.0, 53.2))
	_add_interactable(ints, root, "BackpackInteract", "Siapkan Tas Sekolah", 1.9, Vector3(-12.4, 1.0, 54.0))
	_add_interactable(ints, root, "FrontDoorInteract", "Keluar Rumah / Berangkat", 2.1, Vector3(-11.0, 1.0, 48.6))
	_add_interactable(ints, root, "AssemblySkipInteract", "Ikuti & Catat Kehadiran Apel", 1.5, Vector3(4.6, 1.0, -19.5))
	_add_interactable(ints, root, "ClassDeskInteract", "Ikuti Sesi Pembelajaran (Kelas X-1)", 2.4, Vector3(-21.0, 1.0, -24.5))
	_add_interactable(ints, root, "CafeteriaCounterInteract", "Pesan Makanan / Istirahat di Kantin", 2.8, Vector3(22.5, 1.0, -14.0))

	# --- OBJECTIVE BEACON ---
	var beacon := _add_group(root, root, "ObjectiveBeacon", Vector3(2, 3, 12))
	var bmesh := MeshInstance3D.new()
	bmesh.name = "MarkerCone"
	var prism := CylinderMesh.new()
	prism.top_radius = 0.42
	prism.bottom_radius = 0.0
	prism.height = 0.9
	bmesh.mesh = prism
	bmesh.material_override = _mat_color("beacon", Color(0.98, 0.80, 0.18), 0.2, 0.0, 0.9, Color(0.98, 0.78, 0.16), 2.2)
	beacon.add_child(bmesh)
	bmesh.owner = root
	root.set("objective_beacon", beacon)

	# --- PLAYER ---
	var player := (load("res://scenes/characters/player.tscn") as PackedScene).instantiate() as Node3D
	player.name = "Player"
	player.position = Vector3(-13.8, 0.25, 55.2) # Spawn inside player's bedroom!
	root.add_child(player)
	player.owner = root
	root.set("player", player)
	root.set("sun_light", sun)

	# --- NPC MANAGER ---
	var npcm := Node3D.new()
	npcm.name = "NPCManager"
	npcm.set_script(load("res://scripts/npc/npc_manager.gd"))
	npcm.set("npc_scene", load("res://scenes/characters/npc_character.tscn"))
	root.add_child(npcm)
	npcm.owner = root
	root.set("npc_manager", npcm)

	# --- HUD ---
	var hud := CanvasLayer.new()
	hud.name = "HUD"
	hud.set_script(load("res://scripts/ui/hud_controller.gd"))
	hud.set("world_controller", root)
	hud.set("player", player)
	root.add_child(hud)
	hud.owner = root

	# --- VERIFICATION CAMERAS (for visual QA inspection) ---
	var cams := _add_group(root, root, "PreviewCameras")
	_add_cam(cams, root, "CamAerial", Vector3(34, 38, 28), Vector3(-4, 2, -20), 54)
	_add_cam(cams, root, "CamCourtyard", Vector3(10, 3.8, 3.5), Vector3(-18, 6.2, -16), 58)
	_add_cam(cams, root, "CamEntrance", Vector3(-4, 2.2, -5), Vector3(-15.5, 3.2, -5), 55)
	_add_cam(cams, root, "CamCorridor", Vector3(-16.2, 1.5, -20), Vector3(-16.2, 1.6, -40), 62)
	_add_cam(cams, root, "CamClassroom", Vector3(-19.0, 2.1, -20.5), Vector3(-23.5, 1.2, -28.0), 60)
	_add_cam(cams, root, "CamCafeteria", Vector3(15.2, 2.2, -8.0), Vector3(22.5, 1.3, -15.0), 60)
	_add_cam(cams, root, "CamHouse", Vector3(-5.0, 3.5, 42.0), Vector3(-12.0, 1.8, 53.0), 56)
	_add_cam(cams, root, "CamBedroom", Vector3(-12.2, 2.1, 53.0), Vector3(-15.2, 1.0, 56.2), 62)

	# Bake NavigationMesh cleanly inside the live SceneTree!
	print("  Baking NavigationMesh...")
	add_child(root)
	var source_geom := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav_mesh, source_geom, nav_region)
	NavigationServer3D.bake_from_source_geometry_data(nav_mesh, source_geom)
	nav_region.navigation_mesh = nav_mesh
	remove_child(root)

	_save_scene(root, "res://scenes/main/game_world.tscn")
	root.free()


func _build_player_house(parent: Node3D, own: Node, m_wall: Material, m_roof: Material, m_floor: Material, m_bath: Material, m_wood: Material, m_win: Material, m_frame: Material, m_fence: Material, m_lamp: Material) -> void:
	var h := _add_group(parent, own, "PlayerHouse")
	# Floor slab (x: -17..-7, z: +49..+58) -> center (-12, 0.08, 53.5)
	_add_box(h, own, "Floor", Vector3(10.4, 0.16, 9.4), Vector3(-12.0, 0.08, 53.5), m_floor, true)
	# Bathroom tiled floor (NW corner: -17..-13, +49..+52)
	_add_box(h, own, "BathFloor", Vector3(3.8, 0.18, 3.0), Vector3(-15.0, 0.09, 50.6), m_bath, false)
	# Exterior walls (height 3.1m) with doorway opening at front (x:-11.6..-10.4, z:49)
	_add_box(h, own, "WallBack", Vector3(10.4, 3.1, 0.22), Vector3(-12.0, 1.65, 58.1), m_wall, true)
	_add_box(h, own, "WallWest", Vector3(0.22, 3.1, 9.4), Vector3(-17.1, 1.65, 53.5), m_wall, true)
	_add_box(h, own, "WallEast", Vector3(0.22, 3.1, 9.4), Vector3(-6.9, 1.65, 53.5), m_wall, true)
	# Front wall split for real open front door at x = -11.0
	_add_box(h, own, "WallFrontL", Vector3(5.2, 3.1, 0.22), Vector3(-14.5, 1.65, 48.9), m_wall, true)
	_add_box(h, own, "WallFrontR", Vector3(3.3, 3.1, 0.22), Vector3(-8.55, 1.65, 48.9), m_wall, true)
	_add_box(h, own, "WallFrontTop", Vector3(1.8, 0.85, 0.22), Vector3(-11.0, 2.78, 48.9), m_wall, true)
	# Interior partitions with doorway openings
	_add_box(h, own, "WallBedDiv", Vector3(4.2, 3.0, 0.16), Vector3(-14.8, 1.6, 52.3), m_wall, true)
	_add_box(h, own, "WallMidN", Vector3(0.16, 3.0, 3.1), Vector3(-12.6, 1.6, 50.6), m_wall, true)
	_add_box(h, own, "WallMidS", Vector3(0.16, 3.0, 3.8), Vector3(-12.6, 1.6, 56.2), m_wall, true)
	# Windows (glass cleanly in front of frame to eliminate z-fighting!)
	_add_box(h, own, "WinFrontFrame", Vector3(1.76, 1.36, 0.06), Vector3(-8.6, 1.7, 48.77), m_frame, false)
	_add_box(h, own, "WinFront", Vector3(1.56, 1.16, 0.06), Vector3(-8.6, 1.7, 48.71), m_win, false)
	_add_box(h, own, "WinBed", Vector3(0.08, 1.2, 1.4), Vector3(-17.24, 1.7, 55.2), m_win, false)
	# Clean white interior ceiling slab
	_add_box(h, own, "HouseCeiling", Vector3(10.3, 0.14, 9.3), Vector3(-12.0, 3.16, 53.5), m_frame, false)
	# Front porch & roof
	_add_box(h, own, "Porch", Vector3(4.2, 0.16, 2.2), Vector3(-11.0, 0.08, 47.8), m_floor, true)
	_add_pitched_roof(h, own, "HouseRoof", 11.8, 11.2, 2.4, Vector3(-12.0, 3.2, 53.5), m_roof, false)
	_add_box(h, own, "PorchCanopy", Vector3(4.4, 0.16, 2.4), Vector3(-11.0, 2.9, 47.8), m_roof, false)
	for sx in [-12.9, -9.1]:
		_add_box(h, own, "PorchCol_%s" % str(sx), Vector3(0.18, 2.8, 0.18), Vector3(sx, 1.48, 46.8), m_frame, true)
	# Low front fence with gate opening
	_add_box(h, own, "FenceL", Vector3(5.2, 1.0, 0.18), Vector3(-15.0, 0.5, 44.2), m_fence, true)
	_add_box(h, own, "FenceR", Vector3(3.0, 1.0, 0.18), Vector3(-8.0, 0.5, 44.2), m_fence, true)
	# Warm bedroom & porch lights (enabled at 05:00 dawn & evening!)
	var bed_light := OmniLight3D.new()
	bed_light.name = "BedroomLampLight"
	bed_light.position = Vector3(-14.8, 2.6, 55.0)
	bed_light.light_color = Color(1.0, 0.88, 0.65)
	bed_light.light_energy = 0.9
	bed_light.omni_range = 5.0
	bed_light.add_to_group("night_lights", true)
	h.add_child(bed_light)
	bed_light.owner = own
	var porch_light := OmniLight3D.new()
	porch_light.name = "PorchLight"
	porch_light.position = Vector3(-11.0, 2.6, 47.6)
	porch_light.light_color = Color(1.0, 0.86, 0.60)
	porch_light.light_energy = 0.9
	porch_light.omni_range = 6.0
	porch_light.add_to_group("night_lights", true)
	h.add_child(porch_light)
	porch_light.owner = own
	_add_box(h, own, "PorchBulb", Vector3(0.22, 0.12, 0.22), Vector3(-11.0, 2.78, 47.6), m_lamp, false)

	# --- INTERIOR FURNITURE (using our GLB models!) ---
	# Bedroom (SW)
	_place_glb(h, own, "Bed", "props/bed_single.glb", Vector3(-15.9, 0.16, 56.5), Vector3(0, 90, 0), Vector3.ONE, Vector3(1.1, 0.7, 2.0))
	_place_glb(h, own, "Wardrobe", "props/wardrobe.glb", Vector3(-16.5, 0.16, 53.3), Vector3(0, 90, 0), Vector3.ONE, Vector3(1.2, 2.0, 0.56))
	_place_glb(h, own, "StudyDesk", "props/school_desk.glb", Vector3(-15.2, 0.16, 55.2), Vector3(0, 0, 0), Vector3(1.2, 1, 1.1))
	_place_glb(h, own, "AlarmClock", "props/alarm_clock.glb", Vector3(-15.4, 0.91, 55.2), Vector3(0, 0, 0))
	_place_glb(h, own, "DeskLamp", "props/desk_lamp.glb", Vector3(-14.9, 0.91, 55.1), Vector3(0, -30, 0))
	_place_glb(h, own, "HomeBackpack", "props/backpack.glb", Vector3(-13.1, 0.16, 53.6), Vector3(0, 20, 0))
	_place_glb(h, own, "HomeBooks", "props/books_stack.glb", Vector3(-15.1, 0.91, 55.25), Vector3(0, 15, 0))
	# Living Room (SE)
	_place_glb(h, own, "Sofa", "props/sofa_3seat.glb", Vector3(-8.4, 0.16, 52.2), Vector3(0, -90, 0), Vector3.ONE, Vector3(1.9, 0.85, 0.8))
	_add_box(h, own, "CoffeeTable", Vector3(0.7, 0.44, 1.1), Vector3(-9.7, 0.38, 52.2), m_wood, true)
	# Kitchen & Dining (NE)
	_place_glb(h, own, "DiningTable", "props/dining_table.glb", Vector3(-9.5, 0.16, 56.2), Vector3.ZERO, Vector3.ONE, Vector3(1.5, 0.76, 0.9))
	_place_glb(h, own, "DiningChair1", "props/school_chair.glb", Vector3(-9.5, 0.16, 55.4), Vector3(0, 0, 0))
	_place_glb(h, own, "DiningChair2", "props/school_chair.glb", Vector3(-9.5, 0.16, 57.0), Vector3(0, 180, 0))
	_place_glb(h, own, "HomeMeal", "props/food_tray_meal.glb", Vector3(-9.5, 0.92, 56.2))
	_place_glb(h, own, "Fridge", "props/fridge.glb", Vector3(-7.6, 0.16, 57.3), Vector3(0, -90, 0), Vector3.ONE, Vector3(0.72, 1.72, 0.68))
	_add_box(h, own, "KitchenCounter", Vector3(2.4, 0.86, 0.62), Vector3(-9.8, 0.59, 57.6), m_frame, true)
	# Bathroom (NW)
	_add_box(h, own, "BathBak", Vector3(0.85, 0.75, 0.85), Vector3(-16.2, 0.54, 49.6), m_bath, true)
	_add_box(h, own, "BathMirror", Vector3(0.65, 0.85, 0.04), Vector3(-14.6, 1.55, 49.1), m_frame, false)


func _build_neighborhood(parent: Node3D, own: Node, m_cream: Material, m_grey: Material, m_terra: Material, m_blue: Material, m_win: Material, m_frame: Material, m_fence: Material, _m_lamp: Material) -> void:
	var n := _add_group(parent, own, "Neighborhood")
	var houses := [
		[-28, 53, m_grey, m_terra, 0],
		[8, 52, m_cream, m_terra, 0],
		[22, 52, m_grey, m_blue, 0],
		[-26, 25, m_cream, m_terra, 180],
		[-14, 25, m_grey, m_terra, 180],
		[18, 25, m_cream, m_blue, 180],
	]
	for i in range(houses.size()):
		var hd = houses[i]
		var hb := _add_group(n, own, "NeighborHouse_%d" % i, Vector3(hd[0], 0, hd[1]))
		hb.rotation_degrees = Vector3(0, hd[4], 0)
		_add_box(hb, own, "Body", Vector3(8.8, 3.6, 7.6), Vector3(0, 1.8, 0), hd[2], true)
		_add_pitched_roof(hb, own, "Roof", 9.8, 8.8, 2.2, Vector3(0, 3.6, 0), hd[3], false)
		_add_box(hb, own, "Win", Vector3(2.2, 1.2, 0.12), Vector3(-1.8, 1.9, -3.82), m_win, false)
		_add_box(hb, own, "Door", Vector3(1.1, 2.2, 0.12), Vector3(1.6, 1.1, -3.82), m_frame, false)
		_add_box(hb, own, "Fence", Vector3(9.4, 1.1, 0.2), Vector3(0, 0.55, -5.2), m_fence, true)

	# Small Indonesian Warung (shop) near intersection
	var warung := _add_group(n, own, "WarungBerkah", Vector3(12.5, 0, 44.5))
	_add_box(warung, own, "Body", Vector3(5.2, 2.9, 3.8), Vector3(0, 1.45, 0), m_cream, true)
	_add_box(warung, own, "Awning", Vector3(5.8, 0.16, 1.6), Vector3(0, 2.65, -2.5), m_blue, false, Vector3(14, 0, 0))
	_add_box(warung, own, "Counter", Vector3(4.2, 0.95, 0.6), Vector3(0, 0.48, -2.0), m_frame, true)
	_add_sign_panel(warung, own, "WarungSign", "warung_sign.png", Vector2(4.6, 1.15), Vector3(0, 3.2, -1.96), Vector3(0, 180, 0))


func _build_school_campus(
	parent: Node3D, own: Node,
	m_courtyard: Material, m_tile: Material, m_glass_blue: Material, m_roof_blue: Material, m_roof_silver: Material,
	m_red: Material, m_blue_rail: Material, m_navy: Material, m_yellow: Material, m_acp: Material,
	m_grey: Material, m_cream: Material, m_concrete: Material, m_wall_blue: Material, m_win: Material,
	m_frame: Material, m_bath: Material, m_wood: Material, m_fence: Material, m_door_glass: Material, m_asphalt: Material
) -> Node3D:
	var s := _add_group(parent, own, "SMK_MitraIndustri_MM2100")

	# 1. CENTRAL ASSEMBLY COURTYARD (x: -14..+12, z: -36..+4 => 26m x 40m)
	_add_box(s, own, "AssemblyCourtyard", Vector3(26.0, 0.10, 40.0), Vector3(-1.0, 0.05, -16.0), m_courtyard, true)
	# North walkway skirt connecting courtyard to north building
	_add_box(s, own, "NorthPlaza", Vector3(42.0, 0.10, 13.0), Vector3(-1.0, 0.05, -42.5), m_asphalt, true)

	# Flagpole (West edge of courtyard, in front of main blue glass building — photo 4 & 6!)
	_add_box(s, own, "FlagBase", Vector3(1.6, 0.35, 1.6), Vector3(-10.4, 0.22, -14.0), m_grey, true)
	_add_cyl(s, own, "Flagpole", 0.06, 0.04, 10.5, Vector3(-10.4, 5.4, -14.0), m_frame, true)
	var flag_pivot := _add_group(s, own, "FlagPivot", Vector3(-10.4, 9.7, -14.0))
	_add_sign_panel(flag_pivot, own, "FlagMerahPutih", "flag_merah_putih.png", Vector2(2.2, 1.45), Vector3(1.1, 0, 0), Vector3(0, 0, 0))

	# Iconic '4 School Responsibilities' / Budaya Sekolah Signboard (photo 4 & 6 — clear of entrance topiaries!)
	var sb_grp := _add_group(s, own, "SchoolValuesBoard", Vector3(-12.6, 0.1, -11.8))
	_add_box(sb_grp, own, "Frame", Vector3(0.18, 2.2, 3.8), Vector3(0, 1.6, 0), m_frame, true)
	_add_cyl(sb_grp, own, "Leg1", 0.06, 0.06, 1.0, Vector3(0, 0.5, -1.6), m_navy, false)
	_add_cyl(sb_grp, own, "Leg2", 0.06, 0.06, 1.0, Vector3(0, 0.5, 1.6), m_navy, false)
	_add_sign_panel(sb_grp, own, "ValuesGraphic", "sign_4_responsibilities.png", Vector2(3.6, 2.1), Vector3(0.11, 1.6, 0), Vector3(0, 90, 0))

	# Assembly Podium & Speaker Stand
	_place_glb(s, own, "AssemblyPodium", "props/podium.glb", Vector3(-9.2, 0.10, -14.0), Vector3(0, 90, 0), Vector3.ONE, Vector3(0.7, 1.1, 0.6))
	_place_glb(s, own, "AssemblySpeaker", "props/speaker_stand.glb", Vector3(-9.2, 0.10, -12.0), Vector3(0, 90, 0))

	# 2. MAIN BLUE GLASS BUILDING — Gedung Utama (x: -28..-15, z: -18..+8, 4 floors = 14.4m)
	var mb := _add_group(s, own, "MainBlueGlassBuilding")
	_add_box(mb, own, "Core", Vector3(12.6, 14.4, 25.8), Vector3(-21.6, 7.2, -5.0), m_navy, true)
	# Reflective Blue Curtain Wall Facade facing courtyard (+X)
	_add_box(mb, own, "CurtainWallE", Vector3(0.16, 10.6, 25.4), Vector3(-15.22, 9.1, -5.0), m_glass_blue, false)
	# Dark blue roof parapet band
	_add_box(mb, own, "ParapetE", Vector3(0.42, 1.6, 26.2), Vector3(-15.15, 13.7, -5.0), m_navy, false)
	# Iconic Silver Low-Slope Roof + Blue Gable Trim (aerial photo 2 & 5!)
	_add_pitched_roof(mb, own, "RoofSilver", 13.6, 26.6, 1.8, Vector3(-21.5, 14.4, -5.0), m_roof_silver, true)
	# Iconic Yellow Vertical Accent Fin at north corner joining red-pillar wing! (photos 2, 4, 6!)
	_add_box(mb, own, "YellowCornerFin", Vector3(1.1, 15.6, 1.2), Vector3(-15.0, 7.8, -18.0), m_yellow, true)
	# Iconic Red Ground-Floor Canopy Overhang (photos 4 & 6!)
	_add_box(mb, own, "RedCanopy", Vector3(2.2, 0.48, 25.8), Vector3(-14.3, 3.6, -5.0), m_red, false)
	# Ground floor pillars below canopy
	for i in range(7):
		_add_box(mb, own, "GFCol_%d" % i, Vector3(0.45, 3.6, 0.45), Vector3(-14.9, 1.8, -17.0 + i * 4.0), m_navy, true)
	# Prominent raised facade signage 'SMK Mitra Industri MM2100'
	_add_sign_panel(mb, own, "MainFacadeSign", "sign_smk_mitra.png", Vector2(14.0, 2.3), Vector3(-14.92, 13.65, -5.0), Vector3(0, 90, 0))
	# Protruding Main Entrance Lobby with Beige ACP Canopy + Red-White Scalloped Bunting (photo 3!)
	var ent := _add_group(mb, own, "MainEntranceCanopy", Vector3(-13.8, 0.0, -4.5))
	_add_box(ent, own, "EntrySteps", Vector3(3.6, 0.24, 9.6), Vector3(0.2, 0.12, 0), m_tile, true)
	_add_box(ent, own, "GlassVestibule", Vector3(2.2, 3.8, 8.6), Vector3(-0.3, 2.0, 0), m_door_glass, false)
	_add_box(ent, own, "ACPCanopy", Vector3(3.8, 1.05, 9.8), Vector3(0.35, 4.25, 0), m_acp, false)
	_add_sign_panel(ent, own, "CanopySign", "sign_smk_mitra.png", Vector2(8.4, 1.35), Vector3(2.28, 4.28, 0), Vector3(0, 90, 0))
	_add_sign_panel(ent, own, "BuntingFront", "bunting_merah_putih.png", Vector2(9.6, 0.88), Vector3(2.26, 3.30, 0), Vector3(0, 90, 0), true)
	_add_sign_panel(ent, own, "BuntingSideN", "bunting_merah_putih.png", Vector2(3.6, 0.85), Vector3(0.4, 3.30, -4.92), Vector3(0, 180, 0), true)
	_add_sign_panel(ent, own, "BuntingSideS", "bunting_merah_putih.png", Vector2(3.6, 0.85), Vector3(0.4, 3.30, 4.92), Vector3(0, 0, 0), true)
	# Tiered manicured topiary potted shrubs flanking main entrance (photo 3!)
	for dz in [-4.4, -3.2, 3.2, 4.4]:
		_place_glb(ent, own, "Topiary_%s" % str(dz), "props/pot_plant_topiary.glb", Vector3(2.2, 0.1, dz))
	# White 3-story office annex at south end of blue building (aerial photo 2!)
	_add_box(mb, own, "SouthAnnex", Vector3(9.5, 9.8, 7.2), Vector3(-20.0, 4.9, 10.6), m_cream, true)
	for fy in [2.2, 5.4, 8.2]:
		for wx in [-22.5, -19.5, -16.8]:
			_add_box(mb, own, "AnnexWin_%s_%s" % [str(fy), str(wx)], Vector3(1.6, 1.2, 0.12), Vector3(wx, fy, 14.24), m_win, false)

	# 3. RED-PILLAR BLUE-RAILING CLASSROOM WING (x: -28..-15, z: -48..-18, 3 floors!)
	# Faithfully captures photo 1 (corridor!) and photo 6!
	var cw := _add_group(s, own, "ClassroomWing_RedBlue")
	# Glossy light-cream tiled ground-floor corridor running z: -48..-18, x: -18..-15
	_add_box(cw, own, "CorridorFloorGF", Vector3(3.4, 0.16, 30.0), Vector3(-16.5, 0.08, -33.0), m_tile, true)
	# Bright blue corrugated pitched roof (aerial photos 2, 5, 6!)
	_add_pitched_roof(cw, own, "WingRoofBlue", 14.2, 31.0, 2.2, Vector3(-21.4, 11.0, -33.0), m_roof_blue, true)
	# Ground floor interior slabs
	_add_box(cw, own, "ClassFloor", Vector3(9.8, 0.16, 30.0), Vector3(-22.9, 0.08, -33.0), m_tile, true)
	# Back exterior wall (West) and upper extension above the ground floor
	_add_box(cw, own, "WingWallW", Vector3(0.24, 3.6, 30.0), Vector3(-27.8, 1.88, -33.0), m_grey, true)
	_add_box(cw, own, "WingWallW_Upper", Vector3(0.24, 7.4, 30.0), Vector3(-27.8, 7.3, -33.0), m_grey, true)
	# North & South end walls (ground floor + upper floors)
	_add_box(cw, own, "WingWallN", Vector3(10.0, 3.6, 0.24), Vector3(-22.9, 1.88, -47.9), m_grey, true)
	_add_box(cw, own, "WingWallN_Upper", Vector3(13.0, 7.4, 0.24), Vector3(-21.3, 7.3, -47.9), m_grey, true)
	_add_box(cw, own, "WingWallS", Vector3(10.0, 3.6, 0.24), Vector3(-22.9, 1.88, -18.1), m_grey, true)
	_add_box(cw, own, "WingWallS_Upper", Vector3(13.0, 7.4, 0.24), Vector3(-21.3, 7.3, -18.1), m_grey, true)
	# Upper classroom floors (2F top = 3.74, 3F top = 7.34) and 3F ceiling
	for fi in range(2):
		var f_tag := "2F" if fi == 0 else "3F"
		var f_y: float = 3.74 if fi == 0 else 7.34
		_add_box(cw, own, "ClassFloor_" + f_tag, Vector3(9.6, 0.22, 25.0), Vector3(-23.0, f_y - 0.11, -30.8), m_tile, true)
	_add_box(cw, own, "Ceiling3F", Vector3(13.0, 0.12, 29.8), Vector3(-21.3, 10.93, -33.0), m_cream, false)
	# Front corridor interior wall with WIDE open doorways (2.6m) into Kelas X-1 & Ruang Serbaguna
	_add_box(cw, own, "CorrWall1", Vector3(0.22, 3.6, 3.7), Vector3(-18.0, 1.88, -19.95), m_grey, true)
	# Doorway to Kelas X-1 at z: -21.8..-24.4!
	_add_box(cw, own, "CorrWall2", Vector3(0.22, 3.6, 7.8), Vector3(-18.0, 1.88, -28.3), m_grey, true)
	# Doorway to Multipurpose Room at z: -32.2..-34.8; north of z=-43.6 opens to the stairwell
	_add_box(cw, own, "CorrWall3", Vector3(0.22, 3.6, 8.8), Vector3(-18.0, 1.88, -39.2), m_grey, true)
	# Room divider walls (ground floor)
	_add_box(cw, own, "RoomDiv1", Vector3(9.8, 3.5, 0.2), Vector3(-22.9, 1.85, -30.5), m_grey, true)
	_add_box(cw, own, "RoomDiv2", Vector3(9.8, 3.5, 0.2), Vector3(-22.9, 1.85, -42.0), m_grey, true)
	# Upper-floor corridor/classroom walls with two wide doorways per floor
	_add_box(cw, own, "CorrUpper1", Vector3(0.22, 7.26, 6.1), Vector3(-18.1, 7.37, -27.45), m_grey, true)
	_add_box(cw, own, "CorrUpper2", Vector3(0.22, 7.26, 3.6), Vector3(-18.1, 7.37, -20.0), m_grey, true)
	_add_box(cw, own, "CorrUpper3", Vector3(0.22, 7.26, 8.5), Vector3(-18.1, 7.37, -39.05), m_grey, true)
	_add_box(cw, own, "CorrUpper4", Vector3(0.22, 7.26, 1.7), Vector3(-18.1, 7.37, -31.35), m_grey, true)
	# Upper-floor divider wall between the two classrooms on each floor.
	_add_box(cw, own, "RoomDivUpper_2F", Vector3(9.7, 3.38, 0.2), Vector3(-23.05, 5.43, -30.5), m_grey, true)
	_add_box(cw, own, "RoomDivUpper_3F", Vector3(9.7, 3.5, 0.2), Vector3(-23.05, 9.09, -30.5), m_grey, true)
	# Stairwell enclosure: south wall separates it from the north classrooms, spine wall splits the flights
	_add_box(cw, own, "StairSouthWall", Vector3(9.7, 11.0, 0.3), Vector3(-23.05, 5.5, -43.45), m_grey, true)
	_add_box(cw, own, "StairSpine", Vector3(4.6, 10.9, 0.96), Vector3(-20.5, 5.45, -45.7), m_grey, true)
	# White-framed classroom windows along corridor wall (photo 1 — glass cleanly proud of frame!)
	for wz in [-26.0, -28.5, -36.0, -39.0]:
		_add_box(cw, own, "CorrWinF_%s" % str(wz), Vector3(0.10, 1.50, 2.06), Vector3(-17.87, 2.05, wz), m_frame, false)
		_add_box(cw, own, "CorrWin_%s" % str(wz), Vector3(0.10, 1.30, 1.84), Vector3(-17.80, 2.05, wz), m_win, false)
	for fi in range(2):
		var w_tag := "2F" if fi == 0 else "3F"
		var w_base: float = 3.74 if fi == 0 else 7.34
		for wz in [-26.0, -28.5, -36.0, -39.0]:
			_add_box(cw, own, "CorrUpperWinF_%s_%s" % [w_tag, str(wz)], Vector3(0.10, 1.50, 2.06), Vector3(-17.97, w_base + 2.05, wz), m_frame, false)
			_add_box(cw, own, "CorrUpperWin_%s_%s" % [w_tag, str(wz)], Vector3(0.10, 1.30, 1.84), Vector3(-17.90, w_base + 2.05, wz), m_win, false)
	# Iconic VIBRANT RED structural pillars lining BOTH sides of corridor (photo 1!)
	for i in range(9):
		var pz := -19.2 - i * 3.45
		_add_box(cw, own, "RedPillarOut_%d" % i, Vector3(0.46, 10.9, 0.46), Vector3(-15.05, 5.45, pz), m_red, true)
		_add_box(cw, own, "RedPillarIn_%d" % i, Vector3(0.40, 3.6, 0.40), Vector3(-17.85, 1.88, pz), m_red, false)
	# Upper-floor corridor floor slabs (walkable!) and blue slatted balcony railings (photo 1!)
	for fy in [4.35, 7.95]:
		_add_box(cw, own, "FloorSlab_%s" % str(fy), Vector3(3.4, 0.22, 30.0), Vector3(-16.5, fy - 0.72, -33.0), m_tile, true)
		_add_box(cw, own, "RailTop_%s" % str(fy), Vector3(0.12, 0.10, 30.0), Vector3(-15.05, fy + 0.45, -33.0), m_navy, false)
		_add_box(cw, own, "RailBot_%s" % str(fy), Vector3(0.12, 0.10, 30.0), Vector3(-15.05, fy - 0.45, -33.0), m_blue_rail, false)
		for i in range(36):
			_add_box(cw, own, "RailBar_%s_%d" % [str(fy), i], Vector3(0.06, 0.85, 0.12), Vector3(-15.05, fy, -18.5 - i * 0.82), m_blue_rail, false)
	# Stairwell: two flights per storey (ground -> 2F, 2F -> 3F) with a west landing and smooth ramp colliders
	for spec in [
		["StairA1", -18.2, -22.8, -46.98, 1.56, 0.16, 1.95],
		["StairA2", -22.8, -18.2, -44.4, 1.60, 1.95, 3.74],
		["StairB1", -18.2, -22.8, -46.98, 1.56, 3.74, 5.53],
		["StairB2", -22.8, -18.2, -44.4, 1.60, 5.53, 7.34],
	]:
		_add_stair_flight(cw, own, spec[0], spec[1], spec[2], spec[3], spec[4], spec[5], spec[6], m_tile)
	_add_box(cw, own, "StairLandingA", Vector3(5.0, 0.2, 4.16), Vector3(-25.3, 1.85, -45.68), m_tile, true)
	_add_box(cw, own, "StairLandingB", Vector3(5.0, 0.2, 4.16), Vector3(-25.3, 5.43, -45.68), m_tile, true)
	for lz in [2.9, 6.55]:
		var sl := OmniLight3D.new()
		sl.name = "StairLight_%s" % str(lz)
		sl.position = Vector3(-22.0, lz, -45.7)
		sl.light_color = Color(1.0, 0.95, 0.86)
		sl.light_energy = 1.0
		sl.omni_range = 9.0
		cw.add_child(sl)
		sl.owner = own
	# Ground-floor blue railing segments (leaving wide open entrances at Kelas X-1 & Ruang Serbaguna)
	for gz in [-29.0, -37.2, -44.2]:
		_add_box(cw, own, "RailGFTop_%s" % str(gz), Vector3(0.10, 0.08, 2.4), Vector3(-15.05, 1.05, gz), m_navy, false)
		for bi in range(4):
			_add_box(cw, own, "RailGFBar_%s_%d" % [str(gz), bi], Vector3(0.05, 0.90, 0.12), Vector3(-15.05, 0.56, gz - 0.9 + bi * 0.60), m_blue_rail, false)
	# Classroom X-1 Sign above door
	_add_sign_panel(cw, own, "SignKelasX1", "sign_kelas.png", Vector2(1.9, 0.48), Vector3(-17.80, 2.95, -23.1), Vector3(0, 90, 0))

	# --- FULL CLASSROOM X-1 INTERIOR (x: -27.5..-18.2, z: -30.2..-18.4) ---
	_build_classroom_interior(cw, own, "Classroom_X1_Interior", "", 0.16, 0.0)
	# Two more classrooms on 2F and two on 3F, same interior layout as Kelas X-1.
	for spec in [
		["Classroom_2A_Interior", "Kelas2A", "SignKelas2A", 3.74, 0.0, -23.1],
		["Classroom_2B_Interior", "Kelas2B", "SignKelas2B", 3.74, -12.94, -33.5],
		["Classroom_3A_Interior", "Kelas3A", "SignKelas3A", 7.34, 0.0, -23.1],
		["Classroom_3B_Interior", "Kelas3B", "SignKelas3B", 7.34, -12.94, -33.5],
	]:
		_build_classroom_interior(cw, own, spec[0], spec[1], spec[3], spec[4])
		_add_sign_panel(cw, own, spec[2], "sign_kelas.png", Vector2(1.9, 0.48), Vector3(-17.87, spec[3] + 2.95, spec[5]), Vector3(0, 90, 0))
	# Multipurpose room furniture
	_place_glb(cw, own, "PracticeTable1", "props/teacher_desk.glb", Vector3(-23.0, 0.16, -35.0), Vector3.ZERO, Vector3(1.6, 1, 1.2), Vector3(2.2, 0.78, 0.85))
	_place_glb(cw, own, "PracticeTable2", "props/teacher_desk.glb", Vector3(-23.0, 0.16, -38.5), Vector3.ZERO, Vector3(1.6, 1, 1.2), Vector3(2.2, 0.78, 0.85))
	for row in range(2):
		for col in range(3):
			_place_glb(cw, own, "PracticeChair_%d" % (row * 3 + col), "props/school_chair.glb", Vector3(-25.0 + col * 2.0, 0.16, -34.0 - row * 3.5), Vector3(0, 180, 0))
	_add_sign_panel(cw, own, "PracticePosterK3", "poster_k3.png", Vector2(1.0, 1.32), Vector3(-27.62, 1.85, -36.5), Vector3(0, 90, 0))

	# 4. NORTH CONCRETE LANDMARK BUILDING (x: -26..+26, z: -62..-49, 4 floors!)
	# Matches aerial photos 2 & 7!
	var nb := _add_group(s, own, "NorthConcreteBuilding")
	_add_box(nb, own, "Body", Vector3(52.0, 14.2, 12.6), Vector3(0.0, 7.1, -55.5), m_concrete, true)
	_add_pitched_roof(nb, own, "NorthRoof", 53.0, 13.6, 2.2, Vector3(0.0, 14.2, -55.5), m_roof_blue, false)
	for i in range(13):
		var wx := -22.5 + i * 3.75
		_add_box(nb, own, "NWinSlit_%d" % i, Vector3(1.15, 10.6, 0.25), Vector3(wx, 7.6, -49.15), m_win, false)
	_add_box(nb, own, "NorthDoor", Vector3(3.6, 3.0, 0.22), Vector3(0.0, 1.5, -49.12), m_door_glass, false)

	# 5. EAST CAFETERIA & FACILITY WING (x: +14..+28, z: -44..+2, 1–2 story)
	# Matches aerial photos 2, 5, 7!
	var ew := _add_group(s, own, "EastCafeteriaFacilityWing")
	# Accessible Cafeteria section (z: -24..-4)
	_add_box(ew, own, "KantinFloor", Vector3(13.6, 0.16, 20.0), Vector3(20.8, 0.08, -14.0), m_tile, true)
	_add_box(ew, own, "KantinBackWall", Vector3(0.28, 4.4, 20.0), Vector3(27.5, 2.28, -14.0), m_wall_blue, true)
	_add_box(ew, own, "KantinNorthWall", Vector3(13.6, 4.4, 0.28), Vector3(20.8, 2.28, -24.0), m_cream, true)
	_add_box(ew, own, "KantinSouthWall", Vector3(13.6, 4.4, 0.28), Vector3(20.8, 2.28, -4.0), m_cream, true)
	# Open pillars along courtyard edge (so player walks straight into Kantin!)
	for i in range(5):
		_add_box(ew, own, "KantinPillar_%d" % i, Vector3(0.45, 4.4, 0.45), Vector3(14.2, 2.28, -23.0 + i * 4.5), m_red, true)
	_add_box(ew, own, "KantinCanopy", Vector3(14.8, 0.35, 21.0), Vector3(20.6, 4.55, -14.0), m_navy, false)
	_add_pitched_roof(ew, own, "KantinRoofBlue", 15.2, 21.2, 2.1, Vector3(20.8, 4.72, -14.0), m_roof_blue, true)
	_add_sign_panel(ew, own, "SignKantin", "sign_kantin.png", Vector2(7.2, 1.8), Vector3(13.15, 5.2, -14.0), Vector3(0, -90, 0))
	# Cafeteria Interior: food stall counters, menu board, tables, benches, trays, waste bins!
	_add_box(ew, own, "FoodCounter", Vector3(1.1, 1.05, 13.5), Vector3(23.5, 0.68, -14.0), m_cream, true)
	_add_box(ew, own, "FoodCounterTop", Vector3(1.3, 0.08, 13.8), Vector3(23.5, 1.24, -14.0), m_red, false)
	_add_sign_panel(ew, own, "MenuBoard", "sign_menu_kantin.png", Vector2(3.6, 2.7), Vector3(27.28, 2.6, -14.0), Vector3(0, -90, 0))
	for ty in [-19.0, -14.0, -9.0]:
		_place_glb(ew, own, "KantinTable_%s" % str(ty), "props/cafeteria_table.glb", Vector3(18.2, 0.16, ty), Vector3(0, 90, 0), Vector3.ONE, Vector3(2.0, 0.76, 1.6))
		_place_glb(ew, own, "KantinTray_%s" % str(ty), "props/food_tray_meal.glb", Vector3(18.2, 0.91, ty))
	_place_glb(ew, own, "KantinBins", "props/waste_bin_pair.glb", Vector3(15.2, 0.16, -6.0), Vector3(0, -90, 0))
	var k_light := OmniLight3D.new()
	k_light.name = "KantinLight"
	k_light.position = Vector3(20.5, 4.1, -14.0)
	k_light.light_color = Color(1.0, 0.95, 0.86)
	k_light.light_energy = 1.8
	k_light.omni_range = 16.0
	ew.add_child(k_light)
	k_light.owner = own
	# North Workshop / Facility section (grey roof matching aerial photo 2 & 5!)
	_add_box(ew, own, "FacilityBody", Vector3(13.6, 6.2, 20.0), Vector3(20.8, 3.1, -34.2), m_wall_blue, true)
	_add_pitched_roof(ew, own, "FacilityRoofSilver", 15.0, 20.8, 2.2, Vector3(20.8, 6.2, -34.2), m_roof_silver, true)
	for wz in [-28.0, -34.0, -40.0]:
		_add_box(ew, own, "FacWin_%s" % str(wz), Vector3(0.14, 1.5, 3.2), Vector3(13.95, 4.0, wz), m_win, false)

	# 6. MAIN GATE & SECURITY POST (Pos Satpam) at z = +16
	var gate := _add_group(s, own, "MainGateAndSecurity")
	_add_box(gate, own, "WallWest", Vector3(24.0, 2.2, 0.45), Vector3(-16.0, 1.1, 16.0), m_navy, true)
	_add_box(gate, own, "WallEast", Vector3(19.0, 2.2, 0.45), Vector3(17.5, 1.1, 16.0), m_navy, true)
	# Wide open gate pillars (x: -4..+8)
	_add_box(gate, own, "GatePillarL", Vector3(1.1, 3.2, 1.1), Vector3(-4.2, 1.6, 16.0), m_red, true)
	_add_box(gate, own, "GatePillarR", Vector3(1.1, 3.2, 1.1), Vector3(8.2, 1.6, 16.0), m_red, true)
	_add_box(gate, own, "GateArch", Vector3(13.8, 1.2, 0.8), Vector3(2.0, 3.7, 16.0), m_navy, false)
	_add_sign_panel(gate, own, "GateSignF", "sign_smk_mitra.png", Vector2(10.0, 1.6), Vector3(2.0, 3.7, 16.44), Vector3(0, 0, 0))
	_add_sign_panel(gate, own, "GateSignB", "sign_smk_mitra.png", Vector2(10.0, 1.6), Vector3(2.0, 3.7, 15.56), Vector3(0, 180, 0))
	# Security Post (Pos Satpam)
	_add_box(gate, own, "PosBody", Vector3(3.4, 2.7, 3.0), Vector3(10.2, 1.35, 14.1), m_cream, true)
	_add_box(gate, own, "PosRoof", Vector3(4.2, 0.35, 3.8), Vector3(10.2, 2.88, 14.1), m_navy, false)
	_add_box(gate, own, "PosWin", Vector3(2.2, 1.1, 0.12), Vector3(10.2, 1.55, 15.62), m_win, false)
	_add_sign_panel(gate, own, "PosSign", "sign_pos_satpam.png", Vector2(2.8, 0.72), Vector3(10.2, 2.95, 16.04), Vector3(0, 0, 0))

	return flag_pivot


func _build_environment_dressing(parent: Node3D, own: Node, m_lamp: Material) -> void:
	var d := _add_group(parent, own, "EnvironmentDressing")

	# Shade trees framing campus & neighborhood
	var trees := [
		[-18.0, 22.0], [-7.5, 22.0], [11.5, 22.0], [24.0, 22.0],
		[-32.0, 10.0], [-33.0, -8.0], [-33.0, -28.0],
		[39.5, 6.0], [39.5, -14.0], [39.5, -34.0],
		[-20.0, 42.5], [16.0, 42.5], [-34.0, 42.5], [29.0, 42.5],
	]
	for i in range(trees.size()):
		var p = trees[i]
		_place_glb(d, own, "Tree_%d" % i, "vegetation/tree_shade.glb", Vector3(p[0], 0, p[1]), Vector3(0, i * 47.0, 0), Vector3.ONE * (0.92 + (i % 3) * 0.14), Vector3(0.7, 3.0, 0.7))

	# Hedges lining courtyard edge (matching photo 4!)
	for z in [-30.0, -20.0, -10.0, 0.0]:
		_place_glb(d, own, "HedgeEast_%s" % str(z), "vegetation/bush_hedge.glb", Vector3(12.8, 0, z), Vector3(0, 90, 0))

	# Street lamps along roads (with night lights!)
	var lamps := [[-14, 32.5], [0, 32.5], [14, 32.5], [-2.5, 20.0], [6.5, 20.0], [30.0, 0.0], [30.0, -20.0]]
	for i in range(lamps.size()):
		var lp = lamps[i]
		_place_glb(d, own, "StreetLamp_%d" % i, "props/street_lamp.glb", Vector3(lp[0], 0, lp[1]), Vector3(0, 0 if lp[1] > 28 else 90, 0))
		var ol := OmniLight3D.new()
		ol.name = "StreetOmni_%d" % i
		ol.position = Vector3(lp[0], 5.1, lp[1] + 0.8)
		ol.light_color = Color(1.0, 0.86, 0.58)
		ol.light_energy = 1.8
		ol.omni_range = 12.0
		ol.add_to_group("night_lights", true)
		d.add_child(ol)
		ol.owner = own

	# Parked cars & motorcycles (east school service road + neighborhood — photos 2, 5, 7!)
	_place_glb(d, own, "Car_1", "vehicles/car_sedan.glb", Vector3(33.2, 0, 8.0), Vector3(0, 0, 0), Vector3.ONE, Vector3(1.8, 1.5, 4.1))
	_place_glb(d, own, "Car_2", "vehicles/car_sedan.glb", Vector3(33.2, 0, -6.0), Vector3(0, 180, 0), Vector3.ONE, Vector3(1.8, 1.5, 4.1))
	for i in range(6):
		_place_glb(d, own, "Motor_%d" % i, "vehicles/motorcycle_parked.glb", Vector3(36.8, 0, -18.0 - i * 1.4), Vector3(0, 90, 0))
	_place_glb(d, own, "HomeBike", "vehicles/bicycle.glb", Vector3(-7.6, 0, 47.0), Vector3(0, 35, 0))
