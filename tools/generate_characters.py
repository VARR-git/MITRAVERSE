"""Procedural rigged & animated GLTF 2.0 character generator for MITRAVERSE.
Generates:
  - player/player_student.glb
  - students/student_male_a.glb, student_male_b.glb, student_female_a.glb, student_female_b.glb
  - teachers/teacher_male.glb, teacher_female.glb
  - staff/staff_security.glb, staff_cafeteria.glb, staff_general.glb
All share the exact same 20-bone Skeleton3D and 14 named keyframe animations.
"""
import os
import math
import numpy as np
from glb_builder import (
    GLBWriter, make_box, make_uv_sphere, make_cylinder, make_lathe,
    quat_from_euler_xyz
)

ROOT = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets", "characters")


def make_human_bones(scale=1.0):
    """20-bone humanoid rig in meters (+Z forward, Y up, feet at y=0)."""
    s = scale
    bones = [
        {"name": "Root",        "parent": -1, "local_pos": (0.0, 0.0, 0.0)},          # 0
        {"name": "Hips",        "parent": 0,  "local_pos": (0.0, 0.89 * s, 0.0)},     # 1
        {"name": "Spine",       "parent": 1,  "local_pos": (0.0, 0.11 * s, 0.0)},     # 2
        {"name": "Chest",       "parent": 2,  "local_pos": (0.0, 0.19 * s, 0.0)},     # 3
        {"name": "Neck",        "parent": 3,  "local_pos": (0.0, 0.19 * s, 0.0)},     # 4
        {"name": "Head",        "parent": 4,  "local_pos": (0.0, 0.08 * s, 0.0)},     # 5
        {"name": "Shoulder_L",  "parent": 3,  "local_pos": (0.08 * s, 0.14 * s, 0.0)},# 6
        {"name": "UpperArm_L",  "parent": 6,  "local_pos": (0.115 * s, -0.01 * s, 0.0)},# 7
        {"name": "LowerArm_L",  "parent": 7,  "local_pos": (0.0, -0.25 * s, 0.0)},    # 8
        {"name": "Hand_L",      "parent": 8,  "local_pos": (0.0, -0.23 * s, 0.0)},    # 9
        {"name": "Shoulder_R",  "parent": 3,  "local_pos": (-0.08 * s, 0.14 * s, 0.0)},# 10
        {"name": "UpperArm_R",  "parent": 10, "local_pos": (-0.115 * s, -0.01 * s, 0.0)},# 11
        {"name": "LowerArm_R",  "parent": 11, "local_pos": (0.0, -0.25 * s, 0.0)},    # 12
        {"name": "Hand_R",      "parent": 12, "local_pos": (0.0, -0.23 * s, 0.0)},    # 13
        {"name": "Thigh_L",     "parent": 1,  "local_pos": (0.095 * s, -0.04 * s, 0.0)},# 14
        {"name": "Shin_L",      "parent": 14, "local_pos": (0.0, -0.41 * s, 0.0)},    # 15
        {"name": "Foot_L",      "parent": 15, "local_pos": (0.0, -0.37 * s, 0.0)},    # 16
        {"name": "Thigh_R",     "parent": 1,  "local_pos": (-0.095 * s, -0.04 * s, 0.0)},# 17
        {"name": "Shin_R",      "parent": 17, "local_pos": (0.0, -0.41 * s, 0.0)},    # 18
        {"name": "Foot_R",      "parent": 18, "local_pos": (0.0, -0.37 * s, 0.0)},    # 19
    ]
    return bones


def bone_world_pos(bones, idx):
    x = y = z = 0.0
    cur = idx
    while cur >= 0:
        lp = bones[cur]["local_pos"]
        x += lp[0]; y += lp[1]; z += lp[2]
        cur = bones[cur]["parent"]
    return (x, y, z)


def build_animations(scale=1.0):
    s = scale
    anims = []

    def rot_ch(bone, times, eulers):
        vals = [quat_from_euler_xyz(*e) for e in eulers]
        return {"bone": bone, "path": "rotation", "times": times, "values": vals}

    def tr_ch(bone, times, positions):
        return {"bone": bone, "path": "translation", "times": times, "values": positions}

    hips_y = 0.89 * s

    # 1. Idle (2.4s gentle breathing loop)
    t_idle = [0.0, 0.6, 1.2, 1.8, 2.4]
    anims.append({"name": "idle", "channels": [
        tr_ch(1, t_idle, [(0, hips_y, 0), (0, hips_y + 0.008 * s, 0), (0, hips_y, 0), (0, hips_y - 0.004 * s, 0), (0, hips_y, 0)]),
        rot_ch(3, t_idle, [(0, 0, 0), (-0.025, 0, 0), (0, 0, 0), (0.015, 0, 0), (0, 0, 0)]),
        rot_ch(5, t_idle, [(0, 0, 0), (0.015, 0.04, 0), (0, 0, 0), (0.015, -0.04, 0), (0, 0, 0)]),
        rot_ch(7, t_idle, [(0.04, 0, 0.09), (0.06, 0, 0.11), (0.04, 0, 0.09), (0.02, 0, 0.08), (0.04, 0, 0.09)]),
        rot_ch(11, t_idle, [(0.04, 0, -0.09), (0.06, 0, -0.11), (0.04, 0, -0.09), (0.02, 0, -0.08), (0.04, 0, -0.09)]),
    ]})

    def make_locomotion(name, dur, leg_amp, knee_amp, arm_amp, bounce, lean, elbow_bend):
        steps = 8
        ts = [dur * i / steps for i in range(steps + 1)]
        hip_pos, spine_r, chest_r = [], [], []
        thL, shL, ftL, thR, shR, ftR = [], [], [], [], [], []
        arL, elL, arR, elR = [], [], [], []
        for i in range(steps + 1):
            ph = 2.0 * math.pi * (i / steps)
            sp = math.sin(ph)
            cp = math.cos(ph)
            hip_pos.append((0.0, hips_y + abs(sp) * bounce * s - bounce * 0.45 * s, 0.0))
            spine_r.append((lean * 0.5, sp * 0.06, 0.0))
            chest_r.append((lean * 0.5, -sp * 0.09, 0.0))
            # Left leg
            thL.append((-sp * leg_amp, 0.0, 0.0))
            shL.append((max(0.0, cp) * knee_amp, 0.0, 0.0))
            ftL.append((-max(0.0, -cp) * 0.22, 0.0, 0.0))
            # Right leg
            thR.append((sp * leg_amp, 0.0, 0.0))
            shR.append((max(0.0, -cp) * knee_amp, 0.0, 0.0))
            ftR.append((-max(0.0, cp) * 0.22, 0.0, 0.0))
            # Opposite arms
            arL.append((sp * arm_amp, 0.0, 0.08))
            elL.append((-elbow_bend - max(0.0, -sp) * 0.35, 0.0, 0.0))
            arR.append((-sp * arm_amp, 0.0, -0.08))
            elR.append((-elbow_bend - max(0.0, sp) * 0.35, 0.0, 0.0))
        return {"name": name, "channels": [
            tr_ch(1, ts, hip_pos),
            rot_ch(2, ts, spine_r),
            rot_ch(3, ts, chest_r),
            rot_ch(14, ts, thL), rot_ch(15, ts, shL), rot_ch(16, ts, ftL),
            rot_ch(17, ts, thR), rot_ch(18, ts, shR), rot_ch(19, ts, ftR),
            rot_ch(7, ts, arL), rot_ch(8, ts, elL),
            rot_ch(11, ts, arR), rot_ch(12, ts, elR),
        ]}

    # 2. Walk, 3. Jog, 4. Run
    anims.append(make_locomotion("walk", 0.96, 0.44, 0.56, 0.38, 0.032, 0.04, 0.20))
    anims.append(make_locomotion("jog", 0.70, 0.68, 0.88, 0.62, 0.055, 0.11, 0.75))
    anims.append(make_locomotion("run", 0.54, 0.90, 1.15, 0.85, 0.075, 0.19, 1.05))

    # 5. turn_left & 6. turn_right
    tt = [0.0, 0.25, 0.5]
    anims.append({"name": "turn_left", "channels": [
        rot_ch(2, tt, [(0, 0, 0), (0, 0.22, 0.03), (0, 0, 0)]),
        rot_ch(14, tt, [(0, 0, 0), (-0.25, 0.1, 0), (0, 0, 0)]),
        rot_ch(17, tt, [(0, 0, 0), (0.18, 0, 0), (0, 0, 0)]),
    ]})
    anims.append({"name": "turn_right", "channels": [
        rot_ch(2, tt, [(0, 0, 0), (0, -0.22, -0.03), (0, 0, 0)]),
        rot_ch(17, tt, [(0, 0, 0), (-0.25, -0.1, 0), (0, 0, 0)]),
        rot_ch(14, tt, [(0, 0, 0), (0.18, 0, 0), (0, 0, 0)]),
    ]})

    # 7. jump
    tj = [0.0, 0.15, 0.45, 0.65]
    anims.append({"name": "jump", "channels": [
        tr_ch(1, tj, [(0, hips_y, 0), (0, hips_y - 0.11 * s, 0), (0, hips_y + 0.06 * s, 0), (0, hips_y, 0)]),
        rot_ch(14, tj, [(0, 0, 0), (-0.45, 0, 0), (-0.38, 0, 0), (-0.18, 0, 0)]),
        rot_ch(15, tj, [(0, 0, 0), (0.65, 0, 0), (0.45, 0, 0), (0.28, 0, 0)]),
        rot_ch(17, tj, [(0, 0, 0), (-0.45, 0, 0), (-0.18, 0, 0), (-0.25, 0, 0)]),
        rot_ch(18, tj, [(0, 0, 0), (0.65, 0, 0), (0.60, 0, 0), (0.35, 0, 0)]),
        rot_ch(7, tj, [(0, 0, 0.08), (0.3, 0, 0.18), (-1.1, 0, 0.25), (-0.5, 0, 0.15)]),
        rot_ch(11, tj, [(0, 0, -0.08), (0.3, 0, -0.18), (-1.1, 0, -0.25), (-0.5, 0, -0.15)]),
    ]})

    # 8. land
    tl = [0.0, 0.12, 0.35]
    anims.append({"name": "land", "channels": [
        tr_ch(1, tl, [(0, hips_y, 0), (0, hips_y - 0.14 * s, 0), (0, hips_y, 0)]),
        rot_ch(2, tl, [(0, 0, 0), (0.2, 0, 0), (0, 0, 0)]),
        rot_ch(14, tl, [(0, 0, 0), (-0.45, 0, 0), (0, 0, 0)]),
        rot_ch(15, tl, [(0, 0, 0), (0.72, 0, 0), (0, 0, 0)]),
        rot_ch(17, tl, [(0, 0, 0), (-0.45, 0, 0), (0, 0, 0)]),
        rot_ch(18, tl, [(0, 0, 0), (0.72, 0, 0), (0, 0, 0)]),
    ]})

    # 9. sit (static pose loop)
    tsit = [0.0, 1.0, 2.0]
    anims.append({"name": "sit", "channels": [
        tr_ch(1, tsit, [(0, 0.50 * s, 0), (0, 0.505 * s, 0), (0, 0.50 * s, 0)]),
        rot_ch(14, tsit, [(-1.45, 0, 0.04)] * 3),
        rot_ch(15, tsit, [(1.42, 0, 0)] * 3),
        rot_ch(17, tsit, [(-1.45, 0, -0.04)] * 3),
        rot_ch(18, tsit, [(1.42, 0, 0)] * 3),
        rot_ch(7, tsit, [(-0.22, 0, 0.12)] * 3),
        rot_ch(8, tsit, [(-0.68, 0, 0)] * 3),
        rot_ch(11, tsit, [(-0.22, 0, -0.12)] * 3),
        rot_ch(12, tsit, [(-0.68, 0, 0)] * 3),
    ]})

    # 10. stand_up
    tsu = [0.0, 0.35, 0.7]
    anims.append({"name": "stand_up", "channels": [
        tr_ch(1, tsu, [(0, 0.50 * s, 0), (0, 0.72 * s, 0.05 * s), (0, hips_y, 0)]),
        rot_ch(2, tsu, [(0, 0, 0), (0.28, 0, 0), (0, 0, 0)]),
        rot_ch(14, tsu, [(-1.45, 0, 0), (-0.75, 0, 0), (0, 0, 0)]),
        rot_ch(15, tsu, [(1.42, 0, 0), (0.85, 0, 0), (0, 0, 0)]),
        rot_ch(17, tsu, [(-1.45, 0, 0), (-0.75, 0, 0), (0, 0, 0)]),
        rot_ch(18, tsu, [(1.42, 0, 0), (0.85, 0, 0), (0, 0, 0)]),
    ]})

    # 11. interact (right arm reach forward)
    ti = [0.0, 0.3, 0.65, 1.0]
    anims.append({"name": "interact", "channels": [
        rot_ch(2, ti, [(0, 0, 0), (0.14, -0.1, 0), (0.14, -0.1, 0), (0, 0, 0)]),
        rot_ch(11, ti, [(0, 0, -0.08), (-1.15, 0.1, -0.05), (-1.05, 0.05, -0.05), (0, 0, -0.08)]),
        rot_ch(12, ti, [(0, 0, 0), (-0.42, 0, 0), (-0.30, 0, 0), (0, 0, 0)]),
    ]})

    # 12. greet (friendly wave)
    tg = [0.0, 0.25, 0.5, 0.75, 1.0, 1.3]
    anims.append({"name": "greet", "channels": [
        rot_ch(5, tg, [(0, 0, 0), (0.06, 0, 0.04), (0.04, 0, -0.04), (0.06, 0, 0.04), (0.04, 0, -0.04), (0, 0, 0)]),
        rot_ch(11, tg, [(0, 0, -0.08), (-0.4, 0, -2.1), (-0.4, 0, -2.1), (-0.4, 0, -2.1), (-0.4, 0, -2.1), (0, 0, -0.08)]),
        rot_ch(12, tg, [(0, 0, 0), (0, 0, -0.5), (0, 0, 0.2), (0, 0, -0.5), (0, 0, 0.2), (0, 0, 0)]),
    ]})

    # 13. assembly_stand (neat disciplined standing at attention)
    ta = [0.0, 1.5, 3.0]
    anims.append({"name": "assembly_stand", "channels": [
        tr_ch(1, ta, [(0, hips_y, 0), (0, hips_y + 0.004 * s, 0), (0, hips_y, 0)]),
        rot_ch(3, ta, [(-0.04, 0, 0), (-0.05, 0, 0), (-0.04, 0, 0)]),
        rot_ch(7, ta, [(0.02, 0, 0.04)] * 3),
        rot_ch(11, ta, [(0.02, 0, -0.04)] * 3),
    ]})

    # 14. backpack_adjust
    tb = [0.0, 0.35, 0.7, 1.05, 1.4]
    anims.append({"name": "backpack_adjust", "channels": [
        rot_ch(3, tb, [(0, 0, 0), (-0.06, 0, 0), (0.04, 0, 0), (-0.04, 0, 0), (0, 0, 0)]),
        rot_ch(7, tb, [(0, 0, 0.08), (-1.2, 0.25, 0.25), (-1.05, 0.2, 0.22), (-1.2, 0.25, 0.25), (0, 0, 0.08)]),
        rot_ch(8, tb, [(0, 0, 0), (-1.2, 0, 0), (-0.95, 0, 0), (-1.2, 0, 0), (0, 0, 0)]),
        rot_ch(11, tb, [(0, 0, -0.08), (-1.2, -0.25, -0.25), (-1.05, -0.2, -0.22), (-1.2, -0.25, -0.25), (0, 0, -0.08)]),
        rot_ch(12, tb, [(0, 0, 0), (-1.2, 0, 0), (-0.95, 0, 0), (-1.2, 0, 0), (0, 0, 0)]),
    ]})

    return anims


def generate_character(filepath, cfg):
    s = cfg.get("scale", 1.0)
    w = GLBWriter(cfg["name"])
    w.bones = make_human_bones(s)
    w.animations = build_animations(s)

    # Materials
    m_skin = w.add_material("Skin", cfg["skin"], roughness=0.58)
    m_shirt = w.add_material("Shirt", cfg["shirt"], roughness=0.78)
    m_pants = w.add_material("Pants", cfg["pants"], roughness=0.82)
    m_hair = w.add_material("Hair", cfg["hair"], roughness=0.62)
    m_shoe = w.add_material("Shoes", (0.11, 0.11, 0.13, 1.0), roughness=0.45)
    m_sole = w.add_material("Sole", (0.90, 0.90, 0.88, 1.0), roughness=0.65)
    m_eye = w.add_material("Eyes", (0.09, 0.08, 0.08, 1.0), roughness=0.18)
    m_sclera = w.add_material("Sclera", (0.96, 0.96, 0.96, 1.0), roughness=0.25)
    m_mouth = w.add_material("Mouth", (0.72, 0.34, 0.32, 1.0), roughness=0.55)
    m_accent = w.add_material("Accent", cfg.get("accent", (0.72, 0.15, 0.16, 1.0)), roughness=0.65)
    m_belt = w.add_material("Belt", (0.12, 0.10, 0.09, 1.0), roughness=0.42)
    m_buckle = w.add_material("Buckle", (0.78, 0.72, 0.38, 1.0), roughness=0.3, metallic=0.8)
    m_pack = w.add_material("Backpack", cfg.get("backpack", (0.14, 0.24, 0.44, 1.0)), roughness=0.78)
    m_pack2 = w.add_material("BackpackTrim", cfg.get("backpack_trim", (0.20, 0.22, 0.26, 1.0)), roughness=0.70)
    m_hijab = w.add_material("Hijab", cfg.get("hijab_color", (0.94, 0.94, 0.95, 1.0)), roughness=0.80)
    m_glass = w.add_material("Glasses", (0.15, 0.16, 0.18, 1.0), roughness=0.25, metallic=0.7)

    def bpos(idx):
        return bone_world_pos(w.bones, idx)

    def add_bone_part(mat, geom, bidx):
        w.add_geom(mat, geom, bone_idx=bidx)

    # ---- PELVIS / HIPS (bone 1) ----
    hx, hy, hz = bpos(1)
    pelvis_prof = [(0.115 * s, -0.09 * s), (0.135 * s, -0.04 * s), (0.132 * s, 0.04 * s), (0.124 * s, 0.08 * s)]
    add_bone_part(m_pants, make_lathe(pelvis_prof, (hx, hy, hz), scale_xz=(1.08, 0.78), segs=16), 1)
    # Belt + buckle
    add_bone_part(m_belt, make_lathe([(0.127 * s, 0.048 * s), (0.128 * s, 0.078 * s)], (hx, hy, hz), scale_xz=(1.08, 0.79), segs=16), 1)
    add_bone_part(m_buckle, make_box(0.042 * s, 0.032 * s, 0.016 * s, (hx, hy + 0.063 * s, hz + 0.102 * s)), 1)

    if cfg.get("skirt", False):
        skirt_prof = [(0.23 * s, -0.34 * s), (0.195 * s, -0.20 * s), (0.158 * s, -0.05 * s), (0.130 * s, 0.05 * s)]
        add_bone_part(m_pants, make_lathe(skirt_prof, (hx, hy, hz), scale_xz=(1.04, 0.90), segs=20), 1)

    # ---- SPINE & TORSO (bone 2 & 3) ----
    torso_mat = m_pants if cfg.get("vest", False) else m_shirt
    sx, sy, sz = bpos(2)
    waist_prof = [(0.118 * s, -0.04 * s), (0.124 * s, 0.08 * s), (0.136 * s, 0.18 * s)]
    add_bone_part(torso_mat, make_lathe(waist_prof, (sx, sy, sz), scale_xz=(1.06, 0.76), segs=16), 2)

    cx, cy, cz = bpos(3)
    chest_prof = [(0.135 * s, -0.02 * s), (0.155 * s, 0.08 * s), (0.168 * s, 0.155 * s), (0.105 * s, 0.195 * s)]
    add_bone_part(torso_mat, make_lathe(chest_prof, (cx, cy, cz), scale_xz=(1.08, 0.74), segs=16), 3)
    # White V-neck shirt front visible inside the black vest!
    if cfg.get("vest", False):
        add_bone_part(m_shirt, make_box(0.088 * s, 0.125 * s, 0.026 * s, (cx, cy + 0.138 * s, cz + 0.108 * s)), 3)
        # Small white nametag on right chest + yellow/orange pins on left chest (matching reference photo!)
        add_bone_part(m_sole, make_box(0.044 * s, 0.015 * s, 0.008 * s, (cx - 0.082 * s, cy + 0.105 * s, cz + 0.122 * s)), 3)
        add_bone_part(m_buckle, make_cylinder(0.018 * s, 0.018 * s, 0.008 * s, (cx + 0.095 * s, cy + 0.098 * s, cz + 0.122 * s), rot=(math.pi / 2, 0, 0), segs=12), 3)
        add_bone_part(m_accent, make_cylinder(0.016 * s, 0.016 * s, 0.008 * s, (cx + 0.062 * s, cy + 0.100 * s, cz + 0.124 * s), rot=(math.pi / 2, 0, 0), segs=12), 3)
    # Collar (always crisp white shirt collar)
    add_bone_part(m_shirt, make_cylinder(0.062 * s, 0.068 * s, 0.042 * s, (cx, cy + 0.185 * s, cz), segs=14), 3)
    # Tie / lanyard accent (offset cleanly outside shirt chest to prevent z-fighting)
    if cfg.get("tie", True):
        add_bone_part(m_accent, make_box(0.038 * s, 0.032 * s, 0.022 * s, (cx, cy + 0.16 * s, cz + 0.122 * s)), 3)
        add_bone_part(m_accent, make_box(0.044 * s, 0.21 * s, 0.016 * s, (cx, cy + 0.05 * s, cz + 0.132 * s), rot=(-0.03, 0, 0)), 3)
    if cfg.get("lanyard", True):
        add_bone_part(m_accent, make_box(0.014 * s, 0.16 * s, 0.008 * s, (cx + 0.050 * s, cy + 0.10 * s, cz + 0.128 * s), rot=(0, 0, 0.22)), 3)
        add_bone_part(m_accent, make_box(0.014 * s, 0.16 * s, 0.008 * s, (cx - 0.050 * s, cy + 0.10 * s, cz + 0.128 * s), rot=(0, 0, -0.22)), 3)
        add_bone_part(m_sole, make_box(0.054 * s, 0.072 * s, 0.010 * s, (cx, cy - 0.005 * s, cz + 0.134 * s)), 3)
    # Chest pocket
    if not cfg.get("vest", False):
        add_bone_part(m_shirt, make_box(0.056 * s, 0.060 * s, 0.012 * s, (cx + 0.075 * s, cy + 0.07 * s, cz + 0.108 * s)), 3)

    # Backpack (for students!)
    if cfg.get("has_backpack", False):
        profile = [(0.0, -0.17), (0.106, -0.17), (0.133, -0.145),
                   (0.145, -0.09), (0.145, 0.09), (0.133, 0.15),
                   (0.094, 0.193), (0.0, 0.205)]
        add_bone_part(m_pack, make_lathe([(r * s, y * s) for r, y in profile],
                      (cx, cy + 0.02 * s, cz - 0.157 * s), scale_xz=(1, 0.60), segs=16), 3)
        add_bone_part(m_pack2, make_uv_sphere(0.106 * s, 0.074 * s, 0.032 * s,
                      (cx, cy - 0.055 * s, cz - 0.231 * s), segs=12, rings=6), 3)
        add_bone_part(m_sole, make_box(0.134 * s, 0.009 * s, 0.006 * s,
                      (cx, cy - 0.025 * s, cz - 0.255 * s)), 3)
        # Shoulder straps
        for sign in (1, -1):
            add_bone_part(m_pack2, make_box(0.036 * s, 0.26 * s, 0.022 * s, (cx + sign * 0.088 * s, cy + 0.06 * s, cz + 0.102 * s), rot=(-0.08, 0, 0)), 3)
            add_bone_part(m_pack2, make_box(0.036 * s, 0.026 * s, 0.21 * s, (cx + sign * 0.088 * s, cy + 0.185 * s, cz - 0.005 * s)), 3)

    # Apron for cafeteria staff
    if cfg.get("apron", False):
        add_bone_part(m_accent, make_box(0.25 * s, 0.36 * s, 0.028 * s, (cx, cy - 0.02 * s, cz + 0.115 * s)), 3)
        add_bone_part(m_accent, make_box(0.28 * s, 0.30 * s, 0.026 * s, (hx, hy - 0.12 * s, hz + 0.112 * s)), 1)

    # ---- NECK & HEAD (bones 4 & 5) ----
    nx, ny, nz = bpos(4)
    add_bone_part(m_skin, make_cylinder(0.052 * s, 0.048 * s, 0.10 * s, (nx, ny + 0.04 * s, nz), segs=12), 4)

    fx, fy, fz = bpos(5)
    head_cy = fy + 0.115 * s
    add_bone_part(m_skin, make_uv_sphere(0.102 * s, 0.120 * s, 0.108 * s, (fx, head_cy, fz), segs=18, rings=14), 5)
    # Ears
    if not cfg.get("hijab", False):
        for sign in (1, -1):
            add_bone_part(m_skin, make_uv_sphere(0.018 * s, 0.028 * s, 0.018 * s, (fx + sign * 0.101 * s, head_cy - 0.005 * s, fz - 0.008 * s), segs=8, rings=6), 5)
    # Nose
    add_bone_part(m_skin, make_uv_sphere(0.016 * s, 0.024 * s, 0.022 * s, (fx, head_cy - 0.012 * s, fz + 0.102 * s), segs=8, rings=6), 5)
    # Eyes + eyebrows + smile
    for sign in (1, -1):
        ex = fx + sign * 0.036 * s
        add_bone_part(m_sclera, make_uv_sphere(0.017 * s, 0.015 * s, 0.010 * s, (ex, head_cy + 0.014 * s, fz + 0.094 * s), segs=8, rings=6), 5)
        add_bone_part(m_eye, make_uv_sphere(0.010 * s, 0.011 * s, 0.008 * s, (ex, head_cy + 0.014 * s, fz + 0.100 * s), segs=8, rings=6), 5)
        add_bone_part(m_hair, make_box(0.036 * s, 0.008 * s, 0.010 * s, (ex, head_cy + 0.036 * s, fz + 0.095 * s), rot=(0, 0, -sign * 0.06)), 5)
    add_bone_part(m_mouth, make_box(0.040 * s, 0.009 * s, 0.008 * s, (fx, head_cy - 0.046 * s, fz + 0.094 * s)), 5)

    # Glasses (for teachers)
    if cfg.get("glasses", False):
        for sign in (1, -1):
            add_bone_part(m_glass, make_box(0.042 * s, 0.028 * s, 0.008 * s, (fx + sign * 0.036 * s, head_cy + 0.014 * s, fz + 0.108 * s)), 5)
        add_bone_part(m_glass, make_box(0.028 * s, 0.006 * s, 0.008 * s, (fx, head_cy + 0.016 * s, fz + 0.108 * s)), 5)

    # Hair / Hijab / Cap
    style = cfg.get("hair_style", "short")
    if cfg.get("hijab", False):
        add_bone_part(m_hijab, make_uv_sphere(0.118 * s, 0.132 * s, 0.122 * s, (fx, head_cy + 0.008 * s, fz - 0.014 * s), segs=16, rings=12), 5)
        add_bone_part(m_hijab, make_cylinder(0.138 * s, 0.088 * s, 0.135 * s, (nx, ny + 0.015 * s, nz - 0.01 * s), segs=16), 4)
        add_bone_part(m_hijab, make_uv_sphere(0.145 * s, 0.085 * s, 0.115 * s, (cx, cy + 0.155 * s, cz + 0.01 * s), segs=14, rings=8), 3)
    elif style == "bald":
        # Botak licin — clean smooth bare scalp (no hair mesh!)
        pass
    elif style == "buzz":
        # Neat close-cropped SMK buzz cut (tight to scalp, no long fringe)
        add_bone_part(m_hair, make_uv_sphere(0.104 * s, 0.092 * s, 0.110 * s, (fx, head_cy + 0.032 * s, fz - 0.010 * s), segs=16, rings=10), 5)
        add_bone_part(m_hair, make_uv_sphere(0.098 * s, 0.078 * s, 0.074 * s, (fx, head_cy - 0.004 * s, fz - 0.044 * s), segs=12, rings=8), 5)
    else:
        # Crown hair
        add_bone_part(m_hair, make_uv_sphere(0.110 * s, 0.098 * s, 0.116 * s, (fx, head_cy + 0.042 * s, fz - 0.012 * s), segs=16, rings=10), 5)
        # Back hair volume
        add_bone_part(m_hair, make_uv_sphere(0.106 * s, 0.092 * s, 0.082 * s, (fx, head_cy - 0.008 * s, fz - 0.056 * s), segs=12, rings=8), 5)
        # Styled front fringe
        if style == "short":
            add_bone_part(m_hair, make_uv_sphere(0.088 * s, 0.044 * s, 0.046 * s, (fx, head_cy + 0.088 * s, fz + 0.068 * s), rot=(0.3, 0, -0.1), segs=12, rings=6), 5)
        elif style == "parted":
            add_bone_part(m_hair, make_uv_sphere(0.055 * s, 0.042 * s, 0.045 * s, (fx + 0.042 * s, head_cy + 0.090 * s, fz + 0.070 * s), rot=(0.2, 0, -0.25), segs=10, rings=6), 5)
            add_bone_part(m_hair, make_uv_sphere(0.055 * s, 0.042 * s, 0.045 * s, (fx - 0.042 * s, head_cy + 0.090 * s, fz + 0.070 * s), rot=(0.2, 0, 0.25), segs=10, rings=6), 5)
        elif style == "ponytail":
            add_bone_part(m_hair, make_uv_sphere(0.090 * s, 0.040 * s, 0.044 * s, (fx, head_cy + 0.086 * s, fz + 0.066 * s), segs=10, rings=6), 5)
            add_bone_part(m_hair, make_cylinder(0.036 * s, 0.022 * s, 0.22 * s, (fx, head_cy - 0.06 * s, fz - 0.135 * s), rot=(0.32, 0, 0), segs=10), 5)
            add_bone_part(m_accent, make_cylinder(0.034 * s, 0.034 * s, 0.022 * s, (fx, head_cy + 0.02 * s, fz - 0.118 * s), rot=(0.32, 0, 0), segs=10), 5)

    # Security peaked cap
    if cfg.get("cap", False):
        add_bone_part(m_pants, make_cylinder(0.116 * s, 0.122 * s, 0.065 * s, (fx, head_cy + 0.098 * s, fz - 0.004 * s), segs=16), 5)
        add_bone_part(m_shoe, make_box(0.155 * s, 0.014 * s, 0.095 * s, (fx, head_cy + 0.072 * s, fz + 0.110 * s), rot=(0.12, 0, 0)), 5)

    # ---- ARMS ----
    sleeve_mat = m_shirt if not cfg.get("long_sleeve", False) else m_shirt
    for side, sh_i, ua_i, la_i, h_i in [("L", 6, 7, 8, 9), ("R", 10, 11, 12, 13)]:
        ux, uy, uz = bpos(ua_i)
        # Shoulder cap
        add_bone_part(sleeve_mat, make_uv_sphere(0.056 * s, 0.056 * s, 0.056 * s, (ux, uy, uz), segs=10, rings=8), ua_i)
        # Upper arm (shirt sleeve)
        add_bone_part(sleeve_mat, make_cylinder(0.044 * s, 0.052 * s, 0.24 * s, (ux, uy - 0.12 * s, uz), segs=12), ua_i)
        lx, ly, lz = bpos(la_i)
        arm_mat = m_shirt if cfg.get("long_sleeve", False) else m_skin
        add_bone_part(arm_mat, make_cylinder(0.032 * s, 0.040 * s, 0.23 * s, (lx, ly - 0.115 * s, lz), segs=12), la_i)
        hx2, hy2, hz2 = bpos(h_i)
        add_bone_part(m_skin, make_uv_sphere(0.032 * s, 0.048 * s, 0.022 * s, (hx2, hy2 - 0.038 * s, hz2), segs=10, rings=8), h_i)

    # ---- LEGS & SHOES ----
    leg_mat = m_skin if cfg.get("skirt", False) else m_pants
    for side, th_i, sh_i, ft_i in [("L", 14, 15, 16), ("R", 17, 18, 19)]:
        tx, ty, tz = bpos(th_i)
        add_bone_part(m_pants if not cfg.get("skirt", False) else leg_mat,
                      make_cylinder(0.056 * s, 0.072 * s, 0.41 * s, (tx, ty - 0.205 * s, tz), segs=12), th_i)
        kx, ky, kz = bpos(sh_i)
        sock_mat = m_sole if cfg.get("skirt", False) else m_pants
        if cfg.get("skirt", False):
            add_bone_part(leg_mat, make_cylinder(0.042 * s, 0.052 * s, 0.24 * s, (kx, ky - 0.12 * s, kz), segs=12), sh_i)
            add_bone_part(sock_mat, make_cylinder(0.038 * s, 0.042 * s, 0.14 * s, (kx, ky - 0.30 * s, kz), segs=12), sh_i)
        else:
            add_bone_part(m_pants, make_cylinder(0.042 * s, 0.054 * s, 0.37 * s, (kx, ky - 0.185 * s, kz), segs=12), sh_i)
        ax, ay, az = bpos(ft_i)
        # School shoe body + sleek sole
        add_bone_part(m_shoe, make_uv_sphere(0.048 * s, 0.036 * s, 0.104 * s, (ax, ay - 0.034 * s, az + 0.052 * s), segs=12, rings=8), ft_i)
        add_bone_part(m_sole, make_cylinder(0.045 * s, 0.048 * s, 0.016 * s, (ax, ay - 0.058 * s, az + 0.052 * s), segs=12), ft_i)
        add_bone_part(m_sole, make_box(0.076 * s, 0.016 * s, 0.115 * s, (ax, ay - 0.058 * s, az + 0.052 * s)), ft_i)

    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    w.write(filepath)


def main():
    print("Generating rigged & animated GLB characters...")
    configs = [
        # Player (SMK Mitra Industri MM2100 uniform: white long sleeves, black vest, black trousers, red tie & lanyard, buzz cut)
        (os.path.join(ROOT, "player", "player_student.glb"), {
            "name": "PlayerStudent", "scale": 1.0,
            "skin": (0.86, 0.67, 0.52, 1.0), "shirt": (0.96, 0.97, 0.99, 1.0),
            "pants": (0.09, 0.09, 0.11, 1.0), "hair": (0.09, 0.08, 0.07, 1.0),
            "accent": (0.80, 0.14, 0.14, 1.0), "backpack": (0.14, 0.24, 0.46, 1.0),
            "backpack_trim": (0.82, 0.20, 0.20, 1.0), "has_backpack": True,
            "vest": True, "long_sleeve": True, "hair_style": "buzz",
        }),
        # Student variants (SMK Mitra Industri dresscode: black vest, white long sleeves, red tie/lanyard; buzz cut, botak licin, white hijab, ponytail)
        (os.path.join(ROOT, "students", "student_male_a.glb"), {
            "name": "StudentMaleA", "scale": 1.01,
            "skin": (0.82, 0.62, 0.47, 1.0), "shirt": (0.96, 0.97, 0.99, 1.0),
            "pants": (0.09, 0.09, 0.11, 1.0), "hair": (0.10, 0.08, 0.07, 1.0),
            "accent": (0.80, 0.14, 0.14, 1.0), "backpack": (0.16, 0.20, 0.26, 1.0),
            "backpack_trim": (0.28, 0.48, 0.72, 1.0), "has_backpack": True,
            "vest": True, "long_sleeve": True, "hair_style": "buzz",
        }),
        (os.path.join(ROOT, "students", "student_male_b.glb"), {
            "name": "StudentMaleB", "scale": 0.98,
            "skin": (0.88, 0.70, 0.55, 1.0), "shirt": (0.96, 0.97, 0.99, 1.0),
            "pants": (0.09, 0.09, 0.11, 1.0), "hair": (0.10, 0.08, 0.07, 1.0),
            "accent": (0.80, 0.14, 0.14, 1.0), "backpack": (0.18, 0.34, 0.24, 1.0),
            "backpack_trim": (0.80, 0.66, 0.26, 1.0), "has_backpack": True,
            "vest": True, "long_sleeve": True, "hair_style": "bald", # botak licin!
        }),
        (os.path.join(ROOT, "students", "student_female_a.glb"), {
            "name": "StudentFemaleA", "scale": 0.94,
            "skin": (0.88, 0.70, 0.55, 1.0), "shirt": (0.96, 0.97, 0.99, 1.0),
            "pants": (0.09, 0.09, 0.11, 1.0), "hair": (0.10, 0.08, 0.07, 1.0),
            "accent": (0.80, 0.14, 0.14, 1.0), "backpack": (0.50, 0.16, 0.22, 1.0),
            "backpack_trim": (0.86, 0.74, 0.68, 1.0), "has_backpack": True,
            "vest": True, "hijab": True, "skirt": False, "long_sleeve": True,
            "hijab_color": (0.98, 0.98, 0.99, 1.0), # hijab putih!
        }),
        (os.path.join(ROOT, "students", "student_female_b.glb"), {
            "name": "StudentFemaleB", "scale": 0.95,
            "skin": (0.84, 0.65, 0.50, 1.0), "shirt": (0.96, 0.97, 0.99, 1.0),
            "pants": (0.09, 0.09, 0.11, 1.0), "hair": (0.10, 0.07, 0.06, 1.0),
            "accent": (0.80, 0.14, 0.14, 1.0), "backpack": (0.16, 0.42, 0.46, 1.0),
            "backpack_trim": (0.90, 0.86, 0.72, 1.0), "has_backpack": True,
            "vest": True, "skirt": False, "long_sleeve": True, "hair_style": "ponytail",
        }),
        # Teachers (dark-blue dresscode as requested!)
        (os.path.join(ROOT, "teachers", "teacher_male.glb"), {
            "name": "TeacherMale", "scale": 1.04,
            "skin": (0.82, 0.62, 0.46, 1.0), "shirt": (0.11, 0.21, 0.39, 1.0),  # biru agak gelap
            "pants": (0.09, 0.12, 0.20, 1.0), "hair": (0.14, 0.12, 0.11, 1.0),
            "accent": (0.84, 0.66, 0.28, 1.0), "tie": True, "lanyard": True,
            "glasses": True, "long_sleeve": True, "hair_style": "parted",
        }),
        (os.path.join(ROOT, "teachers", "teacher_female.glb"), {
            "name": "TeacherFemale", "scale": 0.98,
            "skin": (0.86, 0.68, 0.52, 1.0), "shirt": (0.12, 0.22, 0.41, 1.0),  # biru agak gelap
            "pants": (0.09, 0.13, 0.22, 1.0), "hair": (0.12, 0.10, 0.09, 1.0),
            "accent": (0.84, 0.66, 0.28, 1.0), "tie": False, "lanyard": True,
            "hijab": True, "hijab_color": (0.10, 0.18, 0.34, 1.0), "skirt": True,
            "glasses": True, "long_sleeve": True,
        }),
        # Staff (3 roles!)
        (os.path.join(ROOT, "staff", "staff_security.glb"), {
            "name": "StaffSecurity", "scale": 1.05,
            "skin": (0.78, 0.58, 0.42, 1.0), "shirt": (0.90, 0.86, 0.78, 1.0),  # Satpam cream/navy
            "pants": (0.12, 0.16, 0.28, 1.0), "hair": (0.10, 0.09, 0.08, 1.0),
            "accent": (0.16, 0.26, 0.50, 1.0), "tie": False, "lanyard": True,
            "cap": True, "hair_style": "short",
        }),
        (os.path.join(ROOT, "staff", "staff_cafeteria.glb"), {
            "name": "StaffCafeteria", "scale": 0.95,
            "skin": (0.84, 0.64, 0.48, 1.0), "shirt": (0.92, 0.94, 0.92, 1.0),
            "pants": (0.20, 0.22, 0.26, 1.0), "hair": (0.12, 0.09, 0.08, 1.0),
            "accent": (0.22, 0.52, 0.34, 1.0), "tie": False, "lanyard": False,
            "apron": True, "hijab": True, "hijab_color": (0.22, 0.48, 0.32, 1.0), "long_sleeve": True,
        }),
        (os.path.join(ROOT, "staff", "staff_general.glb"), {
            "name": "StaffGeneral", "scale": 1.02,
            "skin": (0.80, 0.60, 0.45, 1.0), "shirt": (0.34, 0.56, 0.78, 1.0),
            "pants": (0.20, 0.22, 0.26, 1.0), "hair": (0.12, 0.10, 0.09, 1.0),
            "accent": (0.82, 0.64, 0.22, 1.0), "tie": False, "lanyard": True,
            "hair_style": "short",
        }),
    ]
    for path, cfg in configs:
        generate_character(path, cfg)
    print(f"Done generating {len(configs)} rigged characters.")


if __name__ == "__main__":
    main()
