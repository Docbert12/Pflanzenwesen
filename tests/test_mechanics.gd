class_name TestMechanics
extends TestBoats
## Abnahmetests Alpha 1.18 – Mechanik II (Plan: docs/plan_alpha_1_18.md; Prompt 12 §11; D16).
##   M1  Rechnung: Rollen, Rad und Achse, Hindernis, Winde, Flaschenzug, gekoppelte Räder, Balken – gegen Handrechnung; keine Vorrichtung erzeugt Energie
##   M2  Rad: Scheibe vom Stamm hacken, Achsloch arbeiten; Masse bleibt; ohne Loch oder zu dick ist es kein Rad
##   M3  Karren: aus Rädern, Achse, Holmen und Schnur; was nicht passt, wird abgewiesen; Tragkraft aus der Achse
##   M4  Ziehen: der Karren folgt der Spur; Kraft wie gerechnet; schwerer = langsamer; eine Stufe hält ihn auf, über eine Rampe kommt er; Arbeit ≥ m·g·h
##   M5  Zu schwer für eines: zwei schieben und ziehen zusammen; ein Tier mit Geschirr zieht mehr
##   M6  Verschleiß und Fett: das Achsloch reibt sich aus, geschmiert langsamer; ein gebrochenes Rad lässt alles liegen
##   M7  Rollen: ein Stamm, den niemand ziehen kann, geht auf Rollen; umlegen kostet Zeit; keine Stufe hinauf
##   M8  Speichern und Laden: Karren mit Ladung, Gespann und Rampe
##   M9  Weite Wege kennen Leitern (Verbindungen auch in der hierarchischen Suche)
##   M10 Seil: Faserbündel zusammenlegen und zu einem langen Seil drehen
##   M11 Seilaufzug bauen: Teile werden geprüft (Rolle, Seil, Plattform), Tragkraft und Reichweite wie gerechnet; ohne Seil keine Funktion
##   M12 Fahren: ein Wesen geht über den Aufzug in den Schacht und zieht sich selbst wieder hoch; Zeit und Arbeit wie gerechnet; einer nach dem anderen
##   M13 Bruch: das Seil reißt, die Plattform fällt, der Schaden folgt aus der Höhe; der Weg ist weg
##   M14 Winde: eine schwere Last kommt hoch, die Handkraft folgt aus Kurbel und Trommel; zu schwer geht nicht
##   M15 Speichern und Laden mitten in der Fahrt; ein tieferer Schacht verlangt ein längeres Seil
##   M16 Von sich aus: Stamm, Stäbe, Schnur und Schneide werden ein Karren; ohne Erfahrung oder ohne Schnur kein Einfall
##   M17 Von sich aus: eine Fuhre – schwere Steine kommen auf den Karren und ins Lager; Bilanz und Zeit gegen das Tragen
##   M18 Eine Stufe im Weg: das Wesen legt zwei Stäbe als Rampe an und fährt weiter
##   M19 Zweimal vergeblich an einer Höhe: der Wunsch nach einem Aufzug; ein Wesen macht Rollen, Seil und Plattform selbst
##   M20 Bruch: das fertige Projekt geht weiter; Speichern und Laden mitten in einer Fuhre
##   M21 Entscheider, Chronik und „Lichtung“: Karren abstellen, wenn anderes wichtiger ist; Einträge nur für eigene Arbeit
##   M22 Göttermenü: Karren und Fahrstuhl hinstellen; Wesen benutzen sie, die Chronik bleibt leer


func run_all(p_only: String = "") -> Array:
	only = p_only
	results.clear()
	notes.clear()
	db = DefinitionDB.new()
	db.load_all()
	sc = MindScenarios.new(db)
	for f in [_m01_physics, _m02_wheel, _m03_cart, _m04_pull, _m05_team, _m06_wear, _m07_rollers, _m08_save, _m09_far_links, _m10_rope, _m11_lift, _m12_ride, _m13_break, _m14_winch, _m15_lift_save, _m16_own_cart, _m17_own_haul, _m18_own_ramp, _m19_wish_lift, _m20_reopen, _m21_mind, _m22_gift]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		var t0 := Time.get_ticks_msec()
		f.call()
		print("  Mechanik-Test: %s (%.1f s)" % [str(f.get_method()), float(Time.get_ticks_msec() - t0) / 1000.0])
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Mechanik] " + name, "ok": ok, "detail": detail})


func _near(a: float, b: float, tol: float = 0.002) -> bool:
	return absf(a - b) <= tol * maxf(1.0, absf(b))


# ── M1 ────────────────────────────────────────────

func _m01_physics() -> void:
	var P := MechanicsPhysics
	# Rollen: 100 kg auf Rollen von 10 cm, δ = 0,8 mm + 12 mm → 981 N · 0,0128 / 0,1 = 125,6 N; gleiten auf Erde braucht 588,6 N
	var fr := P.roller_force(100.0, 0.0, 0.1, 0.0008, 0.012)
	_check("M1 Rollen unter 100 kg: %.0f N statt %.0f N beim Schleifen" % [fr, 0.6 * 981.0], _near(fr, 125.57) and P.roller_force(100.0, 0.0, 0.2, 0.0008, 0.012) < 0.51 * fr)
	# Rad: Lager 981 · 0,35 · 0,02/0,2 = 34,3 N; Boden 110 · 9,81 · 0,012/0,2 = 64,7 N
	var fw := P.wheel_force(100.0, 10.0, 0.2, 0.02, 0.35, 0.012)
	var fg := P.wheel_force(100.0, 10.0, 0.2, 0.02, 0.12, 0.012)
	var fh := P.wheel_force(100.0, 10.0, 0.2, 0.02, 0.35, 0.012, atan(0.1))
	_check("M1 Wagen mit 100 kg: %.0f N, geschmiert %.0f N, bei 10 %% Steigung %.0f N" % [fw, fg, fh], _near(fw, 99.08) and _near(fg, 76.52) and _near(fh, 98.59 + 107.38, 0.003))
	var o1 := P.obstacle_force(50.0, 0.2, 0.05)
	_check("M1 Ein Rad von 40 cm braucht für eine Kante von 5 cm %.0f N, für 10 cm %.0f N; ab 20 cm kommt es gar nicht hinüber" % [o1, P.obstacle_force(50.0, 0.2, 0.1)],
		_near(o1, 432.6, 0.003) and _near(P.obstacle_force(50.0, 0.2, 0.1), 849.6, 0.003) and P.obstacle_force(50.0, 0.2, 0.2) == INF and P.obstacle_force(50.0, 0.2, 0.0) == 0.0)
	# Winde: 300 N · 0,04 / (0,25 · 0,75) = 64 N; Weg der Hand 6,25 m je Meter Hub
	var hn := P.winch_hand_n(300.0, 0.04, 0.25, 0.75)
	_check("M1 Winde: %.0f N an der Kurbel heben 300 N; Arbeit der Hand %.0f J je Meter für %.0f J Hub" % [hn, hn * 0.25 / 0.04, 300.0], _near(hn, 64.0) and hn * 0.25 / 0.04 > 300.0)
	# Flaschenzug: Σ 0,9^i (i = 1…4) = 3,0951 → 96,9 N; mitfahrend 1 + 3,0951 → 73,3 N
	var t4 := P.tackle_hand_n(300.0, 4, 0.9)
	var t4b := P.tackle_hand_n(300.0, 4, 0.9, true)
	var free := P.tackle_hand_n(300.0, 1, P.capstan_eta(0.3))
	_check("M1 Flaschenzug mit 4 Strängen: %.0f N, wer mitfährt braucht %.0f N; ein Seil über einen glatten Ast %.0f N" % [t4, t4b, free],
		_near(t4, 96.93) and _near(t4b, 73.26) and _near(free, 300.0 / 0.38966, 0.003) and t4 * P.tackle_ratio(4) > 300.0 and t4b * P.tackle_ratio(4, true) > 300.0)
	var c := P.coupled(10.0, 2.0, 0.1, 0.3, 0.9)
	_check("M1 Gekoppelte Räder 1 : 3: %.0f N·m bei %.2f statt 2 rad/s, Verlust %.0f W; Leistung hinein = Leistung heraus + Verlust" % [c["torque_nm"], c["omega"], c["loss_w"]],
		_near(c["torque_nm"], 27.0) and _near(c["omega"], 2.0 / 3.0) and _near(float(c["torque_nm"]) * float(c["omega"]) + float(c["loss_w"]), 20.0))
	# Energie: über einen weiten Bereich nie mehr heraus als hinein
	var gain := false
	for n in range(1, 7):
		for eta in [0.4, 0.7, 0.9, 0.99]:
			gain = gain or P.tackle_hand_n(100.0, n, eta) * P.tackle_ratio(n) < 100.0 - 1e-9 or P.tackle_hand_n(100.0, n, eta, true) * P.tackle_ratio(n, true) < 100.0 - 1e-9
			for q in [1.5, 4.0, 12.0]:
				gain = gain or P.winch_hand_n(100.0, 0.05, 0.05 * q, eta) * q < 100.0 - 1e-9
	_check("M1 Keine Vorrichtung gibt mehr Arbeit ab, als hineingeht (72 Fälle)", not gain)
	var bm := P.beam_max_n(1.2, 0.08, 2.0e7)
	_check("M1 Ein Balken von 8 cm über 1,2 m trägt in der Mitte %.0f N; doppelt so dick achtmal so viel" % bm, _near(bm, 3351.0, 0.003) and _near(P.beam_max_n(1.2, 0.16, 2.0e7), 8.0 * bm))
	_check("M1 Fall aus 5 m: %.1f m/s; Hub mit 20 W und 75 %% gegen 300 N: %.3f m/s" % [P.fall_speed(5.0), P.lift_speed(300.0, 20.0, 0.75, 6.25, 0.8)], _near(P.fall_speed(5.0), 9.905) and _near(P.lift_speed(300.0, 20.0, 0.75, 6.25, 0.8), 0.05))


# ── Aufbau ────────────────────────────────────────

## Ebene Bahn: len × width Spalten auf eine Höhe gebracht (Testaufbau über das Gelände); step_at ≥ 0: ab dieser Spalte eine Zelle höher.
## a steht am Anfang, alle übrigen Wesen weit weg.
func _track(length: int = 40, width: int = 7, step_at: int = -1, map: String = "weite_landschaft", n: int = 1) -> Dictionary:
	var life := _game(map)
	var ctx := life.ctx
	var nav := ctx.nav
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	# trockener, möglichst ebener Streifen, dem Start am nächsten
	var home := nav.world_to_col(a.position)
	var c0 := Vector2i(-1, -1)
	var bd := INF
	for z in range(8, nav.d - width - 8, 5):
		for x in range(8, nav.w - length - 8, 5):
			var dd := Vector2(home - Vector2i(x, z)).length()
			if dd >= bd:
				continue
			var dry := true
			var lo := 1 << 30
			var hi := 0
			for dx in range(-3, length + 3, 2):
				for dz in range(-2, width + 2):
					var i := x + dx + nav.w * (z + dz)
					lo = mini(lo, nav.ground[i])
					hi = maxi(hi, nav.ground[i])
					dry = dry and ctx.world.water.depth_m(i) <= 0.0
				if not dry or hi - lo > 5:
					break
			if dry and hi - lo <= 5:
				bd = dd
				c0 = Vector2i(x, z)
	var g := nav.ground[c0.x + nav.w * c0.y]
	var top := ctx.world.data.get_cell(c0.x, g - 1, c0.y)
	for dx in range(-3, length + 3):
		for dz in range(-2, width + 2):
			var c := c0 + Vector2i(dx, dz)
			var want := g + (1 if step_at >= 0 and dx >= step_at else 0)
			for y in range(mini(want, nav.ground[c.x + nav.w * c.y]) - 1, maxi(want, nav.ground[c.x + nav.w * c.y]) + 4):
				if y < 1 or y >= ctx.world.data.size.y:
					continue
				var t := top if y < want else 0
				if ctx.world.data.get_cell(c.x, y, c.y) != t:
					ctx.world.set_voxel(Vector3i(c.x, y, c.y), t)
					nav.on_terrain_changed(Vector3i(c.x, y, c.y))
			nav.blocked[c.x + nav.w * c.y] = 0
	nav.invalidate_all()
	var lane := c0 + Vector2i(0, width / 2)
	var out := {"life": life, "ctx": ctx, "w": ctx.writing, "bs": ctx.boats, "ms": ctx.mechanics, "feed": true, "c0": lane, "p": nav.col_center(lane), "step": lane + Vector2i(step_at, 0)}
	for i in n:
		var cr: Creature = ctx.creatures[int(ids[i])]
		cr.position = nav.col_center(lane) + Vector3(0, 0, 0.5 * float(i))
		_feed(cr)
		out["abcdef"[i]] = cr
	for i in range(n, ids.size()):
		(ctx.creatures[int(ids[i])] as Creature).position = nav.col_center(Vector2i(clampi(c0.x - 60, 3, nav.w - 3), clampi(c0.y + 60, 3, nav.d - 3)))
	ctx.rebuild_spatial_hash()
	return out


## Satt machen, ohne die Energiebilanz des Wesens zu stören (Testaufbau: der Startwert wandert mit).
func _feed(cr: Creature) -> void:
	var m := cr.metabolism
	m.start_energy_j += m.energy_capacity_j - m.energy_j
	m.energy_j = m.energy_capacity_j


func _col(e: Dictionary, dx: int) -> Vector3:
	return (e["ctx"] as LifeContext).nav.col_center((e["c0"] as Vector2i) + Vector2i(dx, 0))


## Fertiges Rad (Testausrüstung): Holzscheibe mit Loch.
func _wheel(e: Dictionary, d: float = 0.24, bore: float = 0.036, thick: float = 0.06) -> MaterialPiece:
	var mp := _piece(e["life"], "wood", "rod", Vector3(thick, d, d), e["p"], "Rad")
	mp.lithic = {"kind": "worked", "bore_m": bore, "holes": 1}
	return mp


func _string(e: Dictionary, n: float = 300.0) -> MaterialPiece:
	var c := _cord(e, e["p"], 0.05)
	c.lithic = {"kind": "cord", "length_m": 2.0, "break_n": n}
	return c


func _cart(e: Dictionary, d: float = 0.24, axle_d: float = 0.032, at: Vector3 = Vector3.INF) -> int:
	var ms: MechanicsSystem = e["ms"]
	var ws := [_wheel(e, d, axle_d + 0.004).id, _wheel(e, d, axle_d + 0.004).id]
	var ax := _piece(e["life"], "wood", "rod", Vector3(0.6, axle_d, axle_d), e["p"], "Stab")
	var poles := [_piece(e["life"], "wood", "rod", Vector3(1.4, 0.03, 0.03), e["p"], "Stab").id, _piece(e["life"], "wood", "rod", Vector3(1.4, 0.03, 0.03), e["p"], "Stab").id]
	var r := ms.build_cart(e.get("a"), ws, [ax.id], poles, [_string(e).id])
	if not r["ok"]:
		return 0
	var id := int(r["id"])
	if at != Vector3.INF:
		ms.carts[id]["pos"] = [at.x, at.z]
		ms.carts[id]["y"] = (e["ctx"] as LifeContext).nav.ground_y((e["ctx"] as LifeContext).nav.world_to_col(at))
		ms._place(id)
	return id


func _stone(e: Dictionary, s: float, at: Vector3) -> MaterialPiece:
	return _piece(e["life"], "stone", "block", Vector3(s, s, s), at, "Stein")


func _walk(e: Dictionary, cr: Actor, to: Vector3, max_s: float = 120.0, arrive: float = 0.3) -> Dictionary:
	var ctx: LifeContext = e["ctx"]
	var r := ctx.executor.request(cr.id, "move_to", 0, to, {"arrive_radius_m": arrive, "timeout_s": max_s})
	if not (r["result"] as ActionResult).ok:
		return {"ok": false, "code": (r["result"] as ActionResult).code, "message": (r["result"] as ActionResult).message, "s": 0.0}
	var t0 := ctx.now()
	while ctx.executor.running.has(cr.id) and ctx.now() - t0 < max_s:
		(e["life"] as LifeSimulation).step(DT)
	return {"ok": str(cr.last_result.get("status", "")) == ActionDefinition.STATUS_SUCCEEDED, "code": str(cr.last_result.get("code", "")), "message": str(cr.last_result.get("message", "")), "s": ctx.now() - t0}


# ── M2 ────────────────────────────────────────────

func _m02_wheel() -> void:
	var e := _track()
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var a: Creature = e["a"]
	var trunk := _piece(e["life"], "wood", "rod", Vector3(1.0, 0.2, 0.2), e["p"], "Stamm")
	var thin := _piece(e["life"], "wood", "rod", Vector3(1.0, 0.04, 0.04), e["p"], "Stab")
	var r0 := _act(e, a, "slice_log", trunk.id)
	var axe := _axe(e, a)
	ToolUseSystem.hold(ctx, a, axe.id, "one")
	var r1 := _act(e, a, "slice_log", thin.id)
	_check("M2 Ohne Schneide keine Scheibe (%s); ein Stab von 4 cm ist zu dünn (%s)" % [str(r0["message"]), str(r1["message"])], not r0["ok"] and not r1["ok"])
	var small := _piece(e["life"], "wood", "rod", Vector3(0.03, 0.1, 0.1), e["p"], "Scheibe")
	small.lithic = {"kind": "worked", "bore_m": 0.03, "holes": 1}
	_check("M2 Eine Scheibe von 10 cm mit Loch ist zu klein für ein Rad, taugt aber als Seilrolle", not ms.wheel_of(small)["ok"] and ms.is_sheave(small))
	var kg0 := _mass(ctx)
	var s := 0.0
	var disc := 0
	var n := 0
	while disc == 0 and n < 12:
		n += 1
		var r := _act(e, a, "slice_log", trunk.id)
		s += float(r["s"])
		if not r["ok"]:
			break
		for id in ctx.material_pieces:
			if ms.is_disc(ctx.material_pieces[id]) and (ctx.material_pieces[id] as MaterialPiece).label == "Holzscheibe":
				disc = int(id)
	var dm: MaterialPiece = ctx.material_pieces.get(disc, null)
	_check("M2 Scheibe vom Stamm: %.0f cm Durchmesser, %.0f mm dick, %.2f kg nach %.1f Minuten; Masse bleibt (Späne liegen da)" % [dm.dims_m.y * 100.0 if dm != null else 0.0, dm.dims_m.x * 1000.0 if dm != null else 0.0, dm.mass_kg if dm != null else 0.0, s / 60.0],
		dm != null and absf(dm.dims_m.x - 0.06) < 0.004 and absf(_mass(ctx) - kg0) < 1e-6 and s > 20.0 and s < 1200.0)
	if dm == null:
		return
	_check("M2 Eine Scheibe ohne Loch ist kein Rad (%s); ein Stamm auch nicht (%s)" % [str(ms.wheel_of(dm)["why"]), str(ms.wheel_of(thin)["why"])], not ms.wheel_of(dm)["ok"] and not ms.wheel_of(thin)["ok"])
	if not LithicForm.can(axe, "hacken", ctx):
		ToolUseSystem.release_at(ctx, a, a.position, "stumpf")
		ToolUseSystem.hold(ctx, a, _axe(e, a).id, "one")
	var s2 := 0.0
	n = 0
	while not ms.wheel_of(dm)["ok"] and n < 12:
		n += 1
		var r2 := _act(e, a, "bore_wheel", disc, {"d_m": 0.036})
		s2 += float(r2["s"])
		if not r2["ok"]:
			_check("M2 Achsloch", false, str(r2["message"]))
			break
	var w := ms.wheel_of(dm)
	_check("M2 Achsloch von %.0f mm nach %.1f Minuten: jetzt ist es ein Rad; Masse bleibt" % [float(w.get("bore", 0.0)) * 1000.0, s2 / 60.0], w["ok"] and absf(float(w["bore"]) - 0.036) < 1e-6 and absf(_mass(ctx) - kg0) < 1e-6 and int(ms.stats["wheels"]) == 1)


# ── M3 ────────────────────────────────────────────

func _m03_cart() -> void:
	var e := _track()
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var a: Creature = e["a"]
	var w1 := _wheel(e)
	var w2 := _wheel(e)
	var big := _wheel(e, 0.34)
	var ax := _piece(e["life"], "wood", "rod", Vector3(0.6, 0.032, 0.032), e["p"], "Stab")
	var fat := _piece(e["life"], "wood", "rod", Vector3(0.6, 0.05, 0.05), e["p"], "Stab")
	var lean := _piece(e["life"], "wood", "rod", Vector3(0.6, 0.02, 0.02), e["p"], "Stab")
	var p1 := _piece(e["life"], "wood", "rod", Vector3(1.4, 0.03, 0.03), e["p"], "Stab")
	var p2 := _piece(e["life"], "wood", "rod", Vector3(1.4, 0.03, 0.03), e["p"], "Stab")
	var cd := _string(e)
	var bad := [ms.build_cart(a, [w1.id], [ax.id], [p1.id, p2.id], [cd.id]), ms.build_cart(a, [w1.id, big.id], [ax.id], [p1.id, p2.id], [cd.id]), ms.build_cart(a, [w1.id, w2.id], [fat.id], [p1.id, p2.id], [cd.id]),
		ms.build_cart(a, [w1.id, w2.id], [lean.id], [p1.id, p2.id], [cd.id]), ms.build_cart(a, [w1.id, w2.id], [ax.id], [p1.id], [cd.id]), ms.build_cart(a, [w1.id, w2.id], [ax.id], [p1.id, p2.id], [])]
	_check("M3 Abgewiesen: ein Rad, ungleiche Räder, Achse zu dick, Achse zu dünn, ein Holm, keine Schnur", bad.all(func(r): return not r["ok"]) and ms.carts.is_empty(), "; ".join(bad.map(func(r): return str(r["message"]))))
	var kg := 0.0
	for mp in [w1, w2, ax, p1, p2, cd]:
		kg += mp.mass_kg
	var r := _act(e, a, "build_cart", w1.id, {"wheels": [w1.id, w2.id], "axles": [ax.id], "poles": [p1.id, p2.id], "cords": [cd.id]})
	var id := int(ms.carts.keys()[0]) if not ms.carts.is_empty() else 0
	var s := ms.spec(id)
	# Achse 32 mm: M = 2e7 · π · 0,032³ / 32 = 64,3 N·m; Hebelarm 0,06 + 0,03 = 0,09 m; zwei Seiten → 1430 N = 145,7 kg, minus Gestell
	var want := 2.0 * 2.0e7 * PI * pow(0.032, 3.0) / 32.0 / 0.09 / 9.81 - (kg - w1.mass_kg - w2.mass_kg)
	_check("M3 Karren gebaut in %.0f s: %.1f kg, trägt %.0f kg (Handrechnung %.0f kg), Ladefläche %.2f m²" % [float(r["s"]), ConstructionSystem.mass_of(ctx, id), float(s.get("cap_kg", 0.0)), want, float(s.get("deck_m2", 0.0))],
		r["ok"] and id != 0 and absf(ConstructionSystem.mass_of(ctx, id) - kg) < 1e-9 and absf(float(s["cap_kg"]) - want) < 0.01 and (e["life"] as LifeSimulation).audit().is_empty(), "; ".join((e["life"] as LifeSimulation).audit()))
	ConstructionSystem.dissolve(ctx, id, "Test", false, a.id)
	(e["life"] as LifeSimulation).step(1.0)
	_check("M3 Gelöst: kein Karren mehr, alle Teile liegen da", ms.carts.is_empty() and ctx.material_pieces.has(w1.id) and w1.assembly_id == 0 and ms.wheel_of(w1)["ok"] and ms.audit().is_empty())


# ── M4 ────────────────────────────────────────────

func _m04_pull() -> void:
	var e := _track(44, 7, 24)
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var a: Creature = e["a"]
	var nav := ctx.nav
	var id := _cart(e, 0.24, 0.032, _col(e, 1))
	a.position = _col(e, 2)
	var st: Array = []
	for i in 3:
		st.append(_stone(e, 0.15, _col(e, 1)))
	for mp in st:
		_act(e, a, "load_cart", id, {"object": (mp as MaterialPiece).id})
	var c: Dictionary = ms.carts[id]
	var lkg := ms.load_kg(c)
	var f := ms.force_n(id)
	var s := ms.spec(id)
	var hand := MechanicsPhysics.wheel_force(lkg + float(s["kg"]) - float(s["wheels_kg"]), float(s["wheels_kg"]), 0.12, 0.016, 0.35, ms.ground_delta(ms.pos3(c)))
	_check("M4 %.0f kg Steine auf dem Karren: %.0f N zum Ziehen; auf dem Schlitten %.0f N, über den Boden %.0f N" % [lkg, f, 0.35 * lkg * 9.81, 0.6 * lkg * 9.81], (c["load"] as Array).size() == 3 and absf(f - hand) < 1e-3 and f < 0.35 * lkg * 9.81)
	var h := _act(e, a, "hitch_cart", id)
	var v1 := a.speed_m_s(ctx)
	var e0 := a.metabolism.totals["action_j"] as float
	var m0 := float(ms.stats["cart_m"])
	var w1 := _walk(e, a, _col(e, 16))
	var way := float(ms.stats["cart_m"]) - m0
	var gap := ctx.distance_xz(a.position, ms.pos3(c))
	var spent := (a.metabolism.totals["action_j"] as float) - e0
	_check("M4 Gezogen: %.1f m in %.0f s, der Karren steht %.2f m hinter dem Wesen, Steine liegen obenauf; Muskelarbeit %.0f J ≥ Kraft × Weg %.0f J" % [way, float(w1["s"]), gap, spent, f * way],
		h["ok"] and w1["ok"] and way > 5.5 and gap > 0.5 and gap < 1.2 and spent >= f * way * 0.98 and ctx.distance_xz((st[0] as MaterialPiece).position, ms.pos3(c)) < 0.4 and (st[0] as MaterialPiece).position.y > ms.pos3(c).y + 0.12, str(w1["message"]))
	# schwerer = langsamer; das Gespann überschreitet seine Leistung nie
	ms.unhitch(id)
	var v_free := a.speed_m_s(ctx)
	(c["load"] as Array).append(_stone(e, 0.15, ms.pos3(c)).id)
	a.position = ms.pos3(c) + Vector3(0.9, 0, 0)
	var h2 := ms.hitch(a, id)
	var f2 := ms.force_n(id)
	var v2 := a.speed_m_s(ctx)
	_check("M4 Mehr Last: frei %.2f m/s, mit %.0f kg %.2f m/s, mit %.0f kg %.2f m/s; Kraft × Geschwindigkeit %.0f W ≤ %.0f W" % [v_free, lkg, v1, ms.load_kg(c), v2, f2 * v2, ms.power_of(a.id)],
		h2["ok"] and v1 <= v_free and v2 < v1 and f2 * v2 <= ms.power_of(a.id) + 1e-6, str(h2))
	# Stufe
	var up := _walk(e, a, _col(e, 28))
	var walker := ctx.nav.find_path(nav.world_to_col(a.position), nav.world_to_col(_col(e, 28)))
	_check("M4 Eine Stufe von 0,5 m: das Wesen allein käme hinauf, mit dem Karren gibt es keinen Weg (%s)" % str(up["message"]), not up["ok"] and str(up["code"]) == "no_cart_way" and walker["ok"])
	# Rampe: zu kurz, dann passend
	ms.unhitch(id)
	var low: Vector2i = (e["step"] as Vector2i) + Vector2i(-1, 0)
	var high: Vector2i = e["step"]
	a.position = nav.col_center(low)
	var sh := [_piece(e["life"], "wood", "rod", Vector3(0.7, 0.06, 0.06), a.position, "Stab").id, _piece(e["life"], "wood", "rod", Vector3(0.7, 0.06, 0.06), a.position, "Stab").id]
	var lg := [_piece(e["life"], "wood", "rod", Vector3(1.9, 0.06, 0.06), a.position, "Stab").id, _piece(e["life"], "wood", "rod", Vector3(1.9, 0.06, 0.06), a.position, "Stab").id]
	var r1 := _act(e, a, "place_ramp", sh[0], {"pieces": sh, "low": [low.x, low.y], "high": [high.x, high.y]})
	var r2 := _act(e, a, "place_ramp", lg[0], {"pieces": lg, "low": [low.x, low.y], "high": [high.x, high.y]})
	_check("M4 Rampe: mit 0,7 m zu steil (%s), mit 1,9 m liegt sie (%s)" % [str(r1["message"]), str(r2["message"])], not r1["ok"] and r2["ok"] and ms.ramps.size() == 1)
	# mit weniger Last hinauf
	while (c["load"] as Array).size() > 1:
		ms.unload(id, int((c["load"] as Array)[-1]))
	_check("M4 Ein Stein (%.0f kg mit Karren): über eine Rampe von 1,3 m bräuchte es %.0f N, über 1,9 m %.0f N; das Wesen hat %.0f N" % [ms.load_kg(c) + float(s["kg"]), ms.force_n(id, asin(0.5 / 1.3)), ms.force_n(id, asin(0.5 / 1.9)), ms.pull_of(a.id)],
		ms.force_n(id, asin(0.5 / 1.3)) > ms.pull_of(a.id) and ms.force_n(id, asin(0.5 / 1.9)) < ms.pull_of(a.id))
	a.position = ms.pos3(c) + Vector3(0.9, 0, 0)
	var h3 := ms.hitch(a, id)
	var y0 := float(c["y"])
	e0 = a.metabolism.totals["action_j"]
	m0 = float(ms.stats["cart_m"])
	var up2 := _walk(e, a, _col(e, 28), 200.0)
	var tot := ms.load_kg(c) + float(s["kg"])
	var lift := tot * 9.81 * (float(c["y"]) - y0)
	_check("M4 Über die Rampe hinauf: Karren %.2f m höher; Hubarbeit %.0f J, Muskelarbeit %.0f J (nie weniger)" % [float(c["y"]) - y0, lift, (a.metabolism.totals["action_j"] as float) - e0],
		h3["ok"] and up2["ok"] and absf(float(c["y"]) - y0 - 0.5) < 0.01 and (a.metabolism.totals["action_j"] as float) - e0 > lift, str(up2["message"]) + str(h3))
	# und die Rampe wegnehmen
	(ctx.material_pieces[lg[1]] as MaterialPiece).position += Vector3(0, 0, 2.0)
	(e["life"] as LifeSimulation).step(DT2)
	for i in 6:
		(e["life"] as LifeSimulation).step(DT2)
	var down := _walk(e, a, _col(e, 16), 60.0)
	_check("M4 Ein Stab weggezogen: die Rampe ist weg, der Karren kommt nicht mehr hinunter", ms.ramps.is_empty() and not down["ok"] and str(down["code"]) == "no_cart_way" and (e["life"] as LifeSimulation).audit().is_empty(), "; ".join((e["life"] as LifeSimulation).audit()))
	# schwache Rampe bricht unter der Last
	ms.unhitch(id)
	var th := [_piece(e["life"], "wood", "rod", Vector3(1.3, 0.012, 0.012), nav.col_center(low), "Stab").id, _piece(e["life"], "wood", "rod", Vector3(1.3, 0.012, 0.012), nav.col_center(low), "Stab").id]
	var r3 := ms.place_ramp(a, th, low, high)
	a.position = ms.pos3(c) + Vector3(-0.9, 0, 0)
	var h4 := ms.hitch(a, id)
	_walk(e, a, _col(e, 16), 60.0)
	_check("M4 Zwei Stäbe von 12 mm brechen unter dem Karren (%s): er steht am Fuß der Rampe, die Ladung ist noch drauf" % str((ctx.material_pieces[th[0]] as MaterialPiece).label),
		r3["ok"] and h4["ok"] and ms.ramps.is_empty() and (ctx.material_pieces[th[0]] as MaterialPiece).damage >= 1.0 and a.pull_id == 0 and (c["load"] as Array).size() == 1
		and absf(float(c["y"]) - nav.ground_y(low)) < 0.001 and ms.pos3(c).x < nav.col_center(high).x - 1.0, str(r3) + str(h4))


# ── M5 ────────────────────────────────────────────

func _m05_team() -> void:
	var e := _track(30, 7, -1, "weite_landschaft", 2)
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var id := _cart(e, 0.24, 0.04, _col(e, 1))
	var c: Dictionary = ms.carts[id]
	a.position = _col(e, 3)
	b.position = _col(e, 0)
	# Last knapp über der Zugkraft eines Wesens
	while ms.force_n(id) < 1.25 * ms.pull_of(a.id) and (c["load"] as Array).size() < 20:
		(c["load"] as Array).append(_stone(e, 0.16, _col(e, 1)).id)
	a.position = ms.pos3(c) + Vector3(0.9, 0, 0)
	b.position = ms.pos3(c) + Vector3(-0.7, 0, 0)
	var alone := ms.hitch(a, id)
	_check("M5 %.0f kg sind einem Wesen zu schwer (%s)" % [ms.load_kg(c), str(alone["message"])], not alone["ok"] and str(alone.get("code", "")) == "too_heavy" and a.pull_id == 0)
	# leerer Karren angespannt, dann beladen: es steht, bis jemand schiebt
	var keep: Array = (c["load"] as Array).duplicate()
	c["load"] = []
	ms.hitch(a, id)
	c["load"] = keep
	ms._factor(id)
	var v0 := a.speed_m_s(ctx)
	var rq := ctx.executor.request(b.id, "push_cart", id)
	var v1 := a.speed_m_s(ctx)
	var m0 := float(ms.stats["cart_m"])
	var w := _walk(e, a, _col(e, 14), 300.0)
	_check("M5 Allein %.2f m/s, zu zweit %.2f m/s: %.1f m weit; das schiebende Wesen geht mit (%.2f m hinter dem Karren) und zahlt mit" % [v0, v1, float(ms.stats["cart_m"]) - m0, ctx.distance_xz(b.position, ms.pos3(c))],
		(rq["result"] as ActionResult).ok and v0 == 0.0 and v1 > 0.0 and w["ok"] and ctx.distance_xz(b.position, ms.pos3(c)) < 1.0 and float(b.metabolism.totals["action_j"]) > 0.0, str(w["message"]))
	ms.unhitch(id)
	(e["life"] as LifeSimulation).step(DT2)
	(e["life"] as LifeSimulation).step(DT2)
	_check("M5 Ausgespannt: niemand zieht, die Schiebende hört auf, Prüfung ohne Befund", a.pull_id == 0 and (c["team"] as Array).is_empty() and not ctx.executor.running.has(b.id) and (e["life"] as LifeSimulation).audit().is_empty(), "; ".join((e["life"] as LifeSimulation).audit()))
	# Tier
	ctx.animals_sys.enabled = true
	var an: Animal = ctx.animals_sys.make_animal("grasfresser", 1, 1.0, {"size_factor": 1.0, "speed_factor": 1.0}, ms.pos3(c) + Vector3(1.0, 0, 0), "f", 777, 1.0)
	ctx.animals_sys.book["start_kg"] += an.mass_kg
	an.behavior_enabled = false
	var no := ms.hitch(a, id, an.id)
	var hides: Array = []
	for k in 2:
		var hd := _piece(e["life"], "hide", "mat", Vector3(0.5, 0.4, 0.004), a.position, "Haut")
		hd.lithic = {"kind": "tierisch", "part": "hide", "raw": false, "clean": true}
		hides.append(hd.id)
	var gr := PackAnimal.build_gear(ctx, a.id, hides, _string(e, 600.0).id, true)
	for k in 200:
		AnimalRelation.positive(ctx, an, a.id, "feed", 1.0)
	AnimalRelation.rel(an, a.id)["follow"] = 0.8
	a.position = an.position + Vector3(0.4, 0, 0)
	if a.held_object_id != 0:
		ToolUseSystem.release_at(ctx, a, a.position, "Test")
	ToolUseSystem.hold(ctx, a, int(gr.get("id", 0)), "two")
	var at := PackAnimal.attach(ctx, a, an)
	a.position = ms.pos3(c) + Vector3(0.6, 0, 0.6)
	an.position = ms.pos3(c) + Vector3(0.9, 0, 0)
	var yes := _act(e, a, "hitch_cart", id, {"animal": an.id})
	var m1 := float(ms.stats["cart_m"])
	var x0 := an.metabolism.totals["action_j"] as float
	var wa := _walk(e, an, _col(e, 26), 200.0)
	_check("M5 Ohne Geschirr nicht (%s); mit Geschirr zieht das Tier (%.0f kg, %.0f N) den Karren %.1f m weit und zahlt die Arbeit" % [str(no["message"]), an.mass_kg, ms.pull_of(an.id), float(ms.stats["cart_m"]) - m1],
		not no["ok"] and at["ok"] and yes["ok"] and wa["ok"] and float(ms.stats["cart_m"]) - m1 > 3.0 and (an.metabolism.totals["action_j"] as float) > x0, "%s %s %s %s" % [str(gr.get("message")), str(at.get("message")), str(yes.get("message")), str(wa.get("message"))])


# ── M6 ────────────────────────────────────────────

func _m06_wear() -> void:
	var e := _track(36, 7)
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var a: Creature = e["a"]
	var id := _cart(e, 0.24, 0.032, _col(e, 1))
	var c: Dictionary = ms.carts[id]
	var s := ms.spec(id)
	(c["load"] as Array).append(_stone(e, 0.18, _col(e, 1)).id)
	a.position = ms.pos3(c) + Vector3(0.9, 0, 0)
	ms.hitch(a, id)
	var dry := ms.force_n(id)
	_walk(e, a, _col(e, 16), 200.0)
	var wm: MaterialPiece = ctx.material_pieces[int(s["wheel_ids"][0])]
	var w1 := wm.wear
	var d1 := float(c["m"])
	ms.unhitch(id)
	a.position = ms.pos3(c) + Vector3(-0.6, 0, 0)
	var fat := _piece(e["life"], "fat", "lump", Vector3(0.05, 0.05, 0.05), a.position, "Fett")
	var kg0 := _mass(ctx)
	var no := _act(e, a, "grease_cart", id)
	ToolUseSystem.hold(ctx, a, fat.id, "one")
	var gr := _act(e, a, "grease_cart", id)
	var wet := ms.force_n(id)
	_check("M6 Fett an die Achse (%s): %.0f → %.0f N; Masse bleibt" % [str(gr["message"]), dry, wet], not no["ok"] and gr["ok"] and wet < dry and absf(_mass(ctx) - kg0) < 1e-6 and (e["life"] as LifeSimulation).audit().is_empty(), str(gr) + "; ".join((e["life"] as LifeSimulation).audit()))
	a.position = ms.pos3(c) + Vector3(0.9, 0, 0)
	ms.hitch(a, id)
	_walk(e, a, _col(e, 30), 200.0)
	var w2 := wm.wear - w1
	var d2 := float(c["m"]) - d1
	_check("M6 Abrieb je Kilometer: trocken %.1f %%, geschmiert %.1f %%" % [w1 / d1 * 1.0e5, w2 / d2 * 1.0e5], w1 > 0.0 and absf(w2 / d2 / (w1 / d1) - 0.25) < 0.01)
	wm.wear = 0.9999999
	var wb := _walk(e, a, _col(e, 4), 30.0)
	_check("M6 Ein ausgeriebenes Rad bricht: der Karren geht auseinander, Teile und Ladung liegen da, niemand zieht mehr", ms.carts.is_empty() and a.pull_id == 0 and wm.damage >= 1.0 and wm.assembly_id == 0 and int(ms.stats["broken"]) == 1 and absf(_mass(ctx) - kg0) < 1e-6 and (e["life"] as LifeSimulation).audit().is_empty(),
		"%s; %d Karren, zieht %d, Schaden %.1f, Verbund %d, Zähler %d, Masse %.6f; %s" % [str(wb), ms.carts.size(), a.pull_id, wm.damage, wm.assembly_id, int(ms.stats["broken"]), _mass(ctx) - kg0, "; ".join((e["life"] as LifeSimulation).audit())])


# ── M7 ────────────────────────────────────────────

func _m07_rollers() -> void:
	var e := _track(30, 7, 12)
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var a: Creature = e["a"]
	var log := _piece(e["life"], "wood", "rod", Vector3(1.6, 0.17, 0.17), _col(e, 2), "Stamm")
	var way0 := HeavyWork.way_for(ctx, a, log, [])
	var rs: Array = []
	for i in 4:
		rs.append(_piece(e["life"], "wood", "rod", Vector3(0.6, 0.07, 0.07), _col(e, 2) + Vector3(0.2 * float(i) - 0.3, 0, 0.2), "Stab"))
	var way1 := HeavyWork.way_for(ctx, a, log, rs)
	a.position = _col(e, 2) + Vector3(0.6, 0, 0.3)
	var r0 := _act(e, a, "drag", log.id, {"toward": _col(e, 8), "dist_m": 1.0})
	var hand := (log.mass_kg * (0.0008 + ms.ground_delta(log.position)) + 4.0 * (rs[0] as MaterialPiece).mass_kg * ms.ground_delta(log.position)) * 9.81 / 0.07
	_check("M7 Stamm von %.0f kg: ziehen braucht %.0f N, das Wesen hat %.0f N; auf vier Rollen %.0f N (Handrechnung %.0f N)" % [log.mass_kg, float(way0["force"]), HeavyWork.pull_n(ctx, a), float(way1["force"]), hand],
		not way0["ok"] and not r0["ok"] and way1["ok"] and str(way1["mode"]) == "rollen" and absf(float(way1["force"]) - hand) < 0.01, str(r0["message"]))
	var x0 := log.position.x
	var t0 := ctx.now()
	var n := 0
	while log.position.x < _col(e, 8).x - 0.1 and n < 12:
		n += 1
		var r := _act(e, a, "drag", log.id, {"toward": _col(e, 8), "dist_m": 1.0, "rollers": way1["rollers"]})
		if not r["ok"]:
			_check("M7 Rollen", false, str(r["message"]))
			break
	_check("M7 Auf Rollen %.1f m bewegt in %.0f s (umlegen kostet Zeit), die Rollen liegen wieder unter dem Stamm" % [log.position.x - x0, ctx.now() - t0],
		log.position.x - x0 > 2.5 and ctx.now() - t0 > 4.0 * float(n) + 6.0 and ctx.distance_xz((rs[0] as MaterialPiece).position, log.position) < 1.0 and int((a.tech["practice"] as Dictionary).get("rollen", 0)) == n and float(ms.stats["rolled_m"]) > 2.5)
	log.position = _col(e, 11) + Vector3(0, 0.2, 0)
	a.position = _col(e, 11)
	for mp in rs:
		(mp as MaterialPiece).position = log.position
	var up := HeavyWork.drag(ctx, a, log.id, 0, _col(e, 14), 1.0, way1["rollers"])
	_check("M7 Eine Stufe hinauf rollt nichts (%s)" % str(up["message"]), not up["ok"] and str(up.get("code", "")) == "step")


# ── M8 ────────────────────────────────────────────

func _m08_save() -> void:
	var e := _track(44, 7, 24)
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var a: Creature = e["a"]
	var id := _cart(e, 0.24, 0.032, _col(e, 8))
	(ms.carts[id]["load"] as Array).append(_stone(e, 0.12, _col(e, 8)).id)
	var low: Vector2i = (e["step"] as Vector2i) + Vector2i(-1, 0)
	var lg := [_piece(e["life"], "wood", "rod", Vector3(1.3, 0.06, 0.06), _col(e, 23), "Stab").id, _piece(e["life"], "wood", "rod", Vector3(1.3, 0.06, 0.06), _col(e, 23), "Stab").id]
	ms.place_ramp(a, lg, low, e["step"])
	a.position = ms.pos3(ms.carts[id]) + Vector3(0.9, 0, 0)
	ms.hitch(a, id)
	ctx.executor.request(a.id, "move_to", 0, _col(e, 30), {"arrive_radius_m": 0.3, "timeout_s": 200.0})
	for i in 120:
		(e["life"] as LifeSimulation).step(DT)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_mechanik.json"
	var sv: Dictionary = SaveManager.save(e["life"], path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	var ms2: MechanicsSystem = life2.ctx.mechanics
	var a2: Creature = life2.ctx.creatures.get(a.id, null)
	_check("M8 Geladen: Karren mit Ladung, Gespann und Rampe wieder da, Lage gleich", sv.get("ok", false) and lr.get("ok", false) and ms2.carts.has(id) and ms2.ramps.size() == 1 and a2 != null and a2.pull_id == id
		and JSON.stringify(ms2.to_dict()) == JSON.stringify(ms.to_dict()) and life2.audit().is_empty(), str(lr.get("message", "")).substr(0, 200) + "; ".join(life2.audit()))
	if not ms2.carts.has(id):
		return
	life2.ctx.executor.request(a2.id, "move_to", 0, _col(e, 30), {"arrive_radius_m": 0.3, "timeout_s": 200.0})
	var t := 0.0
	while life2.ctx.executor.running.has(a2.id) and t < 200.0:
		life2.step(DT)
		t += DT
	_check("M8 Nach dem Laden weiter über die Rampe (%.0f s, Karren %.2f m hoch)" % [t, float(ms2.carts[id]["y"]) - ctx.nav.ground_y(low)], str(a2.last_result.get("status", "")) == ActionDefinition.STATUS_SUCCEEDED and absf(float(ms2.carts[id]["y"]) - ctx.nav.ground_y(low) - 0.5) < 0.01, str(a2.last_result.get("message", "")))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


# ── M9 ────────────────────────────────────────────

func _m09_far_links() -> void:
	var e := _track(44, 7)
	var ctx: LifeContext = e["ctx"]
	var nav := ctx.nav
	var shaft: Vector2i = (e["c0"] as Vector2i) + Vector2i(40, 0)
	for k in 5:
		var c := Vector3i(shaft.x, nav.ground[shaft.x + nav.w * shaft.y] - 1, shaft.y)
		ctx.world.set_voxel(c, 0)
		nav.on_terrain_changed(c)
	var from: Vector2i = e["c0"]
	var no := nav.find_path(from, shaft)
	var rim := shaft + Vector2i(-1, 0)
	nav.add_link(shaft, rim, 4711)
	var yes := nav.find_path(from, shaft)
	var back := nav.find_path(shaft, from)
	var cart := nav.find_path(from, shaft, 0.0, "wagen")
	_check("M9 Schacht %.1f m tief, %d Spalten entfernt (weite Suche %s): ohne Leiter kein Weg, mit Leiter hin (%d Schritte) und zurück; Räder kommen die Leiter nicht hinunter" % [nav.ground_y(rim) - nav.ground_y(shaft), 40, "an" if nav.hierarchical else "aus", (yes["path"] as Array).size()],
		nav.hierarchical and not no["ok"] and yes["ok"] and back["ok"] and (yes["path"] as Array)[-1] == shaft and not cart["ok"])
	nav.remove_links_of(4711)
	_check("M9 Leiter weg: wieder kein Weg", not nav.find_path(from, shaft)["ok"])
	# Durchgang zwischen zwei Suchfeldern, der mitten im Randstreifen liegt (Damm oder Weg zwischen hohen Kanten)
	for dx in range(-3, 47):
		for dz in [-2, 2]:
			var w0 := from + Vector2i(dx, dz)
			var h := nav.ground[w0.x + nav.w * w0.y]
			for y in range(h, h + 4):
				ctx.world.set_voxel(Vector3i(w0.x, y, w0.y), ctx.world.data.get_cell(w0.x, h - 1, w0.y))
				nav.on_terrain_changed(Vector3i(w0.x, y, w0.y))
	var far := from + Vector2i(38, 0)
	var lane := nav.find_path(from, far)
	_check("M9 Ein Hohlweg zwischen zwei Wänden, %d Spalten weit: die weite Suche findet ihn (%d Schritte), auch für Räder" % [38, (lane["path"] as Array).size()],
		lane["ok"] and nav.check_path(from, lane["path"]) == "" and nav.find_path(from, far, 0.0, "wagen")["ok"], str(lane["reason"]))


# ── M10 bis M15: Heben ────────────────────────────

func _m10_rope() -> void:
	var e := _track()
	var ctx: LifeContext = e["ctx"]
	var a: Creature = e["a"]
	var bs: Array = []
	for i in 4:
		var f := _piece(e["life"], "plant_fiber", "bundle", Vector3(0.4, 0.011, 0.011), a.position + Vector3(0.1 * float(i), 0, 0.1), "Fasern")
		f.lithic = {"kind": "fiber", "quality": 0.6, "length_m": 0.4}
		bs.append(f)
	var kg := 0.0
	for f in bs:
		kg += (f as MaterialPiece).mass_kg
	var m0 := _mass(ctx)
	ToolUseSystem.hold(ctx, a, (bs[0] as MaterialPiece).id, "one")
	var r := _act(e, a, "fiber_work", 0, {"op": "twist", "diameter_m": 0.006, "parts": [bs[1].id, bs[2].id, bs[3].id]})
	var rope: MaterialPiece = bs[0]
	var solid := PI * 0.25 * 0.006 * 0.006 * float(ctx.tc("fiber").get("packing", 0.5))
	var want := kg / rope.material().density / solid
	_check("M10 Vier Bündel (%.0f g) werden ein Seil von %.1f m (Handrechnung %.1f m), es hält %.0f N; Masse bleibt" % [kg * 1000.0, FiberSystem.length_of(rope), want, float(rope.lithic.get("break_n", 0.0))],
		r["ok"] and absf(rope.mass_kg - kg) < 1e-9 and absf(FiberSystem.length_of(rope) - want) < 0.01 and not ctx.material_pieces.has((bs[1] as MaterialPiece).id) and absf(_mass(ctx) - m0) < 1e-9 and str(rope.lithic["kind"]) == "cord", str(r["message"]))


## Schacht: eine Spalte, depth Zellen tief, am Ende der Bahn. Rückgabe Spalte.
func _shaft(e: Dictionary, dx: int, depth: int) -> Vector2i:
	var ctx: LifeContext = e["ctx"]
	var nav := ctx.nav
	var c: Vector2i = (e["c0"] as Vector2i) + Vector2i(dx, 0)
	for k in depth:
		var v := Vector3i(c.x, nav.ground[c.x + nav.w * c.y] - 1, c.y)
		ctx.world.set_voxel(v, 0)
		nav.on_terrain_changed(v)
	return c


func _rope(e: Dictionary, l: float, n: float) -> MaterialPiece:
	var mp := _piece(e["life"], "plant_fiber", "cord", Vector3(l, 0.008, 0.008), e["p"], "Seil")
	mp.lithic = {"kind": "cord", "quality": 0.6, "twist": 0.7, "break_n": n, "length_m": l, "diameter_m": 0.008}
	return mp


func _sheave(e: Dictionary, d: float = 0.1) -> MaterialPiece:
	var mp := _piece(e["life"], "wood", "rod", Vector3(0.04, d, d), e["p"], "Rolle")
	mp.lithic = {"kind": "worked", "bore_m": 0.02, "holes": 1}
	return mp


## Hebewerk aus Testteilen fertig bauen (Prüfung und Einbau über die wirklichen Regeln, ohne Wege und Zeit). parts: Rolle → Stück überschreibt.
func _lift(e: Dictionary, kind: String, shaft: Vector2i, rim: Vector2i, rope_m: float = 14.4, rope_n: float = 400.0, beam_d: float = 0.05) -> int:
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var st := ms.site_for(shaft, rim)
	if not st["ok"]:
		return 0
	var s := BuildingSystem.create_site(ctx, kind, st["pos"], float(st["heading"]), 0, "test_equipment")
	for i in s.slots.size():
		var mp: MaterialPiece = null
		match BuildingSystem.role_of(ctx, s, i):
			"pfosten_hoch":
				mp = _piece(e["life"], "wood", "rod", Vector3(1.6, 0.05, 0.05), e["p"], "Stab")
			"ausleger":
				mp = _piece(e["life"], "wood", "rod", Vector3(1.4, beam_d, beam_d), e["p"], "Stab")
			"rolle":
				mp = _sheave(e)
			"trommel":
				mp = _piece(e["life"], "wood", "rod", Vector3(0.4, 0.08, 0.08), e["p"], "Stab")
			"kurbel":
				mp = _piece(e["life"], "wood", "rod", Vector3(0.6, 0.03, 0.03), e["p"], "Stab")
			"hubseil":
				mp = _rope(e, rope_m, rope_n)
			"plattform":
				mp = _piece(e["life"], "wood", "block", Vector3(0.42, 0.03, 0.42), e["p"], "Brett")
		var chk := StructureSystem.check_part(ctx, s, mp.id, i)
		if not chk.ok:
			notes.append("Hebewerk: Platz %d (%s): %s" % [i + 1, BuildingSystem.role_of(ctx, s, i), chk.message])
			return 0
		StructureSystem.place(ctx, s, i, mp, 0)
		while BuildingSystem.next_joint(ctx, s) >= 0:
			var b := BuildingSystem.bind(ctx, s, BuildingSystem.next_joint(ctx, s), _string(e, 200.0).id, 0)
			if not b["ok"]:
				notes.append("Hebewerk: " + str(b["message"]))
				return 0
	return s.id


func _m11_lift() -> void:
	var e := _track(24, 7)
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var nav := ctx.nav
	var shaft := _shaft(e, 12, 8)
	var rim := shaft + Vector2i(-1, 0)
	var flat := ms.site_for((e["c0"] as Vector2i) + Vector2i(4, 0), (e["c0"] as Vector2i) + Vector2i(3, 0))
	var st := ms.site_for(shaft, rim)
	_check("M11 Bauplatz: am Schacht ja, auf ebenem Boden nicht (%s)" % str(flat["why"]), st["ok"] and not flat["ok"])
	var s := BuildingSystem.create_site(ctx, "aufzug", st["pos"], float(st["heading"]), 0, "test_equipment")
	var rim_c := nav.world_to_col(StructureSystem.slot_world(s, 0))
	var back_c := nav.world_to_col(StructureSystem.slot_world(s, 1))
	_check("M11 Der vordere Pfosten steht am Rand, der hintere dahinter, die Plattform hängt über dem Schacht", rim_c == rim and back_c == rim + Vector2i(-1, 0) and nav.world_to_col(StructureSystem.slot_world(s, 6)) == shaft)
	var disc := _piece(e["life"], "wood", "rod", Vector3(0.04, 0.1, 0.1), e["p"], "Scheibe")
	var early := StructureSystem.check_part(ctx, s, _sheave(e).id, 3)
	var id := _lift_into(e, s)
	var no_hole := StructureSystem.check_part(ctx, s, disc.id, 3)
	var short := StructureSystem.check_part(ctx, s, _rope(e, 8.0, 400.0).id, 5)
	var weak := StructureSystem.check_part(ctx, s, _rope(e, 14.0, 90.0).id, 5)
	var twig := StructureSystem.check_part(ctx, s, _piece(e["life"], "wood", "block", Vector3(0.2, 0.02, 0.1), e["p"], "Brettchen").id, 6)
	_check("M11 Abgewiesen: Rolle ohne Ausleger (%s); Scheibe ohne Loch (%s); Seil zu kurz (%s); Seil zu schwach (%s); Brett zu klein (%s)" % [early.message, no_hole.message, short.message, weak.message, twig.message],
		not early.ok and not no_hole.ok and not short.ok and not weak.ok and not twig.ok and id)
	StructureSystem.place(ctx, s, 3, _sheave(e), 0)
	StructureSystem.place(ctx, s, 4, _sheave(e), 0)
	StructureSystem.place(ctx, s, 6, _piece(e["life"], "wood", "block", Vector3(0.42, 0.03, 0.42), e["p"], "Brett"), 0)
	var before := ms.lift_spec(s.id)
	var no := nav.find_path(rim, shaft)
	StructureSystem.place(ctx, s, 5, _rope(e, 14.2, 400.0), 0)
	var sp := ms.lift_spec(s.id)
	# Ausleger 5 cm: 2e7 · π · 0,05³ / 32 / 0,32 = 767 N; Seil: (14,2 − 2,1) / 3 = 4,03 m
	var bn := 2.0e7 * PI * pow(0.05, 3.0) / 32.0 / 0.32
	_check("M11 Ohne Seil unfertig und ohne Weg; mit Seil: %s; Ausleger trägt %.0f N (Handrechnung %.0f N), Seil reicht %.2f m tief" % [str(sp["why"]), float(sp["max_n"]), bn, float(sp["reach"])],
		not before["ok"] and not no["ok"] and sp["ok"] and absf(float(sp["max_n"]) - bn) < 0.01 and absf(float(sp["reach"]) - 12.1 / 3.0) < 1e-4 and absf(float(sp["depth"]) - 4.0) < 1e-6, str(sp))
	var yes := nav.find_path(rim, shaft)
	_check("M11 Jetzt führt ein Weg hinunter und hinauf, für Räder nicht; Prüfung ohne Befund", yes["ok"] and nav.find_path(shaft, rim)["ok"] and not nav.find_path(rim, shaft, 0.0, "wagen")["ok"] and (e["life"] as LifeSimulation).audit().is_empty(), "; ".join((e["life"] as LifeSimulation).audit()))


## Pfosten und Ausleger setzen und binden.
func _lift_into(e: Dictionary, s: Structure) -> bool:
	var ctx: LifeContext = e["ctx"]
	for i in 3:
		var mp := _piece(e["life"], "wood", "rod", Vector3(1.6 if i < 2 else 1.4, 0.05, 0.05), e["p"], "Stab")
		if not StructureSystem.check_part(ctx, s, mp.id, i).ok:
			return false
		StructureSystem.place(ctx, s, i, mp, 0)
	for k in 2:
		if not BuildingSystem.bind(ctx, s, k, _string(e, 200.0).id, 0)["ok"]:
			return false
	return true


func _m12_ride() -> void:
	var e := _track(30, 7, -1, "weite_landschaft", 2)
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var nav := ctx.nav
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var shaft := _shaft(e, 12, 8)
	var rim := shaft + Vector2i(-1, 0)
	var sid := _lift(e, "aufzug", shaft, rim)
	var top := nav.ground_y(rim)
	a.position = nav.col_center(rim + Vector2i(-3, 0))
	b.position = nav.col_center(rim + Vector2i(-4, 2))
	var r1 := _walk(e, a, nav.col_center(shaft), 200.0, 0.2)
	_check("M12 Hinunter: das Wesen geht zum Schacht, tritt auf die Plattform und ist nach %.0f s unten (%.2f m tiefer)" % [float(r1["s"]), top - a.position.y], sid != 0 and r1["ok"] and absf(a.position.y - nav.ground_y(shaft)) < 0.05 and nav.world_to_col(a.position) == shaft and int(ms.lifts[sid]["rider"]) == 0, str(r1["message"]))
	var sp := ms.lift_spec(sid)
	var f := ms.ride_forces(sp, a, ms.rider_kg(a))
	var w := (float(sp["deck_kg"]) + a.mass_kg) * 9.81
	var hand := w / (1.0 + 0.9 + 0.81)
	var v := 1.8 * a.mass_kg / (hand * 3.0)
	var e0: float = a.metabolism.totals["action_j"]
	var r2 := _walk(e, a, nav.col_center(rim + Vector2i(-3, 0)), 200.0, 0.2)
	var spent: float = (a.metabolism.totals["action_j"] as float) - e0
	_check("M12 Hinauf mit eigener Kraft: %.0f N Gewicht, %.0f N an der Hand (Handrechnung %.0f N), %.2f m/s, %.0f s; Muskelarbeit %.0f J für %.0f J Hub" % [w, float(f["hand"]), hand, float(f["v"]), float(r2["s"]), spent, w * 4.0],
		r2["ok"] and absf(float(f["hand"]) - hand) < 0.01 and absf(float(f["v"]) - v) < 1e-4 and spent > w * 4.0 and float(r2["s"]) > 4.0 / v and float(r2["s"]) < 4.0 / v + 20.0 and absf(a.position.y - top) < 0.05, str(r2["message"]))
	# zwei wollen hinunter: einer nach dem anderen
	ctx.executor.request(a.id, "move_to", 0, nav.col_center(shaft), {"arrive_radius_m": 0.2, "timeout_s": 300.0})
	ctx.executor.request(b.id, "move_to", 0, nav.col_center(shaft), {"arrive_radius_m": 0.3, "timeout_s": 300.0})
	var both := false
	var t := 0.0
	while t < 200.0 and (ctx.executor.running.has(a.id) or ctx.executor.running.has(b.id)):
		(e["life"] as LifeSimulation).step(DT)
		t += DT
		var ha := a.position.y > nav.ground_y(shaft) + 0.2 and a.position.y < top - 0.2
		var hb := b.position.y > nav.ground_y(shaft) + 0.2 and b.position.y < top - 0.2
		both = both or ha and hb
		if OS.has_environment("MECH_DBG") and int(t * 60.0) % 60 == 0:
			print("t %.1f a %s lift %d Pfad %d/%d %s | b %s lift %d Pfad %d/%d %s | Plattform %s" % [t, str(a.position), a.lift_id, a.path_i, a.path.size(), str(ctx.executor.running.has(a.id)), str(b.position), b.lift_id, b.path_i, b.path.size(), str(ctx.executor.running.has(b.id)), str(ms.lifts[sid])])
	_check("M12 Zwei nacheinander: nie beide zugleich unterwegs, nach %.0f s sind beide unten" % t, not both and absf(a.position.y - nav.ground_y(shaft)) < 0.1 and absf(b.position.y - nav.ground_y(shaft)) < 0.1, "%s | %s" % [str(a.last_result.get("message", "")), str(b.last_result.get("message", ""))])
	_check("M12 Das Seil nutzt sich ab (%.2f %% nach %d Fahrten); Prüfung ohne Befund" % [(ctx.material_pieces[int(sp["rope_id"])] as MaterialPiece).wear * 100.0, int(ms.stats["rides"])], (ctx.material_pieces[int(sp["rope_id"])] as MaterialPiece).wear > 0.0 and int(ms.stats["rides"]) == 4 and (e["life"] as LifeSimulation).audit().is_empty(), "; ".join((e["life"] as LifeSimulation).audit()))


func _m13_break() -> void:
	var e := _track(30, 7)
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var nav := ctx.nav
	var a: Creature = e["a"]
	var shaft := _shaft(e, 12, 8)
	var rim := shaft + Vector2i(-1, 0)
	var sid := _lift(e, "aufzug", shaft, rim)
	a.position = nav.col_center(shaft)
	var sp := ms.lift_spec(sid)
	var rope: MaterialPiece = ctx.material_pieces[int(sp["rope_id"])]
	# ein fast durchgescheuertes Seil: ein vorsichtiges Wesen steigt nicht auf
	var f := ms.ride_forces(sp, a, a.mass_kg)
	rope.wear = 1.0 - 1.02 * float(f["rope"]) / float(rope.lithic["break_n"])
	var ref := _walk(e, a, nav.col_center(rim), 60.0, 0.2)
	_check("M13 Das Seil hält nur noch %.0f N, nötig sind %.0f N: das Wesen steigt nicht auf (%s)" % [float(ms.lift_spec(sid)["rope_n"]), float(f["rope"]), str(ref["message"])], not ref["ok"] and a.position.y < nav.ground_y(shaft) + 0.1)
	rope.wear = 0.0
	ctx.executor.request(a.id, "move_to", 0, nav.col_center(rim), {"arrive_radius_m": 0.2, "timeout_s": 200.0})
	var t := 0.0
	while t < 60.0 and float(ms.lifts[sid]["y"]) < nav.ground_y(shaft) + 3.0:
		(e["life"] as LifeSimulation).step(DT)
		t += DT
	var h := float(ms.lifts[sid]["y"]) - nav.ground_y(shaft)
	var m0 := _mass(ctx)
	var v0 := a.health.damage_of(a.plan.root_id())
	rope.wear = 0.95          # jetzt ist es durch
	(e["life"] as LifeSimulation).step(DT)
	(e["life"] as LifeSimulation).step(DT)
	var dmg := a.health.damage_of(a.plan.root_id()) - v0
	_check("M13 In %.1f m Höhe reißt das Seil: das Wesen liegt unten, Schaden %.2f (Handrechnung %.2f), es lebt" % [h, dmg, (h - 1.0) * 9.81 * 0.004], h >= 3.0 and absf(a.position.y - nav.ground_y(shaft)) < 0.1 and absf(dmg - (h - 1.0) * 9.81 * 0.004) < 0.01 and a.alive and int(ms.stats["falls"]) == 1)
	(e["life"] as LifeSimulation).step(DT2)
	_check("M13 Aufzug beschädigt, zwei Seilstücke liegen da, kein Weg mehr hinauf; Masse bleibt", (ctx.structures[sid] as Structure).status != "fertig" and not ctx.material_pieces.has(rope.id) and not nav.find_path(shaft, rim)["ok"] and absf(_mass(ctx) - m0) < 1e-9 and (e["life"] as LifeSimulation).audit().is_empty(), "; ".join((e["life"] as LifeSimulation).audit()))
	# neues Seil: wieder benutzbar
	StructureSystem.place(ctx, ctx.structures[sid], 5, _rope(e, 14.4, 400.0), 0)
	var up := _walk(e, a, nav.col_center(rim), 100.0, 0.2)
	_check("M13 Neues Seil eingehängt: das Wesen kommt wieder hinauf", up["ok"] and absf(a.position.y - nav.ground_y(rim)) < 0.1, str(up["message"]))


func _m14_winch() -> void:
	var e := _track(30, 7, -1, "weite_landschaft", 2)
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var nav := ctx.nav
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var shaft := _shaft(e, 12, 6)
	var rim := shaft + Vector2i(-1, 0)
	var sid := _lift(e, "winde", shaft, rim, 9.0, 500.0, 0.06)
	var sp := ms.lift_spec(sid)
	_check("M14 Winde: %s; an der Winde führt kein Weg hinunter (allein käme niemand wieder hoch)" % str(sp.get("why", "")), sid != 0 and sp["ok"] and not nav.find_path(rim, shaft)["ok"])
	if sid == 0:
		return
	a.position = nav.col_center(rim)
	b.position = nav.col_center(shaft)
	var st: Array = []
	for i in 3:
		st.append(_stone(e, 0.16, nav.col_center(shaft)))
	var early := _act(e, b, "load_lift", sid, {"object": (st[0] as MaterialPiece).id})
	var dn := _act(e, a, "crank_lift", sid, {"up": false})
	_check("M14 Die Plattform steht oben: unten kann niemand laden (%s); hinuntergelassen in %.0f s" % [str(early["message"]), float(dn["s"])], not early["ok"] and dn["ok"] and absf(float(ms.lifts[sid]["y"]) - nav.ground_y(shaft)) < 0.01)
	for mp in st:
		_act(e, b, "load_lift", sid, {"object": (mp as MaterialPiece).id})
	var much := _act(e, a, "crank_lift", sid, {"up": true}, 900.0)
	_check("M14 Drei Steine sind dem Wesen an der Kurbel zu schwer (%s); einer kommt herunter" % str(much["message"]), not much["ok"] and ms.unload_lift(b, sid, (st[2] as MaterialPiece).id).size() == 1)
	var kg := ms._lift_load_kg(ms.lifts[sid])
	var f := ms.ride_forces(sp, a, kg)
	var w := (float(sp["deck_kg"]) + kg) * 9.81
	var hand := w * (0.04 + 0.004) / (0.3 * 0.75 * 0.9)
	var e0: float = a.metabolism.totals["action_j"]
	var up := _act(e, a, "crank_lift", sid, {"up": true}, 900.0)
	_check("M14 %.0f kg heraufgekurbelt in %.0f s: %.0f N Last, %.0f N an der Kurbel (Handrechnung %.0f N); Muskelarbeit %.0f J für %.0f J Hub" % [kg, float(up["s"]), w, float(f["hand"]), hand, (a.metabolism.totals["action_j"] as float) - e0, w * 3.0],
		up["ok"] and absf(float(f["hand"]) - hand) < 0.01 and absf((st[0] as MaterialPiece).position.y - nav.ground_y(rim)) < 0.3 and (a.metabolism.totals["action_j"] as float) - e0 > w * 3.0, str(up["message"]))
	var off := _act(e, a, "unload_lift", sid)
	_check("M14 Oben abgeladen: die Steine liegen am Rand", off["ok"] and (ms.lifts[sid]["load"] as Array).is_empty() and absf((st[1] as MaterialPiece).position.y - nav.ground_y(rim)) < 0.1 and (e["life"] as LifeSimulation).audit().is_empty(), "; ".join((e["life"] as LifeSimulation).audit()))
	ms.lifts[sid]["load"] = []
	var big := _piece(e["life"], "stone", "block", Vector3(0.42, 0.42, 0.42), a.position, "Fels")
	big.position = a.position
	var no := ms.stow_lift(a, sid, big.id)
	_check("M14 Ein Fels von %.0f kg ist zu schwer (%s)" % [big.mass_kg, str(no["message"])], not no["ok"] and str(no.get("code", "")) == "over_capacity")


func _m15_lift_save() -> void:
	var e := _track(30, 7)
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var nav := ctx.nav
	var a: Creature = e["a"]
	var shaft := _shaft(e, 12, 7)
	var rim := shaft + Vector2i(-1, 0)
	var sid := _lift(e, "aufzug", shaft, rim, 13.0)
	a.position = nav.col_center(shaft)
	ctx.executor.request(a.id, "move_to", 0, nav.col_center(rim + Vector2i(-3, 0)), {"arrive_radius_m": 0.2, "timeout_s": 200.0})
	var t := 0.0
	while t < 90.0 and (int(ms.lifts[sid]["rider"]) != a.id or float(ms.lifts[sid]["y"]) < nav.ground_y(shaft) + 1.5):
		(e["life"] as LifeSimulation).step(DT)
		t += DT
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_aufzug.json"
	var sv: Dictionary = SaveManager.save(e["life"], path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	var ms2: MechanicsSystem = life2.ctx.mechanics
	var a2: Creature = life2.ctx.creatures.get(a.id, null)
	var same: bool = lr.get("ok", false) and ms2.lifts.has(sid) and absf(float(ms2.lifts[sid]["y"]) - float(ms.lifts[sid]["y"])) < 1e-6 and int(ms2.lifts[sid]["rider"]) == a.id and a2 != null and absf(a2.position.y - a.position.y) < 1e-4
	_check("M15 Mitten in der Fahrt gespeichert und geladen: Plattform auf gleicher Höhe, das Wesen steht darauf, der Weg ist wieder da", sv.get("ok", false) and same and life2.ctx.nav.find_path(shaft, rim)["ok"] and life2.audit().is_empty(), "%s | %s | %s | y %.3f/%.3f | %s" % [str(lr.get("message", "")).substr(0, 160), str(ms.lifts.get(sid)), str(ms2.lifts.get(sid)), a.position.y, a2.position.y if a2 != null else 0.0, "; ".join(life2.audit())])
	if same:
		if not life2.ctx.executor.running.has(a2.id):
			life2.ctx.executor.request(a2.id, "move_to", 0, nav.col_center(rim + Vector2i(-3, 0)), {"arrive_radius_m": 0.2, "timeout_s": 200.0})
		t = 0.0
		while life2.ctx.executor.running.has(a2.id) and t < 200.0:
			life2.step(DT)
			t += DT
		_check("M15 Danach fährt es weiter und steht oben", absf(a2.position.y - nav.ground_y(rim)) < 0.05, str(a2.last_result.get("message", "")))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# der Schacht wird tiefer: das Seil reicht nicht mehr
	ctx.executor.cancel(a.id, "test", "Test")
	a.position = _col(e, 2)
	ms.lifts[sid]["rider"] = 0
	_shaft(e, 12, 1)
	for i in 6:
		(e["life"] as LifeSimulation).step(DT2)
	var sp := ms.lift_spec(sid)
	_check("M15 Der Schacht ist eine Zelle tiefer: %s; kein Weg, bis ein längeres Seil hängt (nötig %.1f m)" % [str(sp["why"]), ms.rope_need_m(ctx.structures[sid])], not sp["ok"] and not nav.find_path(rim, shaft)["ok"] and absf(ms.rope_need_m(ctx.structures[sid]) - 14.1) < 1e-4)


# ── Verhalten (AP5) ───────────────────────────────

## Führt die beste eigene Option aus ids aus, bis stop() wahr ist (höchstens n Schritte). Rückgabe: Verlauf.
func _own(e: Dictionary, cr: Creature, ids: Array, n: int, stop: Callable) -> Array:
	var life: LifeSimulation = e["life"]
	var ctx: LifeContext = e["ctx"]
	var seen: Array = []
	for i in n:
		if stop.call():
			break
		ExperimentSystem.perceive_objects(cr, ctx)          # sich umsehen wie im wirklichen Takt der Wahrnehmung
		var opts: Array = MechanicsBehavior.options(cr, ctx, 1.0, false).filter(func(o): return str(o["id"]) in ids)
		if opts.is_empty():
			seen.append("—")
			break
		var x := MechanicsBehavior.execute(cr, opts[0], ctx)
		seen.append("%s:%s" % [str(opts[0]["id"]), str(x["reason"]).left(48)])
		var t1 := ctx.now()
		while ctx.executor.running.has(cr.id) and ctx.now() - t1 < 900.0:
			life.step(DT if cr.pull_id != 0 or cr.lift_id != 0 else DT2)          # Ziehen und Fahren fein, alles andere grob
			_feed(cr)
		if not x["ok"]:
			life.step(DT)
	return seen


func _knows(e: Dictionary, cr: Creature, list: Array) -> void:
	for mp in list:
		ProceduralKnowledge.see_object(e["ctx"], cr, (mp as MaterialPiece).id, 0.5)


func _hand_axe(e: Dictionary, at: Vector3) -> MaterialPiece:
	var axe := _piece(e["life"], "flint", "block", Vector3(0.12, 0.04, 0.08), at, "Faustkeil")
	axe.lithic = {"kind": "core_tool", "edges": [{"name": "links", "len_m": 0.1, "angle_deg": 50.0, "retouch": 6, "faces": ["A", "B"]}], "tip_deg": 45.0}
	return axe


func _m16_own_cart() -> void:
	var e := _track(24, 7)
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var a: Creature = e["a"]
	a.personality.values["neugier"] = 0.5
	a.personality.values["beharrlichkeit"] = 0.8
	var at := _col(e, 3)
	var log := _piece(e["life"], "wood", "rod", Vector3(1.1, 0.17, 0.17), at, "Stamm")
	var parts: Array = [log]
	for i in 2:
		parts.append(_piece(e["life"], "wood", "rod", Vector3(1.3, 0.032, 0.032), at + Vector3(0.4, 0, 0.2 * float(i)), "Stab"))
	parts.append(_piece(e["life"], "wood", "rod", Vector3(0.6, 0.036, 0.036), at + Vector3(0.2, 0, 0.3), "Stab"))
	for i in 4:
		parts.append(_hand_axe(e, at + Vector3(-0.3, 0, 0.15 * float(i))))
	_knows(e, a, parts)
	var has := func() -> bool: return MechanicsBehavior.options(a, ctx, 1.0, false).any(func(o): return str(o["id"]) == "make_cart")
	var no_cord: bool = has.call()
	var cd := _string(e)
	cd.position = at + Vector3(0, 0, -0.3)
	_knows(e, a, [cd])
	var green: bool = has.call()          # hat noch nie etwas Schweres bewegt
	a.tech["practice"] = {"ziehen": 4, "tragen": 3}
	var ready: bool = has.call()
	_check("M16 Kein Einfall ohne Schnur und ohne Erfahrung mit schweren Lasten; nach sieben Lasten ja", not no_cord and not green and ready)
	var m0 := _mass(ctx)
	var t0 := ctx.now()
	var seen := _own(e, a, ["make_cart"], 60, func(): return not ms.carts.is_empty())
	var sp: Dictionary = ms.spec(ms.carts.keys()[0]) if not ms.carts.is_empty() else {}
	_check("M16 Von sich aus: ein Stamm von 17 cm, drei Stäbe und Schnur werden in %.0f Minuten ein Karren, der %.0f kg trägt; Masse bleibt" % [(ctx.now() - t0) / 60.0, float(sp.get("cap_kg", 0.0))],
		ms.carts.size() == 1 and int(ms.carts[ms.carts.keys()[0]]["by"]) == a.id and float(sp.get("cap_kg", 0.0)) > 40.0 and absf(_mass(ctx) - m0) < 1e-6 and (e["life"] as LifeSimulation).audit().is_empty(), "%s | %s" % [str(seen).left(700), "; ".join((e["life"] as LifeSimulation).audit())])
	_check("M16 Einer reicht: solange der Karren in der Nähe steht, baut es keinen zweiten", not has.call())
	_check("M16 Chronik: Scheibe, Rad und Wagen stehen als eigene Leistung darin", ctx.chronicle.entries.any(func(x): return str(x["invention"]) == "Wagen mit Scheibenrädern"), str(ctx.chronicle.entries.map(func(x): return x["invention"])))


## Lager am Anfang der Bahn, Karren daneben, Steine weiter hinten; das Wesen kennt alles.
func _haul_setup(e: Dictionary, dx: int, n: int = 5) -> Dictionary:
	var ctx: LifeContext = e["ctx"]
	var a: Creature = e["a"]
	a.personality.values["beharrlichkeit"] = 0.9
	a.personality.values["hilfsbereitschaft"] = 0.9
	var st := StorageSystem.create(ctx, _col(e, 2), Vector2(1.4, 1.4), "Lager", "test_equipment", 0)
	var cid := _cart(e, 0.28, 0.034, _col(e, 5))
	var stones: Array = []
	for i in n:
		stones.append(_stone(e, 0.11, _col(e, dx) + Vector3(0.35 * float(i % 3), 0, 0.4 * float(i / 3))))
	_knows(e, a, stones)
	return {"storage": st, "cart": cid, "stones": stones, "kg": float(n) * (stones[0] as MaterialPiece).mass_kg}


func _m17_own_haul() -> void:
	var e := _track(40, 7)
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var a: Creature = e["a"]
	var h := _haul_setup(e, 28)
	var st: StoragePlace = h["storage"]
	var m0 := _mass(ctx)
	var t0 := ctx.now()
	var seen := _own(e, a, ["haul_cart"], 80, func(): return a.tech.has("haul_day"))
	var got: Array = (h["stones"] as Array).filter(func(q): return q.storage_id == st.id)
	var dt := ctx.now() - t0
	var singly := ceilf(float(h["kg"]) / ToolUseSystem.carry_limit_kg(a, ctx)) * 2.0 * 12.0
	_check("M17 Von sich aus: %d von %d Steinen (%.0f kg) kommen in %.0f s mit dem Karren ins Lager; der Karren steht leer und frei" % [got.size(), (h["stones"] as Array).size(), float(h["kg"]), dt],
		got.size() >= 4 and (ms.carts[h["cart"]]["load"] as Array).is_empty() and a.pull_id == 0 and not a.tech.has("haul"), str(seen).left(900))
	notes.append("M17: einzeln getragen wären es rund %.0f m Weg, mit dem Karren %.0f m" % [singly, float(ms.carts[h["cart"]]["m"])])
	_check("M17 Masse bleibt, Prüfung ohne Befund; heute fährt es nicht noch einmal", absf(_mass(ctx) - m0) < 1e-6 and (e["life"] as LifeSimulation).audit().is_empty() and MechanicsBehavior.haul_plan(a, ctx).is_empty(), "; ".join((e["life"] as LifeSimulation).audit()))
	# nichts Lohnendes: zwei leichte Steine sind keine Fuhre
	var e2 := _track(40, 7)
	_haul_setup(e2, 28, 2)
	_check("M17 Zwei Steine (7 kg) sind keine Fuhre wert", MechanicsBehavior.haul_plan(e2["a"], e2["ctx"]).is_empty())


func _m18_own_ramp() -> void:
	var e := _track(40, 7, 16)
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var a: Creature = e["a"]
	var h := _haul_setup(e, 28)
	var rods: Array = []
	for i in 2:
		rods.append(_piece(e["life"], "wood", "rod", Vector3(1.4, 0.05, 0.05), _col(e, 12) + Vector3(0, 0, 0.3 * float(i)), "Stab"))
	_knows(e, a, rods)
	var seen := _own(e, a, ["haul_cart"], 120, func(): return a.tech.has("haul_day"))
	var got: Array = (h["stones"] as Array).filter(func(q): return q.storage_id == (h["storage"] as StoragePlace).id)
	_check("M18 Eine Stufe hält den Karren auf: das Wesen legt zwei Stäbe als Rampe an (%d Rampe) und bringt %d Steine darüber ins Lager" % [ms.ramps.size(), got.size()],
		ms.ramps.size() == 1 and got.size() >= 3 and a.pull_id == 0 and (e["life"] as LifeSimulation).audit().is_empty(), "%s | %s" % [str(seen).left(1200), "; ".join((e["life"] as LifeSimulation).audit())])
	# ohne Stäbe gibt es auf
	var e2 := _track(40, 7, 16)
	var a2: Creature = e2["a"]
	_haul_setup(e2, 28)
	var s2 := _own(e2, a2, ["haul_cart"], 40, func(): return a2.tech.has("haul_day"))
	_check("M18 Ohne Stäbe lässt es den Karren stehen und gibt die Fuhre auf", a2.tech.has("haul_day") and a2.pull_id == 0 and (e2["ms"] as MechanicsSystem).ramps.is_empty(), str(s2).left(500))


func _m19_wish_lift() -> void:
	var e := _track(26, 9)
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var nav := ctx.nav
	var a: Creature = e["a"]
	a.personality.values["neugier"] = 0.8
	a.personality.values["beharrlichkeit"] = 0.8
	var shaft := _shaft(e, 12, 6)
	a.position = _col(e, 9)
	var wish := func() -> bool: return MechanicsBehavior.options(a, ctx, 1.0, false).any(func(o): return str(o["id"]) == "propose_lift")
	var w1 := _walk(e, a, nav.col_center(shaft))
	var once: bool = wish.call()
	_walk(e, a, nav.col_center(shaft))
	var twice: bool = wish.call()
	_check("M19 Kein Weg in den Schacht (%s): einmal ist kein Wunsch, nach dem zweiten Mal denkt es an einen Aufzug" % str(w1["code"]), not w1["ok"] and not once and twice and int(a.tech["beyond"]["n"]) == 2, str(a.tech.get("beyond", {})))
	var s1 := _own(e, a, ["propose_lift"], 6, func(): return not ctx.projects.projects.is_empty())
	var pj: Dictionary = ctx.projects.projects[ctx.projects.projects.keys()[0]] if not ctx.projects.projects.is_empty() else {}
	var s: Structure = ctx.projects.structure_of(pj) if not pj.is_empty() else null
	_check("M19 Es schlägt einen Seilaufzug genau an dieser Kante vor", s != null and s.blueprint == "aufzug" and nav.world_to_col(s.position) == shaft and ms.site_for(shaft, nav.world_to_col(StructureSystem.slot_world(s, 0)))["ok"] and not wish.call(), str(s1).left(400))
	if s == null:
		return
	# Rolle, Seil und Plattform fehlen: es macht sie selbst
	var at := _col(e, 9) + Vector3(0, 0, 0.6)
	var stuff: Array = [_piece(e["life"], "wood", "rod", Vector3(0.9, 0.09, 0.09), at, "Ast")]
	for i in 4:
		stuff.append(_hand_axe(e, at + Vector3(-0.3, 0, 0.12 * float(i))))
	var fkg := 0.0
	for i in 12:
		var f := _piece(e["life"], "plant_fiber", "bundle", Vector3(0.4, 0.014, 0.014), at + Vector3(0.12 * float(i % 4), 0, 0.12 * float(i / 4)), "Fasern")
		f.lithic = {"kind": "fiber", "quality": 0.6, "length_m": 0.4}
		fkg += f.mass_kg
		stuff.append(f)
	_knows(e, a, stuff)
	var need := ms.rope_need_m(s)
	var done := func() -> bool: return MechanicsBehavior.lift_part(a, ctx, MetalBehavior.near_pieces(a, ctx, 9.0)).is_empty()
	var s2 := _own(e, a, ["lift_part"], 80, done)
	var sheaves := 0
	var rope := 0.0
	var deck := 0.0
	for oid in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[oid]
		if mp.origin == "test_equipment" and str(mp.lithic.get("kind", "")) != "cord" and not ms.is_sheave(mp) and mp.shape != "mat":
			continue
		if ms.is_sheave(mp):
			sheaves += 1
		if str(mp.lithic.get("kind", "")) == "cord" and mp.structure_id == 0:
			rope = maxf(rope, FiberSystem.length_of(mp))
		if mp.shape == "mat" and mp.material_id == "plant_fiber":
			deck = maxf(deck, MechanicsSystem.deck_m2(mp))
	_check("M19 Es macht die fehlenden Teile selbst: %d Seilrollen, ein Seil von %.1f m (nötig %.1f m), eine Matte von %.2f m² (aus %.2f kg Fasern)" % [sheaves, rope, need, deck, fkg],
		sheaves >= 2 and rope >= need and deck >= 0.12 and (e["life"] as LifeSimulation).audit().is_empty(), "%s | %s" % [str(s2).left(1200), "; ".join((e["life"] as LifeSimulation).audit())])

	# gar keine Fasern da: Halm für Halm von den Pflanzen ringsum, alles in ein Bündel in der Hand
	var e2 := _track(12, 5, -1, "weite_landschaft")
	var c2: LifeContext = e2["ctx"]
	var b: Creature = e2["a"]
	var pl := FiberSystem.nearest_plant(c2, b.position, 60.0, 0.005)
	if pl != null:
		b.position = c2.nav.col_center(c2.nav.world_to_col(pl.position))
	var m1 := _mass(c2)
	var steps := 0
	var plants := {}
	for i in 40:
		ExperimentSystem.perceive_objects(b, c2)
		var st := MechanicsBehavior._bundles(b, c2, MetalBehavior.near_pieces(b, c2, 9.0), 0.03, {"do": "twist", "d_m": 0.006})
		if st.is_empty() or str(st["do"]) == "twist":
			break
		plants[int(st["plant"])] = true
		MechanicsBehavior._part(b, st, c2)
		while c2.executor.running.has(b.id):
			(e2["life"] as LifeSimulation).step(DT2)
			_feed(b)
		steps += 1
	var held: MaterialPiece = c2.material_pieces.get(b.held_object_id, null)
	var bn := 0
	for oid in c2.material_pieces:
		var q: MaterialPiece = c2.material_pieces[oid]
		bn += 1 if q.material_id == "plant_fiber" and q.shape == "bundle" else 0
	_check("M19 Ohne Fasern: von %d Pflanzen kommen %.0f g zusammen, alles in einem Bündel in der Hand" % [plants.size(), (held.mass_kg if held != null else 0.0) * 1000.0], held != null and held.mass_kg >= 0.03 - 1e-6 and plants.size() >= 3 and bn == 1 and absf(_mass(c2) - m1 - held.mass_kg) < 1e-6, "%d Schritte, %d Bündel" % [steps, bn])

	# eine fertige Matte liegt 24 m entfernt: hinbringen statt eine zweite zu flechten
	var e3 := _track(60, 7)
	var c3: LifeContext = e3["ctx"]
	c3.exploration = null          # Testaufbau: das Wesen wird versetzt; ohne Karte im Kopf gälte die Baustelle als unbekanntes Gebiet
	var d: Creature = e3["a"]
	d.personality.values["beharrlichkeit"] = 0.9
	var sh3 := _shaft(e3, 8, 6)
	var st3: Dictionary = (e3["ms"] as MechanicsSystem).site_for(sh3, sh3 + Vector2i(1, 0))
	var pr3: Dictionary = c3.projects.propose(d, "aufzug", st3["pos"], float(st3["heading"]))
	var s3: Structure = c3.structures[int(pr3["structure"])]
	_lift_into(e3, s3)
	for i in [3, 4]:
		StructureSystem.place(c3, s3, i, _sheave(e3), 0)
	StructureSystem.place(c3, s3, 5, _rope(e3, 12.0, 400.0), 0)
	var mat := _piece(e3["life"], "plant_fiber", "mat", Vector3(0.5, 0.4, 0.008), _col(e3, 57), "Matte")
	mat.lithic = {"kind": "mat", "area_m2": 0.2}
	d.position = _col(e3, 54)
	var far0 := c3.distance_xz(mat.position, s3.position)
	var s4 := _own(e3, d, ["lift_part"], 12, func(): return c3.distance_xz(mat.position, s3.position) < 19.5)
	_check("M19 Eine fertige Matte in %.0f m Entfernung holt es zur Baustelle, statt eine zweite zu flechten" % far0, far0 > 20.0 and d.held_object_id == mat.id and c3.distance_xz(mat.position, s3.position) < 20.0, "%s | %s | %.1f m" % [str(s4).left(300), str(d.last_result).left(200), c3.distance_xz(mat.position, s3.position)])


func _m20_reopen() -> void:
	var e := _track(40, 7)
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var nav := ctx.nav
	var a: Creature = e["a"]
	var shaft := _shaft(e, 14, 6)
	var rim := shaft + Vector2i(-1, 0)
	var sid := _lift(e, "aufzug", shaft, rim, 12.0)
	var s: Structure = ctx.structures[sid]
	var pr: Dictionary = ctx.projects.propose(a, "aufzug", _col(e, 30), 0.0)
	var pj: Dictionary = ctx.projects.projects[int(pr["project"])] if pr.has("project") else ctx.projects.projects[ctx.projects.projects.keys()[-1]]
	pj["site"] = sid
	s.project_id = int(pj["id"])
	for i in 3:
		ctx.projects.tick()
	var st0 := str(pj["status"])
	ms.lifts[sid]["y"] = nav.ground_y(rim)
	ms.break_lift(sid, ms.lift_spec(sid), null, "Test", true)
	ctx.projects.tick()
	var tasks: Array = ctx.projects.open_tasks(pj).map(func(t): return str(t.get("role", t["kind"])))
	_check("M20 Das Seil reißt: das Projekt war %s und ist wieder %s; offen: %s" % [st0, str(pj["status"]), str(tasks)], st0 == "fertig" and str(pj["status"]) == "aktiv" and "hubseil" in tasks)
	# mitten in einer Fuhre speichern
	var e2 := _track(40, 7)
	var c2: LifeContext = e2["ctx"]
	var a2: Creature = e2["a"]
	var h := _haul_setup(e2, 28)
	var ms2: MechanicsSystem = e2["ms"]
	_own(e2, a2, ["haul_cart"], 60, func(): return a2.tech.has("haul") and str(a2.tech["haul"]["stage"]) == "zurück" and a2.pull_id != 0)
	var load_n: int = (ms2.carts[h["cart"]]["load"] as Array).size()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_fuhre.json"
	var sv: Dictionary = SaveManager.save(e2["life"], path)
	var life3 := _env()
	var lr := SaveManager.load_into(life3, path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var a3: Creature = life3.ctx.creatures.get(a2.id, null)
	var same: bool = sv.get("ok", false) and lr.get("ok", false) and a3 != null and a3.tech.get("haul", {}) == a2.tech.get("haul", {}) and a3.pull_id == a2.pull_id
	_check("M20 Mitten in der Fuhre gespeichert (%d Steine geladen) und geladen: gleicher Stand, alle Nummern ganze Zahlen" % load_n, same and load_n >= 3 and typeof(a3.tech["haul"]["cart"]) == TYPE_INT, "%s | %s | %s" % [str(lr.get("message", "")).left(160), str(a2.tech.get("haul", {})), str(a3.tech.get("haul", {}) if a3 != null else {})])
	if same:
		a3.behavior_enabled = false
		var e3 := {"life": life3, "ctx": life3.ctx, "ms": life3.ctx.mechanics}
		_own(e3, a3, ["haul_cart"], 40, func(): return a3.tech.has("haul_day"))
		var n3 := 0
		for q in h["stones"]:
			n3 += 1 if (life3.ctx.material_pieces[(q as MaterialPiece).id] as MaterialPiece).storage_id != 0 else 0
		_check("M20 Nach dem Laden bringt es die Fuhre zu Ende (%d Steine im Lager)" % n3, n3 >= 3)


func _m21_mind() -> void:
	var e := _track(40, 7)
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var a: Creature = e["a"]
	var h := _haul_setup(e, 28)
	var ids: Array = DecisionSystem.evaluate(a, ctx).map(func(o): return str(o["id"]))
	_check("M21 Der eine Entscheider kennt die Fuhre als Möglichkeit neben allen anderen (%d Möglichkeiten)" % ids.size(), "haul_cart" in ids, str(ids))
	a.position = ms.pos3(ms.carts[h["cart"]]) + Vector3(-0.8, 0, 0)
	var hr := ms.hitch(a, int(h["cart"]))
	var was := a.pull_id
	DecisionSystem._execute(a, {"id": "rest", "goal": "rest", "u": 1.0, "parts": {}}, ctx)
	_check("M21 Entscheidet es sich für etwas anderes, stellt es den Karren ab", was == int(h["cart"]) and a.pull_id == 0 and (ms.carts[h["cart"]]["team"] as Array).is_empty(), str(hr))
	var life := _game("lichtung")
	var lc := life.ctx
	var la: Creature = lc.creatures[int(_ids(life)[0])]
	_check("M21 „Lichtung“: keine Mechanik, kein Eintrag, keine Möglichkeit", lc.mechanics == null or MechanicsBehavior.options(la, lc, 1.0, false).is_empty() and lc.mechanics.carts.is_empty())


func _m22_gift() -> void:
	var e := _track(40, 9)
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var nav := ctx.nav
	var a: Creature = e["a"]
	var n0: int = ctx.chronicle.entries.size()
	var r := ctx.interventions.execute({"kind": "gift_cart", "position": _col(e, 6)})
	var cid := int(r.get("record", {}).get("result", {}).get("cart", 0))
	var again := ctx.interventions.execute({"kind": "gift_cart", "position": _col(e, 6) + Vector3(0.3, 0, 0)})
	_check("M22 Karren hingestellt: trägt %.0f kg, zieht sich leer mit %.0f N; kein zweiter an derselben Stelle" % [float(ms.spec(cid).get("cap_kg", 0.0)), ms.force_n(cid)], r["ok"] and ms.carts.has(cid) and not again["ok"] and ms.force_n(cid) < HeavyWork.pull_n(ctx, a), "%s | %s" % [str(r.get("message", "")).left(300), str(again.get("message", "")).left(200)])
	var flat := ctx.interventions.execute({"kind": "gift_lift", "position": Vector3(-20, 0, -20)})
	var shaft := _shaft(e, 20, 6)
	var l := ctx.interventions.execute({"kind": "gift_lift", "position": _col(e, 17)})
	var sid := int(l.get("record", {}).get("result", {}).get("structure", 0))
	_check("M22 Fahrstuhl hingestellt an der nächsten Kante: %s; außerhalb der Karte abgewiesen" % str(l.get("message", "")).left(160), l["ok"] and ms.lifts.has(sid) and nav.world_to_col((ctx.structures[sid] as Structure).position) == shaft and not flat["ok"], str(flat.get("message", "")).left(160))
	a.position = _col(e, 15)
	var w := _walk(e, a, nav.col_center(shaft), 200.0)
	var up := _walk(e, a, _col(e, 15), 300.0)
	_check("M22 Ein Wesen fährt damit hinunter und wieder hinauf; die Chronik kennt keine Erfindung, die Prüfung keinen Befund", w["ok"] and up["ok"] and ctx.chronicle.entries.size() == n0 and (e["life"] as LifeSimulation).audit().is_empty(), "%s | %s | %s" % [str(w["message"]), str(up["message"]), "; ".join((e["life"] as LifeSimulation).audit())])
