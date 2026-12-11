# NotificationApp (`Latihan 009 - Aplikasi Mobile`) — v1.1.0

Aplikasi mobile berbasis Flutter yang mengimplementasikan autentikasi pengguna menggunakan **Firebase Authentication (Email & Password)**, integrasi **REST API Backend (`notification_api`)** menggunakan **Firebase ID Token (Bearer)**, notifikasi push menggunakan **Firebase Cloud Messaging (FCM)** + **Flutter Local Notifications**, arsitektur **Feature-Based Clean Architecture**, serta redesign UI/UX bertema **Amber** dengan dukungan **Mode Siang & Malam (Day & Night)**.

---

## 🔐 Akun Uji Coba (Test User)

Gunakan akun berikut untuk login dan melakukan pengujian aplikasi:

| Field | Nilai |
| :--- | :--- |
| **Email** | `testuser@example.com` |
| **Password** | `testuser` |

---

## 📱 Tangkapan Layar (Screenshots)

### 1. Autentikasi, Tema & Dashboard
| Login Screen | Dashboard & FCM Token | Night Mode (Amber Dark) | Error State |
| :---: | :---: | :---: | :---: |
| ![Login Screen](screenshots/login_screen.png) | ![Dashboard User](screenshots/user_info_screen.png) | ![Night Mode](screenshots/theme_dark_mode.png) | ![Error State](screenshots/error_state.png) |

### 2. Pengujian Notifikasi (Web Sender, 3 Skenario & Detail)
| Web Sender FCM (Golang) | Skenario A: Foreground | Skenario B: Background | Skenario C: Terminated |
| :---: | :---: | :---: | :---: |
| ![Web Sender FCM](screenshots/fcm_sender_web.png) | ![Foreground Notification](screenshots/notif_foreground.png) | ![Background Notification](screenshots/notif_background.png) | ![Terminated Notification](screenshots/notif_terminated.png) |

| Detail Notifikasi | Zoom Gambar Notifikasi |
| :---: | :---: |
| ![Detail Notifikasi](screenshots/notification_detail_screen.png) | ![Zoom Gambar](screenshots/notification_image_zoom.png) |

### 3. Bukti Pengiriman Notifikasi ke 6 Devices
| Device 1 | Device 2 | Device 3 |
| :---: | :---: | :---: |
| ![Device 1](screenshots/device_1.png)<br>*(Simpan `device_1.png`)* | ![Device 2](screenshots/device_2.png)<br>*(Simpan `device_2.png`)* | ![Device 3](screenshots/device_3.png)<br>*(Simpan `device_3.png`)* |

| Device 4 | Device 5 | Device 6 |
| :---: | :---: | :---: |
| ![Device 4](screenshots/device_4.png)<br>*(Simpan `device_4.png`)* | ![Device 5](screenshots/device_5.png)<br>*(Simpan `device_5.png`)* | ![Device 6](screenshots/device_6.png)<br>*(Simpan `device_6.png`)* |

### 4. Bukti Data User & List Devices (Web Admin)
| Data User | List Devices |
| :---: | :---: |
| ![Data User](screenshots/data_users.png)<br>*(Simpan `data_users.png`)* | ![List Devices](screenshots/list_devices.png)<br>*(Simpan `list_devices.png`)* |

#### Keterangan Screenshot
- [x] `screenshots/login_screen.png` — Tampilan halaman login (tema Amber).
- [x] `screenshots/user_info_screen.png` — Tampilan dashboard info akun dan kartu FCM Token beserta tombol **Salin Token**.
- [x] `screenshots/theme_dark_mode.png` — Tampilan aplikasi saat tombol bulan/matahari diklik ke **Mode Malam (Night Mode)**.
- [x] `screenshots/error_state.png` — Tampilan alert error ketika email/password salah.
- [x] `screenshots/fcm_sender_web.png` — Tampilan web sender Golang (`http://127.0.0.1:8080`) yang menunjukkan `Status: 200` setelah mengirim notifikasi.
- [x] `screenshots/notif_foreground.png` — Tangkapan layar notifikasi pop-up saat aplikasi sedang dibuka (**Skenario A**).
- [x] `screenshots/notif_background.png` — Tangkapan layar notifikasi di status bar saat aplikasi di-minimize (**Skenario B**).
- [x] `screenshots/notif_terminated.png` — Tangkapan layar notifikasi tetap muncul saat aplikasi sudah ditutup dari Recent Apps (**Skenario C**).
- [x] `screenshots/notification_detail_screen.png` — Tampilan halaman **Detail Notifikasi** (gambar utuh tanpa terpotong, badge, judul, isi pesan, dan payload data tambahan).
- [x] `screenshots/notification_image_zoom.png` — Tampilan zoom gambar fullscreen saat gambar pada detail notifikasi diklik.
- [ ] `screenshots/device_1.png` — Bukti notifikasi diterima di Device 1.
- [ ] `screenshots/device_2.png` — Bukti notifikasi diterima di Device 2.
- [ ] `screenshots/device_3.png` — Bukti notifikasi diterima di Device 3.
- [ ] `screenshots/device_4.png` — Bukti notifikasi diterima di Device 4.
- [ ] `screenshots/device_5.png` — Bukti notifikasi diterima di Device 5.
- [ ] `screenshots/device_6.png` — Bukti notifikasi diterima di Device 6.
- [ ] `screenshots/data_users.png` — Bukti daftar user terdaftar di Web Admin.
- [ ] `screenshots/list_devices.png` — Bukti daftar device & FCM token terdaftar di Web Admin.

---

## ✨ Fitur Utama (v1.1.0)

- **Integrasi REST API & Bearer Token (`ApiClient` + `ServiceLocator`)**:
  - Mengirim **Firebase ID Token** di header `Authorization: Bearer <id_token>` untuk seluruh endpoint `/api/me/...`.
  - Sinkronisasi login otomatis (`POST /api/me/login`), manajemen profil (`GET/PUT /api/me`), registrasi/hapus device FCM (`POST/DELETE /api/me/devices`), serta **Kotak Masuk** (`GET /api/me/notifications`, `PATCH .../read`, dan `PATCH .../read-all`).
  - Mendukung pergantian alamat server tanpa edit kode lewat `--dart-define=API_BASE_URL=...`.
- **Feature-Based Clean Architecture**:
  - Pemisahan layer `core`, `domain` (entities, repositories, use cases), `data` (models, datasources, repository implementations), dan `presentation` (pages, widgets) per fitur (`auth`, `dashboard`, `profile`, `notifications`).
- **Login Screen Beranimasi (`LoginScreen`)**:
  - Latar belakang gradasi dengan lingkaran cahaya amber mengambang (*ambient glow orbs*), logo mengambang, animasi masuk bertahap (*staggered entrance*), tombol gradasi dengan efek tekan (*press scale*), serta animasi *shake* saat terjadi error login.
- **Dashboard & Profil Mahasiswa (`DashboardScreen` & `ProfileScreen`)**:
  - Menampilkan avatar/inisial nama, **NIM**, **Program Studi**, **Angkatan**, **No. HP**, **Role**, banner pengingat jika profil belum lengkap, badge jumlah notifikasi belum dibaca, dan kartu **FCM Token** beserta tombol salin.
  - Form ubah profil dilengkapi validasi lokal serta penangkapan error per field dari server (`422` / `409`).
- **Kotak Masuk & Detail Notifikasi (`InboxScreen` & `NotificationDetailScreen`)**:
  - Daftar notifikasi dengan filter **Belum dibaca saja**, pull-to-refresh, tombol **Tandai semua dibaca**, dan indikator gambar.
  - Halaman **Detail Notifikasi** otomatis menandai dibaca (`PATCH /api/me/notifications/{id}/read`), menampilkan gambar utuh (`BoxFit.contain`) yang dapat diklik untuk **zoom fullscreen** (`InteractiveViewer` 0.8x–4.0x + *double-tap* 2.0x), serta payload data tambahan.
- **Push Notification 3 Skenario (`NotificationService`)**:
  - Listener klik notifikasi didaftarkan non-blocking sebelum `subscribeToTopic('kelas')` & `getToken()`, dengan retry navigasi jika `Navigator` masih mounting.
  - Menampilkan gambar **BigPictureStyle** di notification tray saat aplikasi **Foreground** (via `FilePathAndroidBitmap`) selain tray otomatis Android di **Background** & **Terminated**.
- **UI/UX Terpadu, Tema Amber Day/Night & Custom Icon**:
  - `AppHeaderBar` dan `AppBarActionButton` berbentuk pill seragam di seluruh halaman, layout responsif (`ResponsiveBody`), serta tombol toggle **Mode Siang / Mode Malam** (`ThemeToggleButton`).
  - Custom launcher icon Android dari `assets/icon/app_icon.png` melalui `flutter_launcher_icons`.
- **Web Sender FCM HTTP v1 (Alternatif Postman)**:
  - Tersedia 3 pilihan backend sender lokal di folder `golang/`, `python/`, dan `php/`.

---

## 📂 Struktur Proyek

```text
├── assets/
│   └── icon/
│       └── app_icon.png                            # Ikon aplikasi NotificationApp
├── lib/
│   ├── core/
│   │   ├── config/api_config.dart                  # Base URL (--dart-define) & timeout
│   │   ├── di/service_locator.dart                 # Dependency injection ringan
│   │   ├── errors/api_exception.dart               # Exception API & fieldErrors
│   │   ├── network/api_client.dart                 # HTTP client + Firebase Bearer token
│   │   ├── theme/
│   │   │   ├── app_theme.dart                      # Tema Material 3 Amber Siang & Malam
│   │   │   └── theme_controller.dart               # Pengelola state Mode Siang & Malam
│   │   └── widgets/
│   │       ├── app_header_bar.dart                 # AppBar seragam & tombol aksi pill
│   │       ├── error_state_view.dart               # Tampilan error standar + Coba lagi
│   │       ├── responsive_body.dart                # Pembatas lebar layar responsif
│   │       └── theme_toggle_button.dart            # Tombol toggle Day/Night beranimasi
│   ├── features/
│   │   ├── auth/presentation/
│   │   │   ├── pages/login_screen.dart             # Halaman login beranimasi
│   │   │   └── widgets/auth_wrapper.dart           # StreamBuilder status autentikasi
│   │   ├── dashboard/presentation/
│   │   │   ├── pages/dashboard_screen.dart         # Dashboard sinkron API & badge notif
│   │   │   └── widgets/
│   │   │       ├── profile_completion_banner.dart  # Banner lengkapi profil
│   │   │       └── profile_summary_card.dart       # Kartu ringkasan data mahasiswa
│   │   ├── profile/
│   │   │   ├── data/                               # Model DTO, datasource, repo impl
│   │   │   ├── domain/                             # Entity UserProfile, repo, use cases
│   │   │   └── presentation/pages/profile_screen.dart
│   │   └── notifications/
│   │       ├── data/
│   │       │   ├── datasources/                    # Remote datasource endpoint notif
│   │       │   ├── models/                         # AppNotificationModel
│   │       │   ├── repositories/                   # NotificationRepositoryImpl
│   │       │   └── services/notification_service.dart # Service FCM & BigPicture tray
│   │       ├── domain/                             # Entity AppNotification, repo, use cases
│   │       └── presentation/
│   │           ├── pages/
│   │           │   ├── inbox_screen.dart           # Kotak Masuk + filter + read-all
│   │           │   └── notification_detail_screen.dart
│   │           └── widgets/
│   │               ├── fcm_token_card.dart         # Kartu tampil & salin FCM Token
│   │               └── zoomable_notification_image.dart
│   ├── api/                                        # Barrel kompatibilitas ApiConfig & ApiService
│   ├── models/                                     # Barrel kompatibilitas UserProfile & AppNotification
│   ├── firebase_options.dart                       # Konfigurasi Firebase lintas platform
│   └── main.dart                                   # Entry point, init Firebase & AppTheme
├── test/widget_test.dart                           # Unit test model, use case & widget UI (9 tests)
├── golang/                                         # Web FCM Sender versi Golang (port 8080)
├── python/                                         # Web FCM Sender versi Python Flask (port 5000)
├── php/                                            # Web FCM Sender versi PHP (port 8000)
└── screenshots/                                    # Folder penyimpanan screenshot dokumentasi
```

---

## 🛠️ Prasyarat & Dependensi

Dependensi pada `pubspec.yaml` (`version: 1.1.0+2`):
- **Dart/Flutter SDK**: `^3.13.4`
- **`firebase_core`**: `^5.2.0` — Inisialisasi layanan inti Firebase.
- **`firebase_auth`**: `^7.1.0` — Autentikasi Email & Password + Firebase ID Token.
- **`firebase_messaging`**: `^17.1.0` — Penerimaan push notification FCM.
- **`flutter_local_notifications`**: `^23.0.4` — Menampilkan notifikasi pop-up & gambar `BigPictureStyle` saat aplikasi di foreground.
- **`http`**: `^1.6.0` — Komunikasi HTTP REST API & unduhan gambar notifikasi.
- **`cupertino_icons`**: `^1.0.8` — Ikon pendukung iOS style.
- **`flutter_launcher_icons`**: `^0.14.4` *(dev)* — Generator icon launcher Android.

---

## 🚀 Panduan Menjalankan Aplikasi

1. **Unduh dependensi Flutter**:
   ```bash
   flutter pub get
   ```
2. **Jalankan unit & widget test** *(opsional untuk verifikasi lokal)*:
   ```bash
   flutter test
   ```
3. **Jalankan aplikasi di emulator / HP Android**:
   - **Emulator Android** (default mengarah ke `http://10.0.2.2:5000/api`):
     ```bash
     flutter run
     ```
   - **HP Android fisik** (arahkan ke IP WiFi laptop atau URL HTTPS/ngrok backend `notification_api`):
     ```bash
     flutter run --dart-define=API_BASE_URL=http://192.168.1.10:5000/api
     ```
4. **Login menggunakan akun test**:
   - Email: `testuser@example.com`
   - Password: `testuser`
5. **Pastikan izin notifikasi disetujui** saat dialog izin muncul (Android 13+).

### Menjalankan Web Pengirim Notifikasi (Pengganti Postman)
1. Download private key **Service Account** dari Firebase Console (**Project Settings > Service accounts > Generate new private key**), lalu simpan sebagai `service-account.json` di dalam folder backend yang dipilih (file ini sudah diabaikan di `.gitignore`).
2. Pilih salah satu backend:
   - **Golang** *(disarankan, tanpa install library tambahan)*:
     ```bash
     cd golang
     go run .
     ```
     Buka di browser: `http://127.0.0.1:8080`
   - **Python (Flask)**:
     ```bash
     cd python
     pip install -r requirements.txt
     python app.py
     ```
     Buka di browser: `http://localhost:5000`
   - **PHP**:
     ```bash
     cd php
     php -S localhost:8000
     ```
     Buka di browser: `http://localhost:8000`

---

## 9. Pengujian 3 Skenario

### Persiapan Sebelum Pengujian
1. Jalankan aplikasi di perangkat/emulator Android (`flutter run`) dan pantau **Debug Console** (VS Code / Android Studio) atau `flutter logs`.
2. Login memakai akun uji coba (`testuser@example.com` / `testuser`) hingga masuk ke halaman **Dashboard**.
3. Buka panel **Info teknis: FCM Token**, lalu klik **Salin Token** (atau gunakan topic `kelas` karena aplikasi otomatis subscribe ke topic `kelas` saat `NotificationService.init()`).
4. Siapkan **Postman**, **Web Admin `notification_api`**, atau **Web Sender Golang** (`http://127.0.0.1:8080`) dengan payload FCM HTTP v1 berikut (mengacu pada langkah 8.4):

```json
{
  "message": {
    "token": "<TEMPEL_FCM_TOKEN_DARI_APLIKASI>",
    "notification": {
      "title": "Halo Mahasiswa",
      "body": "Notifikasi dari FCM",
      "image": "https://picsum.photos/600/300"
    },
    "android": {
      "priority": "high",
      "notification": {
        "channel_id": "high_importance_channel"
      }
    },
    "data": {
      "kategori": "pengumuman",
      "id_pesan": "001",
      "image": "https://picsum.photos/600/300"
    }
  }
}
```
> **Catatan URL Gambar:** Gunakan URL gambar langsung (`.jpg`, `.png`, `.webp`, atau endpoint gambar `https://picsum.photos/600/300`), bukan URL halaman artikel HTML.

---

### Skenario A — Aplikasi FOREGROUND (sedang dibuka)
1. Biarkan aplikasi **tetap terbuka dan aktif di layar** (halaman Dashboard).
2. Kirim payload 8.4 dari **Postman** atau klik **Kirim Notifikasi** dari **Web Sender Golang**.
3. **Hasil yang diharapkan**:
   - Notifikasi pop-up (*heads-up notification*) muncul di bagian atas layar lengkap dengan gambar `BigPictureStyle` (ditampilkan oleh `flutter_local_notifications` melalui `_showForegroundNotification()`).
   - **Debug Console** menampilkan log:
     ```text
     I/flutter: [FCM] Pesan FOREGROUND: Halo Mahasiswa
     ```
4. **Klik notifikasi** → aplikasi langsung membuka halaman **Detail Notifikasi** (`NotificationDetailScreen`) yang menampilkan gambar (bisa diklik untuk zoom), `title` (`Halo Mahasiswa`), `body`, serta daftar data tambahan (`kategori: pengumuman`, `id_pesan: 001`).

---

### Skenario B — Aplikasi BACKGROUND (di-minimize)
1. Tekan tombol **Home** pada HP/emulator agar aplikasi berpindah ke background (**jangan ditutup / swipe dari Recent Apps**).
2. Kirim ulang payload dari **Postman** atau **Web Sender Golang**.
3. **Hasil yang diharapkan**:
   - Notifikasi beserta preview gambar muncul di **status bar / notification tray** (ditampilkan otomatis oleh sistem Android menggunakan channel `high_importance_channel`).
   - *(Jika handler background dipicu, console juga mencatat `[FCM] Pesan BACKGROUND: ...`)*.
4. **Klik notifikasi** pada status bar → aplikasi kembali naik ke depan (*resumed*) dan otomatis membuka halaman **Detail Notifikasi**. **Debug Console** menampilkan:
   ```text
   I/flutter: [FCM] Dibuka dari BACKGROUND
   ```

---

### Skenario C — Aplikasi MATI (terminated)
1. Buka **Recent Apps**, lalu **swipe / geser aplikasi** untuk menutupnya sepenuhnya (status *terminated*).
   > **Catatan penting Android:** Jangan gunakan **Force Stop** dari menu *App Info / Settings*, karena *Force Stop* di Android akan memblokir seluruh background service & FCM sampai user membuka aplikasi lagi secara manual. Cukup swipe dari Recent Apps.
2. Kirim ulang payload dari **Postman** atau **Web Sender Golang**.
3. **Hasil yang diharapkan**:
   - Notifikasi **tetap muncul** di status bar / notification tray walaupun aplikasi dalam keadaan mati (`firebaseMessagingBackgroundHandler` yang diberi anotasi `@pragma('vm:entry-point')` berjalan di isolate terpisah dan sistem Android tetap menampilkan blok `notification`).
4. **Klik notifikasi** → aplikasi diluncurkan ulang dari awal dan setelah inisialisasi langsung membuka halaman **Detail Notifikasi** lewat `FirebaseMessaging.instance.getInitialMessage()`. **Debug Console** menampilkan:
   ```text
   I/flutter: [FCM] Dibuka dari kondisi MATI (terminated)
   ```

---

### Ringkasan Hasil Pengujian

| Skenario | Kondisi Aplikasi | Mekanisme Penampil Notif | Log Console Saat Diterima / Diklik | Hasil Klik Notifikasi |
| :--- | :--- | :--- | :--- | :--- |
| **A** | Foreground (dibuka) | `flutter_local_notifications` + `BigPictureStyle` (`onMessage`) | `[FCM] Pesan FOREGROUND: Halo Mahasiswa` | Membuka `NotificationDetailScreen` |
| **B** | Background (minimize) | Sistem Android (`notification` + `channel_id`) | `[FCM] Dibuka dari BACKGROUND` | Kembali ke app & buka `NotificationDetailScreen` |
| **C** | Terminated (mati) | Sistem Android + `@pragma('vm:entry-point')` | `[FCM] Dibuka dari kondisi MATI (terminated)` | App start & langsung buka `NotificationDetailScreen` |

---

## 📦 Build & Release APK

### Cara Build Release APK
Jalankan perintah berikut di root project:
```bash
flutter build apk --release
# Atau sertakan URL backend/ngrok tertentu:
flutter build apk --release --dart-define=API_BASE_URL=https://<domain-backend-anda>/api
```

### Lokasi & Detail Output APK
- **File APK Release**: `build/app/outputs/flutter-apk/NotificationApp.apk` (`51.3 MB`, otomatis disalin dari `app-release.apk` oleh Gradle hook di `android/app/build.gradle.kts`)
- **Versi Aplikasi**: `1.1.0+2` (`pubspec.yaml`)
- **Application ID / Package**: `com.example.latihan_009_aplikasi_mobile` (`android/app/build.gradle.kts`)
- **Signing Config**: Menggunakan debug signing key default agar APK release bisa langsung diinstall untuk pengujian (`signingConfig = signingConfigs.getByName("debug")`).
- **Instalasi ke HP Android**:
  1. Salin `build/app/outputs/flutter-apk/NotificationApp.apk` ke HP Android (atau install lewat ADB: `adb install build/app/outputs/flutter-apk/NotificationApp.apk`).
  2. Aktifkan izin **Install unknown apps** jika diminta, lalu install dan jalankan aplikasi.
  > **Catatan Git:** Folder `/build` di-ignore oleh `.gitignore`, jadi untuk membagikan file `NotificationApp.apk` ke orang lain / dosen, upload file tersebut ke menu **GitHub Releases** pada repository ini (tag `v1.1.0`).
