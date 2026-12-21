# Asset Manifest — MITRA: A Day in My Life (Phase 1)

Semua aset dihasilkan secara prosedural/offline tanpa mengunduh aset berhak cipta dari pihak ketiga.

## 1. Karakter 3D Rigged & Animated (`.glb`, 20 tulang Skeleton3D, 14 animasi)
| File | Peran | Ukuran | Status |
|---|---|---|---|
| `assets/characters/player/player_student.glb` | Karakter Pemain (Siswa SMK) | ~287 KB | Terverifikasi di Godot 4.8 |
| `assets/characters/students/student_male_a.glb` | Variasi Siswa Laki-laki A | ~287 KB | Terverifikasi |
| `assets/characters/students/student_male_b.glb` | Variasi Siswa Laki-laki B | ~291 KB | Terverifikasi |
| `assets/characters/students/student_female_a.glb` | Variasi Siswi Berhijab A | ~294 KB | Terverifikasi |
| `assets/characters/students/student_female_b.glb` | Variasi Siswi Kuncir B | ~305 KB | Terverifikasi |
| `assets/characters/teachers/teacher_male.glb` | Guru Laki-laki (PDH Khaki, Kacamata) | ~274 KB | Terverifikasi |
| `assets/characters/teachers/teacher_female.glb` | Guru Perempuan (Blazer Biru, Hijab) | ~276 KB | Terverifikasi |
| `assets/characters/staff/staff_security.glb` | Petugas Satpam (Topi & Seragam) | ~270 KB | Terverifikasi |
| `assets/characters/staff/staff_cafeteria.glb` | Petugas Kantin (Celemek Hijau) | ~256 KB | Terverifikasi |
| `assets/characters/staff/staff_general.glb` | Staf Umum Sekolah | ~264 KB | Terverifikasi |

Daftar 14 animasi bersama pada seluruh karakter:
`idle`, `walk`, `jog`, `run`, `turn_left`, `turn_right`, `jump`, `land`, `sit`, `stand_up`, `interact`, `greet`, `assembly_stand`, `backpack_adjust`.

## 2. Furnitur, Properti, Vegetasi & Kendaraan (`.glb` — 25 file)
- **Sekolah & Kelas:** `school_desk.glb`, `school_chair.glb`, `teacher_desk.glb`, `backpack.glb`, `books_stack.glb`, `waste_bin_pair.glb`, `cabinet_school.glb`, `podium.glb`, `speaker_stand.glb`, `pot_plant_topiary.glb`
- **Rumah:** `bed_single.glb`, `wardrobe.glb`, `sofa_3seat.glb`, `dining_table.glb`, `fridge.glb`, `alarm_clock.glb`, `desk_lamp.glb`
- **Kantin:** `cafeteria_table.glb`, `food_tray_meal.glb`
- **Lingkungan & Jalan:** `street_lamp.glb`
- **Vegetasi:** `tree_shade.glb`, `bush_hedge.glb`
- **Kendaraan (Statis):** `motorcycle_parked.glb`, `bicycle.glb`, `car_sedan.glb`

## 3. Tekstur PBR & Signage (`.png` — 30 file di `assets/textures/`)
Dihasilkan oleh `tools/generate_textures.py` (NumPy + Pillow):
- Lingkungan: `paving_block_albedo.png`, `paving_block_normal.png`, `courtyard_markings.png`, `blue_curtain_wall.png`, `blue_curtain_wall_rough.png`, `corridor_tile_albedo.png`, `blue_corrugated_roof.png`, `blue_corrugated_roof_normal.png`, `silver_corrugated_roof.png`, `asphalt_road.png`, `grass_albedo.png`, `roof_terracotta.png`, `wood_warm.png`, `wall_plaster_cream.png`, `wall_plaster_grey.png`, `wall_plaster_concrete.png`, `bathroom_tile.png`
- Signage & Edukasi: `sign_smk_mitra.png`, `bunting_merah_putih.png`, `sign_4_responsibilities.png`, `sign_kantin.png`, `sign_kelas.png`, `sign_pos_satpam.png`, `warung_sign.png`, `sign_menu_kantin.png`, `whiteboard_tex.png`, `poster_5s.png`, `poster_k3.png`, `flag_merah_putih.png`, `clock_face.png`

## 4. Audio Prosedural Offline (`.wav` — 9 file di `assets/audio/`)
Dihasilkan oleh `tools/generate_audio.py`:
`school_bell.wav`, `assembly_chime.wav`, `quest_complete.wav`, `quest_missed.wav`, `ui_click.wav`, `footstep_concrete.wav`, `footstep_grass.wav`, `morning_birds.wav`, `school_ambience.wav`

## 5. Scene Utama Godot (`.tscn`)
- `scenes/main/main_menu.tscn`
- `scenes/main/game_world.tscn` (dengan `NavigationMesh` ter-bake)
- `scenes/characters/player.tscn`
- `scenes/characters/npc_character.tscn`

## 6. Referensi Visual Pengguna
7 foto referensi **SMK Mitra Industri MM2100** yang diunggah pengguna menjadi acuan desain arsitektur U-shape, koridor pilar merah & pagar biru, fasad kaca biru, sirip kuning vertikal, kanopi lobi krem dengan rumbai merah-putih, dan pola lapangan apel.
