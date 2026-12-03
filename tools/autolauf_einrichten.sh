#!/usr/bin/env bash
# Richtet die Arbeitsumgebung für einen Lauf ein (docs/AUTOLAUF.md):
# Godot 4.7.2 und 4.5 (Linux, headless nutzbar) nach /home/claude/tools/godot laden und als
# `godot` (4.7.2) und `godot45` (4.5) verlinken. Die Arbeitsumgebung ist in jeder Sitzung neu und leer.
# Quelle: github.com/godotengine/godot-builds (HANDOVER Abschnitt 9).
set -eu
ZIEL=/home/claude/tools/godot
mkdir -p "$ZIEL"
for v in 4.7.2 4.5; do
  bin="$ZIEL/Godot_v${v}-stable_linux.x86_64"
  if [[ ! -x "$bin" ]]; then
    curl -sSL --fail -o "$ZIEL/godot_$v.zip" \
      "https://github.com/godotengine/godot-builds/releases/download/${v}-stable/Godot_v${v}-stable_linux.x86_64.zip"
    unzip -qo "$ZIEL/godot_$v.zip" -d "$ZIEL"
    rm -f "$ZIEL/godot_$v.zip"
  fi
done
ln -sf "$ZIEL/Godot_v4.7.2-stable_linux.x86_64" /usr/local/bin/godot
ln -sf "$ZIEL/Godot_v4.5-stable_linux.x86_64" /usr/local/bin/godot45
godot --version
godot45 --version
