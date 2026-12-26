# NUSANTARA LIFE RP — PHASE 2: CHARACTER & TOUCH CONTROLS

Panduan menguji karakter 3D, kamera third-person, dan kontrol touchscreen Android.

## Fitur Baru di Phase 2
1. **Karakter 3D dengan `Skeleton3D` & `AnimationPlayer`**:
   - Animasi skeletal: `idle`, `walk`, `run`, `sprint`, `jump`, `crouch_idle`, `crouch_walk`, `climb`, `sit`.
   - Warna kulit, baju, celana, dan rambut otomatis mengikuti kustomisasi Anda di Lobby!
2. **Kamera Third-Person Anti-Tembus (`SpringArm3D`)**:
   - Kamera otomatis menyesuaikan jarak saat dekat bangunan agar tidak menembus tembok.
3. **Kontrol Layar Sentuh Multi-Touch Android**:
   - **Joystick Kiri**: Dorong sedikit untuk **Jalan**, dorong penuh untuk **Lari**.
   - **Sisi Kanan Layar**: Geser jari untuk memutar kamera 360° (bisa bersamaan dengan joystick kiri).
   - **Tombol SPRINT / LOMPAT / JONGKOK / INTERAKSI**.
4. **Blok Kota Awal (`starter_city.tscn`)**:
   - Bangku Taman -> Dekati & tekan **DUDUK DI BANGKU**.
   - Menara Tangga -> Dekati & tekan **PANJAT TANGGA** (atau dorong ke tangga).
   - Gerbang Rendah -> Tekan **JONGKOK** untuk melewati kolong rendah.
   - Papan Kota -> Tekan **BACA PAPAN KOTA**.

## Cara Menguji di HP Android
1. Unduh ulang ZIP terbaru dari aplikasi ini (atau salin file Phase 2 ke folder `NUSANTARA_LIFE_RP` di HP Anda).
2. Buka proyek di **Godot Android Editor** → tekan **Play (▶)**.
3. Masuk sebagai Guest / Akun → tekan **MASUK KOTA**.
