class_name ProjectSystem
extends RefCounted
## Alpha 1.12 (Prompt 9 §8–11, Plan S9–S13): gemeinsame Bauprojekte. Ein Wesen schlägt vor (Baustelle + Projekt), andere
## erfahren davon nur durch Wahrnehmung oder Mitteilung (known_by) und nehmen freiwillig eine Aufgabe an. Aufgaben entstehen
## aus dem Zustand des Bauwerks (freier Platz mit erfüllter Abstützung → „setzen“, zwei gesetzte Teile ohne Bindung →
## „binden“, gerissene Verbindung → „reparieren“). Eine angenommene Aufgabe hat einen Bearbeiter, ggf. ein reserviertes
## Teil und eine Ablaufzeit; ohne Fortschritt läuft sie ab und wird wieder frei. Fehlt Material, pausiert das Projekt mit
## Grund. Tote oder ausgestiegene Beteiligte geben ihre Aufgaben frei, der Baufortschritt bleibt. Kein globaler Verteiler.

var ctx: LifeContext
var projects: Dictionary = {}     # id → Projekt
var next_id: int = 1
var stats := {"proposed": 0, "joined": 0, "tasks_done": 0, "tasks_expired": 0, "abandoned": 0, "completed": 0, "paused": 0}


func setup(p_ctx: LifeContext) -> void:
	ctx = p_ctx


func pc() -> Dictionary:
	return BuildingSystem.scfg(ctx).get("project", {})


func active() -> bool:
	return not projects.is_empty()


## Vorschlag: Baustelle nach Bauplan anlegen und Projekt eröffnen. Initiator ist Beteiligter und kennt es.
func propose(cr: Creature, blueprint: String, pos: Vector3, heading: float = 0.0, origin: String = "") -> Dictionary:
	if not BuildingSystem.is_blueprint(ctx, blueprint):
		return {"ok": false, "message": "unbekannter Bauplan %s" % blueprint}
	var s := BuildingSystem.create_site(ctx, blueprint, pos, heading, cr.id if cr != null else 0, origin if origin != "" else ("Vorschlag von #%d" % cr.id if cr != null else "test_equipment"))
	if s == null:
		return {"ok": false, "message": "Baustelle konnte nicht angelegt werden"}
	var p := {"id": next_id, "initiator": cr.id if cr != null else 0, "goal": blueprint, "site": s.id, "pos": [pos.x, pos.y, pos.z],
		"participants": [cr.id] if cr != null else [], "known_by": [cr.id] if cr != null else [], "declined": [], "tasks": {}, "status": "aktiv",
		"pause_reason": "", "created_t": snappedf(ctx.now(), 0.1), "last_progress_t": snappedf(ctx.now(), 0.1), "missing": {}}
	next_id += 1
	s.project_id = int(p["id"])
	projects[int(p["id"])] = p
	stats["proposed"] = int(stats["proposed"]) + 1
	ctx.publish({"type": "project_proposed", "actor": cr.id if cr != null else 0, "target": 0, "position": pos,
		"consequences": {"project": p["id"], "goal": blueprint, "structure": s.id}, "visibility_m": float(pc().get("perceive_m", 15.0))})
	return {"ok": true, "id": int(p["id"]), "structure": s.id, "message": "Projekt #%d vorgeschlagen: %s" % [int(p["id"]), s.label]}


func structure_of(p: Dictionary) -> Structure:
	return ctx.structures.get(int(p["site"]), null)


## Offene Aufgaben aus dem Bauzustand (Schlüssel „slot:i“, „joint:k“, „repair:q“).
func open_tasks(p: Dictionary) -> Array:
	var s := structure_of(p)
	if s == null:
		return []
	var out: Array = []
	for i in s.slots.size():
		if int(s.slots[i].get("part_id", 0)) == 0:
			var role := BuildingSystem.role_of(ctx, s, i)
			if BuildingSystem.buildable(ctx, s, i):
				out.append({"key": "slot:%d" % i, "kind": "setzen", "slot": i, "role": role})
	var js: Array = BuildingSystem.bp(ctx, s.blueprint).get("joints", [])
	for k in js.size():
		if BuildingSystem.joint_done(s, k):
			continue
		var j: Array = js[k]
		if int(s.slots[int(j[0])].get("part_id", 0)) != 0 and int(s.slots[int(j[1])].get("part_id", 0)) != 0:
			out.append({"key": "joint:%d" % k, "kind": "binden", "joint": k})
	for q in s.joints.size():
		if bool(s.joints[q].get("broken", false)):
			out.append({"key": "repair:%d" % q, "kind": "reparieren", "joint": int(s.joints[q]["joint"])})
	return out


## Ist ein Stück schon für eine Projektaufgabe reserviert (von einem anderen Wesen)?
func reserved_by_task(piece_id: int, except_creature: int = 0) -> int:
	for pid in projects:
		for k in projects[pid]["tasks"]:
			var t: Dictionary = projects[pid]["tasks"][k]
			if int(t.get("piece", 0)) == piece_id and int(t["creature"]) != except_creature:
				return int(t["creature"])
	return 0


func reserve_piece(cr: Creature, piece_id: int) -> bool:
	if reserved_by_task(piece_id, cr.id) != 0:
		return false
	var tk := task_of(cr)
	if tk.is_empty():
		return false
	(tk["task"] as Dictionary)["piece"] = piece_id
	return true


## Wissen: wer den Vorschlag oder die Baustelle wahrnimmt (Ereignis), kennt das Projekt.
func on_event(ev: Dictionary, perceivers: Array) -> void:
	var t := str(ev.get("type", ""))
	if not t in ["project_proposed", "part_built_in", "parts_bound", "site_marked"]:
		return
	var pid := int(ev.get("consequences", {}).get("project", 0))
	if pid == 0:
		var sid := int(ev.get("consequences", {}).get("structure", 0))
		var s: Structure = ctx.structures.get(sid, null)
		pid = s.project_id if s != null else 0
	var p: Dictionary = projects.get(pid, {})
	if p.is_empty():
		return
	for cid in perceivers:
		if not int(cid) in p["known_by"]:
			(p["known_by"] as Array).append(int(cid))


func knows(cr: Creature, p: Dictionary) -> bool:
	return cr.id in p.get("known_by", [])


## Eine Aufgabe annehmen (freiwillig): erste offene, nicht vergebene Aufgabe.
func accept(cr: Creature, pid: int) -> Dictionary:
	var p: Dictionary = projects.get(pid, {})
	if p.is_empty() or str(p["status"]) in ["fertig", "aufgegeben"]:
		return {"ok": false, "message": "kein laufendes Projekt #%d" % pid}
	if not knows(cr, p):
		return {"ok": false, "message": "kennt das Projekt nicht"}
	if task_of(cr) != {}:
		return {"ok": false, "message": "hat schon eine Aufgabe"}
	for t in open_tasks(p):
		if (p["tasks"] as Dictionary).has(str(t["key"])):
			continue
		var exp := ctx.now() + float(pc().get("task_expire_s", 240.0))
		p["tasks"][str(t["key"])] = {"creature": cr.id, "since": snappedf(ctx.now(), 0.1), "expires": snappedf(exp, 0.1), "piece": 0, "kind": t["kind"],
			"slot": int(t.get("slot", -1)), "joint": int(t.get("joint", -1)), "role": str(t.get("role", "")), "state": "angenommen"}
		if not cr.id in p["participants"]:
			(p["participants"] as Array).append(cr.id)
			stats["joined"] = int(stats["joined"]) + 1
			if ctx.society != null:          # Alpha 1.14 (D23 b): angenommene Vorhaben heben den Einfluss des Vorschlagenden
				ctx.society.leadership.note_project(int(p.get("proposer", 0)), cr.id, true)
		ctx.publish({"type": "task_accepted", "actor": cr.id, "target": 0, "position": _ppos(p),
			"consequences": {"project": pid, "task": str(t["key"]), "kind": str(t["kind"])}, "visibility_m": 8.0})
		return {"ok": true, "key": str(t["key"]), "message": "übernimmt Aufgabe %s (%s) im Projekt #%d" % [str(t["key"]), str(t["kind"]), pid]}
	return {"ok": false, "message": "keine freie Aufgabe"}


func decline(cr: Creature, pid: int) -> void:
	var p: Dictionary = projects.get(pid, {})
	if not p.is_empty() and not cr.id in p["declined"]:
		(p["declined"] as Array).append(cr.id)
		if ctx.society != null:
			ctx.society.leadership.note_project(int(p.get("proposer", 0)), cr.id, false)


func task_of(cr: Creature) -> Dictionary:
	for pid in projects:
		var p: Dictionary = projects[pid]
		for k in p["tasks"]:
			var t: Dictionary = p["tasks"][k]
			if int(t["creature"]) == cr.id:
				return {"project": pid, "key": k, "task": t}
	return {}


func release(cr_id: int, reason: String) -> void:
	for pid in projects:
		var p: Dictionary = projects[pid]
		for k in (p["tasks"] as Dictionary).keys():
			var t: Dictionary = p["tasks"][k]
			if int(t["creature"]) == cr_id:
				_free_task(p, k, reason)


func _free_task(p: Dictionary, k: String, reason: String) -> void:
	var t: Dictionary = p["tasks"].get(k, {})
	if t.is_empty():
		return
	p["tasks"].erase(k)
	ctx.log_event("project_task_released", [int(t["creature"])], {"project": p["id"], "task": k, "reason": reason})
	# Alpha 1.14: eine übernommene Aufgabe abzubrechen (nicht erledigt, nicht gestorben) ist sichtbar – nur wenn es Regeln gibt
	# (sonst kein neues Ereignis; Gleichheitsnachweis 1.12).
	if reason != "erledigt" and reason != "Bearbeiter gestorben" and ctx.society != null and ctx.society.norms.active():
		var cr: Creature = ctx.creatures.get(int(t["creature"]), null)
		if cr != null and cr.alive:
			ctx.publish({"type": "project_task_abandoned", "actor": cr.id, "target": 0, "position": cr.position,
				"consequences": {"project": int(p["id"]), "task": k, "reason": reason}, "visibility_m": 6.0})


## Fortschritt einer Aufgabe. real = false (nur suchen, nichts gefunden): Zustand merken, aber kein Fortschritt des Projekts
## (sonst pausierte ein Projekt ohne Material nie).
func progress(cr: Creature, what: String, real: bool = true) -> void:
	var tk := task_of(cr)
	if tk.is_empty():
		return
	var p: Dictionary = projects[int(tk["project"])]
	var t: Dictionary = tk["task"]
	t["state"] = what
	if not real:
		return
	t["expires"] = snappedf(ctx.now() + float(pc().get("task_expire_s", 240.0)), 0.1)
	p["last_progress_t"] = snappedf(ctx.now(), 0.1)


func done(cr: Creature) -> void:
	var tk := task_of(cr)
	if tk.is_empty():
		return
	var p: Dictionary = projects[int(tk["project"])]
	_free_task(p, str(tk["key"]), "erledigt")
	stats["tasks_done"] = int(stats["tasks_done"]) + 1
	p["last_progress_t"] = snappedf(ctx.now(), 0.1)
	_practice(cr, "bauen")


func _practice(cr: Creature, kind: String) -> void:
	var pr: Dictionary = cr.tech.get("practice", {})
	pr[kind] = int(pr.get(kind, 0)) + 1
	cr.tech["practice"] = pr


func _ppos(p: Dictionary) -> Vector3:
	var a: Array = p["pos"]
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


## Takt (je Sekunde vom Modul): abgelaufene Aufgaben, tote/ausgestiegene Bearbeiter, Fertigstellung, Pause bei Mangel.
func tick() -> void:
	var now := ctx.now()
	for pid in SaveManager.sorted_keys(projects):
		var p: Dictionary = projects[pid]
		if str(p["status"]) == "fertig" and str(p["goal"]) in ["aufzug", "winde"]:          # Alpha 1.18: Seil gerissen oder Ausleger gebrochen – es gibt wieder etwas zu tun
			var ls := structure_of(p)
			if ls != null and ls.status != "fertig":
				p["status"] = "aktiv"
				p["last_progress_t"] = snappedf(now, 0.1)
				p["missing"] = {}
		if str(p["status"]) in ["fertig", "aufgegeben"]:
			continue
		var s := structure_of(p)
		if s == null:
			p["status"] = "aufgegeben"
			p["pause_reason"] = "Baustelle existiert nicht mehr"
			stats["abandoned"] = int(stats["abandoned"]) + 1
			continue
		for k in (p["tasks"] as Dictionary).keys():
			var t: Dictionary = p["tasks"][k]
			var c: Creature = ctx.creatures.get(int(t["creature"]), null)
			if c == null or not c.alive:
				_free_task(p, k, "Bearbeiter gestorben")
			elif now > float(t["expires"]):
				_free_task(p, k, "abgelaufen ohne Fortschritt")
				stats["tasks_expired"] = int(stats["tasks_expired"]) + 1
		for cid in (p["participants"] as Array).duplicate():
			var c2: Creature = ctx.creatures.get(int(cid), null)
			if c2 == null or not c2.alive:
				(p["participants"] as Array).erase(cid)
		if s.status == "fertig":
			p["status"] = "fertig"
			stats["completed"] = int(stats["completed"]) + 1
			ctx.publish({"type": "project_completed", "actor": int(p["initiator"]), "target": 0, "position": _ppos(p),
				"consequences": {"project": pid, "structure": s.id, "goal": p["goal"]}, "visibility_m": 15.0})
			continue
		var missing: Dictionary = p.get("missing", {})
		if now - float(p["last_progress_t"]) > float(pc().get("pause_after_s", 600.0)):
			if str(p["status"]) != "pausiert":
				p["status"] = "pausiert"
				p["pause_reason"] = "kein Fortschritt seit %.0f s%s" % [now - float(p["last_progress_t"]), (": fehlt " + ", ".join(missing.keys())) if not missing.is_empty() else ""]
				stats["paused"] = int(stats["paused"]) + 1
				ctx.publish({"type": "project_paused", "actor": int(p["initiator"]), "target": 0, "position": _ppos(p),
					"consequences": {"project": pid, "reason": p["pause_reason"]}, "visibility_m": 10.0})
		elif str(p["status"]) == "pausiert":
			p["status"] = "aktiv"
			p["pause_reason"] = ""


## Material fehlt für eine Rolle (vom ausführenden Wesen gemeldet; Mitteilung des Bedarfs).
func report_missing(p: Dictionary, role: String) -> void:
	var m: Dictionary = p.get("missing", {})
	m[role] = snappedf(ctx.now(), 0.1)
	p["missing"] = m


func to_dict() -> Dictionary:
	var ps := {}
	for k in SaveManager.sorted_keys(projects):
		ps[str(k)] = (projects[k] as Dictionary).duplicate(true)
	return {"projects": ps, "next_id": next_id, "stats": stats.duplicate()}


func from_dict(d: Dictionary) -> Array:
	projects.clear()
	for k in d.get("projects", {}):
		var p: Dictionary = (d["projects"][k] as Dictionary).duplicate(true)
		p["id"] = int(p["id"])
		p["site"] = int(p["site"])
		p["initiator"] = int(p["initiator"])
		for key in ["participants", "known_by", "declined"]:
			var arr: Array = []
			for v in p.get(key, []):
				arr.append(int(v))
			p[key] = arr
		for tk in p.get("tasks", {}):
			var t: Dictionary = p["tasks"][tk]
			t["creature"] = int(t["creature"])
			t["piece"] = int(t.get("piece", 0))
			t["slot"] = int(t.get("slot", -1))
			t["joint"] = int(t.get("joint", -1))
			if t.has("avoid"):
				t["avoid"] = (t["avoid"] as Array).map(func(v): return int(v))
		projects[int(k)] = p
	next_id = int(d.get("next_id", 1))
	for k in d.get("stats", {}):
		stats[k] = d["stats"][k]
	# Laden: Aufgaben toter oder fehlender Wesen frei, Reservierungen prüfen (kein erneuter Verbrauch)
	for pid in projects:
		var p2: Dictionary = projects[pid]
		for tk2 in (p2["tasks"] as Dictionary).keys():
			var c: Creature = ctx.creatures.get(int(p2["tasks"][tk2]["creature"]), null)
			if c == null or not c.alive:
				p2["tasks"].erase(tk2)
	return []


func audit() -> Array:
	var p: Array = []
	var owner := {}
	for pid in projects:
		var pr: Dictionary = projects[pid]
		for k in pr["tasks"]:
			var t: Dictionary = pr["tasks"][k]
			var cid := int(t["creature"])
			if owner.has(cid):
				p.append("Wesen #%d hat zwei Projektaufgaben" % cid)
			owner[cid] = true
			if int(t.get("piece", 0)) != 0 and not ctx.material_pieces.has(int(t["piece"])):
				p.append("Projekt #%d: reserviertes Teil #%d fehlt" % [int(pid), int(t["piece"])])
	return p
