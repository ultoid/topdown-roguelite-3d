# Nusvanir: Tales of The Dark Time

Game action RPG roguelite 3D dengan kamera top-down, dikembangkan menggunakan Godot. Dokumen ini menggabungkan ringkasan proyek, catatan teknis, dan panduan pengembangan.

## Status proyek

Fondasi core loop, audit Spear Goblin dan Minotaur, serta playtest ulang sudah selesai. Hasil dan keputusan balancing ada di [action plan core loop](ACTION_PLAN_CORE_LOOP.md).

Animasi lama telah dipindahkan ke arsip di luar direktori proyek. Skeleton `GeneralSkeleton` dipertahankan. Animasi aktif player meliputi idle, walk, run, pukulan, tendangan, lompat di tempat, dan roll. Animasi pedang satu tangan mencakup idle, tiga basic attack, dan heavy attack berputar. Longbow memiliki idle, draw, aim, dan recoil. Animasi senjata lain serta skill masih perlu disusun kembali.

## Menjalankan proyek

1. Buka `project.godot` dengan Godot **4.8 .NET**. Proyek menggunakan fitur C# dan renderer Forward Plus.
2. Untuk menguji combat tanpa memengaruhi map utama, buka `Scenes/DevTools/combat_audit_arena.tscn`, lalu tekan **F6**.
3. Tekan **F5** untuk membuka layar judul.
4. Jika scene diubah di luar editor, amankan perubahan yang belum disimpan sebelum memuat ulang scene dari disk.

Untuk menguji progresi Fighter level 1, buka `Scenes/DevTools/core_loop_arena.tscn` lalu tekan **F6**. Mulai dengan tangan kosong, kalahkan Goblin pertama, ambil gem EXP, lalu buka menu karakter (**C**) untuk memakai stat point dan mencoba Leather Armor. Cari Goblin kedua di ujung arena. Setup Fighter level 40 masih tersedia untuk debugging. Lihat [action plan](ACTION_PLAN_CORE_LOOP.md) untuk hasil audit dan pekerjaan berikutnya.

Pilih **New Game** untuk mulai di Desa Rimbun sebagai Fighter. Bekal awal berisi 5 Potion, 5 Ether, dan 5 Energy Drink, serta senjata latihan untuk ketiga class. Temui Tetua Jati untuk memilih class lain, Rana untuk memulihkan HP, MP, dan EP, atau Bima dan Tegar untuk berbelanja. Tekan tombol interaksi (bawaan **Q**) di dekat NPC.

Ikuti jalan ke utara dan berinteraksi dengan Penjaga Dungeon atau mulut gua untuk masuk. Kalahkan 12 musuh untuk membuka ruang Minotaur. Setelah menang, kamu menerima hadiah dan pindah ke ruang istirahat.

Dekati Aria di ruang istirahat dan tekan **Q** untuk kembali ke desa, mengulangi dungeon, mengganti class, atau memulihkan HP, MP, dan EP. Saat mengulang, kamu kembali ke gerbang dengan progres sesi yang sama dan musuh baru. Jika kalah, pilih **Coba Lagi** untuk kembali ke gerbang dengan HP, MP, dan EP penuh.

Pilih **Save Game** lewat Aria di desa, gerbang, atau ruang istirahat untuk menyimpan progres karakter dan HP, MP, serta EP saat itu. Pilih **Load Game** di layar judul untuk kembali ke safe zone tempat save dibuat. Save lama tanpa lokasi dimuat di gerbang. Slot utama ada di `user://character_save.json`. Jika save utama rusak, game mencoba memuat salinan sebelumnya dari `user://character_save.json.bak`.

Audit loop dapat dijalankan dengan `godot --headless --fixed-fps 60 --script res://DevTools/dungeon_loop_audit.gd -- Fighter`. Ganti `Fighter` dengan `Apprentice` atau `Scout` untuk menguji class lain.

Jalankan `godot --headless --script res://DevTools/character_save_audit.gd` untuk menguji save dan load dengan proses Godot terpisah.

Jalankan `godot --headless --fixed-fps 60 --script res://DevTools/town_loop_audit.gd` untuk menguji layanan desa, perjalanan melalui gua, dan perpindahan kembali dari ruang istirahat.

Peta desa dapat diedit di `Scenes/World/small_town.tscn`. Lima rumah menggunakan scene yang sama, dengan tekstur plester, kayu, dan genteng. Model warga dipasang sebagai anak `Visuals` pada tiap NPC. Ganti scene visual itu untuk mengganti model sambil mempertahankan dialog, layanan, dan posisi NPC.

### Model dan percakapan NPC desa

Tetua memakai Elder Topapa (`n521`), Raka memakai Soldier-Red (`n111`), Rana dan Sari memakai Villager-Maiden (`n022`), serta Bima, Tegar, dan Damar memakai Villager-Man-Green (`n011`). Aset dan informasi sumbernya ada di `Assets/Models/NPC/`. Scene visual memasang tekstur secara eksplisit. NPC memainkan animasi idle bawaan; Sari dan Damar berjalan bolak-balik pada lintasan pendek yang diatur lewat `wander_offset` di scene desa.

Percakapan desa memakai kamera over-the-shoulder, lampu wajah, dan panel di sisi kiri. NPC dan pemain saling menghadap; senjata pemain disembunyikan selama dialog dan dipulihkan setelahnya. Gameplay berhenti sementara animasi tetap berjalan; pengaturan ini dikelola oleh `Scripts/System/dialogue_animation_scope.gd`, yang juga digunakan oleh Aria. Logika interaksi desa berada di `Scripts/NPC/town_npc.gd`.

Pemeriksaan headless sudah mencakup pemuatan tekstur, animasi, arah NPC, lampu, kamera, pause, dan pemulihan senjata. Playtest visual masih diperlukan untuk memastikan pose, animasi jalan, pencahayaan, serta posisi panel pada berbagai ukuran layar.
## Mengedit dungeon

Buka `Scenes/Dungeons/horde_dungeon.tscn`. Node `DungeonLayout` berisi `Entrance`, `Floors`, `Walls`, dan `BossGate`. Tiap tile lantai atau dinding memiliki mesh dan collision sebagai anak, sehingga keduanya ikut bergerak saat node tile dipindahkan. Tile memakai ukuran 3 × 3 meter; duplikasikan dan pindahkan mengikuti grid agar data lantai minimap tetap selaras. Resource mesh, bentuk collision, dan material dipakai bersama; gunakan **Make Unique** sebelum mengubah salah satunya untuk satu tile saja.

Posisi spawn, batas ruangan minimap, ruang boss, dan gerbang masih memakai koordinat denah saat ini di script. Musuh biasa muncul dengan arah acak dan akan menghadap pemain saat mengejar atau menyerang. Jika bentuk ruangan diubah besar, sesuaikan juga `Scripts/World/dungeon_run.gd` dan `Scripts/UI/dungeon_minimap.gd`, lalu jalankan `Scenes/DevTools/dungeon_audit.tscn`.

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
- Basic attack tangan kosong dan pedang melompat ke musuh dalam radius 3 meter jika jalur tidak terhalang. Klik langsung pada musuh membuat player berlari mendekat, mengonsumsi EP seperti lari biasa.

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

Contoh rumus: `max_health = 50 + VIT × 10 + bonus_max_hp`; `max_energy = 50 + STR × 10`; `critical_damage_multiplier = 1.5 + DEX × 0.01`. Passive skill dan equipment dapat memengaruhi hasil akhir. `accuracy` dan bonus FLEE belum memiliki efek dalam combat. Critical chance dibatasi 0–100%. Serangan magic Witch memakai magic defense; jalur serangan magic lain masih perlu diaudit.

## Panduan animasi player

Struktur aktif menggunakan `AnimationTree` dengan `BaseStateMachine` dan clip di `AnimationPlayer` pada `visual_player`. State aktif mencakup `Idle`, `Walk`, `Run`, `Attack`, `HeavyAttack`, `Jump`, dan `Dash`. `Dash` digunakan untuk roll. Saat ini tidak ada pemisahan tubuh atas dan bawah yang aktif.

1. Impor FBX referensi ke folder proyek dan periksa skeleton serta clip animasinya di Godot.
2. Retarget ke `GeneralSkeleton` jika nama atau orientasi tulang berbeda. Referensi Mixamo saat ini diproses oleh script `DevTools/retarget_reference_*.gd`.
3. Simpan animasi hasil retarget sebagai resource mandiri, daftarkan di `AnimationPlayer`, lalu hubungkan ke state `AnimationTree` yang sesuai.
4. Uji pose, arah, loop, tinggi kaki, transisi, dan gerakan root di editor serta saat game berjalan. Periksa timing hitbox untuk animasi serangan.

Clip aktif dalam `gameplay_animations.res`: `idle`, `walk`, `run`, `punch`, `kick`, `jump`, dan `roll`. Pukulan, tendangan, lompat, dan roll berasal dari FBX referensi Mixamo. Retarget dan kualitas visual perlu diperiksa setiap kali sumber berubah.

Script `player.gd` memilih state berdasarkan jenis senjata dan memakai fallback untuk state yang belum tersedia. Jangan menambahkan Call Method Track hitbox tanpa menyesuaikan timer di `player_combat.gd`, karena kedua mekanisme dapat mengaktifkan hitbox dua kali.

## Panduan menambah konten

### Musuh

Nama dan tipe musuh: Goblin adalah enemy melee, Spear Goblin adalah enemy ranged, Minotaur adalah boss, dan Witch adalah enemy magic. Witch melayang, menembakkan energi berelemen kegelapan dalam jarak 7 meter, dan mundur ketika pemain mendekat dalam jarak 3,5 meter. Proyektil memakai magic defense dan terhenti saat menabrak penghalang. Nilai ini masih perlu balancing lewat playtest.


Aria tersedia sebagai `Scenes/Entities/aria_guide.tscn`. Posisinya dapat dipindahkan di scene dungeon; `interaction_range` dan tinggi melayang tersedia di Inspector. Pilihan layanan ada di `Scenes/UI/aria_services.tscn`.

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

`ItemData` menyediakan `weapon_type`, `weapon_scene_path`, bonus stat, dan atribut elemen. Pedang satu tangan menggunakan model `w021.fbx` pada `HandAttachment/Slot_Weapon`. Model muncul ketika item bertipe `sword` dipasang; item pedang lain masih memakai model yang sama. Longbow memakai model `w081.fbx` dan teksturnya pada tangan kiri. Basic attack memiliki tiga ayunan dengan jangkauan 2,1 meter; tekan serang lagi saat ayunan berlangsung untuk melanjutkan combo. Setelah jeda satu detik atau interupsi, combo kembali ke awal. Heavy attack pedang memakai 30 EP dan cooldown 2 detik. Serangannya berputar sambil maju hingga 3 meter, mengenai setiap musuh di area satu kali, dan terhalang dinding. Basic longbow melewati draw, aim, dan recoil, dengan jangkauan 15 meter. Panah terlihat saat aim dan dilepaskan dari posisi busur. Heavy longbow memerlukan 30 EP; tahan klik kanan saat aim selama maksimal 2 detik untuk menaikkan damage dari 1× hingga 2×, lalu lepas untuk menembak. Pengali critical diterapkan setelah damage charge dihitung. Saat menahan aim, pemain dapat bergerak dengan 50% kecepatan jalan. Durasi draw, jeda aim basic, dan recoil mengikuti attack speed; durasi charge penuh tetap 2 detik. Visual equipment lain masih perlu dibuat.

## Pengujian

Jalankan scene berikut dengan **F6**. Scene otomatis berhenti setelah mencetak hasil ke Output.

| Scene | Cakupan |
| --- | --- |
| `Scenes/DevTools/target_leap_audit.tscn` | Lari ke target, EP, lompatan 3 meter, dan penghalang |
| `Scenes/DevTools/aria_audit.tscn` | Jangkauan interaksi, melayang, heal, informasi, dan pergantian class |
| `Scenes/DevTools/bow_audit.tscn` | Equip dan tekstur busur, animasi, charge 2×, EP, dinding, dan pembatalan |
| `Scenes/DevTools/sword_heavy_audit.tscn` | Heavy pedang, gerakan maju, area, dinding, EP, dan pembatalan |
| `Scenes/DevTools/sword_combo_audit.tscn` | Equip pedang, idle, tiga serangan, dan satu hit per ayunan |
| `Scenes/DevTools/witch_audit.tscn` | Gerak mundur Witch, proyektil, dan defense fisik/magic |
| `Scenes/DevTools/movement_audit_automated.tscn` | Arah relatif kamera, berhenti, diagonal, dan state lari |
| `Scenes/DevTools/jump_roll_audit.tscn` | Lompat di tempat, pendaratan, dan roll |
| `Scenes/DevTools/unarmed_attack_audit.tscn` | Input dan damage basic/heavy attack tangan kosong |
| `Scenes/DevTools/action_rules_audit.tscn` | Arah hit, dinding, invulnerability roll, pembatalan, dan menu kontrol |
| `Scenes/DevTools/input_buffer_audit.tscn` | Buffer basic attack |
| `Scenes/DevTools/animation_inventory.tscn` | State, clip, dan nama bone animasi aktif |

Pengujian otomatis tidak menggantikan pemeriksaan visual atau playtest. Uji sudut sempit, tangga, tepi jurang, musuh dengan berbagai ukuran, kamera terhalang, targeting, serta respons input saat beberapa aksi terjadi berdekatan.

## Masalah dan pekerjaan terbuka

- Terrain3D dan demo-nya diarsipkan di luar proyek karena dungeon tidak memakainya. Audit headless terbaru tidak lagi menunjukkan error registrasi Terrain3D.
- Visual pedang dan longbow serta timing animasinya perlu playtest; visual equipment lain belum selesai.
- `soul_drain` pernah gagal mengenali target terkena curse karena pemeriksaan properti yang berbeda. Skill Heal juga menghasilkan error tween `Vector3`/`Color`. Keduanya masih perlu diperbaiki dan diuji.
- Catatan lama melaporkan perbedaan nama skin bind tulang jari. Pemeriksaan terakhir tidak menemukan nama bind yang hilang pada mesh yang diperiksa, tetapi deformasi jari tetap memerlukan verifikasi visual.
- Retargeting Explosive LLC ke Mixamo pernah dicoba melalui `DevTools/blender_retarget_explosive_to_mixamo.py`; hasil FBX belum diverifikasi. Ini terpisah dari clip Mixamo aktif saat ini.
- Audit seluruh skill, formula damage fisik/magic, status effect, progression, equipment, AI musuh, dan balancing. Lanjutkan pengembangan map dan cerita setelah fondasi gameplay stabil.

Riwayat terdahulu tersedia di `Change Log/`. Isinya bersifat historis dan dapat berbeda dari kondisi saat ini. `DevTools/COMBAT_AUDIT.md` juga mencatat hasil pada saat pengujiannya.
