#!/usr/bin/env python3
"""Leitlinie nach Alpha-Versionen: welche Erfindungen ab welcher Version physikalisch möglich werden.

Schreibt docs/leitlinie_erfindungen_je_version.md (Zählungen, Matrix Zeitalter × Version, vollständige Liste je
Version mit Zeitalter, Verfahren und Materialien) aus design/leitlinie/*.txt und tools/leitlinie/vokabular.py.
Planung, keine Freischaltung: entdecken müssen die Wesen jede Erfindung selbst (Roadmap Abschnitt 9 und 10).

    python3 tools/leitlinie_je_version.py            # Datei schreiben, Zusammenfassung ausgeben
    python3 tools/leitlinie_je_version.py --nur-zahlen
"""
from __future__ import annotations

import collections
import os
import sys

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(WURZEL, "tools"))
from leitlinie import quellen as Q  # noqa: E402
from leitlinie import vokabular as V  # noqa: E402

ZIEL = os.path.join(WURZEL, "docs", "leitlinie_erfindungen_je_version.md")
# Spalten der Zeitalter-Matrix (kumuliert)
MATRIX = ["0.6.1", "1.8", "1.11", "1.13", "1.16", "1.21", "1.24", "1.25", "1.26", "1.27", "1.28", "1.29", "1.30",
          "1.31", "1.32"]


def lade():
    erf, fehler = Q.lies_quellen(os.path.join(WURZEL, "design", "leitlinie"))
    if fehler:
        raise SystemExit("Fehler in den Quellen: %s" % fehler[:3])
    for e in erf:
        Q.leite_ab(e)
    return erf


def zahl(n: int) -> str:
    return "{:,}".format(n).replace(",", ".")


def zahlen(erf):
    je = collections.Counter(e["alpha"] for e in erf)
    zeilen = []
    kum = 0
    for vid, titel in V.ALPHA_VERSIONEN:
        n = je.get(vid, 0)
        if vid not in ("offen", "nie"):
            kum += n
        zeilen.append((vid, titel, n, kum))
    return zeilen


def text_version(vid: str) -> str:
    return "heute im Spiel (bis Alpha 1.5)" if vid == "0.6.1" else ("Alpha " + vid if vid not in ("offen", "nie") else vid)


def schreibe(erf):
    gesamt = len(erf)
    name_za = {nr: name for nr, name, *_r in V.ZEITALTER}
    zeilen = zahlen(erf)
    L = ["# Leitlinie nach Alpha-Versionen – welche Erfindungen ab wann möglich werden", "",
         "Erzeugt von `tools/leitlinie_je_version.py` aus `design/leitlinie/*.txt` und dem Alpha-Plan in "
         "`tools/leitlinie/vokabular.py` (Stand nach Alpha 1.5 und Entscheidung D19). **Nicht von Hand ändern** – "
         "Plan ändern und neu erzeugen.", "",
         "**Planung, keine Freischaltung:** Ab der genannten Version bietet das normale Spiel Physik, Materialien und "
         "Handlungen. Entdecken müssen die Wesen jede Erfindung selbst; Namen und Excel schalten nichts frei "
         "(kein Technologiebaum). Eine Erfindung ist ab der **spätesten** Version ihrer Verfahren und Materialien "
         "eingeplant. Einzelheiten je Version: `docs/ROADMAP_ALPHA.md` und `docs/planung_alpha_1_24_bis_1_33.md`.", "",
         "## 1. Zählung je Version", "",
         "| Version | Inhalt | neu möglich | kumuliert | Anteil |", "|---|---|---|---|---|"]
    for vid, titel, n, kum in zeilen:
        if vid in ("offen", "nie"):
            L.append("| %s | %s | %s | – | – |" % (vid, titel, zahl(n)))
        else:
            L.append("| %s | %s | %s | %s | %s %% |" % (text_version(vid), titel, zahl(n), zahl(kum),
                                                        ("%.1f" % (100.0 * kum / gesamt)).replace(".", ",")))
    L += ["", "Gesamt: %s Erfindungen in 24 Zeitaltern." % zahl(gesamt), "",
          "## 2. Anteil je Zeitalter (kumuliert)", "",
          "| Nr | Zeitalter | Erfindungen | " + " | ".join("heute" if v == "0.6.1" else v for v in MATRIX) + " |",
          "|---|---|---|" + "---|" * len(MATRIX)]
    for nr, name, *_r in V.ZEITALTER:
        es = [e for e in erf if e["zeitalter"] == nr]
        zellen = []
        for v in MATRIX:
            ok = sum(1 for e in es if e["alpha_rang"] <= V.ALPHA_RANG[v])
            zellen.append("%d %%" % round(100.0 * ok / max(1, len(es))))
        L.append("| %d | %s | %d | %s |" % (nr, name, len(es), " | ".join(zellen)))
    L += ["", "## 3. Grundlagen und Erfindungen je Version", ""]
    for vid, titel, n, kum in zeilen:
        if n == 0 and vid not in ("0.6.1",):
            continue
        L.append("### %s – %s (%s neu)" % (text_version(vid), titel, zahl(n)))
        gv = [V.VERFAHREN[c][0] for c in V.VERFAHREN if V.alpha_von("v", c) == vid]
        gm = [V.MATERIALIEN[c][0] for c in V.MATERIALIEN if V.alpha_von("m", c) == vid]
        if vid != "0.6.1":
            L.append("Neue Grundlagen – Verfahren: %s; Materialien: %s." % (", ".join(gv) or "—", ", ".join(gm) or "—"))
            L.append("")
        es = sorted((e for e in erf if e["alpha"] == vid), key=lambda e: (e["zeitalter"], e["name"]))
        za = None
        for e in es:
            if e["zeitalter"] != za:
                za = e["zeitalter"]
                L.append("")
                L.append("**%d %s**" % (za, name_za.get(za, "")))
                L.append("")
            vf = ", ".join(V.VERFAHREN[c][0] for c in e["verfahren"]) or "—"
            mt = ", ".join(V.MATERIALIEN[c][0] for c in e["materialien"]) or "—"
            L.append("- %s – %s · Verfahren: %s · Materialien: %s" % (e["name"], e["funktion"], vf, mt))
        L.append("")
    with open(ZIEL, "w", encoding="utf-8") as f:
        f.write("\n".join(L).rstrip() + "\n")
    return zeilen


def main():
    erf = lade()
    if "--nur-zahlen" in sys.argv:
        zeilen = zahlen(erf)
    else:
        zeilen = schreibe(erf)
        print("geschrieben:", os.path.relpath(ZIEL, WURZEL))
    for vid, titel, n, kum in zeilen:
        print("%-6s +%4d  kumuliert %4d  %s" % (vid, n, kum, titel))


if __name__ == "__main__":
    main()
