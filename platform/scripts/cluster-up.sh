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
# Subnet cố định cho network k3d: proxy đi qua IP gateway (không phụ thuộc DNS host.k3d.internal,
# thứ chỉ được k3d chèn lúc tạo node và mất sau khi Docker/WSL khởi động lại).
# Đổi K3D_SUBNET thì phải đổi cả platform/argocd/values-proxy.yaml.
K3D_SUBNET="${K3D_SUBNET:-172.30.0.0/24}"
NETWORK="k3d-$CLUSTER"
if [[ ! "$K3D_SUBNET" =~ ^([0-9]+\.[0-9]+\.[0-9]+)\.0/[0-9]+$ ]]; then
  echo "K3D_SUBNET không hợp lệ (cần dạng a.b.c.0/N): $K3D_SUBNET" >&2
  exit 1
fi
GATEWAY="${BASH_REMATCH[1]}.1"
NODE_PROXY="http://$GATEWAY:$RELAY_PORT"
BASE_NO_PROXY="localhost,127.0.0.1,10.42.0.0/16,10.43.0.0/16,.svc,.cluster.local,registry.localhost,host.k3d.internal,$K3D_SUBNET"

for c in k3d kubectl docker python3; do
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

ensure_network() {
  local current
  current="$(docker network inspect "$NETWORK" -f '{{range .IPAM.Config}}{{.Subnet}} {{.Gateway}}{{end}}' 2>/dev/null || true)"
  if [[ -n "$current" ]]; then
    if [[ "$current" != "$K3D_SUBNET $GATEWAY" ]]; then
      echo "❌ Network $NETWORK có '$current', cần '$K3D_SUBNET $GATEWAY'. Chạy make platform-down rồi make bootstrap." >&2
      exit 1
    fi
    return
  fi
  local -a used
  read -ra used <<<"$(docker network ls -q | xargs -r docker network inspect -f '{{range .IPAM.Config}}{{.Subnet}} {{end}}' | tr -s ' \n' ' ')"
  if ! python3 - "$K3D_SUBNET" "${used[@]}" <<'PY'
import ipaddress, sys
want = ipaddress.ip_network(sys.argv[1])
for s in sys.argv[2:]:
    net = ipaddress.ip_network(s, strict=False)
    if net.version == want.version and net.overlaps(want):
        print(f"❌ K3D_SUBNET {want} trùng network Docker đang dùng: {net}", file=sys.stderr)
        sys.exit(1)
PY
  then
    echo "Đặt K3D_SUBNET khác (vd. K3D_SUBNET=172.31.0.0/24 make platform-up)." >&2
    exit 1
  fi
  docker network create --subnet "$K3D_SUBNET" --gateway "$GATEWAY" "$NETWORK" >/dev/null
  echo "Đã tạo network $NETWORK ($K3D_SUBNET, gateway $GATEWAY)"
}

PROXY_URL="${HTTPS_PROXY:-${https_proxy:-}}"
ENV_ARGS=()
if [[ -n "$PROXY_URL" ]]; then
  ensure_relay "$PROXY_URL"
  NO_PROXY_NODE="$BASE_NO_PROXY${EXTRA_NO_PROXY:+,$EXTRA_NO_PROXY}"
  for v in HTTP_PROXY HTTPS_PROXY; do ENV_ARGS+=(--env "$v=$NODE_PROXY@all:*"); done
  ENV_ARGS+=(--env "NO_PROXY=$NO_PROXY_NODE@all:*")
fi

ensure_network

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
