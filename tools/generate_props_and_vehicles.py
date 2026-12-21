"""Procedural GLB prop, furniture, vehicle & vegetation generator for MITRA: A Day in My Life."""
import os
import math
from glb_builder import GLBWriter, make_box, make_cylinder, make_uv_sphere, make_lathe

BASE = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets")
PROPS = os.path.join(BASE, "props")
VEG = os.path.join(BASE, "vegetation")
VEH = os.path.join(BASE, "vehicles")
for d in (PROPS, VEG, VEH):
    os.makedirs(d, exist_ok=True)


def gen_school_desk():
    w = GLBWriter("SchoolDesk")
    wood = w.add_material("Wood", (0.68, 0.50, 0.32, 1.0), roughness=0.62)
    steel = w.add_material("Steel", (0.24, 0.27, 0.32, 1.0), roughness=0.38, metallic=0.65)
    # Top (0.72 x 0.03 x 0.50 at y=0.73)
    w.add_geom(wood, make_box(0.72, 0.032, 0.50, (0, 0.735, 0)))
    # Modesty panel + under shelf
    w.add_geom(wood, make_box(0.64, 0.26, 0.02, (0, 0.58, -0.20)))
    w.add_geom(steel, make_box(0.62, 0.018, 0.34, (0, 0.58, 0.0)))
    # 4 legs
    for sx in (-0.31, 0.31):
        for sz in (-0.21, 0.21):
            w.add_geom(steel, make_cylinder(0.018, 0.018, 0.73, (sx, 0.365, sz), segs=10))
        w.add_geom(steel, make_box(0.03, 0.03, 0.44, (sx, 0.14, 0)))
    w.write(os.path.join(PROPS, "school_desk.glb"))


def gen_school_chair():
    w = GLBWriter("SchoolChair")
    wood = w.add_material("Wood", (0.66, 0.48, 0.30, 1.0), roughness=0.65)
    steel = w.add_material("Steel", (0.24, 0.27, 0.32, 1.0), roughness=0.38, metallic=0.65)
    w.add_geom(wood, make_box(0.42, 0.026, 0.40, (0, 0.45, 0)))
    w.add_geom(wood, make_box(0.40, 0.22, 0.026, (0, 0.72, -0.19), rot=(-0.08, 0, 0)))
    for sx in (-0.17, 0.17):
        w.add_geom(steel, make_cylinder(0.014, 0.014, 0.45, (sx, 0.225, 0.16), segs=8))
        w.add_geom(steel, make_cylinder(0.014, 0.014, 0.80, (sx, 0.40, -0.17), segs=8))
    w.write(os.path.join(PROPS, "school_chair.glb"))


def gen_teacher_desk():
    w = GLBWriter("TeacherDesk")
    wood = w.add_material("Wood", (0.50, 0.34, 0.22, 1.0), roughness=0.58)
    dark = w.add_material("Dark", (0.34, 0.22, 0.15, 1.0), roughness=0.62)
    metal = w.add_material("Handle", (0.76, 0.78, 0.80, 1.0), roughness=0.3, metallic=0.8)
    w.add_geom(wood, make_box(1.45, 0.045, 0.72, (0, 0.76, 0)))
    w.add_geom(dark, make_box(0.42, 0.68, 0.62, (0.46, 0.38, 0)))
    w.add_geom(dark, make_box(0.42, 0.68, 0.62, (-0.46, 0.38, 0)))
    w.add_geom(wood, make_box(0.92, 0.42, 0.03, (0, 0.50, -0.28)))
    for sx in (-0.46, 0.46):
        for y in (0.56, 0.36, 0.18):
            w.add_geom(metal, make_box(0.10, 0.018, 0.025, (sx, y, 0.32)))
    w.write(os.path.join(PROPS, "teacher_desk.glb"))


def gen_backpack():
    w = GLBWriter("Backpack")
    blue = w.add_material("PackBlue", (0.16, 0.28, 0.52, 1.0), roughness=0.78)
    red = w.add_material("PackRed", (0.76, 0.20, 0.20, 1.0), roughness=0.72)
    dark = w.add_material("Strap", (0.14, 0.15, 0.18, 1.0), roughness=0.8)
    w.add_geom(blue, make_uv_sphere(0.17, 0.23, 0.11, (0, 0.23, 0), segs=12, rings=10))
    w.add_geom(red, make_box(0.24, 0.18, 0.07, (0, 0.16, 0.11)))
    w.add_geom(dark, make_cylinder(0.016, 0.016, 0.12, (0, 0.46, 0), rot=(0, 0, math.pi / 2), segs=8))
    for sx in (-0.09, 0.09):
        w.add_geom(dark, make_box(0.04, 0.32, 0.024, (sx, 0.24, -0.10)))
    w.write(os.path.join(PROPS, "backpack.glb"))


def gen_books_stack():
    w = GLBWriter("BooksStack")
    cols = [(0.18, 0.38, 0.68, 1), (0.76, 0.24, 0.22, 1), (0.24, 0.56, 0.34, 1)]
    paper = w.add_material("Paper", (0.94, 0.92, 0.86, 1.0), roughness=0.85)
    y = 0.018
    for i, c in enumerate(cols):
        m = w.add_material(f"Book{i}", c, roughness=0.68)
        ang = (i - 1) * 0.14
        w.add_geom(m, make_box(0.22, 0.036, 0.16, (0, y, 0), rot=(0, ang, 0)))
        w.add_geom(paper, make_box(0.208, 0.026, 0.152, (0.008, y, 0), rot=(0, ang, 0)))
        y += 0.036
    w.write(os.path.join(PROPS, "books_stack.glb"))


def gen_waste_bin_pair():
    """Indonesian organic (green) & non-organic (yellow) school waste bins."""
    w = GLBWriter("WasteBinPair")
    green = w.add_material("Green", (0.18, 0.54, 0.26, 1.0), roughness=0.48)
    yellow = w.add_material("Yellow", (0.86, 0.68, 0.16, 1.0), roughness=0.48)
    steel = w.add_material("Frame", (0.24, 0.26, 0.30, 1.0), roughness=0.4, metallic=0.6)
    for x, mat in [(-0.22, green), (0.22, yellow)]:
        w.add_geom(mat, make_cylinder(0.14, 0.17, 0.56, (x, 0.30, 0), segs=14))
        w.add_geom(mat, make_uv_sphere(0.17, 0.10, 0.17, (x, 0.58, 0), segs=12, rings=8))
    w.add_geom(steel, make_box(0.76, 0.04, 0.10, (0, 0.02, 0)))
    w.write(os.path.join(PROPS, "waste_bin_pair.glb"))


def gen_cabinet_school():
    w = GLBWriter("CabinetSchool")
    body = w.add_material("Steel", (0.72, 0.76, 0.80, 1.0), roughness=0.45, metallic=0.35)
    trim = w.add_material("Blue", (0.16, 0.34, 0.60, 1.0), roughness=0.5)
    handle = w.add_material("Dark", (0.20, 0.22, 0.26, 1.0), roughness=0.35, metallic=0.7)
    w.add_geom(body, make_box(1.10, 1.85, 0.46, (0, 0.925, 0)))
    w.add_geom(trim, make_box(1.12, 0.06, 0.48, (0, 1.86, 0)))
    w.add_geom(handle, make_box(0.02, 0.18, 0.03, (-0.06, 1.05, 0.24)))
    w.add_geom(handle, make_box(0.02, 0.18, 0.03, (0.06, 1.05, 0.24)))
    w.write(os.path.join(PROPS, "cabinet_school.glb"))


def gen_podium():
    w = GLBWriter("Podium")
    wood = w.add_material("Wood", (0.42, 0.25, 0.14, 1.0), roughness=0.52)
    gold = w.add_material("Gold", (0.82, 0.66, 0.24, 1.0), roughness=0.32, metallic=0.78)
    w.add_geom(wood, make_box(0.68, 0.06, 0.56, (0, 0.03, 0)))
    w.add_geom(wood, make_box(0.54, 1.06, 0.42, (0, 0.58, 0)))
    w.add_geom(wood, make_box(0.72, 0.05, 0.52, (0, 1.14, 0.02), rot=(0.18, 0, 0)))
    w.add_geom(gold, make_box(0.28, 0.18, 0.02, (0, 0.80, 0.22)))
    w.write(os.path.join(PROPS, "podium.glb"))


def gen_speaker_stand():
    w = GLBWriter("SpeakerStand")
    black = w.add_material("Black", (0.12, 0.13, 0.15, 1.0), roughness=0.58)
    mesh_m = w.add_material("Grill", (0.22, 0.24, 0.28, 1.0), roughness=0.45, metallic=0.5)
    w.add_geom(black, make_cylinder(0.025, 0.025, 1.15, (0, 0.575, 0), segs=10))
    for i in range(3):
        a = i * 2.0 * math.pi / 3.0
        w.add_geom(black, make_cylinder(0.016, 0.016, 0.55, (math.cos(a) * 0.18, 0.18, math.sin(a) * 0.18),
                                        rot=(math.sin(a) * 0.55, 0, -math.cos(a) * 0.55), segs=8))
    w.add_geom(black, make_box(0.36, 0.58, 0.30, (0, 1.40, 0)))
    w.add_geom(mesh_m, make_cylinder(0.11, 0.11, 0.02, (0, 1.28, 0.155), rot=(math.pi / 2, 0, 0), segs=14))
    w.add_geom(mesh_m, make_cylinder(0.07, 0.07, 0.02, (0, 1.54, 0.155), rot=(math.pi / 2, 0, 0), segs=12))
    w.write(os.path.join(PROPS, "speaker_stand.glb"))


def gen_bed_single():
    w = GLBWriter("BedSingle")
    wood = w.add_material("Frame", (0.48, 0.32, 0.20, 1.0), roughness=0.62)
    sheet = w.add_material("Sheet", (0.94, 0.94, 0.92, 1.0), roughness=0.85)
    blanket = w.add_material("Blanket", (0.24, 0.44, 0.68, 1.0), roughness=0.86)
    pillow = w.add_material("Pillow", (0.96, 0.96, 0.94, 1.0), roughness=0.88)
    w.add_geom(wood, make_box(1.12, 0.28, 2.04, (0, 0.22, 0)))
    w.add_geom(wood, make_box(1.14, 0.92, 0.08, (0, 0.46, -0.99)))
    w.add_geom(sheet, make_box(1.04, 0.18, 1.94, (0, 0.44, 0.01)))
    w.add_geom(blanket, make_box(1.08, 0.11, 1.24, (0, 0.51, 0.34)))
    w.add_geom(pillow, make_uv_sphere(0.32, 0.09, 0.20, (0, 0.58, -0.68), segs=12, rings=8))
    w.write(os.path.join(PROPS, "bed_single.glb"))


def gen_wardrobe():
    w = GLBWriter("Wardrobe")
    wood = w.add_material("Wood", (0.56, 0.38, 0.24, 1.0), roughness=0.58)
    trim = w.add_material("Dark", (0.38, 0.25, 0.15, 1.0), roughness=0.6)
    knob = w.add_material("Knob", (0.80, 0.72, 0.40, 1.0), roughness=0.3, metallic=0.8)
    w.add_geom(wood, make_box(1.20, 2.00, 0.56, (0, 1.00, 0)))
    w.add_geom(trim, make_box(1.24, 0.07, 0.60, (0, 2.02, 0)))
    w.add_geom(trim, make_box(0.015, 1.88, 0.02, (0, 1.00, 0.285)))
    w.add_geom(knob, make_uv_sphere(0.022, 0.022, 0.022, (-0.08, 1.05, 0.30), segs=8, rings=6))
    w.add_geom(knob, make_uv_sphere(0.022, 0.022, 0.022, (0.08, 1.05, 0.30), segs=8, rings=6))
    w.write(os.path.join(PROPS, "wardrobe.glb"))


def gen_sofa_3seat():
    w = GLBWriter("Sofa3Seat")
    fab = w.add_material("Fabric", (0.30, 0.42, 0.50, 1.0), roughness=0.88)
    wood = w.add_material("Legs", (0.36, 0.24, 0.14, 1.0), roughness=0.6)
    pill = w.add_material("Cushion", (0.84, 0.66, 0.36, 1.0), roughness=0.86)
    w.add_geom(fab, make_box(1.96, 0.28, 0.80, (0, 0.28, 0)))
    w.add_geom(fab, make_box(1.96, 0.46, 0.20, (0, 0.62, -0.32)))
    for sx in (-0.90, 0.90):
        w.add_geom(fab, make_box(0.18, 0.32, 0.80, (sx, 0.48, 0)))
    for cx in (-0.54, 0.0, 0.54):
        w.add_geom(fab, make_box(0.52, 0.10, 0.62, (cx, 0.46, 0.06)))
    w.add_geom(pill, make_uv_sphere(0.16, 0.16, 0.08, (-0.64, 0.62, -0.14), rot=(0.2, 0.3, 0), segs=10, rings=8))
    w.add_geom(pill, make_uv_sphere(0.16, 0.16, 0.08, (0.64, 0.62, -0.14), rot=(0.2, -0.3, 0), segs=10, rings=8))
    for sx in (-0.84, 0.84):
        for sz in (-0.30, 0.30):
            w.add_geom(wood, make_cylinder(0.028, 0.022, 0.16, (sx, 0.08, sz), segs=8))
    w.write(os.path.join(PROPS, "sofa_3seat.glb"))


def gen_dining_table():
    w = GLBWriter("DiningTable")
    wood = w.add_material("Wood", (0.58, 0.40, 0.26, 1.0), roughness=0.58)
    leg = w.add_material("Leg", (0.42, 0.28, 0.18, 1.0), roughness=0.62)
    w.add_geom(wood, make_box(1.50, 0.045, 0.90, (0, 0.74, 0)))
    for sx in (-0.64, 0.64):
        for sz in (-0.36, 0.36):
            w.add_geom(leg, make_box(0.06, 0.72, 0.06, (sx, 0.36, sz)))
    w.write(os.path.join(PROPS, "dining_table.glb"))


def gen_fridge():
    w = GLBWriter("Fridge")
    body = w.add_material("Silver", (0.80, 0.83, 0.86, 1.0), roughness=0.32, metallic=0.45)
    handle = w.add_material("Dark", (0.28, 0.30, 0.34, 1.0), roughness=0.35, metallic=0.7)
    w.add_geom(body, make_box(0.72, 1.72, 0.68, (0, 0.86, 0)))
    w.add_geom(handle, make_box(0.72, 0.015, 0.02, (0, 1.18, 0.342)))
    w.add_geom(handle, make_box(0.028, 0.28, 0.04, (-0.28, 1.38, 0.36)))
    w.add_geom(handle, make_box(0.028, 0.42, 0.04, (-0.28, 0.88, 0.36)))
    w.write(os.path.join(PROPS, "fridge.glb"))


def gen_alarm_clock():
    w = GLBWriter("AlarmClock")
    red = w.add_material("Red", (0.80, 0.20, 0.20, 1.0), roughness=0.38)
    face = w.add_material("Face", (0.96, 0.96, 0.92, 1.0), roughness=0.55)
    metal = w.add_material("Metal", (0.80, 0.78, 0.72, 1.0), roughness=0.25, metallic=0.8)
    w.add_geom(red, make_cylinder(0.072, 0.072, 0.056, (0, 0.09, 0), rot=(math.pi / 2, 0, 0), segs=16))
    w.add_geom(face, make_cylinder(0.060, 0.060, 0.008, (0, 0.09, 0.028), rot=(math.pi / 2, 0, 0), segs=16))
    w.add_geom(metal, make_uv_sphere(0.028, 0.022, 0.028, (-0.055, 0.165, 0), segs=10, rings=8))
    w.add_geom(metal, make_uv_sphere(0.028, 0.022, 0.028, (0.055, 0.165, 0), segs=10, rings=8))
    w.write(os.path.join(PROPS, "alarm_clock.glb"))


def gen_desk_lamp():
    w = GLBWriter("DeskLamp")
    metal = w.add_material("Metal", (0.20, 0.28, 0.44, 1.0), roughness=0.35, metallic=0.55)
    bulb = w.add_material("Bulb", (1.0, 0.94, 0.76, 1.0), roughness=0.2)
    w.add_geom(metal, make_cylinder(0.085, 0.075, 0.026, (0, 0.013, 0), segs=14))
    w.add_geom(metal, make_cylinder(0.012, 0.012, 0.34, (0, 0.18, -0.02), rot=(0.15, 0, 0), segs=8))
    w.add_geom(metal, make_cylinder(0.085, 0.042, 0.12, (0, 0.35, 0.05), rot=(0.45, 0, 0), segs=14))
    w.add_geom(bulb, make_uv_sphere(0.032, 0.032, 0.032, (0, 0.32, 0.06), segs=10, rings=8))
    w.write(os.path.join(PROPS, "desk_lamp.glb"))


def gen_cafeteria_table():
    w = GLBWriter("CafeteriaTable")
    top = w.add_material("Top", (0.86, 0.88, 0.90, 1.0), roughness=0.38)
    blue = w.add_material("Blue", (0.18, 0.38, 0.64, 1.0), roughness=0.45, metallic=0.35)
    steel = w.add_material("Steel", (0.28, 0.30, 0.34, 1.0), roughness=0.42, metallic=0.6)
    w.add_geom(top, make_box(2.00, 0.04, 0.76, (0, 0.74, 0)))
    for sz in (-0.64, 0.64):
        w.add_geom(blue, make_box(2.00, 0.035, 0.32, (0, 0.44, sz)))
    for sx in (-0.78, 0.78):
        w.add_geom(steel, make_box(0.04, 0.72, 0.04, (sx, 0.36, 0)))
        w.add_geom(steel, make_box(0.04, 0.04, 1.44, (sx, 0.24, 0)))
        w.add_geom(steel, make_box(0.04, 0.42, 0.04, (sx, 0.21, -0.64)))
        w.add_geom(steel, make_box(0.04, 0.42, 0.04, (sx, 0.21, 0.64)))
    w.write(os.path.join(PROPS, "cafeteria_table.glb"))


def gen_food_tray():
    w = GLBWriter("FoodTrayMeal")
    tray = w.add_material("Tray", (0.82, 0.34, 0.24, 1.0), roughness=0.45)
    plate = w.add_material("Plate", (0.96, 0.96, 0.94, 1.0), roughness=0.32)
    rice = w.add_material("Rice", (0.88, 0.72, 0.42, 1.0), roughness=0.8)  # nasi goreng
    tea = w.add_material("Tea", (0.64, 0.36, 0.14, 0.85), roughness=0.2)
    cup = w.add_material("Cup", (0.90, 0.94, 0.98, 0.6), roughness=0.2)
    w.add_geom(tray, make_box(0.42, 0.02, 0.30, (0, 0.01, 0)))
    w.add_geom(plate, make_cylinder(0.105, 0.115, 0.022, (-0.06, 0.032, 0), segs=16))
    w.add_geom(rice, make_uv_sphere(0.075, 0.038, 0.075, (-0.06, 0.052, 0), segs=12, rings=8))
    w.add_geom(cup, make_cylinder(0.032, 0.038, 0.105, (0.12, 0.072, -0.04), segs=12))
    w.add_geom(tea, make_cylinder(0.028, 0.034, 0.078, (0.12, 0.062, -0.04), segs=12))
    w.write(os.path.join(PROPS, "food_tray_meal.glb"))


def gen_topiary_pot():
    """Tiered manicured potted shrub matching main entrance photo 3!"""
    w = GLBWriter("TopiaryPot")
    pot = w.add_material("Pot", (0.20, 0.20, 0.22, 1.0), roughness=0.68)
    trunk = w.add_material("Bark", (0.36, 0.25, 0.16, 1.0), roughness=0.88)
    leaf = w.add_material("Leaf", (0.22, 0.46, 0.20, 1.0), roughness=0.78)
    tip = w.add_material("Tip", (0.64, 0.38, 0.18, 1.0), roughness=0.78)  # pucuk merah!
    w.add_geom(pot, make_cylinder(0.20, 0.26, 0.42, (0, 0.21, 0), segs=14))
    w.add_geom(trunk, make_cylinder(0.045, 0.032, 1.25, (0, 0.85, 0), segs=8))
    w.add_geom(leaf, make_uv_sphere(0.42, 0.18, 0.42, (0, 0.88, 0), segs=14, rings=10))
    w.add_geom(leaf, make_uv_sphere(0.32, 0.16, 0.32, (0, 1.26, 0), segs=14, rings=10))
    w.add_geom(tip, make_uv_sphere(0.28, 0.22, 0.28, (0, 1.62, 0), segs=14, rings=10))
    w.write(os.path.join(PROPS, "pot_plant_topiary.glb"))


def gen_street_lamp():
    w = GLBWriter("StreetLamp")
    pole = w.add_material("Pole", (0.22, 0.26, 0.30, 1.0), roughness=0.45, metallic=0.65)
    bulb = w.add_material("Lamp", (1.0, 0.94, 0.78, 1.0), roughness=0.18)
    w.add_geom(pole, make_cylinder(0.14, 0.12, 0.38, (0, 0.19, 0), segs=12))
    w.add_geom(pole, make_cylinder(0.075, 0.048, 5.20, (0, 2.75, 0), segs=12))
    w.add_geom(pole, make_cylinder(0.038, 0.032, 1.25, (0, 5.28, 0.56), rot=(math.pi / 2 - 0.18, 0, 0), segs=10))
    w.add_geom(pole, make_box(0.26, 0.08, 0.44, (0, 5.42, 1.12)))
    w.add_geom(bulb, make_box(0.20, 0.04, 0.34, (0, 5.37, 1.12)))
    w.write(os.path.join(PROPS, "street_lamp.glb"))


def gen_trees_and_hedge():
    # Shade tree
    w = GLBWriter("TreeShade")
    bark = w.add_material("Bark", (0.36, 0.27, 0.19, 1.0), roughness=0.92)
    leaf1 = w.add_material("LeafDark", (0.18, 0.40, 0.18, 1.0), roughness=0.84)
    leaf2 = w.add_material("LeafMid", (0.26, 0.50, 0.22, 1.0), roughness=0.82)
    w.add_geom(bark, make_cylinder(0.28, 0.17, 2.8, (0, 1.4, 0), segs=10))
    w.add_geom(bark, make_cylinder(0.12, 0.07, 1.4, (0.45, 2.7, 0.2), rot=(0.25, 0, -0.58), segs=8))
    w.add_geom(bark, make_cylinder(0.12, 0.07, 1.3, (-0.42, 2.6, -0.25), rot=(-0.22, 0, 0.55), segs=8))
    w.add_geom(leaf1, make_uv_sphere(1.65, 1.18, 1.55, (0, 3.85, 0), segs=14, rings=10))
    w.add_geom(leaf2, make_uv_sphere(1.15, 0.88, 1.12, (0.95, 3.45, 0.35), segs=12, rings=8))
    w.add_geom(leaf2, make_uv_sphere(1.10, 0.85, 1.05, (-0.88, 3.55, -0.35), segs=12, rings=8))
    w.add_geom(leaf2, make_uv_sphere(1.05, 0.82, 1.05, (0.1, 4.75, 0.1), segs=12, rings=8))
    w.write(os.path.join(VEG, "tree_shade.glb"))

    # Bush hedge
    w2 = GLBWriter("BushHedge")
    b1 = w2.add_material("Hedge1", (0.19, 0.44, 0.19, 1.0), roughness=0.86)
    b2 = w2.add_material("Hedge2", (0.27, 0.52, 0.22, 1.0), roughness=0.84)
    for x, r, m in [(-0.85, 0.52, b1), (0.0, 0.60, b2), (0.85, 0.54, b1)]:
        w2.add_geom(m, make_uv_sphere(r, r * 0.85, r * 0.82, (x, r * 0.68, 0), segs=10, rings=8))
    w2.write(os.path.join(VEG, "bush_hedge.glb"))


def gen_vehicles():
    # Indonesian scooter/matic motorcycle
    w = GLBWriter("MotorcycleParked")
    body = w.add_material("Body", (0.76, 0.16, 0.16, 1.0), roughness=0.28, metallic=0.35)
    dark = w.add_material("Dark", (0.12, 0.13, 0.15, 1.0), roughness=0.72)
    chrome = w.add_material("Chrome", (0.82, 0.84, 0.88, 1.0), roughness=0.22, metallic=0.9)
    w.add_geom(dark, make_cylinder(0.24, 0.24, 0.10, (0, 0.24, 0.58), rot=(0, 0, math.pi / 2), segs=16))
    w.add_geom(dark, make_cylinder(0.24, 0.24, 0.10, (0, 0.24, -0.58), rot=(0, 0, math.pi / 2), segs=16))
    w.add_geom(body, make_box(0.32, 0.34, 0.86, (0, 0.56, -0.20)))
    w.add_geom(dark, make_box(0.28, 0.12, 0.66, (0, 0.78, -0.24)))  # seat
    w.add_geom(body, make_box(0.34, 0.58, 0.24, (0, 0.68, 0.44), rot=(-0.22, 0, 0)))  # front apron
    w.add_geom(dark, make_box(0.30, 0.08, 0.40, (0, 0.36, 0.22)))  # footboard
    w.add_geom(chrome, make_cylinder(0.018, 0.018, 0.68, (0, 1.02, 0.38), rot=(0, 0, math.pi / 2), segs=8))
    w.write(os.path.join(VEH, "motorcycle_parked.glb"))

    # Bicycle
    wb = GLBWriter("Bicycle")
    frame = wb.add_material("Frame", (0.20, 0.48, 0.68, 1.0), roughness=0.35, metallic=0.5)
    tire = wb.add_material("Tire", (0.12, 0.12, 0.14, 1.0), roughness=0.8)
    for z in (-0.48, 0.48):
        wb.add_geom(tire, make_cylinder(0.30, 0.30, 0.045, (0, 0.30, z), rot=(0, 0, math.pi / 2), segs=16))
    wb.add_geom(frame, make_cylinder(0.02, 0.02, 0.68, (0, 0.54, 0.0), rot=(math.pi / 2, 0, 0), segs=8))
    wb.add_geom(frame, make_cylinder(0.02, 0.02, 0.56, (0, 0.56, -0.18), rot=(-0.25, 0, 0), segs=8))
    wb.add_geom(frame, make_cylinder(0.02, 0.02, 0.64, (0, 0.62, 0.38), rot=(-0.25, 0, 0), segs=8))
    wb.add_geom(tire, make_box(0.18, 0.05, 0.24, (0, 0.85, -0.24)))
    wb.add_geom(tire, make_cylinder(0.018, 0.018, 0.52, (0, 0.94, 0.34), rot=(0, 0, math.pi / 2), segs=8))
    wb.write(os.path.join(VEH, "bicycle.glb"))

    # Clean stylized MPV/hatchback car
    wc = GLBWriter("CarSedan")
    paint = wc.add_material("Paint", (0.86, 0.88, 0.90, 1.0), roughness=0.25, metallic=0.45)
    glass = wc.add_material("Glass", (0.14, 0.22, 0.32, 0.92), roughness=0.12, metallic=0.2)
    tire = wc.add_material("Tire", (0.12, 0.12, 0.14, 1.0), roughness=0.82)
    rim = wc.add_material("Rim", (0.72, 0.74, 0.78, 1.0), roughness=0.28, metallic=0.8)
    head = wc.add_material("Headlight", (0.98, 0.96, 0.86, 1.0), roughness=0.2)
    tail = wc.add_material("Taillight", (0.82, 0.14, 0.14, 1.0), roughness=0.3)
    wc.add_geom(paint, make_box(1.74, 0.62, 4.10, (0, 0.64, 0)))
    wc.add_geom(paint, make_box(1.56, 0.56, 2.25, (0, 1.20, -0.18)))
    wc.add_geom(glass, make_box(1.58, 0.42, 1.98, (0, 1.20, -0.18)))
    wc.add_geom(glass, make_box(1.48, 0.44, 0.08, (0, 1.18, 0.95), rot=(-0.42, 0, 0)))
    for sx in (-0.84, 0.84):
        for sz in (-1.28, 1.28):
            wc.add_geom(tire, make_cylinder(0.32, 0.32, 0.22, (sx, 0.32, sz), rot=(0, 0, math.pi / 2), segs=16))
            wc.add_geom(rim, make_cylinder(0.18, 0.18, 0.24, (sx, 0.32, sz), rot=(0, 0, math.pi / 2), segs=12))
    for sx in (-0.58, 0.58):
        wc.add_geom(head, make_box(0.30, 0.14, 0.06, (sx, 0.68, 2.04)))
        wc.add_geom(tail, make_box(0.30, 0.14, 0.06, (sx, 0.72, -2.04)))
    wc.write(os.path.join(VEH, "car_sedan.glb"))


def main():
    print("Generating GLB props, furniture, vegetation, and vehicles...")
    gen_school_desk()
    gen_school_chair()
    gen_teacher_desk()
    gen_backpack()
    gen_books_stack()
    gen_waste_bin_pair()
    gen_cabinet_school()
    gen_podium()
    gen_speaker_stand()
    gen_bed_single()
    gen_wardrobe()
    gen_sofa_3seat()
    gen_dining_table()
    gen_fridge()
    gen_alarm_clock()
    gen_desk_lamp()
    gen_cafeteria_table()
    gen_food_tray()
    gen_topiary_pot()
    gen_street_lamp()
    gen_trees_and_hedge()
    gen_vehicles()
    print("Done generating props, vegetation, and vehicles.")


if __name__ == "__main__":
    main()
