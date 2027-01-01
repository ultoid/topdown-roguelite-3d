# Nusvanir: Tales of The Dark Time

Action RPG 3D dengan kamera top-down, dibuat dengan Godot. Pilih **Hector** atau **Cassian** di hadapan Kastil Avalerion, bertualang berdua sebagai party aktif di Desa Rimbun, jelajahi dungeon, lalu hadapi Minotaur.

![Layar Character Select dengan Cassian, Hector, dan Kastil Avalerion 3D](media/screenshots/character-select.png)

## Checkpoint Avalerion · 1 Januari 2027

**Greybox 3D Avalerion** mencakup 9 peta eksterior dan 11 interior. Empat kuadran kota terhubung lewat jalan melingkar dan empat jembatan menuju Arx Lucis. Pemain bisa menjelajahi keempat bastion, kompleks kastil, dan tujuh bangunan distrik.

Untuk playtest, buka [Bastion Petra](Scenes/Maps/Avalerion/bastion_petra.tscn) di Godot dan tekan **F6**. Gunakan **F3** untuk HUD navigasi, **F4** untuk mengaktifkan izin kastil, dan **Q** untuk berinteraksi dengan pintu. Jalur masuk dari Desa Rimbun masih dalam rencana.

[Catatan Avalerion dan hasil pengujian](Change%20Log/2027-01-01.md#avalerion) · [Scene audit navigasi](Scenes/DevTools/avalerion_navigation_audit.tscn)

## Checkpoint Revamp Skill Fighter · 1 Januari 2027

Seluruh tujuh skill aktif Fighter (`cyclone_sweep`, `fatal_blow`, `impact_wave`, `endure`, `provoke`, `fatal_smash`, dan `implosion`) kini selesai direvamp dengan animasi penuh untuk Hector dan Cassian, VFX 3D, serta audit otomatis.

- **Fatal Smash** ([`fatal_smash.tres`](Assets/Models/Animation/Sword/fatal_smash.tres), [`fatal_smash_target_indicator.gd`](Scripts/Skills/fatal_smash_target_indicator.gd), [`fatal_smash_vfx.gd`](Scripts/Skills/fatal_smash_vfx.gd)) memakai targeting lokasi berbasis kursor dalam `5 m` dengan slow-motion `0,25x`, indikator dua zona (`4 m` luar dan `1,4 m` inti) plus busur lompatan, damage yang membesar mendekati pusat hentakan, lontaran parabola musuh, serta retakan dan serpihan area.
- **Implosion** ([`implosion.tres`](Assets/Models/Animation/Sword/implosion.tres), [`implosion_vfx.gd`](Scripts/Skills/implosion_vfx.gd)) menyedot musuh dalam `5 m` ke cincin rapat `1,35 m` di sekeliling karakter dengan benang energi dan pusaran biru-emas, lalu melompat dan menghentak tanah untuk damage ringan serta `stun 2,5` detik.
- Memperbaiki pembacaan nilai float `aoe_radiuses`/`ranges` di [`skill_data.gd`](Scripts/Skills/skill_data.gd) dan durasi `stun` di [`status_effect_manager.gd`](Scripts/System/status_effect_manager.gd).

[Catatan lengkap 1 Januari 2027](Change%20Log/2027-01-01.md)

## Checkpoint Party 2 Karakter & Character Select · 31 Desember 2026

**Hector dan Cassian kini dapat dimainkan berdua dalam satu party.** Saat memilih **New Game**, pemain masuk ke layar [Character Select](Scenes/UI/character_select.tscn) berlatar [Kastil Avalerion 3D low-poly](Scripts/UI/avalerion_castle_3d.gd) untuk memilih hero utama. Partner otomatis mengikuti sebagai [AI Follower](Scripts/Player/companion_follower.gd) yang ikut bertarung, dan kontrol dapat ditukar kapan saja dengan tombol **Tab** atau klik kartu partner di Dual 3D HUD.

- **Party RPG Menu terpadu** ([`party_tab_bar.gd`](Scripts/UI/party_tab_bar.gd), [`character_menu.gd`](Scripts/UI/character_menu.gd), [`shop_menu.gd`](Scripts/UI/shop_menu.gd)) mendukung pengaturan equipment, stat, dan skill untuk kedua karakter secara langsung dengan **shared inventory** bersama serta preview 3D interaktif (putar 360° & zoom).
- **Silver Sword** dan **Silver Shield** dipisahkan menjadi item equipment mandiri, sedangkan **Practice Sword** kembali memakai model awalnya (`w021.fbx`).
- **Pose idle staff** ([`staff_animations.tres`](Assets/Models/Player/Luneth/staff_animations.tres)) dan genggaman [Elder Tree Staff](Assets/Models/Player/Cassian/cassian_staff.tscn) diperbarui lengkap dengan [aura energi cahaya bergerak](Scripts/Skills/staff_magic_aura.gd) di tangan kiri yang aktif khusus saat idle.

[Lihat Cassian dengan pose idle staff & aura cahaya](media/screenshots/cassian-elder-tree-staff.png) · [Catatan lengkap 31 Desember 2026](Change%20Log/2026-12-31.md)

## Checkpoint Cassian · 30 Desember 2026

**Model Cassian v10 dikunci** sebagai acuan visual pemain bersama [model Hector playable](Scenes/Entities/Player/hector_visual.tscn). Keduanya memakai rig 24 tulang berbasis `GeneralSkeleton`, tekstur Nearest, dan 22+ klip animasi gerak serta tempur.

[Catatan desain Cassian](Design/Cassian/implementation.md) · [Sumber model Hector](Design/Hector/hector.blend)

## Fitur

- **Character Select 3D** bergaya RPG aksi dengan pilihan Hector (Paladin · Fighter) dan Cassian (Priest · Apprentice) berlatar Kastil Avalerion.
- **Party 2 Karakter Real-Time**: tukar kontrol karakter secara instan (`Tab`), AI partner melee/ranged dengan HP/MP sendiri dan status pingsan/revive, serta Dual 3D HUD.
- **Party RPG Menu & Shared Inventory**: edit status, equipment, dan skill kedua hero dari satu menu terpadu dengan tas bersama dan preview karakter 3D yang dapat diputar.
- **Combat real-time** dengan pedang & perisai, longbow, staff, skill class, dan roll/dash.
- **Desa Rimbun** dengan dialog NPC, penginapan, toko party, pergantian class lewat Elder Marcus, dan checkpoint bersama Aria.
- **Dungeon yang bisa diulang** dengan Goblin, Spear Goblin, Witch, dan boss Minotaur.
- **Home Editor** untuk merakit bangunan modular dan menyimpannya sebagai scene Godot.

## Cara menjalankan

1. Buka [`project.godot`](project.godot) dengan **Godot 4.8 .NET** dan **.NET 10 SDK**. Proyek memakai renderer Forward+.
2. Tekan **F5**, pilih **New Game**, lalu pilih **Hector** atau **Cassian**.
3. Untuk menjalankan Home Editor, buka [`home_editor.tscn`](Scenes/DevTools/home_editor.tscn) dan tekan **F6**.

**Kontrol bawaan** · **WASD** bergerak, **Shift** berlari, **Space** lompat atau roll, **Tab** tukar karakter aktif/partner, **klik kiri** serangan dasar, **klik kanan** serangan berat, **Q** interaksi, **C / B / K** buka Party Menu (Status, Inventory, Skill), **F10** pengaturan kontrol.

## Rencana berikutnya

1. Sempurnakan **battle system** termasuk skill AI untuk follower serta feedback hit/telegraph musuh.
2. Tambahkan **musuh dari Bestiary Nusvanir** dengan pola serangan yang terbaca dan menantang untuk party 2 karakter.
3. Lanjutkan **greybox peta dan alur cerita** dari awal hingga akhir permainan untuk playtest menyeluruh.

[Cakupan dan kriteria playtest](Docs/ROADMAP.md)

## Screenshot

| Gameplay Party & Dual 3D HUD | Party RPG Menu & Preview 3D |
| --- | --- |
| ![Cassian dan Hector bertualang bersama di Desa Rimbun dengan Dual 3D HUD](media/screenshots/party-gameplay.png) | ![Menu Party dengan daftar anggota di kiri dan preview 3D Cassian](media/screenshots/party-menu.png) |
| **Desa Rimbun** | **Pertarungan Minotaur** |
| ![Desa Rimbun dengan rumah modular, jalan tanah, Hector & Cassian, dan gua di kaki bukit](media/screenshots/desa-rimbun.png) | ![Pertarungan Minotaur bersama Hector dan Cassian dengan Dual 3D HUD](media/screenshots/minotaur.png) |
| **Dialog NPC** | **Pergantian class** |
| ![Kamera dialog dari belakang bahu Cassian saat berbicara dengan Dickson](media/screenshots/dialog-npc.png) | ![Elder Marcus menawarkan pilihan Fighter, Apprentice, dan Scout](media/screenshots/pilihan-class.png) |
| **Home Editor** | **Cassian · Elder Tree Staff** |
| ![Home Editor dengan rumah 4×4, katalog modul, dan pengaturan posisi](media/screenshots/home-editor.webp) | ![Cassian memegang Elder Tree Staff dengan aura energi cahaya](media/screenshots/cassian-elder-tree-staff.png) |

## Dokumentasi

[Changelog](Change%20Log/) · [Rencana dan audit core loop](Docs/ACTION_PLAN_CORE_LOOP.md) · [Panduan database](Docs/DATABASE_MANAGER.md)

Folder `Scenes/`, `Scripts/`, `Assets/`, dan `Data/` berisi komponen game. `DevTools/` dan `Scenes/DevTools/` memuat alat serta audit. `Design/` menyimpan konsep dan sumber model di luar impor Godot. Catatan teknis ada di `Docs/`.
