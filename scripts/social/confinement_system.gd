class_name ConfinementSystem
extends RefCounted
## Alpha 1.14 (Prompt 10 §13): Gefangenschaft nur aus realen Bedingungen. Es gibt kein Statusfeld, das ein Wesen festhält:
##  - Hindernisse sind echtes Gelände (Zellen, 2 Zellen hohe Wand ist nicht übersteigbar) oder ein gebauter Zaun (1.12);
##  - ein Tor ist ein reales Stück (Stange/Brett) in einer Öffnung: geschlossen sperrt es genau diese Spalte für die
##    Wegsuche (wie der Zaun), geöffnet liegt es daneben; ein Riegel ist eine reale Schnur, von außen gebunden – sie hält,
##    bis die Druckkraft des Wesens ihre Reißkraft übersteigt (Versagensmodell: Schnur reißt);
##  - Bewachung = ein lebendes Wesen in guard_radius_m vom Tor, das wach ist;
##  - eingeschlossen ist ein Wesen nur, solange die Wegsuche keinen Weg vom Wesen zum Außenpunkt findet.
## Der Datensatz einer Gefangenschaft hält nur Ursache und Verlauf fest (Anzeige); die Bewegungsfreiheit kommt aus der Welt.
## Fesseln sind NICHT implementiert (Prompt 10 §13: ohne Material-, Befestigungs- und Versagensmodell gekennzeichnet).

var ctx: LifeContext
var cfg: Dictionary = {}
var gates: Dictionary = {}       # Tor-ID → {id, col: [x, z], piece, closed, latch, inside: [x,y,z], outside: [x,y,z], blocked_by_gate}
var cases: Dictionary = {}       # Fall-ID → {id, captive, guard, gate, cause, since, status, history: []}
var next_gate: int = 1
var next_case: int = 1
var _acc: float = 0.0


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func cc() -> Dictionary:
	return cfg.get("confinement", {})


func active() -> bool:
	return not gates.is_empty() or not cases.is_empty()


static func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


static func _a3(v: Vector3) -> Array:
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]


func _col_idx(col: Vector2i) -> int:
	return col.x + ctx.nav.w * col.y


## Tor anlegen: ein reales Stück (mindestens gate_min_kg, Stange oder Brett) wird in die Öffnung gestellt.
func make_gate(piece_id: int, col: Vector2i, inside: Vector3, outside: Vector3, by: int = 0) -> Dictionary:
	var mp: MaterialPiece = ctx.material_pieces.get(piece_id, null)
	if mp == null or mp.assembly_id != 0 or mp.structure_id != 0:
		return {"ok": false, "message": "kein freies Stück für das Tor"}
	if mp.mass_kg < float(cc().get("gate_min_kg", 0.5)):
		return {"ok": false, "message": "Stück zu leicht für ein Tor (%.2f kg)" % mp.mass_kg}
	if ctx.nav == null or not ctx.nav.in_bounds(col):
		return {"ok": false, "message": "Öffnung außerhalb der Welt"}
	var gid := next_gate
	next_gate += 1
	gates[gid] = {"id": gid, "col": [col.x, col.y], "piece": piece_id, "closed": false, "latch": 0, "inside": _a3(inside), "outside": _a3(outside),
		"blocked_by_gate": false, "by": by, "t": snappedf(ctx.now(), 0.1)}
	_place_piece(gid, true)
	return {"ok": true, "gate": gid, "message": "Tor #%d aus Stück #%d" % [gid, piece_id]}


func _gate_pos(g: Dictionary) -> Vector3:
	var col := Vector2i(int(g["col"][0]), int(g["col"][1]))
	return ctx.nav.col_center(col)


## Stück in die Öffnung (geschlossen) oder daneben nach außen (offen) legen; Spalte sperren/freigeben.
func _place_piece(gid: int, closed: bool) -> void:
	var g: Dictionary = gates[gid]
	var mp: MaterialPiece = ctx.material_pieces.get(int(g["piece"]), null)
	var col := Vector2i(int(g["col"][0]), int(g["col"][1]))
	var idx := _col_idx(col)
	if closed:
		if mp != null:
			if mp.carrier_id != 0:
				var h := ctx.creature(mp.carrier_id)
				if h != null and h.held_object_id == mp.id:
					ToolUseSystem.release(ctx, h, "Tor geschlossen")
			mp.carrier_id = 0
			mp.position = _gate_pos(g)
		if ctx.nav.blocked[idx] == 0:
			ctx.nav.blocked[idx] = 1
			g["blocked_by_gate"] = true
		g["closed"] = true
	else:
		if bool(g["blocked_by_gate"]):
			ctx.nav.blocked[idx] = 0
			g["blocked_by_gate"] = false
		if mp != null and mp.carrier_id == 0:
			var out := _v3(g["outside"])
			var gp := _gate_pos(g)
			mp.position = gp + (out - gp).normalized() * 0.6 if out.distance_to(gp) > 0.01 else gp + Vector3(0.6, 0, 0)
		g["closed"] = false
	ctx.nav.invalidate_cols([col])


func _side_outside(cr: Creature, g: Dictionary) -> bool:
	return ctx.distance_xz(cr.position, _v3(g["outside"])) < ctx.distance_xz(cr.position, _v3(g["inside"]))


func _near_gate(cr: Creature, g: Dictionary) -> bool:
	return ctx.distance_xz(cr.position, _gate_pos(g)) <= float(cc().get("reach_m", 1.6))


## Öffnen: Wesen am Tor mit Greifhand; ein Riegel lässt sich nur von außen lösen.
func open_gate(cr: Creature, gid: int) -> Dictionary:
	var g: Dictionary = gates.get(gid, {})
	if g.is_empty():
		return {"ok": false, "message": "kein Tor"}
	if not bool(g["closed"]):
		return {"ok": false, "message": "Tor ist schon offen"}
	if float(cr.caps.get("grasp", 0.0)) <= 0.0:
		return {"ok": false, "message": "keine greifende Hand"}
	if not _near_gate(cr, g):
		return {"ok": false, "message": "nicht am Tor"}
	if int(g["latch"]) != 0:
		if not _side_outside(cr, g):
			return {"ok": false, "message": "Riegel ist außen gebunden – von innen nicht zu lösen"}
		_unlatch(gid, "von außen gelöst")
	_place_piece(gid, false)
	_work(cr, float(cc().get("gate_s", 4.0)))
	ctx.publish({"type": "gate_opened", "actor": cr.id, "target": 0, "position": _gate_pos(g), "consequences": {"gate": gid}, "visibility_m": 8.0})
	return {"ok": true, "message": "Tor #%d geöffnet" % gid}


func close_gate(cr: Creature, gid: int) -> Dictionary:
	var g: Dictionary = gates.get(gid, {})
	if g.is_empty():
		return {"ok": false, "message": "kein Tor"}
	if bool(g["closed"]):
		return {"ok": false, "message": "Tor ist schon zu"}
	if float(cr.caps.get("grasp", 0.0)) <= 0.0 or not _near_gate(cr, g):
		return {"ok": false, "message": "nicht am Tor oder keine Hand"}
	var mp: MaterialPiece = ctx.material_pieces.get(int(g["piece"]), null)
	if mp == null:
		return {"ok": false, "message": "Torstück fehlt"}
	var lim := ToolUseSystem.carry_limit_two_kg(cr, ctx)
	if mp.mass_kg > lim:
		return {"ok": false, "message": "Torstück zu schwer (%.1f kg > %.1f kg)" % [mp.mass_kg, lim]}
	# niemand darf in der Öffnung stehen
	var col := Vector2i(int(g["col"][0]), int(g["col"][1]))
	for k in ctx.creatures:
		var o: Creature = ctx.creatures[k]
		if o.alive and ctx.nav.world_to_col(o.position) == col:
			return {"ok": false, "message": "#%d steht in der Öffnung" % o.id}
	_place_piece(gid, true)
	_work(cr, float(cc().get("gate_s", 4.0)))
	ctx.publish({"type": "gate_closed", "actor": cr.id, "target": 0, "position": _gate_pos(g), "consequences": {"gate": gid}, "visibility_m": 8.0})
	return {"ok": true, "message": "Tor #%d geschlossen" % gid}


## Riegel: eine freie Schnur (1.9) wird außen um Torstück und Pfosten gebunden.
func latch(cr: Creature, gid: int, cord_id: int) -> Dictionary:
	var g: Dictionary = gates.get(gid, {})
	if g.is_empty() or not bool(g["closed"]):
		return {"ok": false, "message": "Tor nicht geschlossen"}
	if int(g["latch"]) != 0:
		return {"ok": false, "message": "schon verriegelt"}
	var cord: MaterialPiece = ctx.material_pieces.get(cord_id, null)
	if cord == null or str(cord.lithic.get("kind", "")) not in ["cord", "yarn"] or cord.assembly_id != 0 or cord.structure_id != 0:
		return {"ok": false, "message": "keine freie Schnur"}
	if not _near_gate(cr, g) or not _side_outside(cr, g):
		return {"ok": false, "message": "Riegel nur außen am Tor"}
	if cord.carrier_id != 0:
		var h := ctx.creature(cord.carrier_id)
		if h != null and h.held_object_id == cord.id:
			ToolUseSystem.release(ctx, h, "Riegel gebunden")
	cord.carrier_id = 0
	cord.position = _gate_pos(g)
	g["latch"] = cord_id
	_work(cr, float(cc().get("gate_s", 4.0)))
	ctx.publish({"type": "gate_latched", "actor": cr.id, "target": 0, "position": _gate_pos(g), "consequences": {"gate": gid, "cord": cord_id}, "visibility_m": 6.0})
	return {"ok": true, "message": "Tor #%d mit Schnur #%d verriegelt" % [gid, cord_id]}


func _unlatch(gid: int, why: String) -> void:
	var g: Dictionary = gates[gid]
	var cord: MaterialPiece = ctx.material_pieces.get(int(g["latch"]), null)
	if cord != null:
		cord.position = _gate_pos(g) + Vector3(0.3, 0, 0.3)
	g["latch"] = 0
	g["last_unlatch"] = why


## Gegen das Tor drücken (von innen): Kraft = push_frac × Gewicht × Vitalität × Greifen. Ohne Riegel geht ein geschlossenes
## Tor nur durch Öffnen auf; mit Riegel reißt die Schnur, wenn die Kraft ihre Reißkraft × (1 − Abnutzung) übersteigt.
func push_gate(cr: Creature, gid: int) -> Dictionary:
	var g: Dictionary = gates.get(gid, {})
	if g.is_empty() or not bool(g["closed"]) or not _near_gate(cr, g):
		return {"ok": false, "message": "kein geschlossenes Tor in Reichweite"}
	var f := float(cc().get("push_frac", 0.5)) * cr.mass_kg * 9.81 * cr.health.vitality() * maxf(0.2, float(cr.caps.get("grasp", 0.0)))
	_work(cr, float(cc().get("gate_s", 4.0)))
	if int(g["latch"]) == 0:
		return {"ok": true, "broke": false, "force_n": f, "message": "kein Riegel – das Tor lässt sich öffnen"}
	var cord: MaterialPiece = ctx.material_pieces.get(int(g["latch"]), null)
	var hold := float(cord.lithic.get("break_n", 0.0)) * (1.0 - cord.wear) if cord != null else 0.0
	if f > hold:
		if cord != null:
			cord.wear = 1.0
		_unlatch(gid, "Schnur gerissen (%.0f N > %.0f N)" % [f, hold])
		ctx.publish({"type": "latch_broken", "actor": cr.id, "target": 0, "position": _gate_pos(g), "consequences": {"gate": gid, "force_n": snappedf(f, 0.1), "hold_n": snappedf(hold, 0.1)}, "visibility_m": 8.0, "audible": true})
		return {"ok": true, "broke": true, "force_n": f, "hold_n": hold, "message": "Schnur gerissen"}
	if cord != null:
		cord.wear = minf(1.0, cord.wear + float(cc().get("push_wear", 0.02)))
	return {"ok": true, "broke": false, "force_n": f, "hold_n": hold, "message": "Riegel hält (%.0f N < %.0f N)" % [f, hold]}


func _work(cr: Creature, s: float) -> void:
	var w := float(cc().get("work_w", 60.0)) * s
	cr.metabolism.energy_j = maxf(0.0, cr.metabolism.energy_j - w)
	cr.metabolism.totals["work_energy_j"] = float(cr.metabolism.totals.get("work_energy_j", 0.0)) + w


## Physikalische Prüfung: führt ein Weg vom Wesen zum Außenpunkt? (dieselbe Wegsuche wie die Handlung move_to)
func path_out(cr: Creature, gid: int) -> bool:
	var g: Dictionary = gates.get(gid, {})
	if g.is_empty():
		return true
	var from := ctx.nav.world_to_col(cr.position)
	var to := ctx.nav.world_to_col(_v3(g["outside"]))
	var r: Dictionary = ctx.nav.find_path(from, to, 0.0)       # wie move_to (Wesen nutzen dieselbe Wegsuche)
	return bool(r.get("ok", false))


func guard_present(c: Dictionary) -> bool:
	var gd: Creature = ctx.creatures.get(int(c.get("guard", 0)), null)
	if gd == null or not gd.alive:
		return false
	var g: Dictionary = gates.get(int(c["gate"]), {})
	return not g.is_empty() and ctx.distance_xz(gd.position, _gate_pos(g)) <= float(cc().get("guard_radius_m", 3.0)) and gd.behavior_state != "schläft"


## Fall öffnen: ein Wesen wird hinter einem Tor festgehalten (Ursache z. B. Konflikt #n). Der Fall ist nur Buchführung.
func open_case(captive_id: int, guard_id: int, gid: int, cause: String) -> int:
	var cid := next_case
	next_case += 1
	cases[cid] = {"id": cid, "captive": captive_id, "guard": guard_id, "gate": gid, "cause": cause, "since": snappedf(ctx.now(), 0.1), "status": "", "history": []}
	_update(cid)
	return cid


## Zustand aus der Welt ableiten: eingeschlossen (kein Weg) · bewacht (Weg offen, Wache da) · Weg offen · frei (draußen).
func state(cid: int) -> String:
	var c: Dictionary = cases.get(cid, {})
	if c.is_empty():
		return ""
	var cap: Creature = ctx.creatures.get(int(c["captive"]), null)
	if cap == null or not cap.alive:
		return "tot" if cap != null else "unbekannt"
	var g: Dictionary = gates.get(int(c["gate"]), {})
	if g.is_empty():
		return "frei"
	if _side_outside(cap, g) and ctx.distance_xz(cap.position, _gate_pos(g)) > float(cc().get("out_m", 1.0)):
		return "frei"
	if not path_out(cap, int(c["gate"])):
		return "eingeschlossen"
	return "bewacht" if guard_present(c) else "weg_offen"


func _update(cid: int) -> void:
	var c: Dictionary = cases[cid]
	var s := state(cid)
	if s != str(c["status"]):
		(c["history"] as Array).append({"t": snappedf(ctx.now(), 0.1), "status": s})
		if (c["history"] as Array).size() > 40:
			(c["history"] as Array).pop_front()
		if str(c["status"]) != "" and s == "frei":
			ctx.publish({"type": "captive_free", "actor": int(c["captive"]), "target": int(c.get("guard", 0)), "position": (ctx.creatures[int(c["captive"])] as Creature).position if ctx.creatures.has(int(c["captive"])) else Vector3.ZERO,
				"consequences": {"case": cid}, "visibility_m": 8.0})
		c["status"] = s


func release_case(cr: Creature, cid: int) -> Dictionary:
	var c: Dictionary = cases.get(cid, {})
	if c.is_empty():
		return {"ok": false, "message": "kein Fall"}
	var g: Dictionary = gates.get(int(c["gate"]), {})
	var r := {"ok": true, "message": "Tor war offen"}
	if not g.is_empty() and bool(g["closed"]):
		r = open_gate(cr, int(c["gate"]))
	if bool(r["ok"]):
		c["released_by"] = cr.id
		(c["history"] as Array).append({"t": snappedf(ctx.now(), 0.1), "status": "freigelassen von #%d" % cr.id})
	return r


func tick(dt: float) -> void:
	if cases.is_empty():
		return
	_acc += dt
	if _acc < float(cc().get("escape_check_s", 5.0)):
		return
	_acc = 0.0
	for cid in SaveManager.sorted_keys(cases):
		if str(cases[cid]["status"]) in ["frei", "tot"]:
			continue
		_update(int(cid))


func case_of(captive_id: int) -> int:
	for k in SaveManager.sorted_keys(cases):
		var c: Dictionary = cases[k]
		if int(c["captive"]) == captive_id and not str(c["status"]) in ["frei", "tot"]:
			return int(k)
	return 0


## Nach dem Laden: gesperrte Spalten der geschlossenen Tore neu setzen (keine automatisch gelösten Hindernisse).
func after_load() -> Array:
	var errs: Array = []
	for gid in SaveManager.sorted_keys(gates):
		var g: Dictionary = gates[gid]
		if not ctx.material_pieces.has(int(g["piece"])):
			errs.append("Tor #%d: Torstück #%d fehlt – Tor gilt als offen" % [int(gid), int(g["piece"])])
			g["closed"] = false
		g["blocked_by_gate"] = false
		if bool(g["closed"]):
			_place_piece(int(gid), true)
	return errs


func audit() -> Array:
	var out: Array = []
	for gid in gates:
		var g: Dictionary = gates[gid]
		if bool(g["closed"]) and ctx.nav != null:
			var idx := _col_idx(Vector2i(int(g["col"][0]), int(g["col"][1])))
			if ctx.nav.blocked[idx] != 1:
				out.append("Tor #%d geschlossen, Spalte aber frei" % int(gid))
	return out


func to_dict() -> Dictionary:
	var gs := {}
	for k in SaveManager.sorted_keys(gates):
		var g: Dictionary = (gates[k] as Dictionary).duplicate(true)
		g.erase("blocked_by_gate")
		gs[str(k)] = g
	var cs := {}
	for k in SaveManager.sorted_keys(cases):
		cs[str(k)] = (cases[k] as Dictionary).duplicate(true)
	return {"gates": gs, "cases": cs, "next_gate": next_gate, "next_case": next_case}


func from_dict(d: Dictionary) -> Array:
	gates.clear()
	cases.clear()
	for k in d.get("gates", {}):
		var g: Dictionary = (d["gates"][k] as Dictionary).duplicate(true)
		g["id"] = int(g["id"])
		g["piece"] = int(g["piece"])
		g["latch"] = int(g.get("latch", 0))
		g["blocked_by_gate"] = false
		gates[int(k)] = g
	for k in d.get("cases", {}):
		var c: Dictionary = (d["cases"][k] as Dictionary).duplicate(true)
		for f in ["id", "captive", "guard", "gate"]:
			c[f] = int(c.get(f, 0))
		cases[int(k)] = c
	next_gate = int(d.get("next_gate", 1))
	next_case = int(d.get("next_case", 1))
	return []
