#!/usr/bin/env bash
# Install kind, kubectl and Helm (x86_64). Run with sudo.
set -euo pipefail
KIND=v0.33.0 KUBECTL=v1.37.3 HELM=v4.3.2
cd "$(mktemp -d)"

url=https://github.com/kubernetes-sigs/kind/releases/download/$KIND
curl -fsSLO $url/kind-linux-amd64
curl -fsSL $url/kind-linux-amd64.sha256sum | sha256sum -c -
install -m 0755 kind-linux-amd64 /usr/local/bin/kind

url=https://dl.k8s.io/release/$KUBECTL/bin/linux/amd64
curl -fsSLO $url/kubectl
echo "$(curl -fsSL $url/kubectl.sha256)  kubectl" | sha256sum -c -
install -m 0755 kubectl /usr/local/bin/kubectl

f=helm-$HELM-linux-amd64.tar.gz
curl -fsSLO https://get.helm.sh/$f
curl -fsSL https://get.helm.sh/$f.sha256sum | sha256sum -c -
tar -xzf $f
install -m 0755 linux-amd64/helm /usr/local/bin/helm
