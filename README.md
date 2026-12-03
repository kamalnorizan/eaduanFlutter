# e-Aduan

Aplikasi mudah alih Flutter untuk saluran rasmi aduan awam.

## Base URL API

Default: `https://aduan.akaun2u.my`. Tukar semasa run/build:

```sh
flutter run --dart-define=BASE_URL=http://myapi.test
flutter build apk --dart-define=BASE_URL=https://aduan.akaun2u.my
```

Base URL ialah hos sahaja; laluan dalam `lib/core/config/api_paths.dart`
sudah bermula dengan `/api/v1`.

## Status pengesahan respons API (auth)

| Endpoint | Status | Struktur |
|---|---|---|
| `POST /login` 200 | Disahkan | `{data:{uuid,name,email,role,created_at}, token, token_type}` |
| `POST /login` 422 | Disahkan | `{message, errors:{email:[...]}}` |
| `GET /me` 200 | Disahkan | `{data:{...user}}` |
| `GET /me` 401 | Disahkan | `{message:"Unauthenticated."}` |
| `POST /logout` | Disahkan | 204 tanpa kandungan |
| `POST /register` 422 | Disahkan | ralat pengesahan kata laluan pada kunci `password` |
| `POST /register` berjaya | **Menunggu contoh** | diandaikan sama seperti login; jika tiada `token`, pengguna diminta log masuk |
| 429 (login/register) | **Menunggu contoh** | dikendalikan secara generik; `Retry-After` dibaca jika ada |

### Aduan (disahkan 2026-12-02)

| Endpoint | Struktur / tingkah laku |
|---|---|
| `GET /categories` | `{data:[{uuid,name,description}]}` |
| `GET /complaints` | `{data:[...], links, meta:{current_page,last_page,per_page,total}}`; `per_page` maks 50; penapis tidak sah diabaikan (tiada 422) |
| Item aduan | `uuid,title,description,location(null),status,status_label,category{...},images_count,created_at,updated_at` |
| `GET /complaints/{uuid}` | item + `images:[{uuid,url,url_expires_at,created_at}]` + `responses:[{uuid,message,responder_name,created_at}]` |
| Gambar | URL bertandatangan, tanpa token, sah 30 minit (403 selepas itu) |
| 404 | mesej Inggeris teknikal; aplikasi memaparkan mesej sendiri |
| `POST /complaints` | JSON `category_uuid,title,description,location?` → 201 `{data:{...butiran}}` (UUID di `data.uuid`); 422 mesej Melayu; title/location maks 255 |
| `PATCH /complaints/{uuid}` | JSON medan yang berubah sahaja (`title`, `location`) → 200 `{data:{...butiran}}`; 422 per medan (tajuk wajib/maks 255, lokasi maks 255); `location: null` mengosongkan lokasi; 403 jika status bukan `new` |
| `POST /complaints/{uuid}/images` | `multipart/form-data`, medan **`images[]`** (bukan `image`/`images`); JPG/PNG/WebP; maks 2 MB setiap gambar, 3 setiap permintaan → 201 `{data:[semua gambar]}`; 403 jika status bukan `new`; ~8 MB → 413 |

Nota: `status_label` API untuk `in_progress` ialah "Dalam Proses"; aplikasi
memaparkan label sendiri (Baharu / Dalam Tindakan / Selesai) daripada `status`.
Kiraan Ringkasan Aduan = `meta.total` bagi `per_page=1` dengan setiap penapis status.

## Struktur

```
lib/
  main.dart                 Titik masuk
  app.dart                  MaterialApp + tema
  core/app_scope.dart       SessionController + ComplaintsRepository untuk widget
  core/config/              AppConfig (base URL), ApiPaths
  core/constants/           AppStrings (teks Bahasa Melayu)
  core/network/             ApiClient, ApiException (401/422/429/rangkaian)
  core/routes/              AppRoutes (laluan bernama)
  core/storage/             TokenStorage (flutter_secure_storage)
  core/theme/               AppColors, AppTheme (Material 3), StatusColors
  core/utils/               Validators, DateFormatMs
  core/widgets/             AppTextField, PasswordField, SubmitButton, state_views
  features/auth/            AuthGate, SessionController, skrin & data auth
  features/home/            HomeShell (navigasi bawah: Utama/Aduan/Semak/Profil)
  features/dashboard/       DashboardScreen (Papan Pemuka)
  features/complaints/      Aduan Saya / Semak, Butiran Aduan, model & repositori
  features/profile/         ProfileScreen (maklumat akaun, Log Keluar)
  features/splash/          SplashScreen (semakan sesi)
```

## Ambil Gambar dengan geo tag (`geo_tag_camera`)

- Sebelum kamera dibuka, aplikasi menyemak GPS, kebenaran lokasi dan kamera
  (`DeviceGeoCamera`) dan memaparkan mesej/dialog Bahasa Melayu dengan pautan
  ke Tetapan. Pakej sendiri tidak menyemak GPS.
- Medan Lokasi diisi automatik selepas gambar diambil: alamat (geocoding)
  jika ada, jika tidak `lat, lng` (6 titik perpuluhan, sama seperti cop
  gambar). Pakej hanya mencop lokasi sebagai piksel (tiada EXIF), jadi lokasi
  dibaca daripada peranti sebaik gambar disimpan. Lokasi yang ditaip pengguna
  tidak ditulis ganti (ada pilihan "Guna lokasi gambar"). Jika lokasi gagal
  diperoleh, gambar tetap dilampirkan dan Lokasi diisi secara manual.
- Output pakej ialah PNG resolusi tinggi; ia ditukar ke JPEG (maks 1600 px,
  ≤ 2 MB) dengan `flutter_image_compress` sebelum dilampirkan.
- Butang "Save Image" pakej juga menyimpan salinan ke galeri telefon
  (album "GPS Camera"). Label kamera/pratonton pakej dalam Bahasa Inggeris.
- Android: `android/build.gradle.kts` menaikkan `compileSdk` plugin lama
  (cth. `gallery_saver_plus`, compileSdk 31) ke 36 supaya build berjaya.

### iOS: wajib sebelum build pertama

`permission_handler` mematikan kebenaran secara lalai pada iOS. Selepas
`Podfile` dijana (`flutter build ios` / `pod install` pada macOS), tambah dalam
`post_install`:

```ruby
target.build_configurations.each do |config|
  config.build_settings['GCC_PREPROCESSOR_DEFINITIONS'] ||= [
    '$(inherited)',
    'PERMISSION_CAMERA=1',
    'PERMISSION_LOCATION=1',
    'PERMISSION_PHOTOS_ADD_ONLY=1',
  ]
end
```

Tanpa ini, permintaan kebenaran kamera sentiasa ditolak dan kamera geo tag
tidak akan dibuka.

## Binaan release Android (e-Aduan SPR)

| Perkara | Nilai |
|---|---|
| applicationId | `my.kncircle.eaduan.spr` (namespace/pakej Kotlin kekal `com.example.eaduan`) |
| Nama skrin utama | `e-Aduan SPR` (`android:label`, `AppStrings.launcherName`) |
| Versi | `pubspec.yaml` → `version: 1.0.0+1` (naikkan `+N` setiap keluaran) |
| SDK | compileSdk 36, targetSdk 36, minSdk 24 |
| Keystore | `android/app/eaduan-spr-release.jks`, alias `eaduan-spr` (tidak dalam git) |
| URL API | lalai `https://aduan.akaun2u.my` (`AppConfig.defaultBaseUrl`) |

### Tandatangan

1. Salin `android/key.properties.example` kepada `android/key.properties`.
2. Isi `storePassword` dan `keyPassword` (PKCS12: kedua-duanya sama).
3. Build release akan gagal dengan mesej jelas jika fail ini tiada atau belum
   diisi — ia tidak akan jatuh balik ke kunci debug.

Simpan salinan `.jks` dan kata laluannya di tempat selamat: kemas kini aplikasi
mesti ditandatangani dengan kunci yang sama.

### Ikon dan splash

Sumber: `assets/SPRAduan.png` (tidak diubah). Jana semula jika logo berubah:

```sh
dart run tool/generate_brand_assets.dart
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

### Arahan build

```sh
flutter clean
flutter pub get
flutter build apk --release --dart-define=BASE_URL=https://aduan.akaun2u.my
```

`--dart-define` adalah pilihan (nilai lalai sudah sama) tetapi menjadikan URL
pengeluaran jelas. Output: `build/app/outputs/flutter-apk/app-release.apk`.

> ID aplikasi berubah daripada `com.example.eaduan`. APK lama dan baharu akan
> dipasang **berasingan**; sesi log masuk tidak dipindahkan. Nyahpasang aplikasi
> lama secara manual.
