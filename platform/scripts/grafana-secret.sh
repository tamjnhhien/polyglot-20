#!/usr/bin/env bash
# Tạo secret grafana-admin (namespace monitoring) nếu chưa có. Idempotent, không in mật khẩu.
set -euo pipefail

CTX="k3d-polyglot"
NS=monitoring
SECRET=grafana-admin

# kubeconfig của k3d trỏ tới 0.0.0.0 — không được đi qua proxy
NP="${NO_PROXY:-${no_proxy:-}}"
export NO_PROXY="${NP:+$NP,}0.0.0.0,.localhost"
export no_proxy="$NO_PROXY"

k() { kubectl --context "$CTX" "$@"; }

k create namespace "$NS" --dry-run=client -o yaml | k apply -f - >/dev/null

if k -n "$NS" get secret "$SECRET" >/dev/null 2>&1; then
  echo "Secret $NS/$SECRET đã tồn tại — giữ nguyên."
  exit 0
fi

k -n "$NS" create secret generic "$SECRET" \
  --from-literal=admin-user=admin \
  --from-literal=admin-password="$(openssl rand -base64 24)" >/dev/null
echo "Đã tạo secret $NS/$SECRET. Lấy mật khẩu: make grafana-password"
