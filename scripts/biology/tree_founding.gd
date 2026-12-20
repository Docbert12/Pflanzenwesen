class_name TreeFounding
extends RefCounted
## Alpha 1.6 (Plan L7, Prompt 7 §12, docs/reproduction_and_trees.md): Gründungsprojekt eines weiteren Lebensbaums.
## Verbindlich: genau `victims` (50) gültig registrierte Opfer; jedes Wesen zählt nur einmal und nur für ein Projekt;
## normale Tode und die Aufnahme einer Leiche zählen nicht. Registriert wird nur über die ausdrückliche Handlung
## `contribute_to_founding` (das Wesen gibt sich dem Projekt, Todesursache „Opfer (Gründungsprojekt #n)“) oder die klar
## gekennzeichnete Testausführung. Kein Verhalten wählt das von sich aus (keine organisierte Opferung).
## Standort und Ressourcen (Biomasse, Stickstoff – aus dem Vorrat eines Baums übertragen) werden getrennt geprüft.
## Sind 50 Opfer erreicht, aber Standort oder Ressourcen fehlen, entsteht kein Baum; das Projekt nennt, was fehlt, und
## verlangt keine Opfer mehr. Die Gründung ist atomar: einmal Ressourcen verbrauchen, genau ein neuer Baum.

## Projekt: {id, tree, site: [x,y,z], victims: [cid…], dm, n, status, result_tree, created_t, test, missing}

static func new_project(projects: Array, next_id: int, tree_id: int, site: Vector3, now: float, test: bool) -> Dictionary:
	var p := {"id": next_id, "tree": tree_id, "site": [site.x, site.y, site.z], "victims": [], "dm": 0.0, "n": 0.0,
		"status": "sammelt", "result_tree": 0, "created_t": snappedf(now, 0.1), "test": test, "missing": []}
	projects.append(p)
	return p


## Ist ein Wesen schon irgendwo gezählt?
static func counted_anywhere(projects: Array, cid: int) -> int:
	for p in projects:
		if cid in (p["victims"] as Array):
			return int(p["id"])
	return 0


## Registriert ein Opfer (nur aus contribute_to_founding bzw. der Testausführung). Rückgabe {ok, code, message}.
static func register(projects: Array, pid: int, cid: int, cfg: Dictionary) -> Dictionary:
	var p := find(projects, pid)
	if p.is_empty():
		return {"ok": false, "code": "no_project", "message": "Kein Gründungsprojekt #%d." % pid}
	if str(p["status"]) == "gegründet":
		return {"ok": false, "code": "done", "message": "Projekt #%d ist abgeschlossen." % pid}
	var other := counted_anywhere(projects, cid)
	if other != 0:
		return {"ok": false, "code": "already_counted", "message": "Wesen #%d zählt schon für Projekt #%d." % [cid, other]}
	var need := int(cfg.get("founding", {}).get("victims", 50))
	if (p["victims"] as Array).size() >= need:
		return {"ok": false, "code": "enough", "message": "Projekt #%d hat schon %d Opfer." % [pid, need]}
	(p["victims"] as Array).append(cid)
	return {"ok": true, "code": "", "message": "Opfer %d von %d für Projekt #%d." % [(p["victims"] as Array).size(), need, pid]}


static func find(projects: Array, pid: int) -> Dictionary:
	for p in projects:
		if int(p["id"]) == pid:
			return p
	return {}


## Ressourcen eines Baums ins Projekt übertragen (aus seinem Vorrat, gebucht als „freigegeben“ des Baums).
static func transfer(tree: LifeTree, p: Dictionary, dm: float, n: float) -> Dictionary:
	var tdm := minf(dm, tree.bio_dm)
	var tn := minf(n, tree.n_kg)
	tree.bio_dm -= tdm
	tree.n_kg -= tn
	tree.book["released_dm"] += tdm
	tree.book["released_n"] += tn
	p["dm"] = float(p["dm"]) + tdm
	p["n"] = float(p["n"]) + tn
	return {"dm": tdm, "n": tn}


## Was fehlt noch? (leer = Gründung möglich). site_ok: Ergebnis der Standortprüfung des Moduls.
static func missing(p: Dictionary, cfg: Dictionary, site_ok: String) -> Array:
	var fc: Dictionary = cfg.get("founding", {})
	var m: Array = []
	var need := int(fc.get("victims", 50))
	var have := (p["victims"] as Array).size()
	if have < need:
		m.append("Opfer %d von %d" % [have, need])
	if site_ok != "":
		m.append("Standort: " + site_ok)
	if float(p["dm"]) < float(fc.get("min_dm_kg", 20.0)):
		m.append("Biomasse %.1f von %.1f kg" % [float(p["dm"]), float(fc.get("min_dm_kg", 20.0))])
	if float(p["n"]) < float(fc.get("min_n_kg", 0.5)):
		m.append("Stickstoff %.2f von %.2f kg" % [float(p["n"]), float(fc.get("min_n_kg", 0.5))])
	return m
