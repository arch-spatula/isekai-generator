#!/usr/bin/env bash
# Copies this project into a new one to build a game on: new_game.sh <new directory>
set -euo pipefail
target=${1:?usage: new_game.sh <new directory>}
here=$(cd "$(dirname "$0")" && pwd)
[ ! -e "$target" ] || { echo "$target already exists" >&2; exit 1; }
mkdir -p "$target"
for part in assets data scenes scripts tests tools project.godot .gitignore; do
  cp -r "$here/$part" "$target/"
done
find "$target" \( -name .omc -o -name node_modules \) -prune -exec rm -rf {} +
sed -i "s|^config/name=.*|config/name=\"$(basename "$target")\"|" "$target/project.godot"
echo "created $target"
