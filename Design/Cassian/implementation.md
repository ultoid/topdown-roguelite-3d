# Rencana implementasi Cassian · Priest / Scholar

Targetnya model Cassian masa Prologue dengan proporsi dan gaya low-poly Nintendo DS. Hasil akhir berupa file Blender bertahap, FBX beranimasi, tekstur PNG, dan pratinjau untuk pemeriksaan. Gunakan [panduan Cassian](<E:/Downloads/Panduan Cassian gaya Luneth FF3 DS.md>) sebagai acuan teknis.

**Status 30 Desember 2026.** Model v10 sudah dikunci. [Scene Cassian](../../Scenes/Entities/Player/cassian_visual.tscn) memakai mesh dari FBX dan animasi asli Luneth. Elder Tree Staff dipasang di tangan kanan. Rencana di bawah mendokumentasikan proses awal, termasuk uji tongkat di tangan kiri dan ekspor klip Blender. [Lihat checkpoint](../../Change%20Log/2026-12-30.md).

## Inventaris yang diperiksa

| Komponen | Hasil pemeriksaan |
| --- | --- |
| Model sumber | [Folder Luneth Warrior](<E:/Downloads/DS _ DSi - Final Fantasy III - Luneth - Luneth (Warrior)/02-Warrior-Luneth>) berisi `j103.fbx`, `j103.dae` dan tiga PNG. |
| Mesh dan rig | Impor uji di Blender 5.3.1 lewat `bpy.ops.wm.fbx_import` berhasil. Mesh `j103` memiliki 803 vertex, 367 face dan 467 segitiga setelah triangulasi. Armature memiliki 24 tulang dengan skala objek 0,01 pada ketiga sumbu. |
| Animasi | Ada 75 action bernama `anim0` sampai `anim74`. Identifikasi idle, jalan dan lari dari gerak aktual. DAE menyediakan nama klip untuk penelusuran. |
| Tekstur | `j103.png` 128×128, `eye.png` dan `mouth.png` masing-masing 32×32. Semua RGBA. Ketiga node hasil impor memakai Linear. Ubah ke Closest pada salinan kerja. |
| Referensi | [Priest / Scholar](<E:/Ananto/Emulatoid/Nusvanir/Concept Art/Avalerion_Cassian_Priest.png>) 1448×1086 mencakup wajah, pakaian, punggung, tongkat dan rune. Ada juga [Cassian Exile](<E:/Ananto/Emulatoid/Nusvanir/Concept Art/Cassian_Exile.png>) dan [profil Cassian](<E:/Ananto/Emulatoid/Nusvanir/05_Karakter & Tokoh Penting/10_Tokoh_Utama/Cassian.md>). |
| Alat | Blender 5.3.1, uv, uvx, Python 3.10 dengan Pillow 12.2.0 dan Godot 4.8 Mono tersedia. Jalankan Pillow lewat Python sistem karena Python bawaan Blender tidak memuat PIL. |
| MCP dan skill | Tool Blender tersedia di Codex. Server localhost:9876 belum terhubung dan add-on di disk lebih lama dari protokol 23 yang diminta. Skill `ds-lowpoly-character-blender` belum ditemukan di folder skill proyek atau pengguna. |
| Godot | Scene Luneth versi awal memakai `GeneralSkeleton`, `RightHand`, slot senjata dan `StaffTip`. [Animasi tongkat](../../Assets/Models/Player/Luneth/staff_animations.tres) memakai nama seperti `Hips` dan `LeftUpperLeg`. Rig sumber memakai `trans`, `L_momo`, `R_te` dan nama Jepang lainnya. |

## Keputusan desain

Gunakan sketsa Priest untuk bentuk dan [Hero_Cassian.png](E:/Downloads/Hero_Cassian.png) untuk warna. Lembar desain anime menjadi acuan siluet dan detail. Saat modeling, sesuaikan proporsi dengan rig Luneth.

- [Tampak depan, samping dan belakang](cassian_turnaround.png) memperlihatkan tudung terlipat, mantel bertingkat, panel depan dan punggung, serta posisi tas buku di pinggang kiri.
- [Detail komponen](cassian_components.png) mencakup rambut hitam abu, mata kuning emas, kacamata persegi tipis, kerah tinggi, pengait mantel, sash, tas buku, lengan dan sepatu.
- **Tongkat** — gunakan kayu berukir dengan lilitan kulit, liontin matahari dan pita gading. Pilihan awal mengikuti ilustrasi dengan genggaman tangan kiri. Untuk Godot, sesuaikan titik genggam dan uji animasi dengan slot tangan kiri.
- **Palet** — gunakan warna hangat dari ilustrasi. Nilai berikut merupakan sampel perkiraan dari area gambar untuk melukis tekstur pixel.

| Komponen | Bayangan | Warna dasar | Sorotan |
| --- | --- | --- | --- |
| Rambut | #251E23 | #382E32 | #4F4243 |
| Jubah gading | #BC9E89 | #F7DEC3 | #FBE8D0 |
| Lipatan mantel | #6B5A59 | #8C7774 | #B3998D |
| Sash dan kerah | #2F262A | #473D40 | #685552 |
| Emas antik | #6F4B36 | #C49B76 | #E1C3A5 |
| Kayu | #44302A | #8D6954 | #A18375 |
| Kulit sepatu dan tas | #22191C | #5F4843 | #B48B6B |
| Kulit wajah dan tangan | #B98870 | #F8CEAC | #FBD6B5 |

- [Simbol dan rune tangan](cassian_runes.png) memperlihatkan bentuk dasar kedua motif.
- **Rune** — pertahankan simbol iman Avalerion di tangan kiri dan pengetahuan Avesari di tangan kanan sebagai detail pixel. Efek cahaya saat merapal sihir memerlukan keputusan terpisah bila masuk lingkup permainan.

## Tahapan kerja

Gunakan folder kerja di luar direktori impor Godot, misalnya `E:/Ananto/Emulatoid/Cassian/` dengan subfolder `model/`, `ref/`, `work/`, `textures/` dan `export/`. Salin sumber ke `model/`. Simpan setiap tahap yang lolos pemeriksaan sebagai versi baru di `work/`.

1. **Persiapan alat.** Salin definisi skill dari panduan ke `.agents/skills/ds-lowpoly-character-blender/SKILL.md` dan tambahkan aturan proyek di `AGENTS.md`. Perbarui add-on dengan `uvx mcp-for-blender install-addon`, aktifkan kembali di Blender, mulai server lokal dan uji `get_scene_info` serta `look`. Untuk inspeksi dan pratinjau tanpa sesi interaktif, gunakan Blender latar belakang dengan kamera ortografis.
2. **Referensi.** Gunakan tiga lembar desain di `Design/Cassian/`. Periksa ketebalan mantel dan posisi tas saat menerjemahkan tampak samping ke model. Gunakan ilustrasi asli untuk memeriksa kembali warna saat membuat atlas.
3. **Dasar `cassian_v01.blend`.** Impor dengan `bpy.ops.wm.fbx_import` karena file sumber berbentuk ASCII. Importer lama `bpy.ops.import_scene.fbx` menolak format ini. Gunakan scene kosong, cek UV, material, bobot, pose dasar, hierarki, skala dan 75 action. Simpan referensi tiga sisi dan catat daftar klip untuk pembanding ekspor.
4. **Badan `v02`.** Pada salinan kerja, lepaskan armor dan rambut lama. Pertahankan kepala, mata, mulut, tangan dan kaki sesuai panduan. Uji gerakan dasar dan hitung face tersisa sebelum membagi anggaran.
5. **Rambut `v03`.** Buat `Cassian_Hair` dengan poni, helai mencuat dan siluet bersudut. Maksimal 100 face. Ikat ke `atama` dan periksa keterbacaan mata.
6. **Busana `v04`.** Buat `Cassian_Robe` dan `Cassian_Mantle` dengan kerah tinggi, tudung, sash dan panel kaku sampai mata kaki. Maksimal 250 face gabungan. Gunakan `body` dan `mune` di atas, `kosi` di bawah. Uji langkah lebar dan sesuaikan bobot panel bila kaki menembus kain.
7. **Aksesori `v05`.** Buat tas buku di pinggang kiri pada `kosi` dan `Cassian_Glasses` pada `atama`. Maksimal 60 face gabungan. Periksa jarak bingkai dari wajah dan posisi tas saat badan berputar.
8. **Tongkat `v06`.** Buat `Cassian_Staff` terpisah, maksimal 80 face. Gunakan `L_te` untuk tangan kiri. Uji genggaman saat diam dan berjalan.
9. **Tekstur `v07`.** Susun UV badan, rambut, pakaian dan aksesori pada satu atlas. Mulai dari 128×128, naik ke 256×256 bila simbol dan rune sulit dibaca. Lukis pixel art dengan palet maksimal 32 warna. Pertahankan mata dan mulut 32×32 terpisah. Gunakan flat shading, Closest dan PNG beralpha. Periksa sambungan UV dan keterbacaan simbol.
10. **Animasi dan revisi.** Periksa awal, tengah, akhir dan pose ekstrem idle, jalan dan lari. Catat objek, klip dan frame untuk setiap masalah. Perbaiki satu masalah per versi lalu ulangi pemeriksaan. Periksa juga pose menyalurkan sihir jika tersedia.
11. **Ekspor.** Tulis `export/cassian.fbx`, `cassian_atlas.png`, `eye.png` dan `mouth.png`. Impor ulang FBX pada scene kosong dan bandingkan skala, tulang, klip, material dan gerakan dengan versi kerja. Catat jumlah face dan segitiga secara terpisah.
12. **Validasi Godot bila diminta.** Gunakan scene uji Cassian terpisah. Petakan tulang sumber ke rig proyek pada salinan khusus Godot, lalu periksa jalur animasi, slot senjata, `StaffTip` dan filter Nearest pada material. Pastikan hanya satu tongkat tampil. Untuk rilis, siapkan aset dasar dan animasi dengan hak penggunaan yang sesuai.

## Kriteria selesai

- Setiap tahap visual memiliki pratinjau depan, samping dan belakang serta hitungan face. Periksa hasil sebelum lanjut.
- Target 500–699 face untuk seluruh karakter termasuk tongkat. Batas per bagian adalah maksimum, sehingga sisa anggaran dihitung ulang setelah tiap tahap.
- FBX mempertahankan 24 tulang, nama, hierarki, skala dan 75 klip sumber. Idle, jalan dan lari lolos pemeriksaan visual tanpa penetrasi yang terlihat atau aksesori terlepas.
- Ketiga PNG terbaca dengan alpha, tekstur tajam dan ekspresi wajah terbaca pada ukuran permainan.
