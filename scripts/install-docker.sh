#!/usr/bin/env bash
# Swap, Docker, Compose and Buildx on Amazon Linux 2023 (x86_64). Run with sudo.
set -euo pipefail
COMPOSE=v5.8.1
BUILDX=v0.39.1

if ! swapon --show | grep -q /swapfile; then
  dd if=/dev/zero of=/swapfile bs=1M count=2048 status=progress
  chmod 600 /swapfile; mkswap /swapfile; swapon /swapfile
  grep -q '^/swapfile' /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

dnf install -y docker
systemctl enable --now docker
usermod -aG docker ec2-user

dir=/usr/local/lib/docker/cli-plugins
install -d "$dir"
tmp=$(mktemp -d); cd "$tmp"
url=https://github.com/docker/compose/releases/download/$COMPOSE
curl -fsSLO "$url/docker-compose-linux-x86_64"
curl -fsSLO "$url/docker-compose-linux-x86_64.sha256"
sha256sum -c docker-compose-linux-x86_64.sha256
install -m 0755 docker-compose-linux-x86_64 "$dir/docker-compose"

url=https://github.com/docker/buildx/releases/download/$BUILDX
f=buildx-$BUILDX.linux-amd64
curl -fsSLO "$url/$f"
curl -fsSL "$url/checksums.txt" | grep -E "[ *]$f\$" | sha256sum -c -
install -m 0755 "$f" "$dir/docker-buildx"
rm -rf "$tmp"
