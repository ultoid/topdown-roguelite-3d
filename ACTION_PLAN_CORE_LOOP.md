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

**Status dasar selesai.** Cakupan tahap ini meliputi stat, basic dan heavy attack, serta defense pada tiga playstyle.

- [x] Samakan perhitungan stat menu karakter dan combat. Preview memakai rumus yang sama untuk ATK, MATK, HP, MP, defense, ASPD, dan critical, termasuk bonus equipment dan passive. Preview Dash.Cd mengikuti pengurangan dari poin AGI yang dialokasikan.
- [x] Uji pengaruh STR, VIT, AGI, INT, DEX, dan LUK pada statistik ketiga playstyle. Pengujian mencakup equipment, passive, preview alokasi sebelum konfirmasi, dan batas critical 0–100%. `Scenes/DevTools/core_loop_audit.tscn` memeriksa kenaikan ATK longbow sebesar 2 per poin DEX melalui menu.
- [x] Catat damage serta waktu serangan pertama untuk Fighter dengan pedang, Scout dengan longbow, dan Apprentice dengan staff.
- [x] Uji pemilihan defense pemain. Pada audit Witch, serangan sebesar 12 mengurangi 4 HP saat magic defense bernilai 8. Serangan fisik sebesar 12 mengurangi 12 HP saat physical defense bernilai 0.
- [x] Terapkan critical pada basic attack pedang, longbow, dan staff dengan peluang dari LUK dan pengali dari DEX. Uji peluang 0% dan 100% pada ketiga senjata.
- [x] Untuk loop saat ini, pertahankan hit berdasarkan arah, jarak, hitbox, dan penghalang, serta hindaran lewat timing roll. HIT/accuracy dan FLEE disimpan untuk evaluasi desain berikutnya.
- [x] Uji defense persentase pada satu dummy dengan pengurangan fisik 10% dan sihir 20%. Jalur uji mencakup basic longbow, basic staff, Mana Blast, dan Fire Bolt.
- [x] Uji defense pada satu Goblin melee acak per dungeon run. Goblin terpilih memakai 10% physical defense dan 20% magic defense serta ditandai tint merah tipis.
- [x] Playtest dungeon mengonfirmasi Goblin merah menerima damage lebih rendah dari pedang, longbow, dan staff.
- [x] Aktifkan critical untuk heavy attack ketiga senjata. Longbow menghitung charge maksimal 2× sebelum critical, dan Mana Blast menggulir critical sekali per target.

Penerapan critical pada hit skill langsung masuk ke pengembangan skill berikutnya.

### Baseline tiga playstyle

Uji headless pada 60 tick/detik dengan class awal, senjata Practice, dan target netral yang diam sejauh 2 m. Setiap percobaan memakai satu klik kiri. Waktu siap dihitung dari klik sampai pemain bisa menyerang lagi.

| Class dan senjata | Damage normal | Damage saat Critical 100% | Klik sampai kena | Klik sampai siap lagi |
| --- | ---: | ---: | ---: | ---: |
| Fighter · pedang satu tangan | 38 | 57 | 0,35 dtk | 0,60 dtk |
| Scout · longbow | 30 | 46 | 0,63 dtk | 0,95 dtk |
| Apprentice · staff | 28 | 43 | 0,28 dtk | 0,48 dtk |

### Uji damage berulang

Basic attack selama 6 detik pada dummy yang diam, dengan level awal dan Critical disetel ke 0% agar hasil dapat dibandingkan. Jarak diukur dari posisi awal. Input serangan diulang setelah pemulihan dan pengujian tidak memberi perintah mendekati target. Longbow berjangkauan 15 m dan staff 10 m.

| Playstyle | DPS pada 2 m | DPS pada 8 m | DPS pada 12 m |
| --- | ---: | ---: | ---: |
| Fighter · pedang | 63,3 | 0 | 0 |
| Scout · longbow | 30,0 | 30,0 | 30,0 |
| Apprentice · staff | 56,0 | 56,0 | 0 |

Uji pertahanan pada dummy yang sama menghasilkan basic longbow 30 → 27, basic staff 28 → 22, dan Mana Blast 42 → 33. Pada Critical 100%, Mana Blast menghasilkan 65 sebelum defense dan 52 setelah 20% magic defense. Fire Bolt memakai jalur hurtbox yang sama, sehingga pengurangan sihir diterapkan sekali. Konfigurasi yang sama dipasang pada satu Goblin melee acak di dungeon. Hit skill langsung dan hit lewat hurtbox memakai perhitungan defense yang sama. Aqua Blast memverifikasi jalur skill langsung pada audit. Damage berkala dari status mengikuti aturan statusnya.

Pengujian dapat dijalankan lewat `godot --headless --fixed-fps 60 res://Scenes/DevTools/stage4_combat_audit.tscn`.

**Kriteria selesai** mencakup stat yang sesuai deskripsi atau diberi status yang jelas, serta aturan damage fisik, sihir, critical, dan defense yang telah diputuskan dan diuji untuk combat dasar.

## 5. Pastikan state bertahan sesuai kebutuhan

- [x] Audit perpindahan scene dan game over. Kemenangan dan Ulangi Dungeon membawa progres serta HP, MP, dan EP. Coba Lagi setelah kalah membawa progres sesi dan mengisi HP, MP, serta EP.
- [x] Tetapkan progres yang bertahan. Level, EXP, koin, stat, class, skill, inventory, equipment, quick slot, resep, dan data kustomisasi ikut berpindah. Musuh, gerbang boss, peta yang terungkap, posisi, status sementara, serta cooldown dimulai ulang pada run baru.
- [x] Sambungkan Save Game di gerbang dan ruang istirahat. Simpan manual progres karakter beserta HP, MP, dan EP ke satu slot. Saat game dibuka kembali, muat slot tersebut dan mulai dari gerbang tanpa mengulang cutscene atau starter kit.
- [x] Uji proses Godot terpisah untuk awal tanpa save, simpan dari dua lokasi, buka ulang, pulihkan cadangan, tangani save rusak, lindungi versi lebih baru, dan pertahankan save saat penulisan gagal. Jalankan `godot --headless --script res://DevTools/character_save_audit.gd`.

**Selesai jika:** state bertahan atau direset sesuai aturan yang disepakati, termasuk setelah game ditutup bila save permanen termasuk cakupan.

## 6. Uji loop lengkap dan lakukan balancing awal

- [ ] Mulai dari kondisi pemain baru; selesaikan minimal dua pertarungan dengan satu peningkatan di antaranya.
- [ ] Uji sekali sebagai pemain biasa tanpa debug, lalu minta orang lain mencoba tanpa penjelasan selama memungkinkan.
- [ ] Catat apakah reward terlihat, menu mudah dipahami, peningkatan terasa, dan pemain tahu tujuan berikutnya.
- [ ] Sesuaikan angka dasar HP, damage, biaya Energy, EXP, dan reward berdasarkan hasil uji. Simpan catatan perubahan dan alasannya.
- [ ] Jalankan ulang pemeriksaan yang terdampak dan catat bug tersisa beserta tingkat prioritasnya.

**Selesai jika:** loop dapat diselesaikan konsisten, tidak ada bug penghambat atau kehilangan progres yang tidak sesuai aturan, dan masalah tersisa tercatat.

## Kelanjutan setelah pengembangan senjata

- Pedang satu tangan, longbow, dan staff sudah punya basic dan heavy attack yang dapat dimainkan. Witch menyediakan serangan magic untuk menguji defense pemain.
- Audit Tahap 4 sudah mencakup sinkronisasi stat menu dan baseline tiga playstyle. Critical basic dan heavy sudah aktif pada ketiga playstyle. Playtest Goblin dengan defense selesai. Critical pada hit skill langsung dijadwalkan saat pengembangan skill.
- Tahap 5 selesai. Save Game Aria menyimpan karakter, lalu game memuatnya di gerbang saat dibuka kembali.

## Urutan kerja

Kerjakan tahap 1–3 terlebih dahulu. Tahap 4 dan 5 mengikuti temuan audit serta keputusan desain, lalu tutup dengan tahap 6. Perbaiki bug prioritas tinggi segera saat ditemukan, kemudian ulangi pengujian yang relevan. Setelah kriteria selesai terpenuhi, lanjutkan ke vertical slice atau perluasan konten.
