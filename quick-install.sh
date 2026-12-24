#!/bin/bash
# CCTV Monitoring Cyber004 - instalasi cepat & ringan (tanpa AI/PyTorch)
# Pakai: git clone https://github.com/cyber0404/cctv-monitoring.git && cd cctv-monitoring && bash quick-install.sh
set -e
cd "$(dirname "$0")"
export TZ=Asia/Jakarta

echo "=== CCTV Monitoring Cyber004 - Quick Install ==="

# 1) Node.js 18+ wajib ada; pasang otomatis Node 22 bila belum ada/terlalu lama
NODE_MAJOR=0
command -v node >/dev/null 2>&1 && NODE_MAJOR="$(node -v | sed 's/^v//' | cut -d. -f1)"
if [ "$NODE_MAJOR" -lt 18 ] || ! command -v npm >/dev/null 2>&1; then
  echo "Node.js belum ada/terlalu lama, memasang Node.js 22..."
  if command -v apt-get >/dev/null 2>&1; then
    if [ "$(id -u)" -eq 0 ]; then
      curl -fsSL https://deb.nodesource.com/setup_22.x | bash - && apt-get install -y nodejs || true
    elif command -v sudo >/dev/null 2>&1; then
      curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash - && sudo apt-get install -y nodejs || true
    fi
  fi
fi
NODE_MAJOR=0
command -v node >/dev/null 2>&1 && NODE_MAJOR="$(node -v | sed 's/^v//' | cut -d. -f1)"
if [ "$NODE_MAJOR" -lt 18 ] || ! command -v npm >/dev/null 2>&1; then
  echo "Node.js 18+/npm belum terinstall dan pemasangan otomatis gagal. Install Node.js 18+ dulu, lalu jalankan lagi: bash quick-install.sh"
  exit 1
fi
echo "Node: $(node -v) | npm: $(npm -v)"

# 2) Paket sistem ringan (ffmpeg + alat build modul native) bila apt tersedia
if command -v apt-get >/dev/null 2>&1; then
  if ! command -v ffmpeg >/dev/null 2>&1 || ! command -v python3 >/dev/null 2>&1 || ! command -v make >/dev/null 2>&1; then
    echo "Menginstall ffmpeg/python3/build-essential..."
    if [ "$(id -u)" -eq 0 ]; then
      apt-get update -y && apt-get install -y ffmpeg python3 build-essential curl wget ca-certificates || true
    elif command -v sudo >/dev/null 2>&1; then
      sudo apt-get update -y && sudo apt-get install -y ffmpeg python3 build-essential curl wget ca-certificates || true
    fi
  fi
fi

# 3) Konfigurasi: buat dari contoh hanya bila belum ada (data lama tidak ditimpa)
mkdir -p recordings public/ai_snaps uploads stream_logs
if [ ! -f config.json ]; then
  cp config.json.example config.json
  SECRET="$(node -e "console.log(require('crypto').randomBytes(32).toString('hex'))")"
  node -e "const fs=require('fs');const c=JSON.parse(fs.readFileSync('config.json','utf8'));c.server.session_secret=process.argv[1];fs.writeFileSync('config.json',JSON.stringify(c,null,4));" "$SECRET"
  echo "config.json dibuat. Login awal: admin / ChangeMe@Secure123456 (WAJIB ganti sesudah login)"
else
  echo "config.json sudah ada, tidak ditimpa."
fi

# 4) Dependensi Node
echo "Menginstall dependensi Node (npm install --omit=dev)..."
npm install --omit=dev

# 5) MediaMTX sesuai arsitektur
if [ ! -x ./mediamtx ]; then
  case "$(uname -m)" in
    x86_64) MTX_ARCH="linux_amd64" ;;
    aarch64|arm64) MTX_ARCH="linux_arm64" ;;
    armv7l|armv7) MTX_ARCH="linux_armv7" ;;
    armv6l|armv6) MTX_ARCH="linux_armv6" ;;
    *) MTX_ARCH="linux_amd64" ;;
  esac
  echo "Mengunduh MediaMTX (${MTX_ARCH})..."
  MTX_OK=0
  for V in v1.20.0 v1.16.1; do
    URL="https://github.com/bluenviron/mediamtx/releases/download/${V}/mediamtx_${V}_${MTX_ARCH}.tar.gz"
    if curl -fsSL -o mediamtx.tar.gz "$URL" || wget -q -O mediamtx.tar.gz "$URL"; then
      tar -xzf mediamtx.tar.gz mediamtx && chmod +x mediamtx && MTX_OK=1 && break
    fi
  done
  rm -f mediamtx.tar.gz
  if [ "$MTX_OK" -ne 1 ]; then
    echo "MediaMTX gagal diunduh. Aplikasi tetap bisa dibuka, streaming HLS menunggu MediaMTX."
  fi
fi

# 6) Jalankan: PM2 bila ada, selain itu nohup
if command -v pm2 >/dev/null 2>&1; then
  [ -x ./mediamtx ] && pm2 start ./mediamtx --name cctv-mediamtx -- ./mediamtx.yml || true
  pm2 start index.js --name cctv-monitoring || pm2 restart cctv-monitoring
  pm2 save || true
else
  if [ -x ./mediamtx ] && ! curl -s -o /dev/null "http://127.0.0.1:9123/v3/config/global/get" 2>/dev/null; then
    nohup ./mediamtx ./mediamtx.yml > stream_logs/mediamtx.log 2>&1 &
  fi
  if ! curl -s -o /dev/null "http://127.0.0.1:3003/login" 2>/dev/null; then
    nohup node index.js > stream_logs/cctv-monitoring.log 2>&1 &
  fi
fi

# 7) Verifikasi hidup (tunggu sampai 60 detik, aplikasi butuh waktu inisialisasi)
for i in $(seq 1 30); do
  curl -s -o /dev/null "http://127.0.0.1:3003/login" 2>/dev/null && break
  sleep 2
done
IP="$(hostname -I 2>/dev/null | awk '{print $1}')"
[ -z "$IP" ] && IP="127.0.0.1"
if curl -fsS -o /dev/null "http://127.0.0.1:3003/" 2>/dev/null || curl -s -o /dev/null "http://127.0.0.1:3003/login"; then
  echo "BERHASIL. Buka: http://${IP}:3003"
else
  echo "Aplikasi belum menjawab di port 3003. Cek log: stream_logs/cctv-monitoring.log atau pm2 logs cctv-monitoring"
fi
echo "Login awal: admin / ChangeMe@Secure123456 (ganti password sesudah login pertama)"
echo "Created by Cyber004"
