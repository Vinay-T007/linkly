#!/usr/bin/env bash
# Build linkly and deploy it to a local kind cluster. Run from the repo root.
set -euo pipefail
export PATH=$PATH:/usr/local/bin
kind get clusters | grep -qx linkly || kind create cluster --name linkly --wait 120s
kubectl config use-context kind-linkly

tag=$(git rev-parse --short HEAD)
docker build -t linkly:$tag .
kind load docker-image linkly:$tag --name linkly

helm upgrade --install eg oci://docker.io/envoyproxy/gateway-helm --version v1.10.0 \
  -n envoy-gateway-system --create-namespace --wait --timeout 5m

kubectl create namespace linkly --dry-run=client -o yaml | kubectl apply -f -
kubectl -n linkly get secret linkly-db &>/dev/null ||
  kubectl -n linkly create secret generic linkly-db --from-literal=password="$(openssl rand -hex 16)"

helm upgrade --install linkly charts/linkly -n linkly --set image.tag=$tag \
  --set-file schema=db/schema.sql --wait --timeout 5m
kubectl -n linkly get pods,gateway,httproute
