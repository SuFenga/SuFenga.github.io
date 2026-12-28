#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

OVERRIDE="override"
PACKAGES="Packages"
PACKAGES_GZ="Packages.gz"

EXCLUDE_DIRS=(
  ".git"
  ".github"
  ".jekyll-cache"
  "_site"
  "node_modules"
)

is_excluded() {
  local path="$1"
  for dir in "${EXCLUDE_DIRS[@]}"; do
    [[ "$path" == "$dir" || "$path" == "$dir"/* ]] && return 0
  done
  return 1
}

: > "$OVERRIDE"

find . -type f -name "*.deb" -print0 | while IFS= read -r -d '' deb; do
  rel="${deb#./}"

  category="$(printf '%s\n' "$rel" | awk -F/ 'NF > 1 {print $1} NF == 1 {print "Other"}')"

  if is_excluded "$category"; then
    continue
  fi

  pkg="$(dpkg-deb -f "$deb" Package)"

  if [[ -z "$pkg" ]]; then
    echo "跳过无法读取包名的文件：$rel" >&2
    continue
  fi

  echo "$pkg optional $category" >> "$OVERRIDE"
done

dpkg-scanpackages -m . "$OVERRIDE" /dev/null > "$PACKAGES"
gzip -9 -c "$PACKAGES" > "$PACKAGES_GZ"
apt-ftparchive release . > Release

echo "完成："
echo "Packages 行数：$(wc -l < "$PACKAGES")"
echo "Packages.gz 大小：$(du -h "$PACKAGES_GZ" | cut -f1)"
