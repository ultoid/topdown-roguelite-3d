# Nusvanir: Tales of The Dark Time

Action RPG 3D dengan kamera top-down, dibuat dengan Godot. Mainkan Cassian, siapkan perlengkapan di Desa Rimbun, jelajahi dungeon, lalu hadapi Minotaur.

![Desa Rimbun dengan rumah modular, jalan tanah, dan gua di kaki bukit](media/screenshots/desa-rimbun.webp)

## Checkpoint Hector · 31 Desember 2026

**Hector hadir sebagai NPC di Desa Rimbun** dengan zirah Paladin dari masa Prologue. Dari titik awal Cassian, berjalan ke sisi kanan jalan menuju Sheila. Dekati Hector dan tekan **Q** untuk berbicara.

[Scene Hector](Scenes/Entities/NPCs/hector.tscn) memakai rig 24 tulang dengan tiga model terpisah. [Tubuh Hector](Assets/Models/NPC/Hector/hector_body.scn) mengikuti `GeneralSkeleton`. [Silver Sword](Assets/Models/Weapons/SilverSword/silver_sword.res) terpasang di tangan kanan dan [Silver Shield](Assets/Models/Weapons/SilverShield/silver_shield.res) di tangan kiri.

NPC memakai [idle `anim0`](Assets/Models/NPC/Hector/hector_idle.res) dari Luneth Knight (`j109`). Saat Hector menjadi karakter playable, gunakan animasi yang sudah tersedia di proyek. [Sumber Blender](Design/Hector/hector.blend) dan [referensi Paladin](Design/Hector/ref/Avalerion_Hector_Paladin.png) ada di folder desain.

[Lihat Hector di Desa Rimbun](media/screenshots/hector-desa-rimbun.webp)

## Checkpoint Cassian · 30 Desember 2026

**Model Cassian v10 dikunci** sebagai acuan visual pemain. [Scene pemain](Scenes/Entities/player.tscn) dan potret HUD memakai [model Cassian](Scenes/Entities/Player/cassian_visual.tscn) dengan rig 24 tulang dan 22 klip animasi asli Luneth. Jubah mengikuti langkah kaki, tekstur memakai Nearest, dan **Elder Tree Staff** muncul di tangan kanan saat dipasang. ID `practice_staff` tetap dipakai untuk save lama.

[Lihat Cassian dengan Elder Tree Staff](media/screenshots/cassian-elder-tree-staff.png) · [Catatan desain Cassian](Design/Cassian/implementation.md)

## Fitur

- **Combat real-time** dengan pedang, longbow, staff, dan roll untuk menghindari serangan.
- **Pergantian class** antara Fighter, Apprentice, dan Scout lewat Tetua Jati.
- **Desa Rimbun** dengan dialog NPC, penginapan, toko, dan checkpoint bersama Aria.
- **Dungeon yang bisa diulang** dengan Goblin, Spear Goblin, Witch, dan boss Minotaur.
- **Home Editor** untuk merakit bangunan modular dan menyimpannya sebagai scene Godot.

## Cara menjalankan

1. Buka [`project.godot`](project.godot) dengan **Godot 4.8 .NET** dan **.NET 10 SDK**. Proyek memakai renderer Forward+.
2. Tekan **F5**, lalu pilih **New Game**.
3. Untuk menjalankan Home Editor, buka [`home_editor.tscn`](Scenes/DevTools/home_editor.tscn) dan tekan **F6**.

**Kontrol bawaan** · **WASD** bergerak, **Shift** berlari, **Space** lompat atau roll, **klik kiri** serangan dasar, **klik kanan** serangan berat, **Q** interaksi, **F10** pengaturan kontrol.

## Rencana berikutnya

1. Uji **Hector** bersama Cassian dari kamera permainan sebelum menambahkan peran Hector dalam pertarungan.
2. Tambahkan **musuh dari Bestiary Nusvanir** dengan pola serangan yang bisa dibaca dan direspons pemain.
3. Bangun **greybox dari awal sampai akhir game**. Gunakan aset dan tekstur sementara untuk menguji alur cerita, eksplorasi, pertarungan, perkembangan karakter, dan akhir permainan.

[Cakupan dan kriteria playtest](Docs/ROADMAP.md)

## Screenshot

| Pertarungan Minotaur | Dialog NPC |
| --- | --- |
| ![Pertarungan Minotaur di ruang boss](media/screenshots/minotaur.webp) | ![Kamera dialog dari belakang bahu pemain saat berbicara dengan Damar](media/screenshots/dialog-npc.webp) |
| **Pergantian class** | **Home Editor** |
| ![Tetua Jati menawarkan pilihan Fighter, Apprentice, dan Scout](media/screenshots/pilihan-class.webp) | ![Home Editor dengan rumah 4×4, katalog modul, dan pengaturan posisi](media/screenshots/home-editor.webp) |

## Dokumentasi

[Changelog](Change%20Log/) · [Rencana dan audit core loop](Docs/ACTION_PLAN_CORE_LOOP.md) · [Panduan database](Docs/DATABASE_MANAGER.md)

Folder `Scenes/`, `Scripts/`, `Assets/`, dan `Data/` berisi komponen game. `DevTools/` dan `Scenes/DevTools/` memuat alat serta audit. `Design/` menyimpan konsep dan sumber model di luar impor Godot. Catatan teknis ada di `Docs/`.
