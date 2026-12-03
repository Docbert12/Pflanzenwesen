#!/usr/bin/env bash
# Sperre für den Dauerlauf (docs/AUTOLAUF.md) – damit immer nur EIN Lauf am Projekt arbeitet.
#
# Der Zustand steht im Betreff der Spitze des Zweigs `autolauf/sperre`:
#   "FREI <UTC-Zeit> …"                 → frei
#   "BELEGT <UTC-Zeit> <Lauf-ID>"       → ein Lauf arbeitet
# Jede Änderung ist ein leerer Commit als Kind der bisherigen Spitze und wird als Fast-Forward gepusht.
# Zwei Läufe, die gleichzeitig erwerben wollen, bauen auf derselben Spitze auf: Der erste Push gewinnt,
# der zweite wird als „non-fast-forward“ abgewiesen. Löschen und Force-Push werden nie benutzt
# (beides ist in der Arbeitsumgebung gesperrt).
#
# Eine Sperre, die länger als 4 Stunden nicht erneuert wurde, gilt als abgelaufen (abgebrochener Lauf)
# und darf übernommen werden. Ein Lauf erneuert seine Sperre deshalb bei jedem Push, spätestens stündlich.
#
# Stoppschalter: Liegt auf `main` eine Datei `AUTOLAUF_STOPP`, erwirbt kein Lauf die Sperre.
#
# Aufruf (im Repository):
#   bash tools/autolauf_sperre.sh pruefen      # zeigt den Zustand
#   bash tools/autolauf_sperre.sh erwerben     # erzeugt eine Lauf-ID (gemerkt in ~/.autolauf_id)
#   bash tools/autolauf_sperre.sh erneuern
#   bash tools/autolauf_sperre.sh freigeben
# Rückgabe: 0 = erfolgreich bzw. frei · 2 = von einem anderen Lauf belegt · 3 = Stoppschalter gesetzt · 1 = Fehler
set -u
ZWEIG="autolauf/sperre"
ABLAUF_S="${AUTOLAUF_ABLAUF_S:-14400}"
ID_DATEI="$HOME/.autolauf_id"
cmd="${1:-pruefen}"

git rev-parse --git-dir >/dev/null 2>&1 || { echo "FEHLER: nicht in einem Git-Repository"; exit 1; }

if ! git fetch -q --depth=3 origin "+refs/heads/$ZWEIG:refs/remotes/origin/$ZWEIG" 2>/dev/null; then
  echo "FEHLER: Sperrzweig $ZWEIG nicht lesbar"; exit 1
fi
SPITZE="$(git rev-parse "refs/remotes/origin/$ZWEIG")"
BETREFF="$(git log -1 --format=%s "$SPITZE")"
ZEIT="$(git log -1 --format=%ct "$SPITZE")"
ALTER=$(( $(date +%s) - ZEIT ))
LEER="$(git hash-object -w -t tree /dev/null)"
ID="$(cat "$ID_DATEI" 2>/dev/null || true)"

stopp_gesetzt() {
  git fetch -q --depth=1 origin "+refs/heads/main:refs/remotes/origin/main" 2>/dev/null || return 1
  git cat-file -e "refs/remotes/origin/main:AUTOLAUF_STOPP" 2>/dev/null
}
gehoert_mir() { [[ -n "$ID" && "$BETREFF" == BELEGT* && "$BETREFF" == *" $ID" ]]; }
belegt_von_anderem() { [[ "$BETREFF" == BELEGT* ]] && ! gehoert_mir && (( ALTER < ABLAUF_S )); }
setze() {
  local neu
  neu="$(git -c user.name="${GIT_AUTHOR_NAME:-Claude}" -c user.email="${GIT_AUTHOR_EMAIL:-noreply@anthropic.com}" \
        commit-tree "$LEER" -p "$SPITZE" -m "$1")" || return 1
  git -c push.negotiate=false push -q origin "$neu:refs/heads/$ZWEIG" 2>/dev/null
}

case "$cmd" in
  pruefen)
    echo "Sperre: $BETREFF (vor $((ALTER / 60)) min)"
    if stopp_gesetzt; then echo "STOPP: AUTOLAUF_STOPP liegt auf main"; exit 3; fi
    belegt_von_anderem && exit 2
    exit 0 ;;
  erwerben)
    if stopp_gesetzt; then echo "STOPP: AUTOLAUF_STOPP liegt auf main – kein Lauf"; exit 3; fi
    if belegt_von_anderem; then echo "BELEGT von anderem Lauf: $BETREFF (vor $((ALTER / 60)) min)"; exit 2; fi
    ID="lauf-$(date -u +%Y%m%dT%H%MZ)-$RANDOM"
    if [[ "$BETREFF" == BELEGT* ]]; then echo "Hinweis: abgelaufene Sperre übernommen: $BETREFF (vor $((ALTER / 60)) min)"; fi
    if setze "BELEGT $(date -u +%FT%TZ) $ID"; then
      echo "$ID" > "$ID_DATEI"; echo "erworben: $ID"; exit 0
    fi
    echo "BELEGT: ein anderer Lauf war schneller"; exit 2 ;;
  erneuern)
    gehoert_mir || { echo "FEHLER: Die Sperre gehört nicht diesem Lauf: $BETREFF"; exit 1; }
    setze "BELEGT $(date -u +%FT%TZ) $ID" && { echo "erneuert: $ID"; exit 0; }
    echo "FEHLER beim Erneuern"; exit 1 ;;
  freigeben)
    gehoert_mir || { echo "Hinweis: Die Sperre gehört nicht diesem Lauf, nichts freigegeben: $BETREFF"; exit 1; }
    setze "FREI $(date -u +%FT%TZ) nach $ID" && { rm -f "$ID_DATEI"; echo "freigegeben"; exit 0; }
    echo "FEHLER beim Freigeben"; exit 1 ;;
  *)
    echo "Aufruf: bash tools/autolauf_sperre.sh pruefen|erwerben|erneuern|freigeben"; exit 1 ;;
esac
