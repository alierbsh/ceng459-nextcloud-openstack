#!/usr/bin/env bash
# VM içinde çalışır: DevStack'i (Keystone + Swift + Horizon) kurar.
set -euo pipefail

PROJ="$(cd "$(dirname "$0")/.." && pwd)"
PASS=ostim2026
HOST_IP=$(hostname -I | awk '{print $1}')
echo "$HOST_IP" > "$PROJ/logs/host_ip.txt"
echo "HOST_IP=$HOST_IP"

if [ -f /opt/stack/.stack-ok ]; then
  echo "DevStack zaten kurulu, atlanıyor."
  exit 0
fi

sudo apt-get update -q
sudo DEBIAN_FRONTEND=noninteractive apt-get install -yq git

cd ~
if [ ! -d devstack ]; then
  git clone --depth 1 ${DEVSTACK_BRANCH:+-b "$DEVSTACK_BRANCH"} https://opendev.org/openstack/devstack
fi
cd devstack
cp "$PROJ/config/local.conf" local.conf
sed -i "s/__HOST_IP__/$HOST_IP/; s/__PASS__/$PASS/" local.conf

./stack.sh

sudo touch /opt/stack/.stack-ok
echo "DEVSTACK_OK"
