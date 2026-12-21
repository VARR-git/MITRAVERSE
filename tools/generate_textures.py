"""Procedural PBR texture & signage generator for MITRA: A Day in My Life.
Inspired by SMK Mitra Industri MM2100 reference photographs.
Uses NumPy + Pillow (no external network assets).
"""
import os
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets", "textures")
os.makedirs(OUT_DIR, exist_ok=True)


def get_font(size: int, bold: bool = True):
    candidates = [
        "C:/Windows/Fonts/arialbd.ttf" if bold else "C:/Windows/Fonts/arial.ttf",
        "C:/Windows/Fonts/segoeuib.ttf" if bold else "C:/Windows/Fonts/segoeui.ttf",
        "C:/Windows/Fonts/calibrib.ttf" if bold else "C:/Windows/Fonts/calibri.ttf",
    ]
    for path in candidates:
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def save(img: Image.Image, name: str):
    path = os.path.join(OUT_DIR, name)
    img.save(path)
    print(f"  [TEX] {name} ({img.size[0]}x{img.size[1]})")


def height_to_normal(height: np.ndarray, strength: float = 2.5) -> Image.Image:
    h = height.astype(np.float32)
    dx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * strength
    dy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * strength
    nz = np.ones_like(h)
    norm = np.sqrt(dx * dx + dy * dy + nz * nz) + 1e-6
    r = np.clip((-dx / norm) * 0.5 + 0.5, 0, 1)
    g = np.clip((dy / norm) * 0.5 + 0.5, 0, 1)
    b = np.clip((nz / norm) * 0.5 + 0.5, 0, 1)
    rgb = np.stack([r, g, b], axis=-1)
    return Image.fromarray((rgb * 255).astype(np.uint8), "RGB")


def gen_paving_block():
    """Interlocking concrete paving blocks matching SMK Mitra Industri courtyard."""
    W = 512
    rng = np.random.default_rng(42)
    base = np.full((W, W, 3), [132, 130, 126], dtype=np.float32)
    height = np.ones((W, W), dtype=np.float32)

    bw, bh = 64, 32
    grout = 3
    for row in range(W // bh):
        offset = (bw // 2) if (row % 2 == 1) else 0
        for col in range(-1, W // bw + 2):
            x0 = col * bw + offset
            y0 = row * bh
            x1 = x0 + bw - grout
            y1 = y0 + bh - grout
            tone = rng.uniform(-11, 11)
            warm = rng.uniform(-4, 4)
            color = np.clip([134 + tone + warm, 130 + tone, 124 + tone - warm], 0, 255)
            # wrap safely
            ys = np.arange(max(0, y0), min(W, y1))
            xs = np.arange(max(0, x0), min(W, x1))
            if len(ys) and len(xs):
                base[np.ix_(ys, xs)] = color
                height[np.ix_(ys, xs)] = 1.0
            # grout lines
            for gy in range(max(0, y1), min(W, y0 + bh)):
                for gx in range(max(0, x0), min(W, x0 + bw)):
                    base[gy, gx] = [78, 76, 72]
                    height[gy, gx] = 0.3
            for gy in range(max(0, y0), min(W, y0 + bh)):
                for gx in range(max(0, x1), min(W, x0 + bw)):
                    base[gy, gx] = [78, 76, 72]
                    height[gy, gx] = 0.3

    noise = rng.normal(0, 6.0, (W, W, 1))
    base = np.clip(base + noise, 0, 255).astype(np.uint8)
    save(Image.fromarray(base, "RGB"), "paving_block_albedo.png")
    save(height_to_normal(height, 3.0), "paving_block_normal.png")


def gen_courtyard_markings():
    """Full-courtyard top-down albedo matching aerial reference photos:
    Interlocking grey paving blocks, bright green perimeter strip, two iconic
    yellow circles with light-blue centers, white figure-8 arcs, and red markings.
    """
    W, H = 1024, 1536  # maps X (-14..+12 => 26m) x Z (-36..+4 => 40m)
    rng = np.random.default_rng(101)
    # Tile smaller paving texture
    tile_src = Image.open(os.path.join(OUT_DIR, "paving_block_albedo.png")).resize((128, 128))
    canvas = Image.new("RGB", (W, H))
    for y in range(0, H, 128):
        for x in range(0, W, 128):
            canvas.paste(tile_src, (x, y))
    # Subtle warm weathered shift
    arr = np.array(canvas, dtype=np.float32)
    arr = np.clip(arr * np.array([1.02, 0.99, 0.95]), 0, 255)
    canvas = Image.fromarray(arr.astype(np.uint8), "RGB")
    draw = ImageDraw.Draw(canvas, "RGBA")

    # Green painted border strip (very prominent in photos 2, 4, 7)
    b = 34
    draw.rectangle([18, 18, W - 18, H - 18], outline=(62, 138, 66, 215), width=b)

    # Subtle white formation grid lines
    for i in range(1, 5):
        y = 140 + i * 240
        draw.line([(90, y), (W - 90, y)], fill=(235, 235, 230, 80), width=4)

    # Two iconic yellow circles with light-blue centers + white curved border
    # Positioned slightly toward center-east just like photos 4, 6, 7
    cx = int(W * 0.56)
    c1y = int(H * 0.42)
    c2y = int(H * 0.62)
    r_outer = 112
    r_mid = 100
    r_inner = 48

    # White curved loop around both circles
    draw.ellipse([cx - r_outer - 28, c1y - r_outer - 24, cx + r_outer + 28, c1y + r_outer + 24],
                 outline=(240, 240, 236, 210), width=10)
    draw.ellipse([cx - r_outer - 28, c2y - r_outer - 24, cx + r_outer + 28, c2y + r_outer + 24],
                 outline=(240, 240, 236, 210), width=10)
    # Yellow circles
    for cy in (c1y, c2y):
        draw.ellipse([cx - r_mid, cy - r_mid, cx + r_mid, cy + r_mid], fill=(224, 186, 62, 225))
        draw.ellipse([cx - r_inner, cy - r_inner, cx + r_inner, cy + r_inner], fill=(122, 168, 194, 225))
        draw.ellipse([cx - r_inner, cy - r_inner, cx + r_inner, cy + r_inner], outline=(240, 240, 236, 190), width=5)

    # Light-blue runway stripe along the west edge near flagpole (photo 4)
    draw.rectangle([108, 100, 148, H - 100], fill=(116, 174, 206, 210))
    draw.line([(128, 100), (128, H - 100)], fill=(242, 244, 245, 220), width=4)

    # Red rectangular discipline/assembly box markings (photo 4 & 6)
    draw.rectangle([230, 1180, 420, 1290], fill=(182, 68, 62, 195), outline=(242, 242, 240, 220), width=5)
    draw.rectangle([500, 1180, 690, 1290], fill=(64, 134, 72, 195), outline=(242, 242, 240, 220), width=5)

    # Flagpole square pad on west side
    draw.rectangle([170, 560, 290, 680], fill=(162, 162, 158, 235), outline=(236, 236, 234, 230), width=5)

    # Subtle white dashed assembly lines across main formation zone
    for row in range(6):
        ry = 220 + row * 110
        draw.line([(210, ry), (W - 210, ry)], fill=(242, 242, 238, 150), width=4)

    # Add realistic slight wear noise
    arr = np.array(canvas, dtype=np.float32)
    wear = rng.normal(0, 4.0, (H, W, 1))
    arr = np.clip(arr + wear, 0, 255).astype(np.uint8)
    save(Image.fromarray(arr, "RGB"), "courtyard_markings.png")


def gen_blue_curtain_wall():
    """Modern reflective blue glass facade with dark-blue mullions (photos 3, 4, 6)."""
    W, H = 512, 512
    img = Image.new("RGB", (W, H), (56, 112, 158))
    rough = Image.new("L", (W, H), 34)
    draw = ImageDraw.Draw(img)
    rdraw = ImageDraw.Draw(rough)
    rng = np.random.default_rng(7)

    cols, rows = 4, 4
    cw, rh = W // cols, H // rows
    for r in range(rows):
        for c in range(cols):
            x0, y0 = c * cw, r * rh
            # Vertical gradient reflecting sky -> horizon inside each pane
            tint = int(rng.integers(-12, 14))
            for py in range(rh):
                t = py / float(rh)
                cr = int(np.clip(48 + 42 * (1 - t) + tint, 20, 220))
                cg = int(np.clip(104 + 54 * (1 - t) + tint, 50, 230))
                cb = int(np.clip(148 + 46 * (1 - t) + tint, 80, 245))
                draw.line([(x0, y0 + py), (x0 + cw, y0 + py)], fill=(cr, cg, cb))
            # Subtle interior window band (blinds/desk silhouette)
            if r < rows - 1:
                draw.rectangle([x0 + 8, y0 + int(rh * 0.56), x0 + cw - 8, y0 + rh - 8],
                               fill=(42 + tint // 2, 82 + tint // 2, 118 + tint // 2))
            # Diagonal soft sky gleam
            draw.polygon([(x0 + 6, y0 + 6), (x0 + int(cw * 0.45), y0 + 6),
                          (x0 + 6, y0 + int(rh * 0.55))], fill=(120, 178, 212))
            # Dark-blue aluminum mullions
            draw.rectangle([x0, y0, x0 + cw - 1, y0 + rh - 1], outline=(24, 52, 102), width=6)
            rdraw.rectangle([x0, y0, x0 + cw - 1, y0 + rh - 1], outline=120, width=6)

    # Strong vertical structural pier lines
    for c in range(0, W + 1, cw * 2):
        draw.rectangle([max(0, c - 6), 0, min(W - 1, c + 6), H], fill=(22, 46, 94))
        rdraw.rectangle([max(0, c - 6), 0, min(W - 1, c + 6), H], fill=135)

    save(img, "blue_curtain_wall.png")
    save(rough, "blue_curtain_wall_rough.png")


def gen_corridor_tile():
    """Glossy light-cream ceramic floor tiles (photo 1)."""
    W = 512
    rng = np.random.default_rng(11)
    img = np.full((W, W, 3), [224, 219, 211], dtype=np.float32)
    step = 128
    for r in range(4):
        for c in range(4):
            t = rng.uniform(-5, 5)
            img[r * step:(r + 1) * step, c * step:(c + 1) * step] = np.clip([226 + t, 221 + t, 212 + t], 0, 255)
    for i in range(0, W, step):
        img[i:i + 3, :] = [156, 150, 142]
        img[:, i:i + 3] = [156, 150, 142]
    noise = rng.normal(0, 1.5, (W, W, 1))
    save(Image.fromarray(np.clip(img + noise, 0, 255).astype(np.uint8), "RGB"), "corridor_tile_albedo.png")


def gen_corrugated_roof(name: str, base_rgb):
    W = 256
    y, x = np.mgrid[0:W, 0:W]
    wave = 0.5 + 0.5 * np.sin(x * 2 * np.pi / 16.0)
    rgb = np.zeros((W, W, 3), dtype=np.float32)
    for ch in range(3):
        rgb[:, :, ch] = base_rgb[ch] * (0.82 + 0.28 * wave)
    # Horizontal seam lines
    rgb[126:129, :, :] *= 0.72
    save(Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB"), name)
    if name == "blue_corrugated_roof.png":
        save(height_to_normal(wave, 3.2), "blue_corrugated_roof_normal.png")


def gen_asphalt():
    W = 512
    rng = np.random.default_rng(19)
    base = np.full((W, W, 3), [66, 68, 72], dtype=np.float32)
    grain = rng.normal(0, 11.0, (W, W, 1))
    # slight mottling
    low = Image.fromarray(np.clip(rng.uniform(0, 255, (32, 32)), 0, 255).astype(np.uint8)).resize((W, W), Image.BICUBIC)
    mottle = (np.array(low, dtype=np.float32)[:, :, None] - 128) * 0.14
    arr = np.clip(base + grain + mottle, 0, 255).astype(np.uint8)
    save(Image.fromarray(arr, "RGB"), "asphalt_road.png")


def gen_grass():
    W = 512
    rng = np.random.default_rng(23)
    base = np.full((W, W, 3), [82, 126, 62], dtype=np.float32)
    low = Image.fromarray(rng.uniform(0, 255, (24, 24)).astype(np.uint8)).resize((W, W), Image.BICUBIC)
    m = (np.array(low, dtype=np.float32)[:, :, None] - 128) / 128.0
    base[:, :, 0] += m[:, :, 0] * 14
    base[:, :, 1] += m[:, :, 0] * 22
    base[:, :, 2] += m[:, :, 0] * 8
    speck = rng.normal(0, 8.0, (W, W, 1))
    save(Image.fromarray(np.clip(base + speck, 0, 255).astype(np.uint8), "RGB"), "grass_albedo.png")


def gen_terracotta_roof():
    W = 256
    img = np.zeros((W, W, 3), dtype=np.float32)
    rng = np.random.default_rng(33)
    tw, th = 32, 32
    for r in range(W // th):
        for c in range(W // tw):
            t = rng.uniform(-14, 14)
            y0, x0 = r * th, c * tw
            for py in range(th):
                shade = 0.78 + 0.30 * (py / th)
                for px in range(tw):
                    arch = 0.86 + 0.18 * math.sin(px * math.pi / tw)
                    img[y0 + py, x0 + px] = np.clip([
                        (166 + t) * shade * arch,
                        (76 + t * 0.5) * shade * arch,
                        (52 + t * 0.4) * shade * arch
                    ], 0, 255)
            img[y0:y0 + 2, x0:x0 + tw] *= 0.6
    save(Image.fromarray(img.astype(np.uint8), "RGB"), "roof_terracotta.png")


def gen_wood():
    W = 256
    rng = np.random.default_rng(51)
    y, x = np.mgrid[0:W, 0:W]
    rings = np.sin(y * 0.22 + np.sin(x * 0.04) * 3.0) * 0.5 + 0.5
    fine = rng.normal(0, 4.0, (W, W))
    rgb = np.zeros((W, W, 3), dtype=np.float32)
    rgb[:, :, 0] = 158 + rings * 34 + fine
    rgb[:, :, 1] = 112 + rings * 28 + fine
    rgb[:, :, 2] = 74 + rings * 20 + fine
    save(Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB"), "wood_warm.png")


def gen_plaster(name: str, base_rgb):
    W = 256
    rng = np.random.default_rng(hash(name) % 1000)
    base = np.full((W, W, 3), base_rgb, dtype=np.float32)
    noise = rng.normal(0, 3.2, (W, W, 1))
    save(Image.fromarray(np.clip(base + noise, 0, 255).astype(np.uint8), "RGB"), name)


def gen_bathroom_tile():
    W = 256
    img = np.full((W, W, 3), [220, 232, 238], dtype=np.uint8)
    for i in range(0, W, 64):
        img[i:i + 3, :] = [165, 182, 192]
        img[:, i:i + 3] = [165, 182, 192]
    save(Image.fromarray(img, "RGB"), "bathroom_tile.png")


def gen_smk_sign():
    """Iconic 'SMK Mitra Industri MM2100' raised facade signage."""
    W, H = 1024, 180
    img = Image.new("RGBA", (W, H), (22, 52, 110, 255))
    d = ImageDraw.Draw(img)
    # subtle border accent
    d.rectangle([0, H - 10, W, H], fill=(198, 42, 42, 255))
    f_main = get_font(76, bold=True)
    f_num = get_font(78, bold=True)
    d.text((34, 42), "SMK Mitra Industri", fill=(246, 248, 250, 255), font=f_main)
    # Stylized geometric MM mark (light blue)
    mx = 716
    d.polygon([(mx, 128), (mx + 22, 48), (mx + 44, 48), (mx + 24, 128)], fill=(54, 152, 224, 255))
    d.polygon([(mx + 34, 128), (mx + 56, 48), (mx + 78, 48), (mx + 56, 128)], fill=(42, 124, 196, 255))
    d.polygon([(mx + 68, 128), (mx + 90, 48), (mx + 108, 48), (mx + 88, 128)], fill=(54, 152, 224, 255))
    # 2100 in bold red
    d.text((832, 42), "2100", fill=(214, 44, 44, 255), font=f_num)
    save(img, "sign_smk_mitra.png")


def gen_bunting():
    """Red-and-white scalloped fabric bunting on main entrance canopy (photo 3)."""
    W, H = 1024, 200
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    count = 6
    sw = W / count
    for i in range(count):
        x0 = i * sw
        # Outer white scallop
        d.pieslice([x0 - 4, -H + 34, x0 + sw + 4, H - 10], 0, 180, fill=(240, 238, 232, 255))
        # Inner red scallop
        d.pieslice([x0 + 8, -H + 14, x0 + sw - 8, H - 44], 0, 180, fill=(196, 36, 36, 255))
        # Subtle fold lines
        cx = x0 + sw / 2
        for dx in (-0.3, -0.15, 0, 0.15, 0.3):
            d.line([(cx + dx * sw * 0.85, 8), (cx + dx * sw * 0.5, H - 52)],
                   fill=(145, 22, 22, 110), width=3)
    save(img, "bunting_merah_putih.png")


def gen_4_responsibilities_sign():
    """Courtyard informational board inspired by photos 4 & 6."""
    W, H = 800, 480
    img = Image.new("RGB", (W, H), (244, 246, 248))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, W - 1, H - 1], outline=(42, 62, 108), width=10)
    d.text((115, 28), "BUDAYA & TANGGUNG JAWAB SEKOLAH", fill=(28, 48, 96), font=get_font(30))
    d.text((195, 70), "SMK MITRA INDUSTRI MM2100", fill=(184, 42, 42), font=get_font(24))
    cols = [
        ((46, 134, 72), "DISIPLIN", "Hadir tepat waktu\nTaati tata tertib\nIkuti apel tertib"),
        ((38, 104, 174), "TANGGUNG\nJAWAB", "Siapkan tugas\nJaga fasilitas\nPeduli sekitar"),
        ((118, 66, 148), "INTEGRITAS", "Jujur & sopan\nHormati guru\nSaling bantu"),
        ((198, 56, 48), "KESELAMATAN", "Utamakan K3\nJaga kebersihan\nBudaya 5R"),
    ]
    cw = 172
    for i, (color, title, body) in enumerate(cols):
        x0 = 32 + i * 188
        d.rectangle([x0, 128, x0 + cw, 228], fill=color)
        d.multiline_text((x0 + 16, 146), title, fill=(250, 250, 250), font=get_font(22), spacing=4)
        d.rectangle([x0, 228, x0 + cw, 434], fill=(236, 240, 245), outline=color, width=3)
        d.multiline_text((x0 + 14, 258), body, fill=(44, 52, 64), font=get_font(20, False), spacing=16)
    save(img, "sign_4_responsibilities.png")


def gen_banner(name: str, title: str, subtitle: str, bg, accent, fg=(250, 250, 250)):
    W, H = 768, 192
    img = Image.new("RGB", (W, H), bg)
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, W, 16], fill=accent)
    d.rectangle([0, H - 16, W, H], fill=accent)
    d.text((38, 38), title, fill=fg, font=get_font(54))
    d.text((40, 114), subtitle, fill=(230, 236, 244), font=get_font(28, False))
    save(img, name)


def gen_menu_kantin():
    W, H = 512, 384
    img = Image.new("RGB", (W, H), (36, 52, 42))
    d = ImageDraw.Draw(img)
    d.rectangle([10, 10, W - 10, H - 10], outline=(218, 178, 72), width=6)
    d.text((112, 26), "MENU KANTIN MITRA", fill=(246, 214, 104), font=get_font(28))
    d.line([(36, 70), (W - 36, 70)], fill=(218, 178, 72), width=3)
    items = [
        ("Nasi Goreng Spesial", "Rp 12.000"),
        ("Mie Ayam Bakso", "Rp 10.000"),
        ("Soto Ayam Hangat", "Rp 11.000"),
        ("Gado-Gado Sayur", "Rp 10.000"),
        ("Pisang Goreng (2)", "Rp  4.000"),
        ("Es Teh Manis", "Rp  4.000"),
        ("Air Mineral", "Rp  3.000"),
    ]
    y = 92
    for name, price in items:
        d.text((42, y), name, fill=(242, 242, 236), font=get_font(22, False))
        d.text((340, y), price, fill=(246, 224, 128), font=get_font(22))
        y += 38
    save(img, "sign_menu_kantin.png")


def gen_whiteboard():
    W, H = 768, 384
    img = Image.new("RGB", (W, H), (242, 244, 242))
    d = ImageDraw.Draw(img)
    d.rectangle([6, 6, W - 6, H - 6], outline=(130, 138, 146), width=8)
    d.text((44, 34), "SELASA — JADWAL & BUDAYA SEKOLAH", fill=(28, 62, 136), font=get_font(30))
    d.line([(44, 80), (W - 44, 80)], fill=(42, 92, 178), width=4)
    lines = [
        "1. 06:45 Kumpul  |  06:50 - 08:00  Apel Pagi",
        "2. 08:00 - 10:15  Sesi Pembelajaran I",
        "3. 10:15 - 11:00  Istirahat I (Kantin & Kebersihan)",
        "4. 11:00 - 12:30  Sesi Pembelajaran II",
        "5. 12:30 - 13:15  Istirahat II",
        "6. 13:15 - 15:10  Sesi Pembelajaran III",
        "7. 15:10 Kumpul  |  15:15 - 16:00  Apel Sore",
    ]
    y = 104
    for ln in lines:
        d.text((52, y), ln, fill=(38, 44, 54), font=get_font(23, False))
        y += 36
    save(img, "whiteboard_tex.png")


def gen_poster_5s():
    W, H = 384, 512
    img = Image.new("RGB", (W, H), (246, 248, 250))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, W, 92], fill=(24, 68, 138))
    d.text((46, 24), "BUDAYA 5R SEKOLAH", fill=(255, 255, 255), font=get_font(28))
    items = [
        ("R1 — RINGKAS", (196, 48, 48), "Pisahkan yang perlu & tidak"),
        ("R2 — RAPI", (224, 154, 34), "Tempatkan barang teratur"),
        ("R3 — RESIK", (48, 146, 78), "Jaga kelas selalu bersih"),
        ("R4 — RAWAT", (42, 118, 186), "Pertahankan standar rapi"),
        ("R5 — RAJIN", (112, 66, 156), "Biasakan setiap hari"),
    ]
    y = 112
    for title, col, desc in items:
        d.rectangle([20, y, W - 20, y + 66], fill=col)
        d.text((34, y + 10), title, fill=(255, 255, 255), font=get_font(22))
        d.text((34, y + 38), desc, fill=(242, 246, 250), font=get_font(16, False))
        y += 78
    save(img, "poster_5s.png")


def gen_poster_k3():
    W, H = 384, 512
    img = Image.new("RGB", (W, H), (248, 248, 244))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, W, 92], fill=(42, 132, 72))
    d.text((54, 24), "KESELAMATAN K3", fill=(255, 255, 255), font=get_font(29))
    d.ellipse([122, 124, 262, 264], fill=(42, 132, 72))
    d.rectangle([176, 148, 208, 240], fill=(255, 255, 255))
    d.rectangle([146, 178, 238, 210], fill=(255, 255, 255))
    tips = [
        "• Berjalan tertib di koridor",
        "• Jaga kebersihan lantai",
        "• Gunakan fasilitas aman",
        "• Buang sampah sesuai jenis",
        "• Laporkan kondisi berbahaya",
    ]
    y = 296
    for t in tips:
        d.text((34, y), t, fill=(38, 48, 44), font=get_font(20, False))
        y += 38
    save(img, "poster_k3.png")


def gen_flag_and_clock():
    # Indonesian Flag
    flag = Image.new("RGB", (256, 170), (242, 242, 240))
    d = ImageDraw.Draw(flag)
    d.rectangle([0, 0, 256, 85], fill=(204, 34, 34))
    save(flag, "flag_merah_putih.png")

    # Clock face
    W = 256
    c = Image.new("RGB", (W, W), (246, 246, 242))
    d = ImageDraw.Draw(c)
    d.ellipse([8, 8, W - 8, W - 8], outline=(42, 52, 68), width=10)
    cx = cy = W // 2
    for i in range(12):
        a = i * math.pi / 6 - math.pi / 2
        x1, y1 = cx + math.cos(a) * 92, cy + math.sin(a) * 92
        x2, y2 = cx + math.cos(a) * 108, cy + math.sin(a) * 108
        d.line([(x1, y1), (x2, y2)], fill=(38, 44, 54), width=5 if i % 3 == 0 else 3)
    d.line([(cx, cy), (cx + 42, cy - 28)], fill=(28, 32, 38), width=7)
    d.line([(cx, cy), (cx, cy - 78)], fill=(28, 32, 38), width=5)
    d.ellipse([cx - 7, cy - 7, cx + 7, cy + 7], fill=(196, 42, 42))
    save(c, "clock_face.png")


def main():
    print("Generating procedural textures for MITRA: A Day in My Life...")
    gen_paving_block()
    gen_courtyard_markings()
    gen_blue_curtain_wall()
    gen_corridor_tile()
    gen_corrugated_roof("blue_corrugated_roof.png", (40, 120, 192))
    gen_corrugated_roof("silver_corrugated_roof.png", (166, 174, 182))
    gen_asphalt()
    gen_grass()
    gen_terracotta_roof()
    gen_wood()
    gen_plaster("wall_plaster_cream.png", (230, 224, 212))
    gen_plaster("wall_plaster_grey.png", (196, 200, 206))
    gen_plaster("wall_plaster_concrete.png", (212, 215, 220))
    gen_bathroom_tile()
    gen_smk_sign()
    gen_bunting()
    gen_4_responsibilities_sign()
    gen_banner("sign_kantin.png", "KANTIN MITRA", "Bersih • Sehat • Tertib • Nyaman", (28, 96, 152), (218, 174, 52))
    gen_banner("sign_kelas.png", "KELAS X-1", "Ruang Belajar Umum Lintas Jurusan", (26, 62, 122), (198, 42, 42))
    gen_banner("sign_pos_satpam.png", "POS SATPAM", "SMK Mitra Industri MM2100", (24, 48, 92), (224, 182, 54))
    gen_banner("warung_sign.png", "WARUNG BERKAH", "Sembako • Jajanan • Minuman Segar", (46, 122, 68), (224, 174, 54))
    gen_menu_kantin()
    gen_whiteboard()
    gen_poster_5s()
    gen_poster_k3()
    gen_flag_and_clock()
    print("Done generating textures.")


if __name__ == "__main__":
    main()
