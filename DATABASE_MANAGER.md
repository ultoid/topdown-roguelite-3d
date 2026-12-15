# Database Manager

Dock **Database** di Godot menyediakan kategori Class, Skill, Item, Weapon, Armor, States, System, Type, dan Terms. Susunannya mengikuti kategori database RPG Maker MZ, disesuaikan dengan sistem action RPG proyek ini.

1. Klik kategori, lalu klik **Buka**.
2. Untuk Skill, Item, Weapon, dan Armor, pilih ID di daftar dan edit node pada Inspector. Data lama berasal dari scene database proyek. Weapon dan Armor tersimpan pada database item yang sama.
3. Untuk menambah data, tulis ID unik dengan huruf kecil, angka, dan garis bawah, lalu klik **Tambah**. Pada Class dan States, edit nilai baru melalui dictionary di Inspector.
4. Untuk Class, States, System, Type, dan Terms, buka grup yang sesuai pada resource di Inspector. Klik **Simpan** setelah selesai.

ID item dan skill adalah nama node. Jangan menggantinya tanpa memperbarui inventory, resep, dan referensi kode. Array nilai skill dimulai dari level 1.

## Batas integrasi

Stat dasar class dan multiplier elemen dipakai oleh game. Data item, equipment, serta skill yang sudah didukung tetap digunakan seperti sebelumnya. Field tambahan bergaya RPG Maker, termasuk formula damage, effects, traits, parameter curves, learnable skills, system settings, types, terms, dan state baru, saat ini hanya disimpan sebagai data desain. Field tersebut belum otomatis mengubah perilaku game. Skill baru memerlukan kode perilaku; class dan state baru juga memerlukan integrasi gameplay.

Data progres pemain belum disimpan ke disk. Database ini adalah data desain game, bukan save game pemain.
