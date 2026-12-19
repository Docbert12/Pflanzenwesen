#!/usr/bin/env bash
# Vollständiger Testlauf auf einem Schnappschuss des Arbeitsordners (Alpha 1.3, HANDOVER Abschnitt 9).
# Der Lauf bekommt eine eigene Kopie des Projekts und einen eigenen user://-Ordner (XDG_DATA_HOME). So kann
# im Arbeitsordner weitergearbeitet werden, während der Lauf (rund 16–27 Minuten je Godot-Version) läuft.
# Aufruf im Repository, im Hintergrund:
#   nohup bash tools/volllauf_schnappschuss.sh <name> godot [godot45] > /tmp/voll_<name>.txt 2>&1 &
# Ergebnis: /tmp/voll_<name>_<godot>.log (Ausgabe, letzte Zeile rc=…) und /tmp/voll_<name>_<godot>_report.txt
# (Testbericht). Der Schnappschuss liegt in ../pw_run_<name> und enthält kein .git.
set -u
if [[ $# -lt 2 ]]; then echo "Aufruf: $0 <name> <godot> [godot45 …]"; exit 2; fi
NAME="$1"; shift
SRC="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
DST="$(dirname "$SRC")/pw_run_$NAME"
export XDG_DATA_HOME="$(dirname "$SRC")/xdg_run_$NAME"
rm -rf "$DST" "$XDG_DATA_HOME" 2>/dev/null
mkdir -p "$DST" "$XDG_DATA_HOME" || exit 9
tar -C "$SRC" --exclude=.git -cf - . | tar -C "$DST" -xf - || exit 9
cd "$DST" || exit 9
for G in "$@"; do
  "$G" --headless --path . --import > "/tmp/voll_${NAME}_${G}_import.log" 2>&1
  "$G" --headless --path . -s res://tests/run_tests.gd > "/tmp/voll_${NAME}_${G}.log" 2>&1
  echo "rc=$?" >> "/tmp/voll_${NAME}_${G}.log"
  cp "$XDG_DATA_HOME/godot/app_userdata/Pflanzenwesen/test_report.txt" "/tmp/voll_${NAME}_${G}_report.txt" 2>/dev/null
done
