# CCTV Monitoring System - Installer Guide

Created by Cyber004

## Professional Multi-Architecture Installer

Installer untuk **CCTV Monitoring System** dengan dukungan **multiple architecture** dan **auto-start** services via systemd.

## Supported Architectures

| Architecture | Label | MediaMTX Binary | Tested On |
|-------------|-------|-----------------|-----------|
| x86_64 / amd64 | x86_64 | linux_amd64 | Ubuntu, Debian, CentOS |
| aarch64 / arm64 | arm64 | linux_arm64 | Raspberry Pi 4/5, Orange Pi 5 |
| armv7l / armv7 | armv7 | linux_armv7 | Raspberry Pi 3, Orange Pi Zero 2 |
| armv6l / armv6 | armv6 | linux_armv6 | Raspberry Pi Zero W |
| i686 / i386 | x86 | linux_386 | Old PCs (32-bit) |

## Supported Operating Systems

| OS | Package Manager | Status |
|----|----------------|--------|
| Ubuntu 20.04+ | apt | ✅ Full support |
| Debian 11+ | apt | ✅ Full support |
| Armbian (Allwinner, Rockchip, Amlogic) | apt | ✅ Full support |
| Raspberry Pi OS (32/64-bit) | apt | ✅ Full support |
| CentOS 7+ / Rocky / Alma | dnf/yum | ✅ Supported |
| Fedora | dnf | ✅ Supported |
| Arch Linux / Manjaro | pacman | ✅ Supported |
| Alpine Linux | apk | ✅ Supported |
| openSUSE | zypper | ✅ Supported |

## Quick Install

```bash
# Clone project (or copy files to device)
git clone https://github.com/cyber0404/cctv-monitoring.git
cd cctv-monitoring

# Run installer ringan (tanpa AI/PyTorch)
bash quick-install.sh
```

### Transfer to Remote Device

```bash
# From your dev machine, copy the project to target device
scp -r cctv-monitoring user@192.168.1.100:/home/user/

# SSH into device and install
ssh user@192.168.1.100
cd /home/user/cctv-monitoring
sudo bash install.sh
```

## What Gets Installed

| Component | Description | Port | Auto-Start |
|-----------|-------------|------|------------|
| **cctv-web** | Node.js web dashboard (Express + EJS) | 3003 | ✅ systemd |
| **MediaMTX** | RTSP/HLS streaming server | 8555 (RTSP), 8856 (HLS) | ✅ systemd |
| **AI Engine** | Python AI vehicle detection (YOLOv8) | 9090 | ✅ systemd |

### Firewall Ports Opened
- `3003/tcp` - Web Dashboard
- `8555/tcp` - RTSP Stream
- `8856/tcp` - HLS Stream
- `9123/tcp` - MediaMTX API
- `9090/tcp` - AI Engine API
- `1936/tcp` - RTMP
- `8890/tcp` - WebRTC

## Installation Flow (13 Steps)

```
 Step 1  → System Checks (OS, architecture, disk, RAM, internet)
 Step 2  → Repository Fixes (fix Armbian broken backports)
 Step 3  → System Dependencies (ffmpeg, git, python3, build tools)
 Step 4  → Node.js Installation (LTS v20 via NodeSource)
 Step 5  → MediaMTX Download (auto-detect architecture)
 Step 6  → MediaMTX Configuration (recording, HLS, API)
 Step 7  → Support Scripts (smart_transcode, record_notify, uninstall)
 Step 8  → npm install (production mode)
 Step 9  → Directory Setup (recordings, stream_logs, models)
 Step 10 → Database Init (AI tables + migrations)
 Step 11 → AI Engine Setup (venv, torch, YOLO model)
 Step 12 → Systemd Services + Firewall
 Step 13 → Start Services & Show Summary
```

## Service Management

```bash
# View status
sudo systemctl status mediamtx
sudo systemctl status cctv-web
sudo systemctl status ai-engine

# Restart services
sudo systemctl restart mediamtx
sudo systemctl restart cctv-web
sudo systemctl restart ai-engine

# View logs
sudo journalctl -u mediamtx -n 50 --no-pager
sudo journalctl -u cctv-web -n 50 --no-pager
sudo journalctl -u ai-engine -n 50 --no-pager

# Follow logs in real-time
sudo journalctl -u cctv-web -f
```

## Uninstall

```bash
# From the project directory
bash uninstall.sh

# To completely remove all files:
cd .. && sudo rm -rf cctv-monitoring
```

## Configuration

### config.json
```json
{
    "server": {
        "port": 3003,
        "session_secret": "cctv-secret-key-change-me"
    },
    "authentication": {
        "username": "admin",
        "password": "ChangeMe@Secure123456"
    },
    "mediamtx": {
        "host": "127.0.0.1",
        "api_port": 9123,
        "rtsp_port": 8555,
        "hls_port": 8856
    }
}
```

Change the password after first install!

### mediamtx.yml
Configured automatically by installer. Key settings:
- `record: yes` - Enable recording
- `recordDeleteAfter: 720h` - 30 days retention
- `hlsSegmentDuration: 1s` - Low latency HLS

## Troubleshooting

### AI Engine fails on ARM
```bash
# Low memory? Create swap
sudo fallocate -l 2G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile

# Add to /etc/fstab:
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
```

### MediaMTX fails to start
```bash
# Check port conflicts
sudo ss -lntup | grep -E ':(8555|8856|9123|8890)'

# Test config
./mediamtx ./mediamtx.yml
```

### Reset everything
```bash
# Full reset uninstall
bash uninstall.sh
cd .. && sudo rm -rf cctv-monitoring
# Then clone again and reinstall
```

## Version History

| Version | Date | Changes |
|---------|------|---------|
| 2.0.0 | 2026-05 | Professional multi-arch installer with auto-start |
| 1.0.3 | 2025 | Original single-arch install script (Ubuntu only) |

## License

MIT -----