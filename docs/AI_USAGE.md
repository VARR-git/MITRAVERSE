# AI Usage & Attribution Log - Kompetisi Generative AI SMK Mitra Industri

Phase 1.5: OpenCode with OpenAI GPT-6.2 Sol assisted the inherited-code review, gameplay repairs, Godot navigation rebake, presentation and backpack-generator edits, regression testing, and documentation. No AI service or newly downloaded assets were added to gameplay.

## Kebijakan Proyek
- **AI digunakan pada tahap pengembangan**, bukan saat runtime. Game berjalan 100% offline tanpa API LLM, chatbot, atau layanan eksternal.
- Tidak ada aset komersial curian atau karakter berhak cipta.

## Pembagian Kontribusi
| Komponen | Sumber / Metode | Catatan |
|---|---|---|
| Referensi Arsitektur Sekolah | Foto pengguna (7 foto SMK Mitra Industri MM2100) | Digunakan sebagai acuan tata letak U-shape, warna pilar merah, pagar biru, fasad kaca biru, sirip kuning, dan pola lapangan |
| Kode GDScript Gameplay & Sistem | AI-assisted generation (Antigravity / Gemini) | Terstruktur, diketik (typed), diverifikasi di Godot 4.8 |
| Model 3D Karakter (.glb) | Skrip Python prosedural (GLTF 2.0 writer) | Mesh anatomis stylized dengan Skeleton3D, skinning, dan animasi |
| Model 3D Furnitur, Kendaraan & Properti (.glb) | Skrip Python prosedural (GLTF 2.0 writer) | Mesh modular teroptimasi dengan UV & material PBR |
| Tekstur PBR & Signage (.png) | Skrip Python (NumPy + PIL) | Albedo, normal map, roughness, signage `SMK Mitra Industri MM2100`, lapangan paving block, keramik, atap biru, poster edukasi |
| Audio Efek & Ambience (.wav) | Skrip Python sintesis suara prosedural | Bel sekolah, notifikasi quest, klik UI, langkah kaki, ambience burung pagi |
| Arsitektur Scene & Pengujian | Dibangun & divalidasi langsung di Godot 4.8 Editor via MCP | Dicek melalui inspeksi viewport/camera screenshot dan uji headless |
