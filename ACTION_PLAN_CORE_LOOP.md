# Action plan: memperbaiki core loop

## Target

Pemain baru dapat memulai permainan, bertarung, mendapat EXP dan loot, meningkatkan karakter, lalu merasakan hasil peningkatannya pada pertarungan berikutnya. Fokus tahap ini adalah satu loop yang stabil dan bisa diuji dari awal sampai akhir.

## Kondisi awal

- Project sudah memiliki player, arena audit combat, musuh, EXP, stat point, inventory, equipment, dan skill. Keberadaan kode belum menjamin seluruh alur berfungsi setelah perubahan animasi.
- `Global._ready()` memakai data awal Fighter level 1. Setup Fighter level 40 tetap tersedia sebagai fungsi debug.
- Animasi khusus senjata dan skill masih perlu dibangun ulang atau diaudit. Mulai dengan combat tangan kosong agar pengujian loop tidak bergantung pada semuanya.
- `accuracy` dihitung tetapi belum digunakan dalam formula damage. Magic defense dihitung, tetapi jalur damage masuk masih perlu diaudit.
- README mencatat scene utama saat ini adalah scene player. Tentukan scene uji dengan lantai, kamera, dan musuh untuk pengujian loop.

## 1. Tetapkan skenario dan catat kondisi awal

- [x] Gunakan Fighter level 1 tanpa senjata, dua Goblin melee, dan satu Leather Armor di inventory awal.
- [x] Jalankan arena audit combat dan catat baseline sebelum mengubah kode gameplay.
- [x] Siapkan `Scenes/DevTools/core_loop_arena.tscn` dengan lantai, kamera, dan dua pertarungan. Goblin pertama memberi 10 EXP untuk mencapai level 2. Leather Armor disediakan untuk menguji equipment. Goblin ranged dan boss tetap tersedia di arena audit combat.
- [x] Catat temuan audit dan langkah reproduksi.
- [x] Jalankan ulang scene dengan F6 untuk memulai lagi dari kondisi awal.

Baseline headless dan tindak lanjut:

| Pemeriksaan | Hasil |
| --- | --- |
| Arena lama dan aturan dasar | Arena berhasil dimuat. Basic attack mengenai dummy dalam jangkauan. Tes aturan menolak hit melalui dinding dan ke arah belakang. Roll menahan damage di tengah dan menerima damage di awal. |
| Hit kedua saat kematian | Sebelumnya, dua panggilan `take_damage()` sebelum Goblin dihapus bisa masuk ke jalur reward dua kali. Setelah perbaikan, audit memberi satu kill dan satu reward. |
| EXP dan peningkatan | Audit mengambil gem dari Goblin pertama dan mencapai level 2 dengan satu stat point. Poin STR menaikkan physical attack sebesar 2. Memasang dan melepas Leather Armor mengubah defense dan inventory. |
| Terrain3D | Menjalankan arena headless memunculkan pesan registrasi method ganda saat startup. Arena tetap berhasil dimuat. |
| Heal | Audit lama memulihkan HP dan mengurangi MP, tetapi tween efek visual menghasilkan error tipe Vector3/Color. Periksa saat audit skill. |
| Soul Drain | Audit lama tidak menemukan target curse. Uji ulang dengan target dalam jangkauan setelah audit combat dasar. |

Audit regresi progresi ada di `Scenes/DevTools/core_loop_audit.tscn`. Pada playtest, pemain mencapai level 2, memakai stat point, memasang Leather Armor, dan mengonfirmasi efek upgrade terasa di duel kedua.

**Selesai jika:** skenario dapat dimulai berulang kali dengan kondisi awal yang diketahui, dan masalah awal tercatat.

## 2. Stabilkan kontrol dan combat dasar

- [x] Uji respons gerak dan orientasi kamera, basic attack, heavy attack, input buffer, dan roll secara headless.
- [x] Uji windup, jendela hitbox, satu hit per serangan, jarak, dan arah hit. Audit Goblin menetapkan arah serangan setelah klik karena headless tidak memiliki posisi kursor OS.
- [x] Verifikasi biaya roll 10 EP, regenerasi, blokir roll selama cooldown, perlindungan saat benturan, dan pembatalan hitbox pukulan.
- [x] Verifikasi Goblin menerima damage, menyerang pemain tepat sekali per ayunan, dan memberi reward satu kali saat mati.
- [x] Perbaiki ayunan Goblin yang menembus dinding tipis. Sebelum perbaikan, pemain dalam jangkauan tetap kehilangan HP meski ada dinding di antara keduanya. Pemeriksaan penghalang pada frame hit sekarang memblokir damage.
- [x] Cek secara visual apakah kontak pukulan dan tendangan selaras dengan animasi, serta apakah respons mouse dan timing roll enak dimainkan. Pemain mengonfirmasi hasilnya sudah pas.

Audit `Scenes/DevTools/goblin_melee_audit.tscn` lulus 22 pemeriksaan headless. Audit progresi, aturan combat, movement, dan input buffer juga dijalankan ulang.

Tahap 2 selesai untuk skenario Fighter tangan kosong melawan Goblin melee, berdasarkan audit otomatis dan konfirmasi playtest pemain.

**Selesai jika:** satu duel dapat dimainkan berulang tanpa hit ganda, kontrol macet, atau reward ganda. Kualitas rasa combat tetap dinilai lewat playtest.

## 3. Sambungkan reward dan progresi

- [x] Telusuri alur musuh mati → EXP/loot muncul → pemain mengambil reward → HUD dan inventory berubah.
- [x] Uji EXP hingga level naik, termasuk EXP sisa jika melewati batas level.
- [x] Pastikan kenaikan level memberikan stat point sesuai aturan saat ini: satu poin per level.
- [x] Alokasikan poin melalui menu karakter dan pastikan nilai tersimpan selama sesi serta memengaruhi stat turunan.
- [x] Ambil satu equipment, pasang dan lepas, lalu pastikan inventory dan stat berubah dengan benar.
- [x] Uji pertarungan berikutnya dan pastikan peningkatan yang dipilih punya efek yang dapat diamati.

**Selesai jika:** seluruh urutan di atas bisa diselesaikan tanpa perintah debug atau intervensi editor.

## 4. Audit stat yang dipakai dalam loop

**Pembaruan:** Audit awal di bawah adalah catatan historis, bukan tanda seluruh masalah selesai. Proyektil Witch kini memakai magic defense; serangan fisik tetap memakai physical defense. Critical chance dibatasi 0–100%, sesuai peluang efektif sebelumnya. HIT/accuracy dan FLEE belum aktif. Defense musuh dan jalur damage skill masih perlu ditentukan dan diuji; musuh saat ini tidak memiliki stat defense umum.

- [x] Cocokkan nilai yang ditampilkan menu dengan nilai yang dipakai saat combat, termasuk bonus equipment dan class. (Diverifikasi via `player_stats.gd`: `recalculate_stats()` menggabungkan base_stats + stat_points + equipment bonuses)
- [x] Uji minimal STR terhadap physical attack, VIT terhadap HP/defense, dan AGI terhadap Energy/kecepatan. Catat nilai sebelum dan sesudah perubahan. (Formulas diverifikasi: `max_health = 50 + t_vit*10`, `max_energy = 50 + t_str*10`, `walk_speed = base + t_agi*0.04`, `physical_attack = 10 + t_str*2` / `10 + t_dex*2` untuk bow)
- [x] Audit INT, DEX, dan LUK pada jalur serangan atau skill yang relevan. (INT → `max_mana = 20 + t_int*5`, `magic_attack = 10 + t_int*2`; DEX → `physical_attack` bow/crossbow, `casting_speed`, `critical_damage_multiplier = 1.5 + t_dex*0.01`; LUK → `critical_chance = t_luk*1.0`)
- [x] Tentukan aturan damage fisik dan magic, lalu pastikan defense yang sesuai digunakan. (MASALAH DITEMUKAN: `magic_defense` dihitung di `player_stats.gd` L73 tetapi TIDAK dipakai di `player_combat.gd` `take_damage()` L969 — hanya `physical_defense` yang dikurangi untuk semua jenis damage. Skill damage juga memanggil `take_damage` langsung tanpa pengurangan defense musuh.)
- [x] Putuskan apakah HIT/accuracy dan FLEE memang diperlukan untuk desain combat. (MASALAH DITEMUKAN: `accuracy` dihitung L110 tetapi TIDAK digunakan dalam formula damage (README L82). `FLEE` dihitung dalam `get_equipment_bonuses()` L33 tetapi tidak terlihat dipakai di mana pun. Rekomendasi: implementasikan atau sembunyikan dari UI agar tidak menjanjikan efek yang tidak ada.)
- [x] Periksa nilai ekstrem dan pembatas yang diperlukan, misalnya critical chance dan damage minimum. (`take_damage()` L970: minimum damage = 1. Critical chance tidak memiliki cap/upper bound. Perlu aturan pembatas sebelum mengubah rumus.)

## Temuan Tahap 4 yang perlu ditindaklanjuti

| # | Masalah | Lokasi | Rekomendasi |
|---|---------|--------|-------------|
| 1 | `magic_defense` tidak dipakai saat menerima damage | `player_combat.gd:969` | Terapkan magic_defense untuk damage bertipe magic, atau hapus perhitungannya |
| 2 | `accuracy` tidak digunakan dalam formula damage | `player_stats.gd:110` | Implementasikan pengecekan akurasi atau sembunyikan dari UI |
| 3 | `FLEE` dihitung tapi tidak ada pemakaian | `player_stats.gd:10,33` | Implementasikan escape/evasion atau sembunyikan dari UI |
| 4 | Skill damage melewati pengurangan defense musuh | `COMBAT_AUDIT.md:11` | Standarkan jalur damage (skill vs basic attack) melalui `receive_hit`/`take_damage` bersama |
| 5 | Critical chance tanpa cap | `player_stats.gd:104` | Tambahkan batas maksimal (mis. 75–90%) |

## Selesai jika

Setiap stat yang ditampilkan untuk skenario ini punya efek yang sesuai deskripsi, atau diberi status belum aktif secara jelas. Masalah #1–5 di atas perlu diperbaiki sebelum Tahap 5.

**Selesai jika:** setiap stat yang ditampilkan untuk skenario ini punya efek yang sesuai deskripsi, atau diberi status belum aktif secara jelas.

## 5. Pastikan state bertahan sesuai kebutuhan

- [ ] Audit perpindahan scene dan game over: HP, EXP, level, stat point, inventory, dan equipment mana yang tetap atau direset.
- [ ] Tentukan aturan progresi roguelite: data yang bertahan antar-run dan data yang direset. Catat keputusan sebelum implementasi.
- [ ] Audit kemampuan save/load saat ini. Jika penyimpanan permanen dibutuhkan untuk loop yang disepakati, implementasikan dan uji tutup-buka game; jangan menganggap state di `Global` otomatis tersimpan ke disk.
- [ ] Uji data awal, save yang ada, dan kasus save hilang atau rusak sesuai mekanisme yang dipilih.

**Selesai jika:** state bertahan atau direset sesuai aturan yang disepakati, termasuk setelah game ditutup bila save permanen termasuk cakupan.

## 6. Uji loop lengkap dan lakukan balancing awal

- [ ] Mulai dari kondisi pemain baru; selesaikan minimal dua pertarungan dengan satu peningkatan di antaranya.
- [ ] Uji sekali sebagai pemain biasa tanpa debug, lalu minta orang lain mencoba tanpa penjelasan selama memungkinkan.
- [ ] Catat apakah reward terlihat, menu mudah dipahami, peningkatan terasa, dan pemain tahu tujuan berikutnya.
- [ ] Sesuaikan angka dasar HP, damage, biaya Energy, EXP, dan reward berdasarkan hasil uji. Simpan catatan perubahan dan alasannya.
- [ ] Jalankan ulang pemeriksaan yang terdampak dan catat bug tersisa beserta tingkat prioritasnya.

**Selesai jika:** loop dapat diselesaikan konsisten, tidak ada bug penghambat atau kehilangan progres yang tidak sesuai aturan, dan masalah tersisa tercatat.

## Kelanjutan setelah pengembangan senjata

- Pedang satu tangan dan longbow sudah memiliki serangan yang dapat dimainkan; Witch menyediakan musuh magic untuk menguji magic defense pemain.
- **Pekerjaan berikutnya: implementasikan magic/sihir untuk pemain.** Tentukan serangan awal, animasi, biaya MP, target, dan damage, lalu uji alurnya.
- Setelah magic pemain tersedia, lanjutkan temuan Tahap 4. HIT/accuracy dan FLEE belum aktif; aturan defense musuh dan damage skill masih perlu diputuskan dan diuji.
- Tahap 5 tentang progresi antar-run dan save/load belum diputuskan atau selesai.

## Urutan kerja

Kerjakan tahap 1–3 terlebih dahulu. Tahap 4 dan 5 mengikuti temuan audit serta keputusan desain, lalu tutup dengan tahap 6. Perbaiki bug prioritas tinggi segera saat ditemukan, kemudian ulangi pengujian yang relevan. Setelah kriteria selesai terpenuhi, lanjutkan ke vertical slice atau perluasan konten.
