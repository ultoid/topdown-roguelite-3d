# Catatan Pengembangan: Handle Sword / Sword Pivot

## Masalah
Handle spada tidak pas di telapak tangan karakter. Pivot model `w021.fbx` (Longsword) kemungkinan berada di ujung blade atau tengah blade, bukan di ujung handle. Offset posisi yang ada (`Vector3(-0.0078, -0.0023, -0.0004)`, rotasi Z `-0.855211`) terlalu kecil untuk menyesuaikan.

## Perubahan
File: `Scenes/Entities/Player/cassian_visual.tscn`

- Menambahkan node `SwordPivot` (Node3D) di antara `HandAttachment` dan `Slot_Weapon`.
- Struktur baru:
  ```
  HandAttachment (BoneAttachment3D, RightHand)
  └── SwordPivot (Node3D)        <-- baru, untuk offset pegangan
      └── Slot_Weapon (Node3D)
          └── Sword (w021.fbx)
              ├── w021 (Skeleton3D)
              ├── SwordTrailBase (Marker3D)
              └── SwordTrailTip (Marker3D)
  ```
- Semua path child diupdate ke `HandAttachment/SwordPivot/Slot_Weapon/...` (w021, SwordTrailBase, SwordTrailTip, Staff, w274, StaffTip, editable path).

## Langkah Selesai di Editor Godot
1. Buka `cassian_visual.tscn`.
2. Aktifkan `visible = true` pada node `Sword` sementara.
3. Pilih node `SwordPivot`, geser/putar dengan gizmo sampai handle spada pas di telapak tangan.
4. Simpan nilai `position` dan `rotation` ke scene.
5. Kembalikan `visible = false` pada `Sword`.

## File Terkait (belum diubah)
- `Scripts/Skills/sword_trail.gd` — trail sword, referensi `SwordTrailBase` / `SwordTrailTip`.
- `Scripts/Player/sword_hitbox.gd` — hitbox serangan sword.
