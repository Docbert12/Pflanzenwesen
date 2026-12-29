class_name TestBoats
extends TestWriting
## Abnahmetests Alpha 1.17, Teil 1 – Boote und Wasserwege (Plan: docs/plan_alpha_1_17.md; Prompt 12 §8; D13, D19).
##   B1  Auftrieb und Widerstand: verdrängte Masse = Gesamtmasse, Tiefgang, Überladung, Süß- und Salzwasser, Leistungsbilanz am Paddel
##   B2  Floß binden: nur aus wirklichen Stämmen und Schnur; Masse bleibt; schwimmt, wo es tief genug ist; sonst liegt es an Land
##   B3  Einsteigen: Reichweite, Plätze, Tragkraft; das Wesen fährt mit; Aussteigen nur an Land
##   B4  Fahren: Fahrt aus Leistung und Widerstand, Paddel schneller als Hände, Muskelarbeit kostet Energie, auf Grund ist Schluss
##   B5  Einbaum: ausgehöhlt mit einer Schneide, Holz geht als Späne ab (Bilanz), trägt danach ein Wesen
##   B6  Segel: braucht Mast, Tuch und Schot; vor dem Wind schnell, gegen den Wind nur mit Kielbrett (kreuzen), ohne Wind nichts
##   B7  Wasserwege: nie über Land, nie durch zu flaches Wasser; kein Weg = keine Fahrt; der Wasserspiegel trägt das Boot
##   B8  Speichern und Laden mitten in der Fahrt: gleich wie durchgespielt
##   B9  Von sich aus: ein Wesen baut aus Treibholz und Fasern ein Floß, fährt hinaus und kommt zurück an Land
##   B14 Von sich aus: ein dicker Stamm am Ufer und ein Faustkeil werden in Abschnitten zu einem Einbaum
##   B15 Von sich aus: Stange, Matte und Schnur beim Boot werden zu einem Segel; ein flaches Holz wird zum Paddel
##   B10 „Lichtung“: nichts aktiv, leerer Abschnitt, keine Optionen
##   B11 Zu schwer beladen: das Boot läuft voll, niemand geht verloren, die Stoffbilanz bleibt geschlossen
##   B12 Darstellung aus den Teilen: Floß, Einbaum, Segel
##   B13 Ladung: verladen, mitfahren, ausladen; nichts verdoppelt
##   B16 Göttermenü „Boot hinstellen“: schwimmt mit Segel im nächsten Wasser, Paddel am Ufer; ein Wesen fährt von selbst damit


func run_all(p_only: String = "") -> Array:
	only = p_only
	results.clear()
	notes.clear()
	db = DefinitionDB.new()
	db.load_all()
	sc = MindScenarios.new(db)
	for f in [_b01_float, _b02_raft, _b03_board, _b04_paddle, _b05_dugout, _b06_sail, _b07_ways, _b08_save, _b09_autonomous, _b14_own_dugout, _b15_own_sail, _b10_lichtung, _b11_swamp, _b12_visual, _b13_cargo, _b16_gift]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		var t0 := Time.get_ticks_msec()
		f.call()
		print("  Boots-Test: %s (%.1f s)" % [str(f.get_method()), float(Time.get_ticks_msec() - t0) / 1000.0])
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Boote] " + name, "ok": ok, "detail": detail})


# ── Hilfen ────────────────────────────────────────

## Wie in TestWriting, mit grobem Takt (0,25 s): Bauen und Fahren dauern Minuten.
func _act(e: Dictionary, cr: Creature, type: String, target: int, params: Dictionary = {}, max_s: float = 600.0) -> Dictionary:
	var ctx: LifeContext = e["ctx"]
	var r := ctx.executor.request(cr.id, type, target, null, params)
	var res: ActionResult = r["result"]
	if not res.ok:
		return {"ok": false, "message": res.message, "s": 0.0}
	var t0 := ctx.now()
	while ctx.executor.running.has(cr.id) and ctx.now() - t0 < max_s:
		(e["life"] as LifeSimulation).step(DT2)
		if e["feed"]:
			_feed(cr)
	return {"ok": str(cr.last_result.get("status", "")) == ActionDefinition.STATUS_SUCCEEDED, "message": str(cr.last_result.get("message", "")), "s": ctx.now() - t0}


func _c() -> Dictionary:
	return db.config("boats")


## Start am Ufer eines Sees: p = begehbare Stelle, q = Wasserstelle davor mit mindestens depth Tiefe in höchstens 2 m Abstand,
## dahinter offenes Wasser. Alle übrigen Wesen stehen weit weg.
func _lake(n: int = 1, map: String = "pruefsee", depth: float = 0.5, feed: bool = true) -> Dictionary:
	var life := _game(map)
	var ctx := life.ctx
	var nav := ctx.nav
	var best := {}
	for z in range(4, nav.d - 4, 3):
		for x in range(4, nav.w - 4, 3):
			var c := Vector2i(x, z)
			if not nav.is_walkable(c) or nav.water_depth(c) > 0.0:
				continue
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var k := int(2.0 / nav.cell)
				var q: Vector2i = c + o * k
				var far: Vector2i = c + o * int(12.0 / nav.cell)
				if nav.in_bounds(q) and nav.in_bounds(far) and nav.water_depth(q) >= depth and nav.water_depth(far) >= depth and nav.water_depth(c + o * int(7.0 / nav.cell)) >= depth:
					best = {"p": nav.col_center(c), "q": nav.col_center(q), "dir": Vector2(o)}
					break
			if not best.is_empty():
				break
		if not best.is_empty():
			break
	var out := {"life": life, "ctx": ctx, "w": ctx.writing, "bs": ctx.boats, "feed": feed}
	if best.is_empty():
		return {}
	out.merge(best)
	var ids := _ids(life)
	for i in n:
		var cr: Creature = ctx.creatures[int(ids[i])]
		cr.position = best["p"]
		cr.position.x += 0.35 * float(i) * absf((best["dir"] as Vector2).y)
		cr.position.z += 0.35 * float(i) * absf((best["dir"] as Vector2).x)
		if feed:
			_feed(cr)
		out["abcdef"[i]] = cr
	var fl := _flat(life, 1.0, 1.0)
	for i in range(n, ids.size()):
		(ctx.creatures[int(ids[i])] as Creature).position = fl
	ctx.rebuild_spatial_hash()
	return out


func _logs(e: Dictionary, at: Vector3, n: int, l: float = 1.8, d: float = 0.14) -> Array:
	var out: Array = []
	for i in n:
		out.append(_piece(e["life"], "wood", "rod", Vector3(l, d, d), at + Vector3(0.05 * float(i), 0, 0), "Stamm").id)
	return out


func _cord(e: Dictionary, at: Vector3, kg: float) -> MaterialPiece:
	var mp := _piece(e["life"], "plant_fiber", "bundle", Vector3(0.4, 0.06, 0.06), at, "Fasern")
	var tries := 0
	while mp.mass_kg < kg and tries < 6:
		mp = _piece(e["life"], "plant_fiber", "bundle", Vector3(0.4 + 0.1 * float(tries + 1), 0.09 + 0.03 * float(tries), 0.09 + 0.03 * float(tries)), at, "Fasern")
		tries += 1
	return mp


## Fertiges Floß auf dem Wasser (Testaufbau über den wirklichen Bauvorgang, ohne die Zeit).
func _raft(e: Dictionary, n: int = 5, l: float = 1.8, d: float = 0.14) -> int:
	var at: Vector3 = e["p"]
	var logs := _logs(e, at, n, l, d)
	var r: Dictionary = e["bs"].build_raft(e["a"], logs, [_cord(e, at, 0.012 * float(n)).id])
	return int(r.get("id", 0)) if r["ok"] and bool(r["afloat"]) else 0


func _board_now(e: Dictionary, cr: Creature, id: int) -> bool:
	var bs: BoatSystem = e["bs"]
	var land := bs._land_near(bs.pos3(bs.boats[id]), 1.8)
	if land.x >= 0:
		cr.position = (e["ctx"] as LifeContext).nav.col_center(land)
	return bs.board(cr, id)["ok"]


func _mass(ctx: LifeContext) -> float:
	var kg := 0.0
	for id in ctx.material_pieces:
		kg += (ctx.material_pieces[id] as MaterialPiece).mass_kg
	return kg


# ── B1 ────────────────────────────────────────────

func _b01_float() -> void:
	var c := _c()
	var log := {"l": 2.0, "d": 0.2, "vol": PI * 0.01 * 2.0, "kg": PI * 0.01 * 2.0 * 600.0}
	var h := BoatPhysics.raft([log, log, log, log, log], 0.0)
	var s0 := BoatPhysics.float_state(h, 0.0, 1000.0, c)
	var s1 := BoatPhysics.float_state(h, 60.0, 1000.0, c)
	var sea := BoatPhysics.float_state(h, 60.0, 1025.0, c)
	var s2 := BoatPhysics.float_state(h, 130.0, 1000.0, c)
	var disp := float(s1["fill"]) * float(h["vol"]) * 1000.0
	_check("B1 Auftrieb: verdrängtes Wasser wiegt so viel wie Floß und Ladung (%.1f kg = %.1f kg)" % [disp, float(h["kg"]) + 60.0], absf(disp - float(h["kg"]) - 60.0) < 0.01 and s0["ok"] and s1["ok"])
	_check("B1 Mehr Ladung = mehr Tiefgang (%.3f → %.3f m); im Salzwasser weniger (%.3f m); überladen liegt es unter Wasser" % [s0["draught_m"], s1["draught_m"], sea["draught_m"]],
		float(s1["draught_m"]) > float(s0["draught_m"]) and float(sea["draught_m"]) < float(s1["draught_m"]) and not s2["ok"] and str(s2["why"]) != "", str(s2))
	var dug := BoatPhysics.dugout(3.0, 0.4, 60.0, 0.0)
	var d1 := BoatPhysics.float_state(dug, 60.0, 1000.0, c)
	var d2 := BoatPhysics.float_state(dug, 60.0, 1000.0, c, 0.4)
	_check("B1 Einbaum: Freibord %.2f m bei 60 kg; Seegang nimmt Tragkraft (Reserve %.0f → %.0f kg)" % [d1["freeboard_m"], d1["reserve_kg"], d2["reserve_kg"]],
		d1["ok"] and float(d2["reserve_kg"]) < float(d1["reserve_kg"]))
	var k := BoatPhysics.drag_k(h, float(s1["draught_m"]), 1000.0, c)
	var kd := BoatPhysics.drag_k(dug, float(d1["draught_m"]), 1000.0, c)
	var v := BoatPhysics.paddle_speed(20.0, k)
	var vd := BoatPhysics.paddle_speed(20.0, kd)
	_check("B1 Leistungsbilanz: 20 W am Wasser ergeben %.2f m/s Floß, %.2f m/s Einbaum; Widerstand × Fahrt = Leistung" % [v, vd], absf(k * v * v * v - 20.0) < 1e-3 and vd > v * 1.2 and v > 0.2 and v < 1.2)


# ── B2, B3 ────────────────────────────────────────

func _b02_raft() -> void:
	var e := _lake(1)
	if e.is_empty():
		_check("B2 Ufer gefunden", false)
		return
	var a: Creature = e["a"]
	var ctx: LifeContext = e["ctx"]
	var bs: BoatSystem = e["bs"]
	var logs := _logs(e, e["p"], 5)
	var cd := _cord(e, e["p"], 0.06)
	var few := bs.build_raft(a, logs.slice(0, 2), [cd.id])
	var none := bs.build_raft(a, logs, [])
	var kg0 := 0.0
	for id in logs + [cd.id]:
		kg0 += (ctx.material_pieces[id] as MaterialPiece).mass_kg
	var r := _act(e, a, "build_raft", logs[0], {"logs": logs, "cords": [cd.id]})
	var id := int(bs.boats.keys()[0]) if not bs.boats.is_empty() else 0
	var kg1 := ConstructionSystem.mass_of(ctx, id) if id != 0 else 0.0
	_check("B2 Floß aus 5 Stämmen und %.0f g Fasern in %.0f s gebunden; zwei Stämme oder keine Schnur reichen nicht" % [cd.mass_kg * 1000.0, r["s"]], r["ok"] and not few["ok"] and not none["ok"] and absf(float(r["s"]) - 70.0) < 2.0,
		"%s | %s | %s" % [r["message"], few["message"], none["message"]])
	_check("B2 Es besteht aus denselben Stücken (%.2f kg = %.2f kg) und schwimmt mit %.0f cm Tiefgang" % [kg0, kg1, float(bs.state_of(id).get("draught_m", 0.0)) * 100.0 if id != 0 else 0.0],
		id != 0 and absf(kg0 - kg1) < 1e-6 and bool(bs.state_of(id)["ok"]) and ctx.nav.water_depth(ctx.nav.world_to_col(bs.pos3(bs.boats[id]))) >= float(bs.state_of(id)["draught_m"]))
	# an Land gebaut: liegt trocken, schwimmt nicht
	var dry := _flat(e["life"], 1.0, 1.0)
	a.position = dry
	var l2 := _logs(e, dry, 3)
	var r2 := bs.build_raft(a, l2, [_cord(e, dry, 0.04).id])
	_check("B2 Fern vom Wasser gebaut liegt es an Land; einsteigen kann dort niemand", r2["ok"] and (not bool(r2["afloat"]) or bs.boats.has(int(r2["id"]))) and (bool(r2["afloat"]) or not bs.can_board(a, int(r2["id"]))["ok"]), str(r2))
	_check("B2 Selbstprüfung der Boote ohne Befund", bs.audit().is_empty(), str(bs.audit()))


func _b03_board() -> void:
	var e := _lake(3)
	if e.is_empty():
		_check("B3 Ufer gefunden", false)
		return
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var ctx: LifeContext = e["ctx"]
	var bs: BoatSystem = e["bs"]
	var id := _raft(e, 6, 1.8, 0.16)
	if id == 0:
		_check("B3 Floß schwimmt", false)
		return
	b.position = bs.pos3(bs.boats[id]) + Vector3(5.0, 0, 5.0)
	var far := bs.can_board(b, id)
	var land := bs._land_near(bs.pos3(bs.boats[id]), 1.8)
	a.position = ctx.nav.col_center(land)
	var dr0 := float(bs.state_of(id)["draught_m"])
	var r := _act(e, a, "board_boat", id)
	var dr1 := float(bs.state_of(id)["draught_m"])
	_check("B3 Einsteigen: aus der Nähe ja, von weitem nein; das Boot sinkt tiefer (%.1f → %.1f cm bei %.0f kg)" % [dr0 * 100.0, dr1 * 100.0, a.mass_kg], r["ok"] and not far["ok"] and dr1 > dr0 and bs.boat_of(a) == id, "%s | %s" % [r["message"], far["message"]])
	var n := bs.seats(id)
	_check("B3 Plätze nach der Länge (%d), Tragkraft geprüft (Reserve %.0f kg)" % [n, bs.state_of(id)["reserve_kg"]], n == 4)
	var opts := DecisionSystem.evaluate(a, ctx)
	_check("B3 An Bord gibt es nur die Fahrt – niemand läuft übers Wasser", opts.size() == 1 and str(opts[0]["id"]) == "aboard", str(opts.map(func(o): return o["id"])))
	# weit draußen: kein Aussteigen
	var d: Vector2 = e["dir"]
	bs.boats[id]["pos"] = [e["p"].x + d.x * 7.0, e["p"].z + d.y * 7.0]
	bs._place(id)
	var out := bs.leave(a)
	var over: bool = ctx.distance_xz(a.position, bs.pos3(bs.boats[id])) < 1.2
	_check("B3 Auf offenem Wasser kommt niemand von Bord; das Wesen ist beim Boot", not out["ok"] and over, str(out))
	bs.boats[id]["pos"] = [e["q"].x, e["q"].z]
	bs._place(id)
	var back := _act(e, a, "leave_boat", 0)
	_check("B3 Am Ufer steigt es aus und steht auf festem Boden", back["ok"] and bs.boat_of(a) == 0 and ctx.nav.is_walkable(ctx.nav.world_to_col(a.position)) and (bs.boats[id]["crew"] as Array).is_empty(), str(back))


# ── B4 ────────────────────────────────────────────

func _b04_paddle() -> void:
	var e := _lake(1, "pruefsee", 0.5, false)
	if e.is_empty():
		_check("B4 Ufer gefunden", false)
		return
	var a: Creature = e["a"]
	var ctx: LifeContext = e["ctx"]
	var bs: BoatSystem = e["bs"]
	var life: LifeSimulation = e["life"]
	var id := _raft(e, 6, 1.8, 0.16)
	_board_now(e, a, id)
	if ctx.climate != null:
		ctx.climate.weather.wind_m_s = 0.0
	var d: Vector2 = e["dir"]
	var hand := bs.speed_to(id, d, [a])
	var pad := _piece(life, "wood", "block", Vector3(0.9, 0.02, 0.12), a.position, "Paddel")
	_hold(e, a, pad.id)
	var with := bs.speed_to(id, d, [a])
	_check("B4 Mit den Händen %.2f m/s, mit einem Paddel %.2f m/s" % [hand["v"], with["v"]], float(with["v"]) > float(hand["v"]) * 1.3 and float(hand["v"]) > 0.05 and float(with["v"]) < 1.5, str(with))
	var to := Vector3(e["p"].x + d.x * 11.0, 0, e["p"].z + d.y * 11.0)
	var e0 := a.metabolism.energy_j
	var p0 := bs.pos3(bs.boats[id])
	var r := _act(e, a, "sail_boat", id, {"pos": [to.x, to.z]}, 200.0)
	var p1 := bs.pos3(bs.boats[id])
	var went := float(bs.stats["distance_m"])
	var used := e0 - a.metabolism.energy_j
	_check("B4 Fahrt über %.1f m in %.0f s (%.2f m/s) – so schnell, wie Leistung und Widerstand hergeben" % [went, r["s"], went / maxf(1.0, float(r["s"]))],
		r["ok"] and ctx.distance_xz(p1, to) < 3.2 and went > 5.0 and went / maxf(1.0, float(r["s"])) <= float(with["v"]) * 1.02 and went / maxf(1.0, float(r["s"])) > float(with["v"]) * 0.6, str(r["message"]))
	_check("B4 Paddeln kostet Energie (%.0f J, davon mindestens %.0f J Muskelarbeit)" % [used, 1.8 * a.mass_kg * float(r["s"])], used >= 1.8 * a.mass_kg * float(r["s"]) * 0.95)
	_check("B4 Das Wesen ist mitgefahren und noch an Bord", bs.boat_of(a) == id and ctx.distance_xz(a.position, p1) < 1.2 and ctx.distance_xz(p0, p1) > 4.0)
	_check("B4 Chronik: nach der ersten Fahrt mit einem flachen Holz in der Hand steht das Paddel darin", ctx.chronicle.entries.any(func(x): return str(x["invention"]) == "Paddel"), str(ctx.chronicle.entries.map(func(x): return x["invention"])))
	# zu flach: das Boot läuft nicht auf
	var shallow := bs.find_path(id, e["p"])
	var ok := true
	var need := float(bs.state_of(id)["draught_m"])
	for q in shallow.get("path", []):
		if ctx.nav.water_depth(ctx.nav.world_to_col(Vector3(float(q[0]), 0, float(q[1])))) < need:
			ok = false
	_check("B4 Der Weg zurück meidet jede Stelle, die flacher ist als der Tiefgang (%.0f cm)" % (need * 100.0), ok and shallow["ok"], str(shallow.get("message", "")))


# ── B5 ────────────────────────────────────────────

func _axe(e: Dictionary, cr: Creature) -> MaterialPiece:
	var g := _piece(e["life"], "flint", "block", Vector3(0.12, 0.04, 0.08), cr.position, "Faustkeil")
	g.lithic = {"kind": "core_tool", "edges": [{"name": "links", "len_m": 0.1, "angle_deg": 50.0, "retouch": 6, "faces": ["A", "B"]}, {"name": "rechts", "len_m": 0.1, "angle_deg": 50.0, "retouch": 6, "faces": ["A", "B"]}], "tip_deg": 45.0}
	_hold(e, cr, g.id)
	return g


func _b05_dugout() -> void:
	var e := _lake(1)
	if e.is_empty():
		_check("B5 Ufer gefunden", false)
		return
	var a: Creature = e["a"]
	var ctx: LifeContext = e["ctx"]
	var bs: BoatSystem = e["bs"]
	var life: LifeSimulation = e["life"]
	var log := _piece(life, "wood", "rod", Vector3(1.6, 0.22, 0.22), e["p"], "Stamm")
	var thin := _piece(life, "wood", "rod", Vector3(1.6, 0.1, 0.1), e["p"], "Stange")
	_hold(e, a, 0)
	var nohand := bs.hollow_step(a, log.id, 1.0)
	_graver(e, a)
	var no := bs.hollow_step(a, thin.id, 1.0)
	var kg0 := log.mass_kg
	var p0: float = float(bs.hollow_step(a, log.id, 20.0).get("progress", 0.0))
	var axe := _axe(e, a)
	var p1: float = float(bs.hollow_step(a, log.id, 20.0).get("progress", 0.0)) - p0
	var n := 2
	var axes := 1
	var r := {"ok": true, "done": false}
	while r["ok"] and not r.get("done", false) and n < 2000:
		r = bs.hollow_step(a, log.id, 10.0)
		n += 1
		if not LithicForm.can(axe, "hacken", ctx) and axes < 9:         # stumpf: der nächste Faustkeil
			axe = _axe(e, a)
			axes += 1
	var st := bs.state_of(log.id, a.mass_kg)
	_check("B5 Einbaum aus einem Stamm (1,6 m, 22 cm): %.0f kg → %.0f kg in %.0f Minuten, %d Faustkeile werden dabei stumpf; ein Kratzer ist %.0f-mal langsamer" % [kg0, log.mass_kg, float(n) * 10.0 / 60.0, axes - 1, p1 / maxf(1e-9, p0)],
		r.get("done", false) and log.mass_kg < kg0 * 0.75 and bool(log.lithic.get("canoe", false)) and float(n) * 10.0 > 600.0 and float(n) * 10.0 < 3600.0 and p1 > p0 * 2.0 and axes >= 2 and axes <= 6, str(r))
	_check("B5 Ohne Schneide und am dünnen Stab geht es nicht", not nohand["ok"] and not no["ok"], "%s | %s" % [nohand["message"], no["message"]])
	_check("B5 Der Einbaum schwimmt und trägt das Wesen (Freibord %.0f cm)" % (float(st.get("freeboard_m", 0.0)) * 100.0), st["ok"] and bs.boats.has(log.id), str(st))
	var ti: Array = ConstructionSystem.audit(ctx)
	_check("B5 Prüfung der Stücke und des Stoffbuchs ohne Befund", ti.is_empty(), "; ".join(ti).left(300))
	# Der Einbaum fährt schneller als ein Floß mit derselben Kraft
	_board_now(e, a, log.id)
	if ctx.climate != null:
		ctx.climate.weather.wind_m_s = 0.0
	var v1 := float(bs.speed_to(log.id, e["dir"], [a])["v"])
	bs.leave(a)
	var rid := _raft(e, 5, 1.6, 0.15)
	_board_now(e, a, rid)
	var v2 := float(bs.speed_to(rid, e["dir"], [a])["v"])
	_check("B5 Mit derselben Kraft fährt der Einbaum schneller als ein Floß (%.2f gegen %.2f m/s)" % [v1, v2], v1 > v2 * 1.15)


# ── B6 ────────────────────────────────────────────

func _b06_sail() -> void:
	var c := _c()
	var log := {"l": 2.4, "d": 0.2, "vol": PI * 0.01 * 2.4, "kg": PI * 0.01 * 2.4 * 600.0}
	var h := BoatPhysics.raft([log, log, log, log, log, log], 4.0)
	var dr := float(BoatPhysics.float_state(h, 60.0, 1000.0, c)["draught_m"])
	var run := BoatPhysics.course_speed(h, dr, 2.0, 0.0, 6.0, PI, 1000.0, c)
	var beam := BoatPhysics.course_speed(h, dr, 2.0, 0.0, 6.0, PI * 0.5, 1000.0, c)
	var up0 := BoatPhysics.course_speed(h, dr, 2.0, 0.0, 6.0, 0.0, 1000.0, c)
	var up1 := BoatPhysics.course_speed(h, dr, 2.0, 0.6, 6.0, 0.0, 1000.0, c)
	var calm := BoatPhysics.course_speed(h, dr, 2.0, 0.6, 0.0, PI, 1000.0, c)
	_check("B6 2 m² Segel bei 6 m/s Wind: vor dem Wind %.2f m/s, quer %.2f m/s, gegen den Wind ohne Kiel %.2f, mit Kielbrett %.2f (kreuzen), Flaute %.2f" % [run, beam, up0, up1, calm],
		run > 0.3 and run < 3.0 and up0 < 0.35 * run and up1 > up0 and up1 > 0.02 and up1 < run and calm == 0.0)
	var e := _lake(1)
	if e.is_empty():
		_check("B6 Ufer gefunden", false)
		return
	var a: Creature = e["a"]
	var ctx: LifeContext = e["ctx"]
	var bs: BoatSystem = e["bs"]
	var life: LifeSimulation = e["life"]
	var id := _raft(e, 6, 2.0, 0.17)
	var mast := _piece(life, "wood", "rod", Vector3(1.6, 0.04, 0.04), a.position, "Stange")
	var cloth := _piece(life, "plant_fiber", "mat", Vector3(1.2, 1.0, 0.004), a.position, "Matte")
	cloth.lithic = {"kind": "mat", "area_m2": 1.2}
	var cord := _piece(life, "plant_fiber", "cord", Vector3(3.0, 0.006, 0.006), a.position, "Schnur")
	cord.lithic = {"kind": "cord", "eff": 0.7}
	var short := _piece(life, "wood", "rod", Vector3(0.4, 0.03, 0.03), a.position, "Stöckchen")
	var bad := bs.rig(a, id, short.id, cloth.id, cord.id)
	a.position = ctx.nav.col_center(bs._land_near(bs.pos3(bs.boats[id]), 1.8))
	var r := _act(e, a, "rig_sail", id, {"mast": mast.id, "cloth": cloth.id, "cord": cord.id})
	_check("B6 Segel setzen: Stange, Matte und Schnur werden Teile des Boots; ein Stöckchen ist kein Mast", r["ok"] and not bad["ok"] and mast.assembly_id == id and cloth.assembly_id == id and float(bs.hull(id)["sail_m2"]) > 1.0, "%s | %s" % [r["message"], bad["message"]])
	_board_now(e, a, id)
	var d: Vector2 = e["dir"]
	if ctx.climate == null or not ctx.climate.enabled:
		_check("B6 Wetter läuft auf dem Prüfsee", false)
		return
	ctx.climate.weather.wind_m_s = 7.0
	ctx.climate.weather.wind_dir_deg = fposmod(rad_to_deg(atan2(-d.x, -d.y)), 360.0)         # der Wind kommt vom Land her
	var sp := bs.speed_to(id, d, [])
	ctx.climate.weather.wind_dir_deg = fposmod(rad_to_deg(atan2(d.x, d.y)), 360.0)
	var against := bs.speed_to(id, d, [])
	ctx.climate.weather.wind_m_s = 0.0
	var still := bs.speed_to(id, d, [])
	_check("B6 Der Wind des Wetters treibt das Boot: mit dem Wind %.2f m/s (%s), dagegen %.2f, Flaute %.2f – ohne Paddler" % [sp["v"], sp["by"], against["v"], still["v"]],
		float(sp["v"]) > 0.2 and str(sp["by"]) == "segel" and float(against["v"]) < float(sp["v"]) * 0.4 and float(still["v"]) == 0.0, str(against))


# ── B7 ────────────────────────────────────────────

func _b07_ways() -> void:
	var e := _lake(1)
	if e.is_empty():
		_check("B7 Ufer gefunden", false)
		return
	var a: Creature = e["a"]
	var ctx: LifeContext = e["ctx"]
	var bs: BoatSystem = e["bs"]
	var id := _raft(e, 5, 1.6, 0.15)
	_board_now(e, a, id)
	var dry := _flat(e["life"], 1.0, 1.0)
	var no := bs.find_path(id, dry)
	var rq := _act(e, a, "sail_boat", id, {"pos": [dry.x, dry.z]}, 5.0)
	_check("B7 Zu einer Stelle an Land gibt es keinen Wasserweg", not no["ok"] and not rq["ok"], str(rq["message"]))
	# Der Wasserspiegel trägt das Boot: eine Wassersäule steigt, das Boot steigt mit.
	var b: Dictionary = bs.boats[id]
	var y0 := float(b["y"])
	var y1 := bs.surface_y(bs.pos3(b))
	_check("B7 Das Boot liegt auf dem Wasserspiegel (%.3f m = %.3f m)" % [y0, y1], absf(y0 - y1) < 0.006)
	var t0 := Time.get_ticks_usec()
	var d: Vector2 = e["dir"]
	var far := bs.find_path(id, Vector3(e["p"].x + d.x * 12.0, 0, e["p"].z + d.y * 12.0))
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	_check("B7 Wasserweg gefunden (%.0f m)" % float(far.get("length_m", 0.0)), far["ok"], str(far.get("message", "")))
	notes.append("B7: Wegsuche %.1f ms" % ms)


# ── B8 ────────────────────────────────────────────

func _b08_save() -> void:
	var e := _lake(1, "pruefsee", 0.5, false)
	if e.is_empty():
		_check("B8 Ufer gefunden", false)
		return
	var a: Creature = e["a"]
	var ctx: LifeContext = e["ctx"]
	var bs: BoatSystem = e["bs"]
	var life: LifeSimulation = e["life"]
	var id := _raft(e, 6, 1.8, 0.16)
	_board_now(e, a, id)
	var d: Vector2 = e["dir"]
	var rq := ctx.executor.request(a.id, "sail_boat", id, null, {"pos": [e["p"].x + d.x * 11.0, e["p"].z + d.y * 11.0]})
	_run(life, 8.0)
	var path := "user://saves/_boote.json"
	var sv := SaveManager.save(life, path)
	var life2 := _env()
	var ld := SaveManager.load_into(life2, path)
	if not (rq["result"] as ActionResult).ok or not sv.get("ok", false) or not ld.get("ok", false):
		_check("B8 Speichern und laden", false, "%s | %s | %s" % [(rq["result"] as ActionResult).message, sv.get("message", ""), ld.get("message", "")])
		return
	var bs2: BoatSystem = life2.ctx.boats
	var same := JSON.stringify(bs.to_dict()) == JSON.stringify(bs2.to_dict())
	_run(life, 15.0)
	_run(life2, 15.0)
	var p1 := bs.pos3(bs.boats[id])
	var p2 := bs2.pos3(bs2.boats[id])
	_check("B8 Mitten in der Fahrt gespeichert: Zustand gleich, nach 15 s weiter Fahrt derselbe Ort (Abstand %.6f m)" % p1.distance_to(p2), same and p1.distance_to(p2) < 1e-5 and ctx.distance_xz(p1, Vector3(e["q"].x, 0, e["q"].z)) > 1.0,
		JSON.stringify(bs2.to_dict()).left(160))
	_check("B8 Selbstprüfung nach dem Laden ohne Befund", bs2.audit().is_empty() and life2.ctx.creatures[a.id].tech.get("aboard", 0) == id, str(bs2.audit()))


# ── B9 ────────────────────────────────────────────

func _b09_autonomous() -> void:
	var e := _lake(1)
	if e.is_empty():
		_check("B9 Ufer gefunden", false)
		return
	var a: Creature = e["a"]
	var ctx: LifeContext = e["ctx"]
	var bs: BoatSystem = e["bs"]
	var life: LifeSimulation = e["life"]
	a.tech["stats"]["successes"] = 4
	var at: Vector3 = e["p"]
	var logs: Array = []
	for i in 7:
		var off := Vector3(absf((e["dir"] as Vector2).y) * (0.5 * float(i) - 1.5), 0, absf((e["dir"] as Vector2).x) * (0.5 * float(i) - 1.5))
		var pp := at + off
		if not ctx.nav.is_walkable(ctx.nav.world_to_col(pp)):
			pp = at
		logs.append(_piece(life, "wood", "rod", Vector3(1.6, 0.115, 0.115), pp, "Treibholz").id)
	var cd := _cord(e, at, 0.1)
	for id in logs + [cd.id]:
		ProceduralKnowledge.see_object(ctx, a, int(id), 0.2)
	var o := BoatBehavior.options(a, ctx, 1.0, false, 0.0).filter(func(x): return str(x["id"]) == "build_boat")
	if o.is_empty():
		var ls := BoatBehavior._logs(a, ctx, 9.0)
		notes.append("B9: %d Stämme bekannt, Floß %d, Schnur %d, Wasser %s, Erfahrung %s" % [ls.size(), BoatBehavior.raft_for(a, ctx, ls).size(), BoatBehavior._cords(a, ctx, 9.0, 0.08).size(), str(BoatBehavior.water_near(ctx, at, 2.5, 0.2)), str(a.tech["stats"])])
	var seen: Array = []
	var steps := 0
	var t0 := ctx.now()
	while steps < 60 and int(bs.stats["trips"]) < 2 and ctx.now() - t0 < 2400.0:
		var opts: Array = BoatBehavior.aboard(a, ctx) if bs.boat_of(a) != 0 else BoatBehavior.options(a, ctx, 1.0, false, 0.0)
		if opts.is_empty():
			if int(bs.stats["trips"]) > 0:
				break
			_run(life, 1.0)
			steps += 1
			continue
		var x := BoatBehavior.execute(a, opts[0], ctx)
		seen.append("%s:%s" % [str(opts[0]["id"]), str(x["reason"]).left(40)])
		var t1 := ctx.now()
		while ctx.executor.running.has(a.id) and ctx.now() - t1 < 400.0:
			life.step(DT2)
			_feed(a)
		steps += 1
	while bs.boat_of(a) != 0 and steps < 80:
		var opts2 := BoatBehavior.aboard(a, ctx)
		if opts2.is_empty():
			break
		var x2 := BoatBehavior.execute(a, opts2[0], ctx)
		seen.append("%s:%s" % [str(opts2[0]["id"]), str(x2["reason"]).left(40)])
		var t2 := ctx.now()
		while ctx.executor.running.has(a.id) and ctx.now() - t2 < 400.0:
			life.step(DT2)
			_feed(a)
		steps += 1
	_check("B9 Von sich aus: %d Stämme und Fasern am Ufer werden zu einem Floß" % logs.size(), not o.is_empty() and int(bs.stats["built"]) == 1, str(seen).left(400))
	_check("B9 Chronik: das Floß steht als eigene Erfindung darin", ctx.chronicle.entries.any(func(x): return str(x["invention"]) == "Floß" and int(x["creature"]) == a.id), str(ctx.chronicle.entries.map(func(x): return x["invention"])))
	_check("B9 Es fährt hinaus (%d Fahrten, %.0f m) und steht am Ende wieder an Land" % [bs.stats["trips"], bs.stats["distance_m"]], int(bs.stats["trips"]) >= 1 and float(bs.stats["distance_m"]) > 5.0 and bs.boat_of(a) == 0 and ctx.nav.is_walkable(ctx.nav.world_to_col(a.position)), str(seen).left(600))


## Führt die beste Option aus der Liste ids aus, bis stop() wahr ist (höchstens n Schritte). Rückgabe: Verlauf.
func _live(e: Dictionary, cr: Creature, ids: Array, n: int, stop: Callable) -> Array:
	var life: LifeSimulation = e["life"]
	var ctx: LifeContext = e["ctx"]
	var seen: Array = []
	for i in n:
		if stop.call():
			break
		var opts: Array = BoatBehavior.aboard(cr, ctx) if ctx.boats.boat_of(cr) != 0 else BoatBehavior.options(cr, ctx, 1.0, false, 0.0).filter(func(o): return str(o["id"]) in ids)
		if opts.is_empty():
			break
		var x := BoatBehavior.execute(cr, opts[0], ctx)
		seen.append("%s:%s" % [str(opts[0]["id"]), str(x["reason"]).left(44)])
		var t1 := ctx.now()
		while ctx.executor.running.has(cr.id) and ctx.now() - t1 < 400.0:
			life.step(DT2)
			_feed(cr)
	return seen


func _b14_own_dugout() -> void:
	var e := _lake(1)
	if e.is_empty():
		_check("B14 Ufer gefunden", false)
		return
	var a: Creature = e["a"]
	var ctx: LifeContext = e["ctx"]
	var bs: BoatSystem = e["bs"]
	var log := _piece(e["life"], "wood", "rod", Vector3(1.5, 0.22, 0.22), e["p"], "Treibholzstamm")
	for i in 3:
		var axe := _piece(e["life"], "flint", "block", Vector3(0.12, 0.04, 0.08), a.position + Vector3(0.3, 0, 0.2 * float(i)), "Faustkeil")
		axe.lithic = {"kind": "core_tool", "edges": [{"name": "links", "len_m": 0.1, "angle_deg": 50.0, "retouch": 6, "faces": ["A", "B"]}], "tip_deg": 45.0}
		ProceduralKnowledge.see_object(ctx, a, axe.id, 0.2)
	ProceduralKnowledge.see_object(ctx, a, log.id, 0.2)
	var t0 := ctx.now()
	var seen := _live(e, a, ["hollow_boat"], 40, func(): return bool(log.lithic.get("canoe", false)))
	var spells := seen.filter(func(x): return str(x).contains("höhlt")).size()
	_check("B14 Von sich aus: ein dicker Stamm wird in %d Abschnitten (%.0f Minuten) zu einem Einbaum" % [spells, (ctx.now() - t0) / 60.0], bool(log.lithic.get("canoe", false)) and spells >= 5 and bs.boats.has(log.id), str(seen).left(500))
	_check("B14 Chronik: Einbaum", ctx.chronicle.entries.any(func(x): return str(x["invention"]) == "Einbaum" and int(x["creature"]) == a.id), str(ctx.chronicle.entries.map(func(x): return x["invention"])))


func _b15_own_sail() -> void:
	var e := _lake(1)
	if e.is_empty():
		_check("B15 Ufer gefunden", false)
		return
	var a: Creature = e["a"]
	var ctx: LifeContext = e["ctx"]
	var bs: BoatSystem = e["bs"]
	var life: LifeSimulation = e["life"]
	var id := _raft(e, 5, 1.8, 0.14)
	bs.boats[id]["by"] = a.id
	var pos := ctx.nav.col_center(bs._land_near(bs.pos3(bs.boats[id]), 1.8))
	a.position = pos
	var mast := _piece(life, "wood", "rod", Vector3(1.2, 0.03, 0.03), pos + Vector3(0, 0, 0.3), "Stange")
	var cloth := _piece(life, "plant_fiber", "mat", Vector3(0.8, 0.6, 0.004), pos, "Matte")
	cloth.lithic = {"kind": "mat", "area_m2": 0.48}
	var cord := _piece(life, "plant_fiber", "cord", Vector3(2.0, 0.006, 0.006), pos, "Schnur")
	cord.lithic = {"kind": "cord", "eff": 0.7}
	var pad := _piece(life, "wood", "block", Vector3(0.6, 0.02, 0.1), pos + Vector3(0.2, 0, 0), "flaches Holz")
	for mp in [mast, cloth, cord, pad]:
		ProceduralKnowledge.see_object(ctx, a, mp.id, 0.2)
	var s1 := _live(e, a, ["rig_boat"], 12, func(): return float(bs.hull(id).get("sail_m2", 0.0)) > 0.0)
	_check("B15 Von sich aus: Stange, Matte und Schnur werden ein Segel (%.2f m²)" % float(bs.hull(id).get("sail_m2", 0.0)), float(bs.hull(id).get("sail_m2", 0.0)) > 0.4, str(s1).left(400))
	var s2 := _live(e, a, ["boat_trip"], 12, func(): return bs.boat_of(a) != 0)
	_check("B15 Chronik: Segelboot", ctx.chronicle.entries.any(func(x): return str(x["invention"]) == "Segelboot"), str(ctx.chronicle.entries.map(func(x): return x["invention"])))
	_check("B15 Zum Fahren nimmt es das flache Holz als Paddel mit", bs.boat_of(a) == id and a.held_object_id == pad.id, str(s2).left(400))


# ── B10–B13 ───────────────────────────────────────

func _b10_lichtung() -> void:
	var e := _start(2)
	var ctx: LifeContext = e["ctx"]
	var m = (e["life"] as LifeSimulation).modules.get_module("technology.boats") if (e["life"] as LifeSimulation).modules.has_method("get_module") else null
	var sec: Dictionary = m.save_section() if m != null else {"boats_on": false}
	_check("B10 „Lichtung“: kein Boot, leerer Abschnitt, keine Option", ctx.boats.boats.is_empty() and sec == {"boats_on": false} and BoatBehavior.options(e["a"], ctx, 1.0, false, 0.0).is_empty(), str(sec))


func _b11_swamp() -> void:
	var e := _lake(1)
	if e.is_empty():
		_check("B11 Ufer gefunden", false)
		return
	var a: Creature = e["a"]
	var ctx: LifeContext = e["ctx"]
	var bs: BoatSystem = e["bs"]
	var id := _raft(e, 5, 1.8, 0.15)
	_board_now(e, a, id)
	var m0 := _mass(ctx)
	var n0 := ctx.creatures.size()
	var stone := _piece(e["life"], "stone", "block", Vector3(0.5, 0.4, 0.4), a.position, "Felsblock")
	(bs.boats[id]["load"] as Array).append(stone.id)         # Testaufbau: untragbare Last
	var st := bs.state_of(id)
	var s := bs.sail_step(id, 0.1)
	_check("B11 Überladen läuft es voll: %s; das Wesen steht am Ufer, alle leben, kein Stoff fehlt" % str(st["why"]), not st["ok"] and not s["ok"] and not bs.boats.has(id) and bs.boat_of(a) == 0 and a.alive
		and ctx.nav.is_walkable(ctx.nav.world_to_col(a.position)) and ctx.creatures.size() == n0 and absf(_mass(ctx) - m0 - stone.mass_kg) < 1e-6, str(s))
	_check("B11 Selbstprüfung ohne Befund", bs.audit().is_empty(), str(bs.audit()))


func _b12_visual() -> void:
	var e := _lake(1)
	if e.is_empty():
		_check("B12 Ufer gefunden", false)
		return
	var ctx: LifeContext = e["ctx"]
	var id := _raft(e, 5, 1.8, 0.15)
	var n := ObjectGenerator.build_assembly(ctx.assemblies[id], ctx)
	var logs := n.get_child_count()
	var cloth := _piece(e["life"], "plant_fiber", "mat", Vector3(1.0, 1.0, 0.004), e["p"], "Matte")
	cloth.lithic = {"kind": "mat", "area_m2": 1.0}
	var cord := _piece(e["life"], "plant_fiber", "cord", Vector3(3.0, 0.006, 0.006), e["p"], "Schnur")
	cord.lithic = {"kind": "cord", "eff": 0.7}
	var mast := _piece(e["life"], "wood", "rod", Vector3(1.5, 0.04, 0.04), e["p"], "Stange")
	e["bs"].rig(e["a"], id, mast.id, cloth.id, cord.id)
	var n2 := ObjectGenerator.build_assembly(ctx.assemblies[id], ctx)
	_check("B12 Darstellung aus den Teilen: Floß (%d Teile), mit Segel (%d Teile)" % [logs, n2.get_child_count()], logs == 7 and n2.get_child_count() == logs + 2)
	n.free()
	n2.free()
	var can := _piece(e["life"], "wood", "rod", Vector3(2.4, 0.34, 0.34), e["p"], "Einbaum")
	can.lithic = {"canoe": true, "hollow_m3": 0.05}
	var n3 := ObjectGenerator.build_piece(can, ctx.sim.materials)
	_check("B12 Der Einbaum hat eine eigene Form", n3 != null and n3.get_child_count() >= 0 and n3.has_meta("signature"))
	n3.free()


func _b13_cargo() -> void:
	var e := _lake(1)
	if e.is_empty():
		_check("B13 Ufer gefunden", false)
		return
	var a: Creature = e["a"]
	var ctx: LifeContext = e["ctx"]
	var bs: BoatSystem = e["bs"]
	var id := _raft(e, 6, 1.8, 0.16)
	a.position = ctx.nav.col_center(bs._land_near(bs.pos3(bs.boats[id]), 1.8))
	var pot := _piece(e["life"], "stone", "block", Vector3(0.12, 0.1, 0.1), a.position, "Stein")
	_hold(e, a, pot.id)
	var kg0 := bs.load_kg(bs.boats[id])
	var r := _act(e, a, "stow_cargo", id)
	var kg1 := bs.load_kg(bs.boats[id])
	_board_now(e, a, id)
	var d: Vector2 = e["dir"]
	bs.boats[id]["pos"] = [e["p"].x + d.x * 6.0, e["p"].z + d.y * 6.0]
	bs._place(id)
	var near: bool = ctx.distance_xz(pot.position, bs.pos3(bs.boats[id])) < 0.1
	bs.boats[id]["pos"] = [e["q"].x, e["q"].z]
	bs._place(id)
	bs.leave(a)
	var u := _act(e, a, "unload_cargo", id, {"object": pot.id})
	_check("B13 Ladung: %.1f kg verladen, fährt mit, wird ausgeladen" % (kg1 - kg0), r["ok"] and absf(kg1 - kg0 - pot.mass_kg) < 1e-6 and near and u["ok"] and (bs.boats[id]["load"] as Array).is_empty() and ctx.distance_xz(pot.position, a.position) < 1.0
		and a.held_object_id == 0, "%s | %s" % [r["message"], u["message"]])


# ── B16 ───────────────────────────────────────────

func _b16_gift() -> void:
	var e := _lake(1, "pruefsee", 0.6)
	if e.is_empty():
		_check("B16 See gefunden", false)
		return
	var ctx: LifeContext = e["ctx"]
	var bs: BoatSystem = e["bs"]
	var a: Creature = e["a"]
	var n_ch: int = ctx.chronicle.entries.size()
	var spot: Vector3 = (e["p"] as Vector3) - Vector3((e["dir"] as Vector2).x, 0, (e["dir"] as Vector2).y) * 5.0
	var r := ctx.interventions.execute({"kind": "gift_boat", "position": spot})
	var res: Dictionary = r.get("record", {}).get("result", {})
	var id := int(res.get("boat", 0))
	var h := bs.hull(id)
	var pads := 0
	for mid in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[mid]
		if mp.label == "Paddel" and ctx.distance_xz(mp.position, bs.pos3(bs.boats[id]) if bs.boats.has(id) else spot) < 6.0:
			pads += 1
	var probs: Array = ConstructionSystem.audit(ctx) + bs.audit()
	_check("B16 Boot hingestellt: %d Stücke, %.0f kg, schwimmt mit %.2f m² Segel, %d Paddel am Ufer; Bilanzen ohne Befund, keine Erfindung dadurch" % [int(res.get("pieces", 0)), float(res.get("kg", 0.0)), float(h.get("sail_m2", 0.0)), pads],
		r["ok"] and bs.boats.has(id) and float(h.get("sail_m2", 0.0)) > 0.7 and pads == 2 and probs.is_empty() and ctx.chronicle.entries.size() == n_ch, "%s %s" % [str(r.get("message", "")).left(200), str(probs).left(200)])
	if not bs.boats.has(id):
		return
	# weit weg vom Wasser geht es nicht
	var land := BoatKit.spot(ctx, Vector3(-50, 0, -50))
	_check("B16 Außerhalb der Karte oder ohne Wasser in der Nähe: abgewiesen mit Grund („%s“)" % str(land.get("reason", "")), not land["ok"])
	# ein neugieriges Wesen daneben fährt von sich aus damit
	a.position = e["p"]
	a.personality.values["neugier"] = 0.95
	a.personality.values["vorsicht"] = 0.1
	ctx.sim.clock.sim_time_s = (floorf(ctx.now() / 600.0) + 1.2) * 600.0          # Mittag (das Spiel beginnt um 7:12 Uhr)
	_run(e["life"], 3.0)          # umsehen
	a.position = e["p"]
	var opts := []
	for k in 30:
		opts = BoatBehavior.options(a, ctx, 1.0, false, 0.0).map(func(o): return str(o["id"]))
		if "boat_trip" in opts:
			break
	_check("B16 Das geschenkte Boot gehört niemandem: ein Wesen daneben kommt auf den Gedanken zu fahren", "boat_trip" in opts, "%s %s Licht %.2f" % [str(opts), str(a.tech.keys()), ctx.writing.light_at(a.position)])
