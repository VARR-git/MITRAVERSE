# Known Issues & Limitations (Phase 1)

Dokumen ini diperbarui secara jujur selama proses pengembangan dan pengujian.

1. **Blender tidak terpasang di mesin lokal:** Semua aset 3D `.glb` (karakter ber-skeleton, furnitur, kendaraan, vegetasi, properti) dihasilkan melalui generator GLTF 2.0 Python prosedural. Geometrinya bersih, UV-mapped, dan memiliki skeleton/animasi nyata, namun dapat disempurnakan lebih lanjut oleh seniman 3D di Blender pada iterasi berikutnya.
2. **Animasi karakter:** Animasi dasar (`idle`, `walk`, `jog`, `run`, `turn_left`, `turn_right`, `jump`, `land`, `sit`, `stand_up`, `interact`, `greet`, `assembly_stand`, `backpack_adjust`) dibuat secara prosedural dengan keyframe quaternion/rotasi pada Skeleton3D GLTF. Cukup halus dan fungsional untuk Phase 1, tetapi belum menggunakan motion-capture.
3. **Renderer GL Compatibility:** Proyek saat ini dikonfigurasi pada `gl_compatibility` demi kompatibilitas laptop siswa. Beberapa fitur Forward+ seperti SDFGI/SSAO tidak tersedia di mode ini; pencahayaan dioptimalkan dengan `DirectionalLight3D`, `WorldEnvironment`, tekstur normal/roughness, dan cahaya tambahan pada jam gelap.
4. **Audio placeholder prosedural:** File WAV dihasilkan melalui sintesis digital Python. Dapat diganti dengan rekaman suara asli berlisensi di tahap polesan akhir.
5. **Ruang tambahan di luar area inti:** Kelas utama (`X-1`), ruang serbaguna/praktik, lobi/TU, toilet, dan kantin memiliki interior penuh dan dapat dimasuki; ruangan lain di lantai 2–3 menggunakan fasad eksterior dan pintu tertutup sesuai cakupan Phase 1.
