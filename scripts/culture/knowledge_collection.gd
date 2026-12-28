class_name KnowledgeCollection
extends RefCounted
## Alpha 1.16 (Prompt 11 §15): Wissenssammlungen. Eine Sammlung ist ein wirklicher Lagerort (StoragePlace, auch der eines Lagergestells)
## mit mindestens min_docs Aufzeichnungen, den ein Wesen geordnet hat. Was darin liegt, wird nie gespeichert, sondern jedes Mal
## aus den Stücken am Ort bestimmt. Die Ordnung kennt nur, wer geordnet oder das Verzeichnis gelesen hat (cr.tech["collections"]).
## Zugang ist eine anerkannte Regel (frei oder nur für die Gemeinschaft), kein Schloss: Der Ort hindert niemanden körperlich.

var ctx: LifeContext
var items: Dictionary = {}           # id → {id, storage, founder, t, members, order, access, group, catalog}
var next_id: int = 1


func setup(p_ctx: LifeContext) -> void:
	ctx = p_ctx


func active() -> bool:
	return not items.is_empty()


func kcfg() -> Dictionary:
	return ctx.writing.cfg.get("collection", {})


## Aufzeichnungen, deren Träger in diesem Lager liegen (jetzt, aus den Stücken).
func docs_at(storage_id: int) -> Array:
	var s: StoragePlace = ctx.storages.get(storage_id, null)
	var out: Array = []
	if s == null:
		return out
	for pid in s.contents:
		var d: Dictionary = ctx.writing.docs.doc_on(int(pid))
		if not d.is_empty() and not int(d["id"]) in out:
			out.append(int(d["id"]))
	out.sort()
	return out


func at_storage(storage_id: int) -> Dictionary:
	for id in SaveManager.sorted_keys(items):
		if int(items[id]["storage"]) == storage_id:
			return items[id]
	return {}


## Ordnen (Handlung organize_collection): Wer ordnet, muss jede Aufzeichnung ansehen; einordnen kann er nur, was er teilweise versteht.
func organize(cr: Creature, storage_id: int) -> Dictionary:
	var ids := docs_at(storage_id)
	if ids.size() < int(kcfg().get("min_docs", 2)):
		return {"ok": false, "message": "zu wenige Aufzeichnungen am Ort (%d)" % ids.size()}
	var c := at_storage(storage_id)
	var fresh := c.is_empty()
	if fresh:
		var gid := 0
		if ctx.society != null:
			var gs: Array = ctx.society.groups.groups_of(cr.id)
			gid = int(gs[0]) if not gs.is_empty() else 0
		c = {"id": next_id, "storage": storage_id, "founder": cr.id, "t": ctx.now(), "members": [cr.id], "order": "nach Art", "access": "gruppe" if gid != 0 else "frei", "group": gid, "catalog": 0}
		items[next_id] = c
		next_id += 1
	elif not cr.id in c["members"]:
		(c["members"] as Array).append(cr.id)
	var known := {}
	for did in ids:
		var doc: Dictionary = ctx.writing.docs.docs[did]
		var t := "unbekannte Schrift"
		for s in doc["sections"]:
			if int(ctx.writing.understand(cr, doc, s)["known"]) > 0:
				t = str(s["type"])
				break
		known[str(did)] = t
	var kc: Dictionary = cr.tech.get("collections", {})
	kc[str(int(c["id"]))] = {"t": ctx.now(), "docs": known}
	cr.tech["collections"] = kc
	ctx.publish({"type": "collection_organized", "actor": cr.id, "target": storage_id, "position": cr.position,
		"consequences": {"collection": int(c["id"]), "docs": ids.size(), "new": fresh}, "visibility_m": 5.0})
	return {"ok": true, "collection": int(c["id"]), "docs": ids.size(), "message": "%d Aufzeichnungen geordnet" % ids.size()}


func may_use(cr: Creature, c: Dictionary) -> bool:
	if str(c.get("access", "frei")) == "frei" or cr.id in c["members"]:
		return true
	return ctx.society != null and int(c["group"]) != 0 and ctx.society.groups.is_member(cr.id, int(c["group"]))


## Aussage für ein Verzeichnis der Sammlung, wie das Wesen sie gerade kennt (kann später veraltet sein).
func catalog_statement(cr: Creature, c: Dictionary) -> Dictionary:
	var k: Dictionary = (cr.tech.get("collections", {}) as Dictionary).get(str(int(c["id"])), {})
	var types: Array = []
	for d in SaveManager.sorted_keys(k.get("docs", {})):
		var t := str(k["docs"][d])
		if t != "unbekannte Schrift":
			types.append(t)
	types.sort()
	return {"type": "katalog", "docs": types.slice(0, 12)} if not types.is_empty() else {}


func audit() -> Array:
	var errs: Array = []
	for id in items:
		if not ctx.storages.has(int(items[id]["storage"])):
			errs.append("Sammlung #%d: Lagerplatz #%d fehlt" % [int(id), int(items[id]["storage"])])
	return errs


## Sammlungen, deren Lagerplatz nicht mehr besteht, enden (die Aufzeichnungen liegen dann, wo sie liegen).
func prune() -> void:
	for id in items.keys():
		if not ctx.storages.has(int(items[id]["storage"])):
			ctx.log_event("collection_ended", [int(items[id]["founder"])], {"collection": int(id)})
			items.erase(id)


func to_dict() -> Dictionary:
	var out := {}
	for id in SaveManager.sorted_keys(items):
		out[str(id)] = (items[id] as Dictionary).duplicate(true)
	return {"items": out, "next_id": next_id}


func from_dict(d: Dictionary) -> void:
	items.clear()
	for k in d.get("items", {}):
		var c: Dictionary = (d["items"][k] as Dictionary).duplicate(true)
		for f in ["id", "storage", "founder", "group", "catalog"]:
			c[f] = int(c.get(f, 0))
		c["t"] = float(c.get("t", 0.0))
		var m: Array = []
		for v in c.get("members", []):
			m.append(int(v))
		c["members"] = m
		items[int(str(k))] = c
	next_id = int(d.get("next_id", items.size() + 1))
