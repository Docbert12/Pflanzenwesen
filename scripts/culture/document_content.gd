class_name DocumentContent
extends RefCounted
## Alpha 1.16 (Prompt 11 §8, §12): Übersetzung zwischen einer strukturierten Aussage und der Folge von Bedeutungen, die
## geschrieben wird – und zurück. Der Rückweg verwendet NUR die verstandenen Zeichen: Fehlt ein nötiges Zeichen (unbekannt,
## unleserlich, ausgelassen), gibt es keine Aussage; nichts wird ergänzt. Abschreibfehler ändern deshalb die Aussage mit.
## Arten (type):
##   verfahren {key, result}          Verfahrensschlüssel aus ProceduralKnowledge und Ergebnis gut/schlecht
##   vergleich {key, at, other, by}   Fassung key ist besser als dieselbe mit Teil other an Stelle at (by sicher|schnell; ProcedureReview)
##   ort       {what, pos [x, z]}     „hier gibt es <what>“ (Raster RASTER_M)
##   warnung   {what, pos}            „hier droht <what>“
##   zahl      {what, n}              Menge von etwas (Kerbholz, Bestand)
##   mass      {what, n, unit}        Maß in Einheiten (stab, gewicht)
##   kalender  {pattern, days}        Himmelsregel: <pattern> alle <days> Tage
##   regel     {nid, rule}            Regel einer Gemeinschaft (1.14)
##   deutung   {iid, event, cause}    Deutung eines Ereignisses (1.14)
##   notiz     {who, what}            persönliche Aufzeichnung
##   katalog   {docs [Art, …]}        Verzeichnis einer Sammlung

const RASTER_M := 2.0
const DELIMS := ":>+"
const TYPE_LABEL := {"verfahren": "Anleitung", "vergleich": "Vergleich", "ort": "Ortshinweis", "warnung": "Warnung", "zahl": "Zählung", "mass": "Maßangabe",
	"kalender": "Kalender", "regel": "Regel", "deutung": "Deutung", "notiz": "Notiz", "katalog": "Verzeichnis"}


static func place_token(pos: Array) -> String:
	return "ort:%d,%d" % [int(floorf(float(pos[0]) / RASTER_M)), int(floorf(float(pos[1]) / RASTER_M))]


static func place_pos(token: String) -> Array:
	var p := token.substr(4).split(",")
	if p.size() != 2:
		return []
	return [(float(int(p[0])) + 0.5) * RASTER_M, (float(int(p[1])) + 0.5) * RASTER_M]


## Aussage → {"meanings": [...], "fmt": Trennzeichen des Verfahrensschlüssels (Satzbau, keine Bedeutung)}.
## bundles = Zahlzeichen, die der Schreiber kennt.
static func encode(st: Dictionary, bundles: Array) -> Dictionary:
	var m: Array = []
	var fmt := ""
	match str(st.get("type", "")):
		"verfahren", "vergleich":
			var key := str(st["key"])
			var part := ""
			var parts: Array = []
			for i in key.length():
				var ch := key[i]
				if DELIMS.contains(ch):
					parts.append(part)
					part = ""
					fmt += ch
				else:
					part += ch
			parts.append(part)
			m.append("tun:%s" % parts[0])
			for i in range(1, parts.size()):
				m.append("teil:%s" % parts[i])
			if str(st["type"]) == "vergleich":
				m.append_array(["besser_als", "teil:%s" % str(st["other"]), str(st["by"])])
				fmt += "|%d" % int(st["at"])
			else:
				m.append("gut" if str(st.get("result", "gut")) == "gut" else "schlecht")
		"ort":
			m = [str(st["what"]), place_token(st["pos"])]
		"warnung":
			m = ["warnung", str(st["what"]), place_token(st["pos"])]
		"zahl":
			m = [str(st["what"])] + SymbolSystem.number_meanings(int(st["n"]), bundles)
		"mass":
			m = [str(st["what"])] + SymbolSystem.number_meanings(int(st["n"]), bundles) + [str(st.get("unit", "stab"))]
		"kalender":
			m = [str(st["pattern"])] + SymbolSystem.number_meanings(int(st["days"]), bundles) + ["tag"]
		"regel":
			m = ["regel", "r:%s" % str(st.get("rule", ""))]
		"deutung":
			m = ["deutung", "d:%s" % str(st.get("event", "")), "d:%s" % str(st.get("cause", ""))]
		"notiz":
			m = ["wer:%d" % int(st.get("who", 0)), str(st.get("what", ""))]
		"katalog":
			for d in st.get("docs", []):
				m.append("dok:%s" % str(d))
	return {"meanings": m, "fmt": fmt}


## Folge verstandener Bedeutungen („“ = nicht verstanden) → Aussage oder {} (nötiger Teil fehlt).
## ref = Bezugsnummern der Aufzeichnung (nid, iid), die nur bei vollständigem Verstehen gelten.
static func decode(type: String, fmt: String, meanings: Array, ref: Dictionary = {}) -> Dictionary:
	if meanings.is_empty() or "" in meanings:
		return {}
	var first := str(meanings[0])
	match type:
		"verfahren":
			if not first.begins_with("tun:") or meanings.size() != fmt.length() + 2:
				return {}
			var res := str(meanings[-1])
			if not res in ["gut", "schlecht"]:
				return {}
			var key := first.substr(4)
			for i in fmt.length():
				var t := str(meanings[i + 1])
				if not t.begins_with("teil:"):
					return {}
				key += fmt[i] + t.substr(5)
			return {"type": type, "key": key, "result": res}
		"vergleich":
			var fp := fmt.split("|")
			if fp.size() != 2 or not first.begins_with("tun:") or meanings.size() != fp[0].length() + 4 or str(meanings[-3]) != "besser_als" or not str(meanings[-2]).begins_with("teil:") or not str(meanings[-1]) in ["sicher", "schnell"]:
				return {}
			var key2 := first.substr(4)
			for i in fp[0].length():
				var t2 := str(meanings[i + 1])
				if not t2.begins_with("teil:"):
					return {}
				key2 += fp[0][i] + t2.substr(5)
			return {"type": type, "key": key2, "at": int(fp[1]), "other": str(meanings[-2]).substr(5), "by": str(meanings[-1])}
		"ort":
			if meanings.size() != 2 or not str(meanings[1]).begins_with("ort:"):
				return {}
			return {"type": type, "what": first, "pos": place_pos(str(meanings[1]))}
		"warnung":
			if meanings.size() != 3 or first != "warnung" or not str(meanings[2]).begins_with("ort:"):
				return {}
			return {"type": type, "what": str(meanings[1]), "pos": place_pos(str(meanings[2]))}
		"zahl":
			return {"type": type, "what": first, "n": SymbolSystem.number_value(meanings.slice(1))}
		"mass":
			if meanings.size() < 3:
				return {}
			return {"type": type, "what": first, "n": SymbolSystem.number_value(meanings.slice(1, -1)), "unit": str(meanings[-1])}
		"kalender":
			if meanings.size() < 3 or str(meanings[-1]) != "tag":
				return {}
			return {"type": type, "pattern": first, "days": SymbolSystem.number_value(meanings.slice(1, -1))}
		"regel":
			if meanings.size() != 2 or first != "regel":
				return {}
			return {"type": type, "rule": str(meanings[1]).substr(2), "nid": int(ref.get("nid", 0))}
		"deutung":
			if meanings.size() != 3 or first != "deutung":
				return {}
			return {"type": type, "event": str(meanings[1]).substr(2), "cause": str(meanings[2]).substr(2), "iid": int(ref.get("iid", 0))}
		"notiz":
			if meanings.size() != 2:
				return {}
			return {"type": type, "who": int(first.substr(4)), "what": str(meanings[1])}
		"katalog":
			var docs: Array = []
			for t in meanings:
				docs.append(str(t).substr(4))
			return {"type": type, "docs": docs}
	return {}


## Lesbarer Satz aus einer Aussage (für den Spieler; keine erfundenen Einzelheiten).
static func text(st: Dictionary, ctx: LifeContext = null) -> String:
	match str(st.get("type", "")):
		"verfahren":
			return "%s – %s" % [ProceduralKnowledge.describe_key(str(st["key"])), "gelingt" if str(st["result"]) == "gut" else "misslingt"]
		"vergleich":
			return "%s – %s als mit %s" % [ProceduralKnowledge.describe_key(str(st["key"])), "gelingt öfter" if str(st["by"]) == "sicher" else "geht schneller", SymbolSystem.label("teil:%s" % str(st["other"]), ctx)]
		"ort":
			return "%s bei (%.0f, %.0f)" % [SymbolSystem.label(str(st["what"]), ctx), float(st["pos"][0]), float(st["pos"][1])]
		"warnung":
			return "Warnung: %s bei (%.0f, %.0f)" % [SymbolSystem.label(str(st["what"]), ctx), float(st["pos"][0]), float(st["pos"][1])]
		"zahl":
			return "%d × %s" % [int(st["n"]), SymbolSystem.label(str(st["what"]), ctx)]
		"mass":
			return "%s misst %d %s" % [SymbolSystem.label(str(st["what"]), ctx), int(st["n"]), {"stab": "Stablängen", "gewicht": "Gewichtssteine"}.get(str(st.get("unit", "")), str(st.get("unit", "")))]
		"kalender":
			return "%s alle %d Tage" % [SymbolSystem.label(str(st["pattern"]), ctx), int(st["days"])]
		"regel":
			return "Regel: %s" % NormSystem._expected(str(st.get("rule", "")))
		"deutung":
			return "„%s“ kommt von: %s" % [str(st.get("event", "")), str(SymbolSystem.CAUSE_NAME.get(str(st.get("cause", "")), str(st.get("cause", ""))))]
		"notiz":
			return "Wesen #%d: %s" % [int(st.get("who", 0)), SymbolSystem.label(str(st.get("what", "")), ctx)]
		"katalog":
			var n := {}
			for d in st.get("docs", []):
				n[d] = int(n.get(d, 0)) + 1
			var p: Array = []
			for k in n:
				p.append("%d × %s" % [n[k], TYPE_LABEL.get(k, k)])
			return "Verzeichnis: " + ", ".join(p)
	return "?"
