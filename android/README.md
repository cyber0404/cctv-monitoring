# CCTV Cyber004 — Aplikasi Android

APK Android untuk membuka dashboard CCTV Cyber004 dari server STB Anda.

- Nama aplikasi: **CCTV Cyber004**
- Package: `com.cyber004.cctv`
- Versi: 1.0.5
- Android minimum: 6.0 (API 23), cocok untuk HP dan STB/TV Android
- Created by Cyber004

## Cara pakai

1. Instal APK dari halaman Release repo ini.
2. Buka aplikasi, isi alamat server CCTV di STB Anda, contoh `http://192.168.1.100:3003`.
3. Tekan **Simpan & Buka**. Alamat tersimpan, berikutnya aplikasi langsung membuka dashboard.
4. Untuk mengganti alamat server: tekan tahan layar, atau tekan tombol Menu di remote.
5. Layar tidak tidur selama aplikasi terbuka, cocok untuk monitor CCTV.

## Build

APK dirakit otomatis oleh GitHub Actions setiap folder `android/` berubah,
lalu diterbitkan ke GitHub Release. Build manual:

```bash
cd android
gradle assembleDebug
```
