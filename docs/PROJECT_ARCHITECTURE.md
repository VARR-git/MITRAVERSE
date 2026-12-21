# Arsitektur Proyek — MITRA: A Day in My Life

## Mesin & Konfigurasi
- **Engine:** Godot Engine 4.8-stable (Mono)
- **Bahasa Gameplay:** GDScript (typed GDScript)
- **Fisika 3D:** Jolt Physics
- **Renderer:** GL Compatibility (dioptimalkan untuk laptop siswa 1080p)
- **Pipeline Aset:** Procedural GLTF 2.0 (`.glb`) dengan Skeleton3D, skinning weights, dan animasi + tekstur PBR prosedural (PIL/NumPy) + perakitan scene modular Godot.

## Sistem Autoload (Singletons)
1. `GameState` (`res://scripts/core/game_state.gd`): Menyimpan status progres harian, pengaturan grafis/audio/sensitivitas, status jeda, dan statistik kehadiran.
2. `GameTimeManager` (`res://scripts/time/game_time_manager.gd`): Jam internal 24-jam deterministik (mulai 05:00 = 300 menit), akselerasi waktu (default 1 detik nyata = 1 menit game), pause/resume, skip waktu, sinyal perubahan waktu.
3. `QuestManager` (`res://scripts/quests/quest_manager.gd`): Mengelola 12 quest harian (`Q001`–`Q012`) dari resource `.tres`/definisi data terpisah dengan status `Locked`, `Available`, `Active`, `Completed`, `Missed`.
4. `DailyScheduleManager` (`res://scripts/scheduling/daily_schedule_manager.gd`): Menjalankan peristiwa jadwal harian secara tepat sekali (anti-duplikat), memicu transisi quest, bel sekolah, dan perilaku NPC.
5. `AudioManager` (`res://scripts/core/audio_manager.gd`): Sintesis audio prosedural offline (bel sekolah, suara UI, notifikasi quest, langkah kaki, ambience pagi) tanpa ketergantungan eksternal.

## Sistem Scene Modular
- `scenes/main/main_menu.tscn`: Layar utama Bahasa Indonesia dengan pratinjau dunia 3D sekolah secara langsung.
- `scenes/main/game_world.tscn`: Scene dunia utama yang mengintegrasikan rumah pemain, lingkungan perumahan, jalan raya & trotoar, kampus SMK Mitra Industri MM2100, NavigationRegion3D, pencahayaan TimeOfDay, Player, NPC Manager, dan HUD/UI.
- `scenes/characters/`: Prefab `player.tscn` dan `npc_character.tscn` berbasis GLB ber-skeleton.
- `scenes/buildings/`: Rumah pemain, rumah warga, warung, gedung sekolah (utama, kelas, utara, kantin, pos satpam, gerbang).
- `scenes/interiors/`: Interior kamar tidur, ruang tamu, dapur/makan, kamar mandi, ruang kelas X-1, ruang serbaguna/praktik, kantin, resepsionis/TU.
- `scenes/interactables/`: Titik interaksi modular (`InteractableArea`) dengan prompt `E — ...`.
- `scenes/ui/`: HUD, panel jadwal (`Tab`), menu pause (`Esc`), menu pengaturan, laporan harian, dan alat debug developer.

## Komunikasi Antar Sistem
Semua sistem berkomunikasi melalui **Godot Signals** agar terlepas (decoupled), mudah diuji, dan siap diperluas ke Phase 2 (mini-game edukatif).
