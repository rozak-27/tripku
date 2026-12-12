# TripKu 2.0 ✈️ — Aplikasi Perencana Perjalanan Lengkap (Flutter + Firebase)

Rencanakan perjalanan, susun itinerary dengan AI, lihat rute peta, hitung patungan (split bill), cek cuaca, simpan tiket offline, hingga abadikan jurnal kenangan dalam satu aplikasi.

## Daftar Fitur
- **Autentikasi & Cloud Sync** – Daftar, login, reset password (Firebase Auth), dan sinkronisasi real-time per pengguna di Cloud Firestore (kompatibel penuh dengan paket gratis **Spark Plan**).
- **Itinerary Otomatis dengan AI** – Masukkan destinasi, durasi, anggaran, dan gaya liburan (*Santai, Padat & Eksplor, Kuliner, Petualangan, Keluarga, Hemat*); draf itinerary tersusun otomatis (mendukung **Gemini API** maupun *Smart Planner* bawaan tanpa wajib API key).
- **Peta Itinerary Interaktif** – Toggle **Daftar / Peta Rute** menggunakan OpenStreetMap (`flutter_map`), menampilkan pin bernomor urut dan garis rute per hari + pencarian koordinat otomatis.
- **Patungan (Split Bill)** – Tambah peserta trip, pilih pembayar & peserta tiap pengeluaran, dan lihat hitungan otomatis **siapa membayar ke siapa**.
- **Dokumen & Tiket Offline** – Simpan kode booking (1-klik salin), tautan e-ticket, serta lampiran foto/PDF tiket, voucher hotel, paspor, dan asuransi dengan dukungan cache offline Firestore.
- **Cuaca Destinasi & Tanggal** – Prakiraan suhu min–maks & peluang hujan otomatis dari **Open-Meteo API** di tab Ringkasan.
- **Template Checklist per Jenis Trip** – Pilihan *Umum*, *Pantai*, *Gunung*, *Luar Negeri*, dan *Keluarga* (otomatis menyarankan template yang cocok dengan destinasi).
- **Template Itinerary 3 Hari per Destinasi** – 14 destinasi lengkap dengan contoh jadwal 3 hari & koordinat peta yang bisa langsung disalin ke trip.
- **Bagikan / Ekspor PDF** – Ekspor jadwal harian, ringkasan anggaran, rekap split bill, dan checklist ke dokumen PDF rapi siap cetak/kirim.
- **Jurnal Perjalanan** – Cerita harian, pilihan mood, momen terbaik, dan foto kenangan.
- **Statistik & Peta Jejak Perjalanan** – Total pengeluaran sepanjang waktu, jumlah trip, hari traveling, negara yang dikunjungi, serta peta pin seluruh perjalanan.
- **Wishlist Destinasi & Tabungan** – Tetapkan target tanggal berangkat dan pantau progres tabungan per destinasi impian.
- **Widget Hitung Mundur** – Banner hitung mundur *live* (Hari : Jam : Menit) di atas Beranda + **Android Home Screen AppWidget** (`TripKu Countdown`).

## Cara Menjalankan
```powershell
flutter pub get
flutter run -d edge   # atau jalankan di HP / Emulator Android
```
