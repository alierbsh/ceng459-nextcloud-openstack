#!/usr/bin/env bash
# VM içinde çalışır:
#  1) Keystone'da Nextcloud için ayrı proje + servis kullanıcısı açar
#  2) Nextcloud'u primary storage = OpenStack Swift olacak şekilde çalıştırır
#  3) WebDAV ile test dosyası yükleyip Swift container'ında göründüğünü doğrular
set -euo pipefail

PROJ="$(cd "$(dirname "$0")/.." && pwd)"
PASS=ostim2026          # Nextcloud admin + OpenStack admin (lab)
NC_PASS=nextcloud2026   # Keystone'daki "nextcloud" servis kullanıcısı (lab)
HOST_IP=$(cat "$PROJ/logs/host_ip.txt")
KEYSTONE="http://$HOST_IP/identity/v3"
NC_URL="http://localhost:8888"

# --- 1) Docker ---------------------------------------------------------------
if ! command -v docker >/dev/null; then
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -yq docker.io curl
fi
DOCKER="sudo docker"

# --- 2) Keystone: proje + kullanıcı + rol -------------------------------------
set +u; source ~/devstack/openrc admin admin >/dev/null; set -u
openstack project show nextcloud >/dev/null 2>&1 || \
  openstack project create --domain Default --description "Nextcloud storage tenant" nextcloud
openstack user show nextcloud >/dev/null 2>&1 || \
  openstack user create --domain Default --project nextcloud --password "$NC_PASS" nextcloud
openstack role add --project nextcloud --user nextcloud member || true
echo "Keystone: project=nextcloud user=nextcloud role=member hazır"

# --- 3) Nextcloud (Swift primary storage) -------------------------------------
if ! $DOCKER ps -a --format '{{.Names}}' | grep -qx nextcloud; then
  $DOCKER run -d --name nextcloud --restart unless-stopped -p 8888:80 \
    -e SQLITE_DATABASE=nextcloud \
    -e NEXTCLOUD_ADMIN_USER=admin \
    -e NEXTCLOUD_ADMIN_PASSWORD="$PASS" \
    -e NEXTCLOUD_TRUSTED_DOMAINS="localhost $HOST_IP" \
    -e OBJECTSTORE_SWIFT_URL="$KEYSTONE" \
    -e OBJECTSTORE_SWIFT_AUTOCREATE=true \
    -e OBJECTSTORE_SWIFT_USER_NAME=nextcloud \
    -e OBJECTSTORE_SWIFT_USER_PASSWORD="$NC_PASS" \
    -e OBJECTSTORE_SWIFT_USER_DOMAIN=Default \
    -e OBJECTSTORE_SWIFT_PROJECT_NAME=nextcloud \
    -e OBJECTSTORE_SWIFT_PROJECT_DOMAIN=Default \
    -e OBJECTSTORE_SWIFT_SERVICE_NAME=swift \
    -e OBJECTSTORE_SWIFT_REGION=RegionOne \
    -e OBJECTSTORE_SWIFT_CONTAINER_NAME=nextcloud \
    nextcloud:apache
fi

echo "Nextcloud kurulumu bekleniyor..."
for i in $(seq 1 90); do
  if curl -sf "$NC_URL/status.php" | grep -q '"installed":true'; then
    echo "Nextcloud hazır."; break
  fi
  sleep 10
done
curl -s "$NC_URL/status.php"; echo

# --- 4) Doğrulama: Nextcloud'a yükle -> Swift'te gör ---------------------------
echo "CENG 459 test - $(date)" > /tmp/ostim-test.txt
curl -sf -u "admin:$PASS" -T /tmp/ostim-test.txt \
  "$NC_URL/remote.php/dav/files/admin/ostim-test.txt" && echo "Test dosyası Nextcloud'a yüklendi."

(
  export OS_USERNAME=nextcloud OS_PASSWORD="$NC_PASS" OS_PROJECT_NAME=nextcloud
  echo "--- Swift: nextcloud projesinin container'ları ---"
  openstack container list
  echo "--- Swift: 'nextcloud' container istatistikleri ---"
  openstack container show nextcloud
  echo "--- Swift: son nesneler ---"
  openstack object list nextcloud | tail -n 8
)
echo "NEXTCLOUD_OK"
