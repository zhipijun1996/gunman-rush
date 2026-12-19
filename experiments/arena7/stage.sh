#!/usr/bin/env bash
# The test harness and room extension share a namespace only in this disposable copy.
set -euo pipefail
cd "$(dirname "$0")/../.."
project="$PWD/build/arena7/project"
[[ -f "$project/project.godot" && ! "$project" -ef production ]] || exit 2
exec 8>"$PWD/build/arena7/.stage"
flock 8
src="$PWD/experiments/arena7"
mount="$project/arena7"
if [[ -L "$mount" && "$mount" -ef "$src" ]]; then unlink "$mount"; fi
[[ ! -L "$mount" ]]
mkdir -p "$mount"
for file in "$src"/*.gd "$src/room.json" "$src/plates" "$PWD"/tests/arena7/*.gd; do
    link="$mount/${file##*/}"
    if [[ ! -e "$link" ]]; then ln -s "$file" "$link"; fi
    [[ "$file" -ef "$link" ]] || exit 2
done
