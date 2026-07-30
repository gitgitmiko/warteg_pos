# Warteg POS

Offline-first Android POS untuk warteg, rumah makan, dan UMKM.

## Stack

- Flutter (Android phone & tablet)
- Clean Architecture + Feature-first
- Riverpod + GetIt
- Drift (SQLite)
- ESC/POS Bluetooth (+ USB stub)
- Mobile Scanner
- Backup ZIP + AES

## Menjalankan

```bash
cd warteg_pos
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

## Akun demo (PIN)

| Role | Nama | PIN |
|------|------|-----|
| Owner | SIGIT | 1234 |
| Kasir | Kasir 1 | 1111 |
| Supervisor | Supervisor | 0000 |

## Alur singkat

1. Login PIN
2. Buka shift (modal awal)
3. Kasir → pilih produk → Bayar
4. Transaksi langsung tersimpan di SQLite (tanpa internet)

## Build APK

```bash
flutter build apk --release
```

CI: `.github/workflows/build-apk.yml`
