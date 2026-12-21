#!/usr/bin/env bash
# ref-scan.sh — Bước 0 (Reference scan) theo ADR-0002.
#   search "<từ khoá>" [ngôn ngữ]  Tìm repo phù hợp (sắp theo sao, bỏ repo archived)
#   check  owner/repo              Kiểm tra license, hoạt động gần đây, archived
#   clone  owner/repo              Clone shallow vào ~/refs (ngoài dự án), KHÔNG chạy gì
set -euo pipefail

REFS_DIR="${REFS_DIR:-$HOME/refs}"
ALLOWED='^(MIT|Apache-2.0|BSD-2-Clause|BSD-3-Clause|ISC|Unlicense|CC0-1.0|0BSD)$'
WARN='^(MPL-2.0)$'

need() { command -v "$1" >/dev/null || { echo "Thiếu lệnh: $1" >&2; exit 1; }; }
need gh; need jq; need column

# Không treo vô hạn khi mạng/proxy có vấn đề
ghq() { timeout "${GH_TIMEOUT:-30}" gh "$@" || { echo "❌ gh lỗi hoặc quá ${GH_TIMEOUT:-30}s — kiểm tra mạng/proxy (gh api rate_limit)" >&2; exit 2; }; }

usage() { sed -n '2,6p' "$0"; exit 1; }

cmd_search() {
  # Dùng REST API (gh bản cũ không có lệnh `gh search`)
  local q="${1:?Thiếu từ khoá}" lang="${2:-}"
  q+=" archived:false"
  [[ -n "$lang" ]] && q+=" language:$lang"
  ghq api -X GET search/repositories -f q="$q" -f sort=stars -f per_page=15 --jq '.items[] | [
      .full_name,
      (.stargazers_count|tostring) + "★",
      (.license.spdx_id // "NONE"),
      (.pushed_at[0:10]),
      ((.description // "")[0:60])
    ] | @tsv' | column -t -s $'\t'
}

cmd_check() {
  local repo="${1:?Thiếu owner/repo}"
  local info
  # Dùng REST API: trả về license.spdx_id chuẩn (gh repo view --json licenseInfo KHÔNG có spdxId)
  info=$(ghq api "repos/$repo" --jq '{url: .html_url, stars: .stargazers_count, pushed: .pushed_at, archived, spdx: (.license.spdx_id // "NONE")}')
  local spdx pushed archived
  spdx=$(jq -r '.spdx' <<<"$info")
  pushed=$(jq -r '.pushed[0:10]' <<<"$info")
  archived=$(jq -r '.archived' <<<"$info")

  echo "Repo     : $(jq -r .url <<<"$info")"
  echo "Sao      : $(jq -r .stars <<<"$info")"
  echo "Push cuối: $pushed"
  echo "Archived : $archived"
  echo "License  : $spdx"
  echo

  if [[ "$spdx" =~ $ALLOWED ]]; then
    echo "✅ License cho phép đọc + copy (giữ copyright, ghi vào docs/REFERENCES.md)."
  elif [[ "$spdx" =~ $WARN ]]; then
    echo "⚠️  MPL-2.0: chỉ copy nguyên file và giữ license của file đó."
  elif [[ "$spdx" == "NONE" || "$spdx" == "NOASSERTION" ]]; then
    echo "❌ Không xác định được license: CHỈ ĐỌC, không copy. (Tự mở file LICENSE để kiểm tra.)"
  else
    echo "❌ $spdx (copyleft/khác): CHỈ ĐỌC, không copy code vào repo public của ta."
  fi

  local cutoff
  cutoff=$(date -d '12 months ago' +%F)
  [[ "$archived" == "true" ]] && echo "⚠️  Repo đã archived — không còn được bảo trì."
  [[ "$pushed" < "$cutoff" ]] && echo "⚠️  Không có push trong 12 tháng qua."
  return 0
}

cmd_clone() {
  local repo="${1:?Thiếu owner/repo}"
  local dest="$REFS_DIR/${repo//\//__}"
  mkdir -p "$REFS_DIR"
  if [[ -d "$dest" ]]; then
    echo "Đã có: $dest (git -C \"$dest\" pull để cập nhật)"
  else
    gh repo clone "$repo" "$dest" -- --depth 1 --no-recurse-submodules
  fi
  echo
  echo "📁 $dest"
  echo "🔒 Nhắc: KHÔNG chạy make/npm install/docker compose khi chưa đọc. Các file nên soát trước:"
  (cd "$dest" && find . -maxdepth 3 \( -name Makefile -o -name package.json -o -name setup.py \
      -o -name Dockerfile -o -name '*.sh' -o -path './.github/workflows/*' \) -not -path './.git/*' | head -30)
}

case "${1:-}" in
  search) shift; cmd_search "$@" ;;
  check)  shift; cmd_check "$@" ;;
  clone)  shift; cmd_clone "$@" ;;
  *) usage ;;
esac
