# Audit awal combat

Arena: `res://Scenes/DevTools/combat_audit_arena.tscn`. Buka scene di Godot dan jalankan scene tersebut (F6). Arena menggunakan player, dummy, musuh melee, dan musuh ranged yang ada di proyek. Scene utama tidak diubah.

## Hasil pemeriksaan

- Dummy gagal dimuat karena signature `take_damage` berbeda dari parent. Signature dan penerusan knockback sudah diperbaiki.
- Musuh ranged mencari `MeshInstance3D` yang tidak ada pada scene. Referensi visual sudah diarahkan ke node `Visuals` yang ada.
- Saat arena dijalankan, `Slot_Weapon` tidak ditemukan dan `PlayerVisual` melaporkan `GeneralSkeleton` tidak ditemukan. Scene player sedang memiliki perubahan lokal, sehingga struktur dan maksud perubahan tersebut perlu diperiksa sebelum memperbaiki sistem equipment atau animasinya.
- `soul_drain` memeriksa properti `player.status_manager` pada musuh, sedangkan pelaksanaan skill memeriksa `status_manager`. Perlu uji runtime dan perbaikan.
- Banyak skill memanggil `take_damage` langsung; `EnemyHurtbox.receive_hit` memiliki aturan invulnerability dan pengurangan damage tersendiri. Perlu menentukan jalur damage bersama dan memeriksa kompatibilitas tiap jenis musuh.
- Timer basic attack selalu menjadwalkan aktivasi hitbox. Animation Method Track juga dapat memanggil fungsi yang sama. Perlu memeriksa animasi yang dipakai dan menguji apakah keduanya memicu hit ganda.
- Damage masuk pada player mengurangi physical defense; belum ada parameter jenis damage pada jalur tersebut. Magic defense dihitung, tetapi perlu ditelusuri pemakaiannya sebelum menentukan formula baru.
- Musuh melee mengatur ulang attack cooldown menjadi 5 detik saat terkena damage. Uji apakah serangan berulang membuatnya tidak bisa membalas.
- Status kebal memakai boolean bersama dan beberapa timer. Efek yang bertumpuk perlu diuji agar timer lama tidak mengakhiri efek lain.

## Pemeriksaan manual berikutnya

1. Pastikan player dan senjata tampil benar, lalu uji satu ayunan pada dummy dari beberapa jarak.
2. Bandingkan jumlah hit dan timing dengan animasi; uji juga serangan yang diinterupsi.
3. Uji serangan, proyektil, dan skill terhadap dummy, melee, dan ranged. Catat HP sebelum dan sesudah.
4. Uji dash dan skill kebal secara terpisah dan bertumpuk; periksa kapan damage kembali berlaku.
5. Uji biaya MP/EP, cooldown, curse dan Soul Drain, termasuk target tidak tersedia.
6. Uji pergantian equipment dan perubahan stat; tentukan perilaku yang diinginkan sebelum mengubah formula.

## Hasil uji otomatis

Scene `res://Scenes/DevTools/combat_audit_automated.tscn` menjalankan pengujian dalam proses game terpisah. Pengujian menghentikan physics player dan musuh aktif agar nilai damage terisolasi; karena itu cooldown tidak dihitung mundur dalam uji ini.

- Lulus: dummy menerima 20 damage netral dari panggilan `take_damage(20)`.
- Lulus: player menerima 20 damage dari serangan netral setelah pengurangan physical defense pada nilai uji.
- Lulus: player tidak menerima damage ketika `is_dashing` atau `is_invincible` aktif. Durasi dan tumpang tindih efek belum diuji.
- Lulus pada satu percobaan: basic attack tanpa senjata menghasilkan satu hit 78 damage pada dummy di posisi dekat. Pada jarak 12 meter, dummy tidak menerima damage. Ini belum membuktikan semua arah, animasi, senjata, atau interupsi.
- Gagal: Soul Drain menampilkan `Tidak ada target curse!` walaupun dummy memiliki curse. Tidak ada damage dan cooldown tidak dimulai.
- Campuran: Heal memulihkan 26 HP dan menghabiskan 20 MP; pemanggilan berikutnya ditolak karena cooldown. Namun muncul error `Type mismatch between initial and final value: Vector3 and Color` pada tween skill Heal, diikuti error tween kosong. Penurunan cooldown terhadap waktu belum diuji.
- Startup tetap mencatat lima error registrasi anggota Terrain3D dan peringatan bahwa `GeneralSkeleton` tidak ditemukan. `Slot_Weapon` juga tidak ditemukan.

## Batas pengujian

Pengujian berjalan melalui MCP Godot secara headless selama 12 detik waktu game. Tidak ada verifikasi visual, input pengguna, respons musuh aktif, efek animasi, atau keseimbangan secara interaktif. Pemeriksaan ini bukan pengujian menyeluruh seluruh class dan senjata.
