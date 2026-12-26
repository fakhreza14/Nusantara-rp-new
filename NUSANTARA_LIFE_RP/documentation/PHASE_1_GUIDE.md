# NUSANTARA LIFE RP — PHASE 1: NATIVE ANDROID FOUNDATION

Panduan lengkap menjalankan Phase 1 hanya menggunakan HP Android (tanpa PC/Laptop).

## 1. Aplikasi yang Dibutuhkan di HP Android
1. **Godot Engine (versi 4.3 atau terbaru)** — Unduh dari Google Play Store atau GitHub Releases resmi Godot (`godotengine.org`) APK Android Editor.
2. **ZArchiver** atau File Manager Android bawaan (untuk mengekstrak ZIP dan memindahkan folder proyek).

## 2. Cara Memasukkan Proyek ke Godot Android Editor
1. Ekstrak file `NUSANTARA_LIFE_RP_Phase1.zip` ke penyimpanan internal HP Anda, misalnya:
   `/storage/emulated/0/Documents/Godot/NUSANTARA_LIFE_RP/`
2. Pastikan di dalam folder tersebut langsung terdapat file `project.godot`.
3. Buka aplikasi **Godot Engine** di HP Android Anda.
4. Pada Project Manager, tekan **Import**.
5. Arahkan ke `/Documents/Godot/NUSANTARA_LIFE_RP/project.godot` lalu tekan **Select Current Folder** -> **Import & Edit**.
6. Jika muncul dialog konversi atau import aset awal (`icon.svg`), tunggu 2–5 detik hingga selesai.

## 3. Cara Menjalankan & Menguji di HP Android
1. Tekan tombol **Play (▶)** di pojok kanan atas Godot Android Editor.
2. Game akan otomatis masuk ke layar penuh (Landscape):
   - **Boot Screen**: Animasi logo Nusantara Life RP & inisialisasi Engine.
   - **Loading Screen**: Pemrosesan asinkron (`ResourceLoader.load_threaded_request`) ke Main Menu.
   - **Main Menu & Lobby 3D**:
     - Pilih **Masuk sebagai Guest** atau **Register / Login** (tersimpan di `user://`).
     - Geser layar di area kiri/tengah untuk memutar **Karakter 3D** 360 derajat.
     - Buka **Kustomisasi Karakter** untuk mengubah nama, postur, warna kulit, pakaian, celana, dan rambut secara real-time.
     - Buka **Pilih Server** untuk memilih target server regional (koneksi online aktif di Phase 6).
     - Buka **Pengaturan Grafis & Audio** untuk mencoba preset **LOW / MEDIUM / HIGH / ULTRA**, batas 30/60 FPS, dan slider audio.

## 4. Troubleshooting di Godot Android Editor
- **Jika muncul error shader/Vulkan pada HP lawas**:
  Buka `project.godot` -> ubah `renderer/rendering_method="mobile"` menjadi `renderer/rendering_method="gl_compatibility"`, lalu restart Godot.
- **Jika izin penyimpanan ditolak saat Import**:
  Buka Pengaturan HP -> Aplikasi -> Godot Engine -> Izin -> aktifkan **Kelola Semua File / Penyimpanan**.
