#!/usr/bin/env bash
# Xoá cluster k3d "polyglot", registry và relay proxy (idempotent).
set -euo pipefail

CLUSTER=polyglot

if grep -q "\"name\": *\"$CLUSTER\"" <<<"$(k3d cluster list -o json)"; then
  k3d cluster delete "$CLUSTER"
else
  echo "Cluster '$CLUSTER' không tồn tại — bỏ qua."
fi

if docker inspect k3d-registry.localhost >/dev/null 2>&1; then
  k3d registry delete k3d-registry.localhost
fi

docker rm -f polyglot-proxy-relay >/dev/null 2>&1 || true
docker network rm k3d-polyglot >/dev/null 2>&1 || true
