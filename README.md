# Nusvanir: Tales of The Dark Time

Action RPG roguelite 3D dengan kamera top-down, dibuat dengan Godot. Siapkan perlengkapan di Desa Rimbun, jelajahi dungeon, lalu hadapi Minotaur.

![Desa Rimbun dengan rumah modular, jalan tanah, dan gua di kaki bukit](media/screenshots/desa-rimbun.webp)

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

## Screenshot

| Pertarungan Minotaur | Dialog NPC |
| --- | --- |
| ![Luneth menghadapi Minotaur di ruang boss](media/screenshots/minotaur.webp) | ![Kamera dialog dari belakang bahu Luneth saat berbicara dengan Damar](media/screenshots/dialog-npc.webp) |
| **Pergantian class** | **Home Editor** |
| ![Tetua Jati menawarkan pilihan Fighter, Apprentice, dan Scout](media/screenshots/pilihan-class.webp) | ![Home Editor dengan rumah 4×4, katalog modul, dan pengaturan posisi](media/screenshots/home-editor.webp) |

## Dokumentasi

[Changelog](Change%20Log/) · [Rencana dan audit core loop](ACTION_PLAN_CORE_LOOP.md) · [Panduan database](DATABASE_MANAGER.md)
