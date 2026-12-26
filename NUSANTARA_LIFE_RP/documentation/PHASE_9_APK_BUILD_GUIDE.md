# NUSANTARA LIFE RP — PANDUAN LENGKAP PHASE 4–9 & EXPORT APK DI ANDROID

Seluruh sistem dari Phase 1 hingga Phase 9 telah tersedia di proyek ini.

## Ringkasan Fitur Lengkap (Phase 4–9)
- **Phase 4 (Open World 5 Distrik + Streaming)**:
  - **Downtown**: Gedung pencakar langit kaca PBR (jendela menyala saat malam), Mall, Bank, Polres, RS, Taman Pusat.
  - **Residential**: Komplek rumah Indonesia, Apartemen, Villa, dan Agen Properti.
  - **Industrial**: Pabrik, Gudang Logistik, Pelabuhan Kontainer, Bengkel Mekanik.
  - **Coastal**: Pantai pasir landai, Dermaga kayu, Hotel Pantai, Restoran, dan Laut luas.
  - **Countryside**: Pegunungan, hutan tropis, dan Desa Nusantara.
  - **WorldStreamer** aktif otomatis memuat & menonaktifkan detail distrik jauh demi efisiensi RAM Android.
- **Phase 5 (Berenang & Menyelam)**:
  - Berjalan masuk ke pantai selatan (`COASTAL`), karakter otomatis berenang di permukaan air laut berombak (`ocean_water.gdshader`).
  - Gunakan tombol **▼ SELAM** dan **▲ NAIK** saat di air; perhatikan bar **OKSIGEN MENYELAM**.
- **Phase 6 (Multiplayer Client-Server Nyata)**:
  - Buka **ROLEPLAY → Tab MULTIPLAYER** untuk **Host Server** langsung dari HP (via Wi-Fi/Hotspot) atau **Gabung ke IP Server** (`ENetMultiplayerPeer` port `7777`), lengkap dengan avatar pemain lain, sinkronisasi kendaraan/motor jarak jauh, nama di atas kepala, dan **CHAT**.
  - Untuk server cloud 24 jam, jalankan scene `res://scenes/multiplayer/dedicated_server.tscn` di server Godot `--headless`.
- **Phase 7 (Roleplay & Ekonomi)**:
  - Buka **ROLEPLAY** di pojok kanan atas HUD untuk mengambil misi **Sopir Taksi, Kurir Paket, Mekanik, Polisi, Medis**, transaksi **Bank**, belanja **Toko & Tas**, serta membeli/memanggil **7 jenis Kendaraan** dan **Rumah**.
- **Phase 8 (Grafik Realistis V8 & Optimasi Android)**:
  - Material PBR realistis, manusia proporsional & rambut/pakaian, interior kendaraan lengkap dengan spion & lampu, siklus waktu dinamis (Pagi, Siang, Golden Hour, Senja, Malam, Dini Hari), dan cuaca hujan/badai dengan jalan basah reflektif serta petir.
  - Preset grafis **LOW / MEDIUM / HIGH / ULTRA** + **Dynamic Resolution & Auto-FPS Scaler** (`30–60 FPS` stabil) melalui menu **PENGATURAN**.
  - Bisa diuji langsung melalui tombol **MENU → SIANG / SORE GTA / MALAM / HUJAN**.

## Cara Export Menjadi File .APK Langsung dari HP Android (Tanpa PC)
1. Buka proyek di **Godot Android Editor**.
2. Buka menu **Editor → Kelola Templat Ekspor (Manage Export Templates)** dan tekan **Unduh dan Pasang (Download and Install)** langsung dari HP (butuh ~800MB–1GB ruang kosong).
3. Masuk ke menu **Proyek → Ekspor (Project → Export)**. Preset **Android** dari `export_presets.cfg` sudah tersedia.
4. Catatan keterbatasan keystore di Android:
   - Untuk uji coba instal di HP sendiri (**Debug APK**), biarkan pengaturan Debug Keystore default Godot atau aktifkan opsi **Export With Debug** saat menekan **Ekspor Proyek (Export Project)** → simpan `NusantaraLifeRP_v8.apk` ke folder `/Documents/`.
   - Untuk rilis Play Store (**Release APK/AAB** yang membutuhkan `keytool` JDK desktop), Anda bisa menggunakan aplikasi **Termux** di Android (`pkg install openjdk-17` lalu jalankan `keytool -genkey -v -keystore release.keystore ...`) tanpa memerlukan PC.
5. Buka file `.apk` hasil ekspor lewat File Manager Android → **Pasang (Install)** untuk memainkannya sebagai aplikasi Android fullscreen mandiri.
