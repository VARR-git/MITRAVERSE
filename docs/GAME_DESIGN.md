# MITRAVERSE — Game Design Document (Phase 1)

## Ringkasan Konsep
- **Judul:** MITRAVERSE
- **Genre:** Simulasi Kehidupan Sekolah Edukatif (Third-Person 3D)
- **Platform:** Windows Desktop (Single-player Offline)
- **Bahasa Utama:** Bahasa Indonesia
- **Target Audiens:** Siswa SMK dari seluruh jurusan (lintas program keahlian)
- **Latar:** Representasi fiktif yang terinspirasi oleh **SMK Mitra Industri MM2100** (berdasarkan foto referensi pengguna).

## Tujuan Edukasi
- Kedisiplinan dan manajemen waktu (berangkat sebelum pukul 06:45, apel tepat waktu).
- Tanggung jawab dan persiapan mandiri sejak di rumah.
- Budaya sekolah, kerapian, dan budaya kerja positif (5S / 4 Tanggung Jawab Sekolah).
- Kolaborasi dan ketertiban saat apel, kelas, dan istirahat.
- Keselamatan lingkungan sekolah dan kebersihan fasilitas bersama.

## Alur Harian (Phase 1)
| Waktu | Peristiwa | Quest Terkait |
|---|---|---|
| 05:00 | Mulai di kamar tidur rumah | Q001 — Persiapan sebelum berangkat |
| < 06:45 | Tiba di area gerbang sekolah | Q002 — Tiba di sekolah sebelum 06:45 |
| 06:45–06:50 | Persiapan apel pagi di lapangan | Q003 — Bersiap apel pagi |
| 06:50–08:00 | Apel pagi berlangsung | Q004 — Mengikuti apel pagi |
| 08:00–10:15 | Sesi pembelajaran I | Q005 — Kegiatan pembelajaran sesi pertama |
| 10:15–11:00 | Istirahat pertama | Q006 — Istirahat pertama |
| 11:00–12:30 | Sesi pembelajaran II | Q007 — Kegiatan pembelajaran sesi kedua |
| 12:30–13:15 | Istirahat kedua | Q008 — Istirahat kedua |
| 13:15–15:15 | Sesi pembelajaran III | Q009 — Kegiatan pembelajaran sesi ketiga |
| Mulai 15:15 | Kumpul apel sore dari kelas ke lapangan | Q010 — Bersiap apel sore |
| Hingga 16:00 | Ikuti kegiatan apel sore di lapangan; jam mulai resmi belum ditetapkan | Q011 - Menyelesaikan apel sore |
| Mulai 16:00 | Pulang kembali ke rumah masing-masing | Q012 - Pulang ke rumah |

## Kontrol
- **WASD**: Bergerak relatif terhadap kamera
- **Mouse**: Putar kamera
- **Shift**: Berlari
- **Space**: Melompat
- **E**: Berinteraksi dengan objek/NPC
- **Tab**: Membuka jadwal harian & daftar quest
- **Escape**: Menu jeda (Pause)
- **F12** *(Hanya mode Developer/Debug)*: Panel alat uji developer

## Prinsip Desain Visual
Gaya 3D stylized yang bersih dan rapi, proporsi semi-realistis (skala 1 unit Godot ≈ 1 meter), mengadopsi identitas visual SMK Mitra Industri MM2100 dari foto referensi:
- Gedung Utama 4 lantai berfasad kaca biru reflektif dengan bingkai aluminium biru tua, kanopi merah lantai dasar, sirip vertikal kuning ikonik, kanopi lobi krem dengan rumbai merah-putih, dan papan nama timbul `SMK Mitra Industri MM2100`.
- Gedung Kelas 3 lantai dengan pilar struktural merah terang, pagar balkon besi biru tua, keramik koridor krem mengilap, dinding abu-abu muda, jendela bingkai putih, dan atap seng biru bergelombang.
- Gedung Utara 4 lantai beton abu-abu terang dengan jendela vertikal cekung dan atap biru.
- Lapangan Apel paving block abu-abu dengan garis tepi hijau, dua lingkaran kuning-biru muda ikonik, penanda barisan, tiang bendera Merah Putih, dan papan informasi nilai sekolah.
- Sayap Kantin & Fasilitas beratap biru/abu-abu dengan warung makan, meja makan, dan jalur parkir.
