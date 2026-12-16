# Nusvanir: Tales of The Dark Time

Game action RPG roguelite 3D dengan kamera top-down, dikembangkan menggunakan Godot. Dokumen ini menggabungkan ringkasan proyek, catatan teknis, dan panduan pengembangan.

## Status proyek

Proyek masih dalam pengembangan. Fokus saat ini adalah membangun kembali fondasi karakter dan combat secara bertahap: gerakan, serangan tangan kosong, senjata, lalu skill. Sistem lama untuk class, item, equipment, NPC, crafting, status effect, dan kustomisasi sudah ada, tetapi belum semuanya diaudit setelah perubahan animasi.

Animasi lama telah dipindahkan ke arsip di luar direktori proyek. Skeleton `GeneralSkeleton` dipertahankan. Animasi aktif player meliputi idle, walk, run, pukulan, tendangan, lompat di tempat, dan roll. Animasi senjata serta skill perlu disusun kembali.

## Menjalankan proyek

1. Buka `project.godot` dengan Godot **4.8 .NET**. Proyek menggunakan fitur C# dan renderer Forward Plus.
2. Untuk menguji combat tanpa memengaruhi map utama, buka `Scenes/DevTools/combat_audit_arena.tscn`, lalu tekan **F6**.
3. Tekan **F5** untuk menjalankan dungeon sebagai scene utama.
4. Jika scene diubah di luar editor, amankan perubahan yang belum disimpan sebelum memuat ulang scene dari disk.

Untuk menguji progresi Fighter level 1, buka `Scenes/DevTools/core_loop_arena.tscn` lalu tekan **F6**. Mulai dengan tangan kosong, kalahkan Goblin pertama, ambil gem EXP, lalu buka menu karakter (**C**) untuk memakai stat point dan mencoba Leather Armor. Cari Goblin kedua di ujung arena. Setup Fighter level 40 masih tersedia untuk debugging. Lihat [action plan](ACTION_PLAN_CORE_LOOP.md) untuk hasil audit dan pekerjaan berikutnya.

Untuk mencoba dungeon, buka `Scenes/Dungeons/horde_dungeon.tscn` dan tekan **F6**. Jelajahi ruangan dan koridor berpola petak. Kalahkan 12 musuh melee dan ranged yang tersebar secara acak untuk membuka ruang Bovian, lalu kalahkan boss. Kemenangan memberi 30 EXP dan 50 koin langsung, selain drop musuh. Jika pemain mati sebelum boss kalah, dungeon gagal. Arena ini masih prototipe; penyimpanan progres dungeon belum tersedia. Audit otomatis tersedia di `Scenes/DevTools/dungeon_audit.tscn`.

## Kontrol PC

| Kontrol bawaan | Fungsi |
| --- | --- |
| W, A, S, D | Bergerak relatif terhadap kamera |
| Shift + arah | Lari |
| Space tanpa arah | Lompat di tempat |
| Space + arah | Roll ke arah input |
| Klik kiri | Basic attack; pukulan saat tangan kosong |
| Klik kanan | Heavy attack; tendangan saat tangan kosong |
| Q | Interaksi |
| F10 | Buka pengaturan kontrol |

Di menu F10, tombol gerak, lari, lompat/roll, dan serangan dapat diubah. Ada opsi toggle untuk lari. Pengaturan disimpan secara lokal di `user://control_settings.cfg`. Kontrol menu dan quick slot lainnya didefinisikan dalam `Scripts/System/global.gd`.

## Aturan gerakan dan combat saat ini

- Karakter menghadap arah gerak. Saat menyerang, arah diperbarui dari posisi mouse atau target terkunci.
- Roll dapat membatalkan basic atau heavy attack. Pembatalan mematikan hitbox dan mencegah timer attack lama mengaktifkannya kembali.
- Roll menghabiskan 10 EP, memiliki cooldown dasar 3 detik, dan memberikan invulnerability pada 15%–80% durasinya. Roll tetap bertabrakan dengan musuh.
- Lari menghabiskan 1 EP per detik. Saat EP habis, lari berhenti dan tersedia kembali setelah EP pulih hingga 20% maksimum.
- Input basic attack yang ditekan menjelang akhir serangan disimpan maksimal 0,2 detik. Buffer dibatalkan saat roll atau serangan diinterupsi.
- Hitbox melee memeriksa jarak, sudut ke depan, perbedaan tinggi, dan penghalang pada physics layer 1. Setiap target hanya terkena sekali selama satu aktivasi hitbox. Ini masih perlu diuji pada berbagai ukuran musuh dan medan.
- Heavy attack tangan kosong memakai animasi tendangan, biaya 30 EP, dan cooldown 2 detik. Durasi dasarnya 1 detik sebelum pengaruh attack speed; damage dasar dua kali physical attack sebelum efek lain.
- Jika musuh hidup dalam radius 5 meter dan tidak terhalang dinding, heavy attack tangan kosong membuat player melompat ke arah musuh terdekat sebelum tendangan. Tanpa target yang memenuhi syarat, player menendang di tempat.

Nilai ini belum merupakan hasil balancing akhir.

## Struktur proyek

| Lokasi | Fungsi |
| --- | --- |
| `Scenes/Entities/player.tscn` | Player, AnimationTree, AnimationPlayer, dan hitbox |
| `Scenes/Entities/luneth_visual.tscn` | Model Luneth dan animasi gameplay |
| `Scripts/Player/` | Input, movement, combat, stat, visual, HUD, dan life skill player |
| `Scripts/Enemy/` | Musuh melee, ranged, boss, dan hurtbox |
| `Scenes/item_db.tscn`, `Scripts/System/item_data.gd` | Data item dan equipment |
| `Scenes/skill_db.tscn`, `Scripts/Skills/skill_data.gd` | Data skill dan level scaling |
| `Scripts/PlayerClasses/` | Implementasi skill Fighter, Apprentice, dan Scout |
| `Scripts/System/status_effect_manager.gd` | Status effect pada karakter dan musuh |
| `Scenes/LifeSkills/` | Resource node dan foraging |
| `Scenes/DevTools/` | Arena dan scene pengujian developer |
| `Assets/Models/Player/Luneth/gameplay_animations.res` | Library animasi aktif Luneth |
| `Assets/Models/Animation/Unarmed/` | FBX referensi dan clip hasil retarget tangan kosong |

Autoload utama: `Global`, `ItemDB`, `SkillDB`, `CustomizationDB`, dan `PlayerHUD`. `Global` menyimpan state permainan, class, inventory, equipment, dan input bawaan.

## Stat karakter

Perhitungan terkini ada di `Scripts/Player/player_stats.gd`. Total stat dasar berasal dari class, poin stat player, dan bonus equipment.

| Stat | Fungsi yang dihitung saat ini |
| --- | --- |
| STR | Physical attack untuk sebagian besar senjata dan maksimum EP |
| AGI | Kecepatan gerak, attack speed, dan regenerasi EP |
| VIT | Maksimum HP serta physical dan magic defense |
| INT | Magic attack, maksimum MP, dan magic defense |
| DEX | Physical attack untuk `long_bow` dan `crossbow`, casting speed, accuracy, dan pengali critical damage |
| LUK | Critical chance |

Contoh rumus: `max_health = 50 + VIT × 10 + bonus_max_hp`; `max_energy = 50 + STR × 10`; `critical_damage_multiplier = 1.5 + DEX × 0.01`. Passive skill dan equipment dapat memengaruhi hasil akhir. `accuracy` dihitung, tetapi belum digunakan dalam formula damage. Magic defense juga perlu diaudit pada jalur damage masuk.

## Panduan animasi player

Struktur aktif menggunakan `AnimationTree` dengan `BaseStateMachine` dan clip di `AnimationPlayer` pada `visual_player`. State aktif mencakup `Idle`, `Walk`, `Run`, `Attack`, `HeavyAttack`, `Jump`, dan `Dash`. `Dash` digunakan untuk roll. Saat ini tidak ada pemisahan tubuh atas dan bawah yang aktif.

1. Impor FBX referensi ke folder proyek dan periksa skeleton serta clip animasinya di Godot.
2. Retarget ke `GeneralSkeleton` jika nama atau orientasi tulang berbeda. Referensi Mixamo saat ini diproses oleh script `DevTools/retarget_reference_*.gd`.
3. Simpan animasi hasil retarget sebagai resource mandiri, daftarkan di `AnimationPlayer`, lalu hubungkan ke state `AnimationTree` yang sesuai.
4. Uji pose, arah, loop, tinggi kaki, transisi, dan gerakan root di editor serta saat game berjalan. Periksa timing hitbox untuk animasi serangan.

Clip aktif dalam `gameplay_animations.res`: `idle`, `walk`, `run`, `punch`, `kick`, `jump`, dan `roll`. Pukulan, tendangan, lompat, dan roll berasal dari FBX referensi Mixamo. Retarget dan kualitas visual perlu diperiksa setiap kali sumber berubah.

Script `player.gd` masih memiliki pencarian state berdasarkan jenis senjata dan fallback, tetapi state khusus senjata belum dibangun ulang. Jangan menambahkan Call Method Track hitbox tanpa menyesuaikan timer di `player_combat.gd`, karena kedua mekanisme dapat mengaktifkan hitbox dua kali.

## Panduan menambah konten

### Musuh

Untuk NPC, instance `Scenes/Entities/npc.tscn` di map. Atur `npc_name`, `dialogue_lines`, dan `npc_type` di Inspector. Tipe yang tersedia: `Talk`, `Merchant`, `Portal`, `DebugStatus`, `ClassChanger`, dan `Healer`; daftar barang merchant ada pada `merchant_items`.

Untuk musuh baru, buat salinan scene `Scenes/Entities/enemy.tscn`, `ranged_enemy.tscn`, atau `boss_enemy.tscn`. Sesuaikan visual, collision, dan properti Inspector seperti `speed`, `max_health`, `damage`, dan `element`. Pola serangan khusus memerlukan perubahan script. Uji deteksi hit, knockback, kematian, dan loot.

### Item dan resep

1. Buka `Scenes/item_db.tscn`. Duplikat node item yang sesuai dan beri nama unik sebagai ID.
2. Atur nama, deskripsi, tipe, rarity, harga, ikon, efek consumable, atau bonus equipment di Inspector. Properti lengkap ada di `Scripts/System/item_data.gd`.
3. Untuk resep, aktifkan `is_craftable`, isi `craft_time`, lalu isi hingga tiga pasangan `req_mat_1`/`req_amount_1` dan seterusnya. ID material harus terdaftar di ItemDB.
4. Jika resep harus dipelajari melalui blueprint, pastikan item pembukanya dan `recipe_id` dikonfigurasi, lalu uji di menu crafting.

Data dapat disiapkan dalam Excel/CSV untuk membantu integrasi, tetapi tidak dijamin langsung diimpor otomatis. Cocokkan kolom dengan `item_data.gd` dan periksa scene database setelah integrasi.

### Skill

1. Buka `Scenes/skill_db.tscn` dan duplikat node skill yang sesuai. Nama node menjadi ID skill.
2. Atur `skill_name`, `type`, `class_owner`, `max_level`, dan prasyarat. Isi array `mp_costs`, `ep_costs`, `cooldowns`, `cast_times`, `damages`, `effect_durations`, `ranges`, dan `aoe_radiuses` sesuai kebutuhan. Indeks 0 adalah level 1.
3. Data saja tidak membuat perilaku skill baru. Tambahkan implementasinya di `Scripts/PlayerClasses/` dan hubungkan scene efek atau proyektil yang diperlukan.
4. Uji biaya, cooldown, targeting, efek, animasi, interupsi, dan perilaku tanpa target. Sistem skill masih memerlukan audit setelah perombakan animasi.

### Resource node dan kustomisasi

Instance `Scenes/LifeSkills/resource_node.tscn` untuk sumber seperti batu atau pohon, dan `foraging_node.tscn` untuk tanaman. Atur `yield_item`, `yield_amount`, dan `respawn_time`; resource node juga memiliki `required_tool` dan `required_cycles`. Pastikan ID hasil tersedia di ItemDB.

Aset rambut dan jenggot lama sudah diarsipkan. Database kustomisasi dipertahankan tanpa pilihan model lama; integrasi kustomisasi untuk Luneth perlu dibuat kembali.

### Senjata dan equipment

`ItemData` menyediakan `weapon_type`, `weapon_scene_path`, bonus stat, dan atribut elemen. Model senjata dapat disiapkan sebagai scene terpisah dengan `BoneAttachment3D`, visual, dan hitbox. Namun, `Slot_Weapon` tidak ditemukan pada player aktif dalam pengujian terakhir. Integrasi tampilan senjata, armor, helm, dan boots perlu dibangun serta diuji kembali sebelum workflow equip dianggap selesai.

## Pengujian

Jalankan scene berikut dengan **F6**. Scene otomatis berhenti setelah mencetak hasil ke Output.

| Scene | Cakupan |
| --- | --- |
| `Scenes/DevTools/movement_audit_automated.tscn` | Arah relatif kamera, berhenti, diagonal, dan state lari |
| `Scenes/DevTools/jump_roll_audit.tscn` | Lompat di tempat, pendaratan, dan roll |
| `Scenes/DevTools/unarmed_attack_audit.tscn` | Input dan damage basic/heavy attack tangan kosong |
| `Scenes/DevTools/action_rules_audit.tscn` | Arah hit, dinding, invulnerability roll, pembatalan, dan menu kontrol |
| `Scenes/DevTools/input_buffer_audit.tscn` | Buffer basic attack |
| `Scenes/DevTools/animation_inventory.tscn` | State, clip, dan nama bone animasi aktif |

Pengujian otomatis tidak menggantikan pemeriksaan visual atau playtest. Uji sudut sempit, tangga, tepi jurang, musuh dengan berbagai ukuran, kamera terhalang, targeting, serta respons input saat beberapa aksi terjadi berdekatan.

## Masalah dan pekerjaan terbuka

- Terrain3D dan demo-nya diarsipkan di luar proyek karena dungeon tidak memakainya. Audit headless terbaru tidak lagi menunjukkan error registrasi Terrain3D.
- `Slot_Weapon` belum ditemukan pada player aktif. Integrasi visual equipment dan animasi khusus senjata belum selesai.
- `soul_drain` pernah gagal mengenali target terkena curse karena pemeriksaan properti yang berbeda. Skill Heal juga menghasilkan error tween `Vector3`/`Color`. Keduanya masih perlu diperbaiki dan diuji.
- Catatan lama melaporkan perbedaan nama skin bind tulang jari. Pemeriksaan terakhir tidak menemukan nama bind yang hilang pada mesh yang diperiksa, tetapi deformasi jari tetap memerlukan verifikasi visual.
- Retargeting Explosive LLC ke Mixamo pernah dicoba melalui `DevTools/blender_retarget_explosive_to_mixamo.py`; hasil FBX belum diverifikasi. Ini terpisah dari clip Mixamo aktif saat ini.
- Audit seluruh skill, formula damage fisik/magic, status effect, progression, equipment, AI musuh, dan balancing. Lanjutkan pengembangan map dan cerita setelah fondasi gameplay stabil.

Riwayat terdahulu tersedia di `Change Log/`. Isinya bersifat historis dan dapat berbeda dari kondisi saat ini. `DevTools/COMBAT_AUDIT.md` juga mencatat hasil pada saat pengujiannya.
