#!/bin/bash
# Bootstrap an unmodified NCLR checkout and apply the complete delta.
set -euo pipefail
root="$(cd "$(dirname "$0")" && pwd)"
base=7358c0e48fe20b9359dcbe4706d26a9ca84f28a7
dest="${1:-$root/source}"
if [ -e "$dest" ]; then echo "Use a new directory: $dest" >&2; exit 1; fi
git init -q "$dest"
git -C "$dest" fetch -q --depth=1 --no-tags https://github.com/NativeCraftLauncherRust/NCLR.git "$base"
test "$(git -C "$dest" rev-parse FETCH_HEAD)" = "$base"
git -C "$dest" checkout -q --detach FETCH_HEAD
git -C "$dest" apply --check "$root/NCLR-singleplayer.patch"
git -C "$dest" apply --whitespace=nowarn "$root/NCLR-singleplayer.patch"
(cd "$dest" && bash scripts/check-launcher-source.sh && python3 scripts/check-single-resources.py)
