# Striv

Aplikasi Flutter (Android & Web) untuk membantu persiapan UTBK-SNBT, TKA, dan Sekolah Kedinasan 2027 secara terstruktur dan offline-first.

## Fitur

- **Beranda & Fokus (`JourneyTab`)**
  - Target harian, strip konsistensi 7 hari, dan hitung mundur jadwal ujian.
  - Timer sesi fokus (Pomodoro akademik dan latihan fisik) dengan dukungan `WakelockPlus` serta notifikasi lokal.
  - Micro-drill 60 detik (Pauli, Kecermatan huruf/angka hilang, dan Hitung Cepat).
  - Rekomendasi prodi PTN dan Sekolah Kedinasan berdasarkan simulasi skor menggunakan dataset lokal (`assets/passinggrade.json` dan `assets/kedinasan.json`).

- **Pencatatan Skor & Fisik (`LogTab`)**
  - **UTBK-SNBT:** 7 subtes (`PU`, `PPU`, `PBM`, `PK`, `LBI`, `LBE`, `PM`) dengan batas maksimal 1000 per subtes.
  - **TKA:** Pilihan Saintek, Soshum, Campuran, atau mapel custom pada rentang skor 200-800.
  - **SKD CAT & Psikotes:** Pengecekan ambang batas BKN (`TWK >= 65`, `TIU >= 80`, `TKP >= 166`) dan pencatatan skor psikotes.
  - **Samapta A & B:** Perhitungan skor lari 12 menit, pull-up/chinning, sit-up, push-up, shuttle run 6x10 m, dan renang 25 m (pria dan wanita), lengkap dengan rencana latihan mingguan dan checklist kesehatan.

- **Grafik & Analitik (`AnalyticsTab`)**
  - Tren skor bulanan (`LineChart`), pemetaan jam belajar vs skor (`ScatterChart`), dan radar kemampuan (`RadarChart`) per jalur.

- **Silabus & Catatan (`SyllabusTab`)**
  - Checklist progres materi per subtes, penyimpanan tautan belajar, dan catatan evaluasi kesalahan soal.

- **Profil & Backup (`ProfileTab`)**
  - Pengaturan target PTN/Kedinasan, jadwal pengingat harian, pilihan palet warna, kartu progres yang bisa diekspor ke PNG, serta ekspor/impor data dalam format JSON.

## Menjalankan Secara Lokal

Pastikan Flutter SDK sudah terpasang, lalu jalankan perintah berikut di folder `striv-app`:

```bash
flutter pub get
flutter analyze
flutter run -d web-server --web-port 8080 --web-hostname localhost
```

## Build APK (Android)

```bash
flutter pub get
flutter build apk --release
```
