class_name TraitDefinition
extends RefCounted
## Alpha 1.7 (Prompt 7 §5): Merkmalsdefinitionen aus data/config/genetics.json, ergänzt um Erblichkeit, Mutationschance und
## Grenzen aus der Excel (data/generated/excel/genetics.json). Ein nicht unterstütztes Merkmal (supported = false) wird nie
## aktiviert – es steht mit Grund in der Übersicht.

static func load_all(db: DefinitionDB) -> Dictionary:
	var cfg := db.config("genetics")
	var out := {}
	for tid in cfg.get("traits", {}):
		var t: Dictionary = (cfg["traits"][tid] as Dictionary).duplicate(true)
		t["id"] = tid
		var ex: Dictionary = db.get_def("genetics", str(t.get("excel", ""))) if str(t.get("excel", "")) != "" else {}
		t["inherit"] = float(ex.get("inheritance_rate", t.get("inherit", 0.7)))
		t["mutation"] = float(ex.get("mutation_chance", t.get("mutation", 0.1)))
		t["source"] = "Excel 13_Vererbung_Genetik (%s)" % str(t["excel"]) if not ex.is_empty() else "Roadmap Alpha 1.7 (Annahme)"
		out[tid] = t
	return out


static func supported(defs: Dictionary) -> Array:
	var ids: Array = []
	for tid in defs:
		if bool(defs[tid].get("supported", false)):
			ids.append(tid)
	ids.sort()
	return ids


## Übersicht für Doku und Oberfläche: [{id, name, gen, quelle, erblichkeit, mutation, unterstützt, grund}]
static func overview(defs: Dictionary) -> Array:
	var ids := defs.keys()
	ids.sort()
	var out: Array = []
	for tid in ids:
		var t: Dictionary = defs[tid]
		out.append({"id": tid, "name": str(t.get("name", tid)), "gen": str(t.get("gene", "")), "quelle": str(t.get("source", "")),
			"erblichkeit": float(t.get("inherit", 0.0)), "mutation": float(t.get("mutation", 0.0)), "unterstuetzt": bool(t.get("supported", false)),
			"grund": str(t.get("reason", t.get("effect", "")))})
	return out


## Wert eines Merkmals aus den Genen (mit Vorgabe für Gene, die Startwesen nicht haben).
static func value_of(t: Dictionary, genes: Dictionary):
	var g := str(t.get("gene", ""))
	if genes.has(g):
		return genes[g]
	return t.get("default", null)
