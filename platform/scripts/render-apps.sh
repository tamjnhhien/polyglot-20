#!/usr/bin/env bash
# Render mọi ArgoCD Application kiểu Helm trong platform/apps/*.yaml đúng như ArgoCD sẽ cài.
# Chart/version/values lấy TRỰC TIẾP từ .spec.source của từng file (cần yq v4 + helm).
# Mỗi chart render 2 lần; khác nhau ⇒ lỗi (bắt secret/checksum ngẫu nhiên).
# Dùng: render-apps.sh [thư_mục_ra]   (mặc định: thư mục tạm)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
OUT="${1:-$(mktemp -d)}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$OUT"

for tool in yq helm diff; do
  command -v "$tool" >/dev/null || { echo "Thiếu lệnh: $tool" >&2; exit 1; }
done

fail=0
count=0
for f in "$ROOT"/platform/apps/*.yaml; do
  name="$(basename "$f" .yaml)"
  chart="$(yq '.spec.source.chart // ""' "$f")"
  [[ -n "$chart" ]] || { echo "⏭  $name: không phải Helm chart, bỏ qua"; continue; }

  repo="$(yq '.spec.source.repoURL' "$f")"
  version="$(yq '.spec.source.targetRevision' "$f")"
  release="$(yq '.spec.source.helm.releaseName // .metadata.name' "$f")"
  ns="$(yq '.spec.destination.namespace' "$f")"
  yq '.spec.source.helm.valuesObject // {}' "$f" > "$TMP/$name-values.yaml"

  if [[ "$version" =~ ^(latest|\*|)$ || "$version" == *"*"* ]]; then
    echo "❌ $name: targetRevision phải là version cụ thể (đang là '$version')" >&2
    fail=1; continue
  fi

  echo "▶ $name: $chart@$version ($repo) → ns $ns"
  for run in 1 2; do
    helm template "$release" "$chart" --repo "$repo" --version "$version" \
      --namespace "$ns" -f "$TMP/$name-values.yaml" > "$TMP/$name-$run.yaml"
  done
  if ! diff -u "$TMP/$name-1.yaml" "$TMP/$name-2.yaml" > "$TMP/$name.diff"; then
    echo "❌ $name: render 2 lần cho kết quả KHÁC NHAU (không tất định) — thường do secret/checksum ngẫu nhiên." >&2
    echo "   ArgoCD sẽ báo OutOfSync liên tục. Phần khác nhau (đầu):" >&2
    head -n 20 "$TMP/$name.diff" >&2
    fail=1; continue
  fi
  cp "$TMP/$name-1.yaml" "$OUT/$name.yaml"
  count=$((count + 1))
done

[[ $fail -eq 0 ]] || exit 1
echo "✅ Đã render tất định $count Application → $OUT"
