#!/usr/bin/env bash
# Tạo cluster k3d "polyglot" (idempotent). Proxy đọc từ biến môi trường của shell.
#
# Có HTTPS_PROXY/https_proxy: container trên bridge của k3d không tới được proxy công ty
# (Windows) ⇒ chạy relay socat bằng --network host ở cổng 3128; node dùng
# http://host.k3d.internal:3128. Không có biến proxy: không relay, không set env proxy.
# Tuỳ chọn: EXTRA_NO_PROXY="a.corp,b.corp" thêm vào NO_PROXY của node.
set -euo pipefail

CLUSTER=polyglot
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG="$DIR/k3d/cluster.yaml"
RELAY=polyglot-proxy-relay
RELAY_IMAGE="alpine/socat:1.8.0.3"
RELAY_PORT=3128
NODE_PROXY="http://host.k3d.internal:$RELAY_PORT"
BASE_NO_PROXY="localhost,127.0.0.1,10.42.0.0/16,10.43.0.0/16,.svc,.cluster.local,registry.localhost,host.k3d.internal,172.16.0.0/12"

for c in k3d kubectl docker; do
  command -v "$c" >/dev/null || { echo "Thiếu lệnh: $c" >&2; exit 1; }
done

# Relay chạy trong container nên cần IP thật: đổi hostname proxy (vd. alias trong /etc/hosts) thành IP
resolve_host() {
  local host="$1" ip
  if [[ "$host" =~ ^[0-9.]+$ ]]; then echo "$host"; return; fi
  ip="$(getent hosts "$host" | awk '{print $1; exit}')"
  [[ -n "$ip" ]] || { echo "Không phân giải được proxy host: $host" >&2; return 1; }
  echo "$ip"
}

ensure_relay() {
  local url="$1" hostport host port upstream
  hostport="$(sed -E 's#^[A-Za-z]+://([^@/]*@)?([^/]+).*#\2#' <<<"$url")"
  host="${hostport%%:*}"
  port="${hostport##*:}"
  [[ "$port" == "$hostport" ]] && port=80
  upstream="$(resolve_host "$host"):$port"

  local current
  current="$(docker inspect -f '{{.State.Running}} {{index .Config.Cmd 0}}' "$RELAY" 2>/dev/null || true)"
  if [[ "$current" == "true TCP-LISTEN:$RELAY_PORT,fork,reuseaddr" ]] \
     && [[ "$(docker inspect -f '{{index .Config.Cmd 1}}' "$RELAY")" == "TCP:$upstream" ]]; then
    echo "Relay proxy đã chạy → $upstream"
    return
  fi
  docker rm -f "$RELAY" >/dev/null 2>&1 || true
  docker run -d --name "$RELAY" --network host --restart unless-stopped "$RELAY_IMAGE" \
    "TCP-LISTEN:$RELAY_PORT,fork,reuseaddr" "TCP:$upstream" >/dev/null
  echo "Đã chạy relay proxy :$RELAY_PORT → $upstream"
}

PROXY_URL="${HTTPS_PROXY:-${https_proxy:-}}"
ENV_ARGS=()
if [[ -n "$PROXY_URL" ]]; then
  ensure_relay "$PROXY_URL"
  NO_PROXY_NODE="$BASE_NO_PROXY${EXTRA_NO_PROXY:+,$EXTRA_NO_PROXY}"
  for v in HTTP_PROXY HTTPS_PROXY; do ENV_ARGS+=(--env "$v=$NODE_PROXY@all:*"); done
  ENV_ARGS+=(--env "NO_PROXY=$NO_PROXY_NODE@all:*")
fi

if grep -q "\"name\": *\"$CLUSTER\"" <<<"$(k3d cluster list -o json)"; then
  echo "Cluster '$CLUSTER' đã tồn tại — đảm bảo đang chạy."
  k3d cluster start "$CLUSTER" --timeout 180s >/dev/null
else
  for p in 8080 8443 5001; do
    if grep -q LISTEN <<<"$(ss -ltn "( sport = :$p )")"; then
      echo "❌ Cổng $p đang bị chiếm. Giải phóng cổng rồi chạy lại." >&2
      exit 1
    fi
  done
  k3d cluster create --config "$CONFIG" ${ENV_ARGS[@]+"${ENV_ARGS[@]}"} --wait --timeout 300s
fi

# kubeconfig của k3d trỏ tới 0.0.0.0 — không được đi qua proxy
NP="${NO_PROXY:-${no_proxy:-}}"
export NO_PROXY="${NP:+$NP,}0.0.0.0,.localhost"
export no_proxy="$NO_PROXY"
kubectl config use-context "k3d-$CLUSTER" >/dev/null
kubectl wait --for=condition=Ready nodes --all --timeout=120s

# Sau khi Docker/WSL khởi động lại, node có thể mất host.k3d.internal ⇒ containerd không tới được relay proxy
if [ -n "$PROXY_URL" ]; then
  for n in server-0 agent-0; do
    if ! docker exec "k3d-$CLUSTER-$n" grep -q host.k3d.internal /etc/hosts; then
      echo "❌ k3d-$CLUSTER-$n thiếu host.k3d.internal. Chạy: k3d cluster stop $CLUSTER && k3d cluster start $CLUSTER --timeout 180s" >&2
      exit 1
    fi
  done
fi
