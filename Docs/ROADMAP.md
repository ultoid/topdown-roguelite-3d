# Rencana pengembangan Nusvanir

## Checkpoint · 2 Januari 2027

Greybox [24 NPC Avalerion](../Scenes/DevTools/avalerion_npc_showcase.tscn) sudah disesuaikan dengan concept art Busana 01–05 dan lembar karakter. Proporsi chibi, rig dan tekstur piksel mengikuti gaya FFIII. Mata Avesari berwarna emas. Anak perempuan dan Lumina Warden memakai adaptasi busana kelompoknya.

- Warga mendapat tunik, jubah, gaun berlapis, kepang dan ikat pinggang kain. Penempa Suci mendapat kulit terang, rambut pendek, celemek bertali, sarung tangan dan sabuk perkakas.
- Perajin Cahaya membawa lentera bersayap. Pemusik memakai selendang dan membawa lira. Diplomat memakai mantel panjang, celana putih dan sepatu bot emas.
- Paladin dan empat Bastion memakai medali bahu bundar tanpa kalung. Senjata tiap pasukan dibedakan, termasuk kapak Maris. Darius mendapat pedang dan pelindung bahu bersayap.
- Pendeta membawa tongkat matahari dan kitab. Sage Luna memakai aksen biru tua. Lumina mendapat jubah, halo dan sayap berlapis untuk Invictus.
- Kamera, pencahayaan, jarak baris dan tinggi label showcase disesuaikan. Semua 24 NPC diperiksa di Godot 4.8. Sambungan tangan enam model diperbaiki dan diuji dengan rotasi pergelangan. Pemeriksaan dilakukan di showcase sebelum integrasi swarm.

## Checkpoint · 1 Januari 2027

Revamp seluruh tujuh skill aktif Fighter selesai setelah pembaruan **Fatal Smash** (targeting lokasi `5 m` dengan slow-mo `0,25x`, damage berbasis jarak, lontaran musuh, dan VFX hentakan area) serta **Implosion** (tarikan pusaran `5 m` dengan cek dinding, lompat-hentak, damage ringan, dan stun `2,5` detik). Audit [`fatal_smash_audit.gd`](../DevTools/fatal_smash_audit.gd), [`implosion_audit.gd`](../DevTools/implosion_audit.gd), `stage4_combat_audit`, dan `core_loop_audit` lulus.

## Checkpoint · 31 Desember 2026

Horizontal slice awal untuk **Character Select 3D** (berlatar Kastil Avalerion low-poly) dan **sistem party 2 karakter** ([Hector](../Scenes/Entities/Player/hector_visual.tscn) & [Cassian](../Scenes/Entities/Player/cassian_visual.tscn)) sudah berjalan end-to-end. Pemain dapat memilih hero pembuka, bertukar kontrol secara langsung (`Tab`), dibantu AI follower saat bertarung, mengatur kedua hero lewat Party Menu dengan shared inventory, serta menyimpan dan memuat progres party.

## Checkpoint · 30 Desember 2026

[Cassian v10](../Scenes/Entities/Player/cassian_visual.tscn) sudah menjadi pemain utama. Bentuk, pakaian, warna, dan aksesori dikunci untuk tahap berikutnya. Gunakan model ini sebagai acuan skala dan keterbacaan karakter dari kamera top-down.

Alur yang tersedia sekarang dimulai dari New Game di Desa Rimbun. Pemain bisa memilih class, membeli perlengkapan, menyimpan progres, memasuki dungeon, mengalahkan Minotaur, dan kembali ke desa. Alur ini menjadi acuan untuk menguji mekanik di setiap bagian cerita.

## 1. Hector

- Cocokkan profil Hector dan konsep visual di `Nusvanir/05_Karakter & Tokoh Penting/10_Tokoh_Utama/Hector.md` serta `Nusvanir/Concept Art/` dengan bab yang akan dimainkan. Pada pembukaan Prologue, Hector adalah Paladin. Profil Death Knight menggambarkan fase lain.
- Tentukan siluet, perlengkapan, dan peran Hector dalam pertarungan. Uji model bersama Cassian pada jarak kamera permainan, termasuk saat keduanya bergerak dan menyerang.
- Periksa genggaman senjata, jangkauan serangan, dan keterbacaan gerakan sebelum mengunci model.

## 2. Musuh Nusvanir

- Pilih musuh dari `Nusvanir/07_Bestiary/` berdasarkan lokasi, peran dalam cerita, dan tantangan yang diberikan. Daftar spesies masih terbuka.
- Untuk setiap musuh, catat cara mendekati pemain, tanda sebelum serangan, jangkauan, waktu pemulihan, dan peluang serangan balasan. Uji satu lawan satu lalu dalam kelompok.
- Uji respons pemain dengan Fighter, Apprentice, dan Scout. Periksa apakah pemain bisa mengenali ancaman, menghindar, dan membalas tanpa menebak.

## 3. Greybox permainan utuh

Targetnya satu jalur yang bisa dimainkan dari **New Game sampai akhir cerita** dengan model, tekstur, dan lingkungan sementara. Gunakan horizontal slice untuk menguji kualitas pertarungan pada satu bagian yang mewakili permainan, lalu terapkan hasilnya ke seluruh jalur.

1. Petakan pembuka, tujuan setiap bab, perpindahan lokasi, pertemuan penting, dan akhir cerita dari `Nusvanir/08_Story/`. Tentukan hubungan Desa Rimbun dengan jalur cerita itu.
2. Hubungkan semua bagian dengan geometri sederhana, penanda tujuan, dialog sementara, dan checkpoint. Setiap bagian harus punya jalur masuk, kondisi selesai, dan jalan keluar.
3. Tempatkan pertarungan, hadiah, dan pilihan perkembangan karakter. Pastikan pemain bisa merasakan pengaruh skill, equipment, dan peningkatan stat pada pertemuan berikutnya.
4. Jalankan playtest penuh dari save baru. Catat durasi, titik pemain tersesat, kematian, hambatan progres, dan bagian pertarungan yang terasa berulang.

### Kriteria playtest

- Pemain dapat mencapai akhir melalui kontrol normal tanpa perintah debug atau lompat scene.
- Tujuan berikutnya terbaca setelah dialog, kemenangan, perpindahan lokasi, dan pemuatan save.
- Serangan dasar, serangan berat, skill, dan roll punya kegunaan yang jelas. Tanda serangan musuh memberi waktu untuk bereaksi.
- Kekalahan memungkinkan pemain mencoba lagi. Save dan pemuatan ulang mempertahankan progres, perlengkapan, dan hadiah.
- Akhir cerita punya kondisi selesai yang jelas. Perbaiki hambatan gameplay sebelum memoles aset dan tekstur.
