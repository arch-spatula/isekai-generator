#!/usr/bin/env bash
# Copies the base into a new, runnable Godot project: new_game.sh <new directory>
set -euo pipefail
target=${1:?usage: new_game.sh <new directory>}
here=$(cd "$(dirname "$0")/.." && pwd)
[ ! -e "$target" ] || { echo "$target already exists" >&2; exit 1; }
mkdir -p "$target/scripts"
cp -r "$here/scripts/base" "$target/scripts/"
cp -r "$here/assets" "$here/tools" "$here/project.godot" "$here/.gitignore" "$target/"
cp -r "$here/starter/data" "$here/starter/scenes" "$here/starter/tests" "$target/"
sed -i "s|^config/name=.*|config/name=\"$(basename "$target")\"|" "$target/project.godot"
echo "created $target"
