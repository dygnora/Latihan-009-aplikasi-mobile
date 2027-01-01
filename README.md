# NotificationApp (`Latihan 009 - Aplikasi Mobile`) — Proyek Akhir UAS

Aplikasi mobile berbasis Flutter yang mengintegrasikan seluruh materi praktikum ke dalam satu repositori (branch `main`):
1. **Firebase Authentication** (Login, Register, Logout & manajemen sesi).
2. **Push Notification (FCM + Local Notifications)** untuk kondisi **Foreground**, **Background**, dan **Terminated**.
3. **Integrasi REST API Backend (`notification_api`)** dengan **Firebase ID Token (`Authorization: Bearer`)**.
4. **Chatting ala WhatsApp** (daftar chat, ruang chat, centang status baca/terkirim, online presence, telepon, dan riwayat percakapan).
5. **Pelacak Lari (GPS Tracking)** menggunakan **OpenStreetMap (`flutter_map`)**, filter titik Haversine, split pace per km, foreground service Android, dan riwayat lari di server.
6. **CI/CD GitHub Actions** untuk analisis, pengujian otomatis, dan build **Release APK** otomatis.
7. **Automation UI Test menggunakan Maestro** (`.maestro/*.yaml`).

---

## 🔐 Akun Uji Coba (Test User)

Gunakan akun berikut untuk login dan melakukan pengujian aplikasi:

| Field | Nilai |
| :--- | :--- |
| **Email** | `testuser@example.com` |
| **Password** | `testuser` |

---

## ✨ Fitur Utama

- **Autentikasi & Registrasi (`AuthWrapper`, `LoginScreen`, `RegisterScreen`)**:
  - Login dengan Email & Password via Firebase Auth beserta validasi input & pesan error.
  - Registrasi akun baru (`createUserWithEmailAndPassword` + `updateDisplayName`) dan sinkronisasi profil ke MySQL (`POST /api/me/login`).
- **Dashboard Terintegrasi (`DashboardScreen`)**:
  - Sapaan profil mahasiswa, kartu **Chat** + badge belum dibaca, kartu **Lari** + total km & jumlah lari, statistik, aktivitas terbaru (gabungan chat & notifikasi), aksi cepat, dan panel info/FCM token/logout.
- **Notifikasi & Kotak Masuk (`NotificationService`, `InboxScreen`, `NotificationDetailScreen`)**:
  - Menangani notifikasi saat **Foreground**, **Background**, dan **Terminated**, lengkap dengan `BigPictureStyle`, zoom gambar fullscreen (`InteractiveViewer`), serta auto-refresh Kotak Masuk.
- **Chat ala WhatsApp (`ChatListScreen`, `ChatRoomScreen`, `ContactsScreen`)**:
  - Tema hijau WhatsApp (`#008069`), bubble custom tail (`BubblePainter`), pencarian chat, `client_id` idempoten, status sent/delivered/read, online/last-seen, serta tombol dial telepon (`url_launcher`).
- **Pelacak Lari GPS (`RunScreen`, `RunHistoryScreen`, `RunDetailScreen`, `RunTracker`, `LocationService`)**:
  - Peta OpenStreetMap langsung (`flutter_map`), kontrol **Start / Jeda / Lanjut / Finish / Simpan**, foreground service Android (`Sedang lari`) agar GPS tetap aktif saat layar mati, filter akurasi & kecepatan, split pace tiap km, riwayat pagination (`?before_id=`), serta detail rute di web admin `/runs`.

---

## 📂 Struktur Proyek

```text
├── .github/workflows/
│   └── build-apk.yml                # Pipeline CI/CD GitHub Actions (analyze, test, build APK, release)
├── .maestro/                        # Skrip pengujian UI end-to-end Maestro
│   ├── 01_buka_login.yaml           # UC-1: Buka aplikasi & validasi login kosong ditolak
│   ├── 02_toggle_password.yaml      # UC-2: Input kredensial & toggle visibilitas password
│   ├── 03_validasi_register.yaml    # UC-3: Navigasi ke Daftar Akun & validasi form register
│   └── 04_login_dan_notifikasi.yaml # UC-4: Login -> Dashboard -> Kotak Masuk Notifikasi -> Logout
├── assets/icon/app_icon.png         # Ikon aplikasi NotificationApp
├── lib/
│   ├── api/
│   │   ├── api_config.dart          # Base URL backend (--dart-define=API_BASE_URL) & timeout
│   │   └── api_service.dart         # Client REST API (profil, device, notif, chat, runs)
│   ├── auth/auth_wrapper.dart       # StreamBuilder status login Firebase Auth
│   ├── models/                      # activity.dart, app_notification.dart, chat.dart, run.dart, user_profile.dart
│   ├── screens/                     # dashboard, login, register, profile, inbox, chat_list, chat_room, contacts, run, run_history, run_detail
│   ├── services/
│   │   ├── location_service.dart    # Izin lokasi, stream GPS foreground service & geocoding
│   │   └── run_tracker.dart         # Logika Haversine, filter GPS, jeda, split & pace (pure Dart)
│   ├── utils/chat_format.dart       # Formatter tanggal & status online chat
│   ├── widgets/                     # chat_background, chat_widgets, dashboard_widgets, run_widgets
│   ├── firebase_options.dart        # Konfigurasi Firebase lintas platform
│   ├── main.dart                    # Entry point & init Firebase + NotificationService
│   ├── notification_detail_screen.dart
│   └── notification_service.dart    # Handler FCM Foreground/Background/Terminated
├── test/
│   ├── run_test.dart                # Unit test RunTracker, Haversine & model lari
│   ├── chat_test.dart               # Unit test model & format waktu chat
│   └── widget_test.dart             # Unit & widget test profil, notifikasi, login, register
├── golang/                          # Web FCM Sender lokal (port 8080)
├── screenshots/                     # Dokumentasi screenshot pengujian fitur
└── pubspec.yaml                     # Versi 1.3.0+5 & daftar dependensi
```

---

## 📱 Dokumentasi Screenshot Pengujian

### 1. Autentikasi, Dashboard & Notifikasi
| Login Screen | Dashboard | Kotak Masuk / Detail Notifikasi | Error State |
| :---: | :---: | :---: | :---: |
| ![Login Screen](screenshots/login_screen.png) | ![Dashboard User](screenshots/user_info_screen.png) | ![Detail Notifikasi](screenshots/notification_detail_screen.png) | ![Error State](screenshots/error_state.png) |

### 2. Pengujian Notifikasi (Web Sender, 3 Skenario & Zoom)
| Web Sender FCM | Skenario A: Foreground | Skenario B: Background | Skenario C: Terminated |
| :---: | :---: | :---: | :---: |
| ![Web Sender FCM](screenshots/fcm_sender_web.png) | ![Foreground Notification](screenshots/notif_foreground.png) | ![Background Notification](screenshots/notif_background.png) | ![Terminated Notification](screenshots/notif_terminated.png) |

| Zoom Gambar Notifikasi | Data User (Web Admin) | List Devices (Web Admin) |
| :---: | :---: | :---: |
| ![Zoom Gambar](screenshots/notification_image_zoom.png) | ![Data User](screenshots/data_users.png) | ![List Devices](screenshots/list_devices.png) |

### 3. Bukti Pengiriman Notifikasi Multi-Device (6 Devices)
| Device 1 | Device 2 | Device 3 | Device 4 | Device 5 | Device 6 |
| :---: | :---: | :---: | :---: | :---: | :---: |
| ![Device 1](screenshots/device_1.png) | ![Device 2](screenshots/device_2.png) | ![Device 3](screenshots/device_3.png) | ![Device 4](screenshots/device_4.png) | ![Device 5](screenshots/device_5.png) | ![Device 6](screenshots/device_6.png) |

### 4. Fitur UAS Tambahan (Chat >= 7 User, Pelacak Lari GPS, CI/CD & Maestro)
> Simpan bukti screenshot tambahan berikut ke folder `screenshots/` sesuai nama file di bawah ini saat dokumentasi UAS final:
- `screenshots/chat_users_history.png` — Bukti daftar minimal 7 user terdaftar dan riwayat percakapan WhatsApp-style.
- `screenshots/run_tracker_live.png` — Bukti pelacakan perjalanan/lari GPS nyata beserta rute pada peta OpenStreetMap.
- `screenshots/run_history_detail.png` — Bukti halaman Riwayat Lari & detail rute tersimpan di server.
- `screenshots/cicd_actions_passed.png` — Bukti workflow GitHub Actions berhasil (`Build APK` passed + Artifact).
- `screenshots/maestro_test_passed.png` — Bukti eksekusi skrip Maestro UI test di terminal.

---

## 🛠️ Panduan Menjalankan Aplikasi, Unit Test, & Maestro

### 1. Menjalankan Aplikasi & Unit Test Flutter
```bash
flutter pub get
flutter analyze
flutter test

# Jalankan di emulator/HP dengan URL backend custom (opsional)
flutter run --dart-define=API_BASE_URL=https://multitude-psychic-finer.ngrok-free.dev/api
```

### 2. Menjalankan Automation Test Maestro
Pastikan emulator / HP Android aktif dan terdeteksi (`adb devices`), lalu build & install APK debug:
```bash
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk

# Jalankan seluruh flow Maestro
maestro test .maestro

# Atau jalankan flow tertentu satu per satu:
maestro test .maestro/01_buka_login.yaml
maestro test .maestro/03_validasi_register.yaml
```
> **Catatan:** Flow `04_login_dan_notifikasi.yaml` membutuhkan emulator dalam kondisi belum login, terhubung internet, dan server backend aktif untuk sinkronisasi Dashboard. Jika dialog izin notifikasi Android muncul pertama kali, tutup/izinkan dialog sebelum menjalankan flow.

### 3. CI/CD GitHub Actions & Release APK
Workflow [build-apk.yml](.github/workflows/build-apk.yml) otomatis berjalan pada setiap `push` / `pull_request` ke branch `main` serta saat tag `v*` di-push:
1. `flutter pub get` → `flutter analyze` → `flutter test`.
2. Jika secret keystore (`ANDROID_KEYSTORE_BASE64`, `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_PASSWORD`, `ANDROID_KEY_ALIAS`) diisi di **Settings > Secrets and variables > Actions**, APK ditandatangani dengan keystore rilis; jika belum, otomatis memakai debug key agar pipeline tetap berhasil.
3. Build `flutter build apk --release --build-number="$GITHUB_RUN_NUMBER"` lalu unggah `NotificationApp.apk` sebagai Artifact (`app-release-apk`).
4. Push tag versi (misal `git tag v1.4.0 && git push origin v1.4.0`) otomatis menerbitkan file APK ke **GitHub Releases**.
