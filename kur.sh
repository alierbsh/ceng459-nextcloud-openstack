#!/usr/bin/env bash
# CENG 459 Term Project — Nextcloud + OpenStack
# Tek komutla kurulum (Mac tarafı):  bash kur.sh
#
# 1) Lima ile Ubuntu 24.04 VM açar ("devstack")
# 2) VM içine DevStack kurar: Keystone + Swift + Horizon
# 3) Nextcloud'u, dosyalarını Swift'te tutacak şekilde (primary storage) ayağa kaldırır
# 4) Test dosyası yükleyip Swift'e düştüğünü doğrular
#
# Tüm çıktılar logs/ klasörüne yazılır. Script tekrar çalıştırılabilir; biten adımları atlar.
set -euo pipefail

PROJ="$(cd "$(dirname "$0")" && pwd)"
VM=devstack
LOG="$PROJ/logs"
mkdir -p "$LOG"

say() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }

command -v limactl >/dev/null || { echo "limactl bulunamadı. Önce: brew install lima"; exit 1; }

RAM_GB=$(( $(sysctl -n hw.memsize) / 1024 / 1024 / 1024 ))
LIMA_VER=$(limactl --version | awk '{print $NF}')
{
  echo "date: $(date)"
  echo "mac_ram_gb: $RAM_GB"
  echo "macos: $(sw_vers -productVersion)"
  echo "lima: $LIMA_VER"
  echo "free_disk: $(df -h ~ | awk 'NR==2{print $4}')"
} | tee "$LOG/00-mac.txt"

MEM=6
[ "$RAM_GB" -ge 24 ] && MEM=8

if [[ "$LIMA_VER" =~ ^v?[2-9]\. ]]; then TPL="template:ubuntu-24.04"; else TPL="template://ubuntu-24.04"; fi

if limactl list -q 2>/dev/null | grep -qx "$VM"; then
  say "VM '$VM' zaten var, çalışır durumda olduğundan emin olunuyor"
  limactl start "$VM" --tty=false >/dev/null 2>&1 || true
else
  say "Ubuntu 24.04 VM oluşturuluyor (${MEM} GB RAM, 4 CPU, 40 GB disk)"
  limactl start --name="$VM" --cpus=4 --memory="$MEM" --disk=40 --vm-type=vz \
    --set ".mounts=[{\"location\":\"$PROJ\",\"writable\":true}]" \
    --tty=false "$TPL" 2>&1 | tee "$LOG/01-vm.log"
fi

say "DevStack kuruluyor — 20-40 dk sürebilir (log: logs/02-devstack.log)"
limactl shell --workdir / "$VM" bash "$PROJ/vm/devstack.sh" 2>&1 | tee "$LOG/02-devstack.log"

say "Nextcloud kuruluyor ve Swift bağlantısı test ediliyor (log: logs/03-nextcloud.log)"
limactl shell --workdir / "$VM" bash "$PROJ/vm/nextcloud.sh" 2>&1 | tee "$LOG/03-nextcloud.log"

say "Bitti"
echo "Nextcloud : http://localhost:8888          kullanıcı: admin / ostim2026"
echo "Horizon   : http://localhost/dashboard     kullanıcı: admin / ostim2026"
