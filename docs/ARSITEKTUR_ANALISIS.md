# Analisis & Optimalisasi Arsitektur CCTV Monitoring

## 📊 Struktur Data & Aliran

### Database Schema (cameras.db - SQLite)
```
cameras ──┬── recordings (camera_id → FK)
          ├── incident_reports (camera_id → FK)
          ├── ai_camera_config (camera_id → 1:1)
          ├── ai_vehicle_events (camera_id)
          ├── ai_vehicle_counts (camera_id → aggregated)
          ├── ai_vehicle_hourly (camera_id → hourly)
          ├── ai_vehicle_daily (camera_id → daily)
          ├── ai_traffic_summary (camera_id)
          └── ai_speed_alerts (camera_id)

users ──┬── transactions (user_id → FK, package_id → FK)
        ├── billing_packages (referenced by transactions)
        └── incident_reports (user_id → optional)

alert_rules ──┬── alert_history (rule_id → FK)

system_kv (key-value store)
bank_accounts (independent)
```

### Aliran Data Real-Time
```
┌──────────────┐    RTSP     ┌──────────────┐    HLS     ┌──────────────┐
│    Kamera    │────────────→│   MediaMTX   │───────────→│   Browser    │
│   (RTSP)     │             │  (Streaming)  │            │  (HLS.js)    │
└──────────────┘             └──────┬───────┘            └──────────────┘
                                    │
                          ┌─────────┴─────────┐
                          │                   │
                          ▼                   ▼
                 ┌────────────────┐   ┌──────────────┐
                 │  smart_transcode│   │   Recording  │
                 │  (transcoding)  │   │   (fMP4)     │
                 └────────────────┘   └──────────────┘
                                                        
              ┌──────────────────────────────────────┐
              │         AI Engine (Python)            │
              │  ┌─────────────────────────────┐     │
              │  │  YOLOv8 + VehicleTracker    │     │
              │  │  → count vehicles           │     │
              │  │  → measure speed            │     │
              │  │  → classify (car/motor/bus) │     │
              │  └──────────┬──────────────────┘     │
              │             ▼                        │
              │  ┌──────────────────────┐            │
              │  │  Node.js Proxy       │            │
              │  │  (http→FastAPI:9090) │            │
              │  └──────────────────────┘            │
              └──────────────────────────────────────┘

  Notifikasi: AlertSystem → Telegram / WhatsApp / Push
```

### Cache Strategy (In-Memory)
| Cache | TTL | Tujuan |
|-------|-----|--------|
| cameraStatus | N/A (real-time dict) | Status online/offline kamera |
| hlsStatusCache | 10 detik | Cek HLS stream availability |
| recordingUsageCache | 2 menit | Ukuran total rekaman filesystem |
| weatherCache | 10 menit | Data cuaca Open-Meteo |
| incidentReportRate | 30 detik | Rate limiter laporan publik |
| mediaMtxState | ~5 detik | Availability state machine |

### Permission Levels (Access Control)
```
admin → semua (camera level tidak dibatasi)
vvip  → umum, member, vip, vvip (+ kepemilikan)
pemerintahan → umum, member, vip, pemerintahan
vip   → umum, member, vip
member → umum, member (playable), vip (visible only)
umum  → umum hanya
```

---

## ⚠️ Temuan & Rekomendasi Optimalisasi

### 🔴 Critical Issues

| Issue | Lokasi | Dampak | Solusi |
|-------|--------|--------|--------|
| **Nested Callback Hell** | index.js: banyak route handler | Sulit dimaintain, error handling tidak konsisten | Refactor ke async/await + service layer |
| **Inline require()** | Tersebar di route handler | Overhead repeated loading | Pindahkan semua require ke top-level |
| **Satu file 5095 baris** | index.js | Sangat sulit di-maintain | Split ke routes/, services/, middleware/ |
| **MemoryStore session** | index.js:366 | Hilang saat restart, tidak scalable | Gunakan connect-sqlite3 atau Redis |
| **Config mutation langsung** | Semua admin settings route | Bisa corrupt JSON kalo crash saat write | Atomic write (temp file + rename) |

### 🟡 Performance Issues

| Issue | Lokasi | Dampak | Solusi |
|-------|--------|--------|--------|
| **SQLite tanpa pooling** | database.js | Konflik concurrent write | WAL mode + connection wrapper |
| **DB query duplication** | Permission logic di 3+ route handler | Code duplication | Middleware reusable `resolveCameraAccess` |
| **Duplicate AI DB connections** | ai-engine/main.py | Setiap API bikin koneksi baru | Gunakan global connection pool |
| **File system scan on archive** | getRecordingsFromFilesystem() | Berat untuk banyak file | Index di DB, jangan scan filesystem tiap request |
| **Tidak ada pagination di recordings** | getRecordingsFromFilesystem() | Bisa overload memory | Batasi + pagination |

### 🟢 Code Quality Issues

| Issue | Lokasi | Dampak | Solusi |
|-------|--------|--------|--------|
| **Migrasi via ALTER TABLE suppress error** | database.js | Rapuh, tidak bisa rollback | Gunakan migration system proper |
| **Error handler tidak konsisten** | Tersebar | Beberapa error tidak ditangani | Global error handler pattern |
| **Duplicate permission query** | index.js:1136-1163, 1220-1231, 1322-1332 | Code duplication | Extract ke `getAuthorizedCameraQuery()` |
| **Global variable pollution** | cameraStatus, diskUsage, dll global | Testing sulit, race condition | Encapsulate ke AppState class |
| **Hardcoded strings** | Level names, kategori, dll | Tidak konsisten | Constants/enums |

---

## 🔧 Action Plan Prioritized

### Phase 1: Struktur Ulang Kode (High Priority)
1. **Split index.js** menjadi:
   - `app.js` - Inisialisasi Express
   - `routes/` - Route handlers per domain
   - `services/` - Business logic
   - `middleware/` - Auth, permission, error handler
   
2. **Buat service layer** untuk permission/access control reusable

3. **Extract permission query** menjadi middleware/hook

### Phase 2: Data Layer (Medium Priority)
4. **Database.js upgrade**:
   - WAL mode: `PRAGMA journal_mode=WAL`
   - Connection queue untuk concurrent access
   - Prepared statement caching

5. **Migration system**:
   - Buat folder `migrations/` dengan versioning
   - Auto-run migration on startup

6. **Config management**:
   - Atomic write (write to temp, rename)
   - Validate schema before write

### Phase 3: Performance (Medium Priority)
7. **Recordings filesystem refactor**:
   - Simpan metadata di DB, jangan scan filesystem
   - Background sync untuk orphan cleanup

8. **AI Engine koneksi DB**:
   - Satu koneksi global untuk FastAPI
   - Connection pool untuk concurrent queries

### Phase 4: Session & Caching (Lower Priority)
9. **Session store**: Ganti MemoryStore ke `connect-sqlite3` atau SQLite session store
10. **Cache layer**: Redis option untuk production

---

## 📈 Recommended Architecture (Target)

```
┌─────────────────────────────────────────────────────┐
│                    index.js (thin)                   │
│              Inisialisasi + Mount Routes             │
└────────────┬────────────┬──────────────┬────────────┘
             │            │              │
      ┌──────┴──────┐ ┌──┴────┐  ┌─────┴─────┐
      │  routes/     │ │services│  │middleware/ │
      │  cameras.js  │ │auth.js │  │auth.js     │
      │  recordings.js│ │camera  │  │permission  │
      │  ai.js       │ │record  │  │error.js    │
      │  billing.js  │ │ai.js   │  │cache.js    │
      │  admin.js    │ │billing │  │validator.js │
      │  api.js      │ │weather │  └───────────┘
      └─────────────┘ └────────┘
             │              │
             ▼              ▼
      ┌──────────────────────────┐
      │  Data Layer (database.js) │
      │  + Connection Pool        │
      │  + Migrations             │
      │  + WAL Mode               │
      └──────────────────────────┘