#!/usr/bin/env bash
# Tạo cluster k3d "polyglot" (idempotent). Proxy đọc từ biến môi trường của shell.
set -euo pipefail

CLUSTER=polyglot
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG="$DIR/k3d/cluster.yaml"
BASE_NO_PROXY="localhost,127.0.0.1,10.42.0.0/16,10.43.0.0/16,.svc,.cluster.local,registry.localhost"

for c in k3d kubectl docker; do
  command -v "$c" >/dev/null || { echo "Thiếu lệnh: $c" >&2; exit 1; }
done

if k3d cluster list -o json | grep -q "\"name\": *\"$CLUSTER\""; then
  echo "Cluster '$CLUSTER' đã tồn tại — đảm bảo đang chạy."
  k3d cluster start "$CLUSTER" >/dev/null
else
  for p in 8080 8443 5001; do
    if ss -ltn "( sport = :$p )" | grep -q LISTEN; then
      echo "❌ Cổng $p đang bị chiếm. Giải phóng cổng rồi chạy lại." >&2
      exit 1
    fi
  done
  # Gộp NO_PROXY của shell với danh sách bắt buộc
  export HTTP_PROXY="${HTTP_PROXY:-${http_proxy:-}}"
  export HTTPS_PROXY="${HTTPS_PROXY:-${https_proxy:-}}"
  USER_NO_PROXY="${NO_PROXY:-${no_proxy:-}}"
  export NO_PROXY_FULL="$BASE_NO_PROXY${USER_NO_PROXY:+,$USER_NO_PROXY}"
  k3d cluster create --config "$CONFIG" --wait --timeout 300s
fi

kubectl config use-context "k3d-$CLUSTER" >/dev/null
kubectl wait --for=condition=Ready nodes --all --timeout=120s
