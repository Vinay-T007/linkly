#!/usr/bin/env bash
set -euo pipefail
v() { kubectl -n vault exec -i vault-0 -- vault "$@"; }

kubectl -n linkly get secret linkly-db -o jsonpath='{.data.password}' | base64 -d |
  v kv put secret/linkly/db password=-

v auth list | grep -q '^kubernetes/' || v auth enable kubernetes
v write auth/kubernetes/config kubernetes_host=https://kubernetes.default.svc:443

echo 'path "secret/data/linkly/db" { capabilities = ["read"] }' | v policy write linkly-api -

v write auth/kubernetes/role/linkly-api \
  bound_service_account_names=api \
  bound_service_account_namespaces=linkly \
  audience=vault policies=linkly-api ttl=1h
