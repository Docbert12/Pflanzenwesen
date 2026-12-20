class_name IdeaCatalog
extends RefCounted
## Alpha 1.8 (Roadmap Muss 8, D4): Ideenkatalog aus der Leitlinie (data/generated/leitlinie/erfindungen.json, erzeugt
## mit tools/build_leitlinie.py --json). Nutzung 1: Hinweise für Ollama-Versuchsanfragen – nur Erfindungen, die im
## Spiel physikalisch möglich sind (Spielstand A); das Ergebnis bleibt Hypothese, ausgeführt wird nur über geprüfte
## Handlungen. Nutzung 2: Nachschlagewerk für den Spieler. KEINE Freischaltung, die Wesen sehen den Katalog nicht.

const PATH := "res://data/generated/leitlinie/erfindungen.json"
const NEED_PROCS := {"schneide": ["abschlagen"], "spitze": ["schneiden"], "behaelter": ["flechten", "schnur"]}
static var _cache: Array = []
static var _loaded: bool = false


static func all() -> Array:
	if not _loaded:
		_loaded = true
		if FileAccess.file_exists(PATH):
			var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
			if d is Dictionary:
				_cache = d.get("erfindungen", [])
	return _cache


static func possible() -> Array:
	return all().filter(func(e): return bool(e.get("im_spiel_moeglich", false)))


## Höchstens n Hinweise (Name, Funktion, Kette) zu den Bedarfen; nur im Spiel mögliche Erfindungen, frühe Zeitalter zuerst.
static func hints(_ctx: LifeContext, needs: Array, n: int) -> Array:
	var procs: Array = []
	for nd in needs:
		procs.append_array(NEED_PROCS.get(nd, []))
	if procs.is_empty():
		return []
	var out: Array = []
	for e in possible():
		var hit := false
		for v in e.get("verfahren", []):
			if str(v) in procs:
				hit = true
		if hit:
			out.append({"name": str(e["name"]), "funktion": str(e.get("funktion", "")), "kette": str(e.get("kette", ""))})
		if out.size() >= n:
			break
	return out


static func by_name(name: String) -> Dictionary:
	for e in all():
		if str(e.get("name", "")) == name:
			return e
	return {}
