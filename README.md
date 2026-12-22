<div align="center">

# MITRAVERSE

**Simulasi kehidupan sekolah 3D orang ketiga dalam Bahasa Indonesia.**  
Jalani satu hari sekolah sebagai siswa SMK: bersiap di rumah, tiba di gerbang sebelum pukul 06.45, mengikuti apel dan tiga sesi pembelajaran, menikmati dua istirahat, lalu pulang.

[![Godot](https://img.shields.io/badge/Godot-4.8%20Mono-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![Platform](https://img.shields.io/badge/Platform-Windows-0078D6?logo=windows&logoColor=white)](#menjalankan-proyek)
[![Bahasa](https://img.shields.io/badge/Bahasa-Indonesia-D52B1E)](#alur-harian)
[![Offline](https://img.shields.io/badge/Runtime-100%25%20Offline-2EA44F)](#fitur-utama)
[![Phase](https://img.shields.io/badge/Tahap-Phase%201.5-6F42C1)](#status-proyek)
[![Tests](https://img.shields.io/badge/Tests-97%20lulus-2EA44F)](#pengujian)

<img src="docs/screenshots/06-courtyard.png" alt="Lapangan apel dan gedung SMK Mitra Industri MM2100 di MITRAVERSE" width="88%">

<sub>Lapangan apel dan fasad sekolah pada pukul 06.45 — representasi fiktif yang terinspirasi SMK Mitra Industri MM2100.</sub>

</div>

## Tentang MITRAVERSE

**MITRAVERSE** adalah game simulasi edukatif bertema kehidupan sekolah di SMK. Pemain menjalani alur harian yang terstruktur, berinteraksi dengan lingkungan dan NPC, serta belajar disiplin waktu, tanggung jawab, dan budaya sekolah melalui 12 quest berbahasa Indonesia.

Proyek ini adalah kelanjutan Phase 1 yang telah diaudit, diperbaiki, dan dipoles pada Phase 1.5. Konsep, aset, renderer, karakter, dan identitas sekolah dipertahankan; fokus Phase 1.5 adalah stabilitas jadwal, navigasi NPC, pengalaman bermain, dan verifikasi.

> **Status singkat:** dapat dijalankan dari Godot 4.8 Mono. Belum ada build Windows siap distribusi. Lihat [Status proyek](#status-proyek) dan [Known issues](docs/KNOWN_ISSUES.md).

## Tangkapan Layar

<div align="center">

<img src="docs/screenshots/01-bedroom-hud.png" alt="Kamar tidur pemain dengan HUD misi dan prompt interaksi" width="49%">
<img src="docs/screenshots/07-morning-assembly.png" alt="Apel pagi di lapangan sekolah" width="49%">

<img src="docs/screenshots/08-classroom.png" alt="Ruang kelas X-1 saat sesi pembelajaran" width="49%">
<img src="docs/screenshots/10-cafeteria.png" alt="Kantin Mitra saat istirahat" width="49%">

<img src="docs/screenshots/14-daily-report.png" alt="Laporan harian sekolah di akhir hari" width="49%">

<sub>Diambil dari render GPU Godot 4.8 pada 640×360. Tangkapan layar menu tidak disertakan karena diambil sebelum rename menjadi MITRAVERSE.</sub>

</div>

## Fitur Utama

- **Satu hari sekolah yang utuh** — dari kamar tidur, jalan lingkungan, gerbang, lapangan apel, kelas, koridor, hingga Kantin Mitra dan rumah kembali.
- **Jadwal yang konsisten** — perubahan fase, bel sekolah, dan quest dipicu tepat di batas waktu, termasuk saat jam dipercepat.
- **12 quest dengan umpan balik** — Q001–Q012 berbahasa Indonesia; melewatkan tenggat memberi umpan balik konstruktif tanpa membuat hari mustahil diselesaikan.
- **NPC terjadwal** — siswa, guru, dan staf berpindah tujuan mengikuti fase hari dan tiba melalui navigasi fisik, bukan teleportasi.
- **Sayap kelas tiga lantai** — tangga di ujung utara sayap merah-biru menghubungkan lantai dasar ke lantai 2 dan 3. Empat ruang kelas tambahan (dua per lantai atas) memiliki tata letak interior seperti Kelas X-1 dan menampung 40 siswa tambahan; seluruh siswa mengikuti apel, istirahat, dan pulang melalui tangga serta jalur hijau.
- **Jalur hijau satu arah** — jalur pejalan kaki bergaris tepi kuning dan panah mengelilingi tepi lapangan; NPC mengikuti jalur ini menuju kelas, kantin, dan gerbang. Siswa membawa tas saat berangkat, menaruhnya di meja kelas, lalu mengambilnya sebelum pulang.
- **Lalu lintas jalan depan** — empat mobil melintas dua arah di jalan raya depan sekolah.
- **Gerakan 15 Menit - Matematika** — di Kelas X-1 selalu tersedia satu meja dan kursi kosong untuk pemain. Pada Sesi Pembelajaran I (08.00–10.15), interaksi di meja tersebut mengubah kamera ke sudut pandang orang pertama dan menampilkan lembar kerja 10 soal hitung dasar (penjumlahan, pengurangan, perkalian, pembagian). Setelah semua dijawab dan tombol **Selesai** ditekan, lembar menampilkan jumlah benar, salah, nilai, dan pembahasan, lalu jam melompat ke Istirahat Pertama (10.15).
- **Interaksi dan kehadiran berbasis aksi** - persiapan, istirahat, dan apel pagi/sore diperoleh melalui interaksi atau kehadiran nyata di zona terkait. Saat peserta berkumpul (06.45 dan 15.15), lagu Mars SMK Bisa SMK Hebat diputar dan berhenti setelah pemain berinteraksi apel. Siswa yang sudah tiba di lapangan berbaris sambil jalan di tempat hingga pemain berinteraksi apel. Barisan apel menyisakan satu tempat kosong untuk pemain, dan interaksi apel berada di dalam barisan tersebut. Setelah interaksi apel pagi, tampil sinematik sudut pandang drone dan siswa yang memperlihatkan pembina apel beramanat di mimbar, lalu jam langsung melompat ke Sesi Pembelajaran I pukul 08.00.
- **Antarmuka lengkap** — menu utama, HUD dengan penanda tujuan dan tenggat, jadwal harian, menu jeda, pengaturan, notifikasi, dan laporan harian.
- **Langit berawan** — awan prosedural bergerak perlahan dan warnanya mengikuti waktu dalam game, dari fajar hingga sore, tanpa aset atau koneksi eksternal.
- **Batas peta tak terlihat** — tembok collision di keempat ujung peta menahan pemain di dalam area bermain.
- **100% offline** — seluruh konten, tekstur, model, dan audio dimuat dari proyek; tidak ada API LLM, chatbot, atau layanan eksternal saat runtime.
- **Aset prosedural** — karakter, furnitur, tekstur, dan suara dihasilkan oleh skrip di `tools/` tanpa aset berhak cipta pihak ketiga.

## Alur Harian

| Waktu | Kegiatan | Quest |
|---|---|---|
| 05.00 | Mulai di kamar tidur rumah | Q001 — Persiapan sebelum berangkat |
| Sebelum 06.45 | Tiba di area gerbang sekolah | Q002 — Tiba di sekolah sebelum 06.45 |
| 06.45–06.50 | Persiapan apel pagi di lapangan | Q003 — Bersiap apel pagi |
| 06.50–08.00 | Apel pagi berlangsung | Q004 — Mengikuti apel pagi |
| 08.00–10.15 | Sesi pembelajaran I — Gerakan 15 Menit - Matematika di meja kosong Kelas X-1 | Q005 — Kegiatan pembelajaran sesi pertama |
| 10.15–11.00 | Istirahat pertama | Q006 — Istirahat pertama |
| 11.00–12.30 | Sesi pembelajaran II | Q007 — Kegiatan pembelajaran sesi kedua |
| 12.30–13.15 | Istirahat kedua | Q008 — Istirahat kedua |
| 13.15–15.15 | Sesi pembelajaran III | Q009 — Kegiatan pembelajaran sesi ketiga |
| Mulai 15.15 | Kumpul apel sore dari kelas ke lapangan | Q010 — Bersiap apel sore |
| Hingga 16.00 | Persiapan dan kegiatan apel sore di lapangan | Q011 — Menyelesaikan apel sore |
| Mulai 16.00 | Pulang kembali ke rumah | Q012 — Pulang ke rumah |

**Catatan apel sore:** pukul 15.15 adalah awal persiapan, bukan jam mulai resmi apel sore. Jam mulai apel sore sengaja tidak ditetapkan dan dapat dikonfigurasi melalui `DailyScheduleManager.afternoon_assembly_start_minutes` dengan nilai opsional yang ketat di antara 15.15 dan 16.00.

## Kontrol

| Tombol | Aksi |
|---|---|
| `W` `A` `S` `D` | Bergerak relatif terhadap kamera |
| Mouse | Memutar kamera |
| `Shift` | Berlari |
| `Space` | Melompat |
| `E` | Berinteraksi dengan objek atau NPC |
| `Tab` | Membuka jadwal harian dan daftar quest |
| `Esc` | Menu jeda |
| `F12` | Panel alat uji developer (hanya build debug/editor; nonaktif di build rilis) |

## Menjalankan Proyek

### Prasyarat

- **Godot 4.8 Mono (.NET)** beserta .NET SDK — proyek memakai fitur C# dan addon editor Godot-MCP.
- **Windows** — target platform proyek (renderer GL Compatibility, fisika Jolt Physics, driver D3D12).
- Tidak perlu koneksi internet untuk bermain. Addon Godot-MCP hanya perkakas editor dan tidak dibutuhkan saat game berjalan.

### Lewat Godot Editor

1. Buka Godot 4.8 Mono.
2. Pilih **Import**, arahkan ke `project.godot` di folder proyek, lalu impor.
3. Tekan **F5** untuk menjalankan game dari `scenes/main/main_menu.tscn`.

### Lewat Terminal

Ganti `$godot` dengan path executable Godot 4.8 Mono milikmu:

```powershell
# Impor pertama kali (termasuk aset dan skrip)
& $godot --headless --editor --import --path .

# Jalankan game
& $godot --path .
```

### Regenerasi Aset (Opsional)

Aset sudah tersedia di repositori. Skrip di `tools/` hanya diperlukan jika ingin menghasilkan ulang aset secara prosedural.

```powershell
python tools/generate_textures.py
python tools/generate_audio.py
python tools/generate_characters.py
python tools/generate_props_and_vehicles.py
```

Walkway model has its own generator: `godot --headless --path . --script res://tools/build_walkway_model.gd` rebuilds `scenes/world/campus_walkway.tscn` (editable green slabs, yellow edges, arrows; materials in `assets/materials/walkway_*.tres`). Editing the scene directly in Godot's 3D workspace is preferred.

> **Perhatian:** generator menimpa berkas aset yang dituju. `tools/build_world.gd` merakit ulang seluruh `scenes/main/game_world.tscn`; jangan jalankan di atas perubahan scene manual. Setelah mengubah geometri yang dapat dilalui, bake ulang navigasi dari collider statis.

## Pengujian

```powershell
& $godot --headless --fixed-fps 60 res://tests/run_tests.tscn -- --verify-navigation
```

Hasil terakhir yang tercatat di [TEST_REPORT.md](docs/TEST_REPORT.md):

- **97 lulus, 0 gagal**, exit 0 (masih ada peringatan kebocoran resource saat keluar dari mode headless yang sudah tercatat di known issues).
- Mencakup dua kemungkinan akhir hari, ketepatan waktu gerbang (06.44 dan tepat 06.45), collision gerbang dan tiang, lompat/mendarat, jeda jam, kehadiran apel pagi dan sore, kedua istirahat, serta restart hari.
- Pemeriksaan tambahan memastikan interaksi apel pagi tetap mencatat kehadiran dan berakhir di Sesi Pembelajaran I pukul 08.00 meski pemain masuk kembali ke lapangan setelah 06.50, siswa berjalan di tempat setelah tiba di lapangan hingga interaksi apel, sinematik drone/sudut pandang siswa menampilkan pembina apel di mimbar lalu melompat ke Sesi Pembelajaran I, lagu Mars SMK Bisa SMK Hebat mulai diputar saat kumpul apel pagi (06.45) dan sore (15.15) lalu berhenti setelah interaksi apel, barisan menyediakan slot kosong ke-17 untuk pemain dengan titik interaksi di dalam barisan, lembar kerja matematika Kelas X-1 (meja kosong, kamera orang pertama, 10 soal, tombol Selesai, koreksi nilai, lompatan jam ke 10.15), langit memakai shader awan yang mengikuti waktu, keempat tembok batas peta menahan pemain yang berlari ke arah luar, jalur hijau dan rute NPC di atasnya, tas siswa jatuh-di-meja/diambil-kembali, dan lalu lintas dua arah jalan depan.
- Verifikasi rute opsional memastikan seluruh **62 agen siswa/guru terjadwal** (56 siswa + 6 guru) tiba di tujuan pada sembilan fase hari, termasuk siswa lantai 2 dan 3 yang naik-turun tangga.
- Probe terpisah memuat **98 resource, 0 gagal**.

Pengujian otomatis bukan pengganti playthrough manual. Daftar area yang belum diverifikasi ada di [Known issues](docs/KNOWN_ISSUES.md).

## Struktur Proyek

```text
.
├── project.godot                  # Konfigurasi proyek, input, autoload, fisika, renderer
├── scenes/
│   ├── main/main_menu.tscn        # Scene utama: menu Bahasa Indonesia
│   ├── main/game_world.tscn       # Dunia, collider, NavigationRegion3D, zona, NPC, HUD
│   └── characters/                # Scene pemain dan NPC
├── scripts/
│   ├── core/                      # GameState, GameWorldController, AudioManager, traversal
│   ├── time/                      # Jam game (05.00, 1 menit game = 1 detik default)
│   ├── scheduling/                # Fase harian, transisi quest, bel sekolah
│   ├── quests/                    # Definisi dan status Q001–Q012
│   ├── npc/                       # Manajer dan controller NPC
│   ├── player/                    # Controller pemain dan kamera
│   ├── environment/               # Pencahayaan dan waktu dalam game
│   ├── interaction/               # Area interaksi
│   └── ui/                        # Menu, HUD, jadwal, pengaturan, laporan
├── assets/                        # Karakter, furnitur, tekstur, audio, material
├── shaders/                       # Shader proyek
├── tests/                         # Suite verifikasi Phase 1/1.5
├── tools/                         # Generator aset dan perakit dunia
└── docs/                          # Desain, arsitektur, audit, laporan, handover
```

Penjelasan lengkap ada di [PROJECT_ARCHITECTURE.md](docs/PROJECT_ARCHITECTURE.md).

## Status Proyek

- **Phase 1** — selesai: dunia, sistem hari, quest, NPC, UI, dan aset prosedural.
- **Phase 1.5** — selesai: audit, perbaikan jadwal/quest/absensi, navigasi NPC, polesan UI/visual/audio, pengujian regresi, dan pengukuran performa terbatas.
- **Phase 2** — belum dimulai; belum ada aktivitas pembelajaran atau mini-game baru.

Belum selesai atau belum terverifikasi:

- Playthrough manual penuh dengan input nyata dan pemeriksaan kamera/traversal.
- Build Windows terpaket (tidak ada export preset atau export template yang terpasang saat verifikasi).
- Uji mendengarkan audio pada speaker/headphone, uji peluncuran tanpa jaringan, dan peninjauan deformasi animasi menyeluruh.
- Pada kecepatan jam default, jeda 06.45–06.50 hanya sekitar lima detik nyata sehingga sebagian NPC masih bergerak ke barisan setelah bel berbunyi. Perilaku ini dicatat, bukan dihapus diam-diam.
- Izin redistribusi maskot/logo sekolah dan materi referensi.

Rincian lengkap ada di [KNOWN_ISSUES.md](docs/KNOWN_ISSUES.md).

## Dokumentasi

| Dokumen | Isi |
|---|---|
| [GAME_DESIGN.md](docs/GAME_DESIGN.md) | Konsep, tujuan edukasi, alur harian, kontrol, prinsip visual |
| [PROJECT_ARCHITECTURE.md](docs/PROJECT_ARCHITECTURE.md) | Titik masuk, tanggung jawab skrip, alur sistem |
| [TEST_REPORT.md](docs/TEST_REPORT.md) | Perintah reproduksi dan cakupan hasil pengujian |
| [OPTIMIZATION_REPORT.md](docs/OPTIMIZATION_REPORT.md) | Kondisi A/B, hasil frame time dan fisika, metrik yang belum diukur |
| [PHASE_1_AUDIT.md](docs/PHASE_1_AUDIT.md) | Temuan audit Phase 1, tingkat keparahan, perbaikan, verifikasi |
| [PHASE_1_5_PROGRESS.md](docs/PHASE_1_5_PROGRESS.md) | Ringkasan pekerjaan Phase 1.5 |
| [PHASE_2_HANDOVER.md](docs/PHASE_2_HANDOVER.md) | Panduan ekstensi untuk pengembangan Phase 2 |
| [ASSET_MANIFEST.md](docs/ASSET_MANIFEST.md) | Daftar dan status aset |
| [AI_USAGE.md](docs/AI_USAGE.md) | Kebijakan dan pembagian kontribusi AI |
| [KNOWN_ISSUES.md](docs/KNOWN_ISSUES.md) | Masalah yang diketahui dan area yang belum diverifikasi |

## Lisensi dan Atribusi

Repositori ini **belum menyatakan lisensi open source mandiri** untuk kode maupun asetnya. Model GLB, tekstur PNG, dan audio WAV dibuat secara prosedural oleh skrip di `tools/` tanpa mengunduh aset berhak cipta pihak ketiga.

Nama, logo, dan identitas **SMK Mitra Industri MM2100** digunakan sebagai representasi fiktif berdasarkan foto referensi pengguna dan tidak otomatis tercakup dalam lisensi perangkat lunak apa pun. Pastikan izin yang sesuai sebelum mendistribusikan ulang atau mempublikasikan build yang memuat tanda sekolah tersebut. AI digunakan hanya pada tahap pengembangan; rinciannya ada di [AI_USAGE.md](docs/AI_USAGE.md).
