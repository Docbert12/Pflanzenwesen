class_name TestTunnels
extends TestCeramics
## Abnahmetests Alpha 1.15 – mehrstöckige Wegsuche und Bergbau (Plan docs/plan_alpha_1_15.md V20, Aufgaben N1–N9).
##   N1 Ohne Gänge: keine Etagen, Wegsuche mit Höhe = Oberflächensuche
##   N2 Gang durch einen Wall: ein Wesen geht hindurch, seine Höhe folgt dem Boden des Gangs
##   N3 Körpergröße: großer Körper passt nicht durch den niedrigen Gang, ein kleiner kriecht durch
##   N4 Ziel im Gang: hinein und wieder hinaus; von der Oberfläche darüber kann man nicht hinuntergreifen
##   N5 Änderungen: Decke geöffnet → Graben; Gang verschüttet → Weg blockiert, Neuplanung
##   N6 Speichern/Laden im Gang
##   N7 Stollen planen und graben: Schritte, Stützen in weichem Boden, echte Handlungen
##   N8 Weite Strecke: aus dem Gang ins Freie und weiter (hierarchische Suche)
##   N9 Arbeitskette unter Tage: Stützen holen und setzen, danach das Werkzeug wieder nehmen
##   N10 Verschüttet: ein eingeschlossenes Wesen im Gang gräbt sich von selbst ins Freie
##   N11 Erz abbauen aus eigenem Bedarf: sieht Erz, nimmt den Pickel, folgt der Ader in den Berg

func run_all(p_only: String = "") -> Array:
	only = p_only
	results.clear()
	notes.clear()
	db = DefinitionDB.new()
	db.load_all()
	sc = MindScenarios.new(db)
	for f in [_n01_none, _n02_through, _n03_size, _n04_inside, _n05_changes, _n06_save, _n07_dig, _n08_far, _n09_props, _n10_buried, _n11_mining]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		var t0 := Time.get_ticks_msec()
		f.call()
		print("  Tunnel-Test: %s (%.1f s)" % [str(f.get_method()), float(Time.get_ticks_msec() - t0) / 1000.0])
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Bergbau] " + name, "ok": ok, "detail": detail})


# ── Hilfen ─────────────────────────────────────

## Ebene Fläche suchen, quer über die ganze Karte einen Wall (thick Spalten, high Blöcke) aus Stein bauen und einen Gang von clear
## Blöcken lichter Höhe hindurch. Rückgabe {life, ctx, h (Standhöhe), x (Spalte des Gangs), z0, z1 (erste/letzte Wallspalte), a (Wesen)}
func _wall(thick: int = 6, high: int = 5, clear: int = 2) -> Dictionary:
	var life := _game()
	var ctx := life.ctx
	var ta := ctx.terrain
	var stone: int = ctx.world.palette.id_of("stone")
	# trockener Streifen ohne Lebensbaum: 13 Spalten breit (Platz für einen zweiten Gang daneben), davor und dahinter je 4 Spalten
	var nav := ctx.nav
	var h := 0
	var gx := 0
	var z0 := 0
	for zz in range(6, nav.d - thick - 8):
		for xx in range(6, nav.w - 14):
			var ok := true
			var g0 := nav.ground[xx + nav.w * zz]
			for z in range(zz - 4, zz + thick + 4):
				for x in range(xx - 3, xx + 9):
					var i := x + nav.w * z
					if nav.blocked[i] == 1 or nav.world.water.depth_m(i) > 0.0 or absi(nav.ground[i] - g0) > 2:
						ok = false
						break
				if not ok:
					break
			if ok:
				h = g0
				gx = xx
				z0 = zz
				break
		if h > 0:
			break
	for z in range(z0, z0 + thick):
		for x in ctx.nav.w:
			var sy := ta.surface_height(x, z)
			for y in range(sy, maxi(sy, h) + high):
				ta.set_material(Vector3i(x, y, z), stone, "test")
	for z in range(z0, z0 + thick):
		for y in range(h, h + clear):
			ta.set_material(Vector3i(gx, y, z), 0, "test")
	# Anschluss vor und hinter dem Gang eben machen
	for z in [z0 - 3, z0 - 2, z0 - 1, z0 + thick, z0 + thick + 1, z0 + thick + 2]:
		for x in range(gx - 3, gx + 9):
			var t := ta.surface_height(x, z)
			for y in range(h, t):
				ta.set_material(Vector3i(x, y, z), 0, "test")
			for y2 in range(t, h):
				ta.set_material(Vector3i(x, y2, z), stone, "test")
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	a.position = _at(ctx, Vector2i(gx, z0 - 2), h)
	_feed(a)
	ctx.rebuild_spatial_hash()
	return {"life": life, "ctx": ctx, "h": h, "x": gx, "z0": z0, "z1": z0 + thick - 1, "a": a}


## Satt machen, ohne die Energiebilanz des Wesens zu verletzen (Anfangsbestand zieht mit).
func _feed(cr: Creature) -> void:
	var d := cr.metabolism.energy_capacity_j - cr.metabolism.energy_j
	cr.metabolism.energy_j += d
	cr.metabolism.start_energy_j += d


## Dazu der Nährstoffspeicher: ein sattes Wesen hat freie Zeit für eigene Arbeit.
func _sated(cr: Creature) -> void:
	_feed(cr)
	var n := cr.metabolism.nutrient_capacity_g - cr.metabolism.nutrients_g
	cr.metabolism.nutrients_g += n
	cr.metabolism.start_nutrients_g += n


func _busy(ctx: LifeContext, actor: int) -> bool:
	return ctx.executor.running.has(actor)


func _at(ctx: LifeContext, c: Vector2i, g: int) -> Vector3:
	return Vector3((c.x + 0.5) * ctx.nav.cell, float(g) * ctx.nav.cell, (c.y + 0.5) * ctx.nav.cell)


## Gehen als Handlung bis zum Ende. {"ok", "message", "min_y", "max_y"}
func _go(life: LifeSimulation, cr: Creature, pos: Vector3, secs: float = 40.0) -> Dictionary:
	var rq := life.ctx.executor.request(cr.id, "move_to", 0, pos)
	if not (rq["result"] as ActionResult).ok:
		return {"ok": false, "message": (rq["result"] as ActionResult).message, "min_y": 0.0, "max_y": 0.0}
	var lo := INF
	var hi := -INF
	for i in int(secs / 0.05):
		life.step(0.05)
		lo = minf(lo, cr.position.y)
		hi = maxf(hi, cr.position.y)
		if not _busy(life.ctx, cr.id):
			break
	return {"ok": life.ctx.distance_xz(cr.position, pos) < 0.35, "message": _last(life.ctx, cr.id), "min_y": lo, "max_y": hi}


# ── N1 ─────────────────────────────────────────

func _n01_none() -> void:
	var life := _game("lichtung_jahreslauf")
	var nav := life.ctx.nav
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var same := 0
	var n := 0
	for i in 60:
		var a := Vector2i(rng.randi_range(2, nav.w - 3), rng.randi_range(2, nav.d - 3))
		var b := Vector2i(rng.randi_range(2, nav.w - 3), rng.randi_range(2, nav.d - 3))
		if not nav.is_walkable(a):
			continue
		n += 1
		var p1 := nav.find_path(a, b, 0.5)
		var p2 := nav.find_path_at(nav.col_center(a), nav.col_center(b), 0.5, 2)
		if p1["ok"] == p2["ok"] and str(p1["path"]) == str(p2["path"]) and not p2.has("floors"):
			same += 1
	_check("N1 Ohne Gänge keine Etagen (%d), Wegsuche mit Höhe = Oberflächensuche (%d von %d gleich)" % [nav.decks.floors.size(), same, n], nav.decks.is_empty() and same == n and n > 30)


# ── N2 ─────────────────────────────────────────

func _n02_through() -> void:
	var s := _wall()
	var ctx: LifeContext = s["ctx"]
	var nav := ctx.nav
	var a: Creature = s["a"]
	var goal := _at(ctx, Vector2i(int(s["x"]), int(s["z1"]) + 2), int(s["h"]))
	var top := nav.find_path(nav.world_to_col(a.position), nav.world_to_col(goal))
	_check("N2 Ein Wall quer über die Karte: über die Oberfläche kein Weg (%s), sechs Spalten mit Etage (%d)" % [str(top["code"]), nav.decks.floors.size()], not top["ok"] and nav.decks.floors.size() == 6)
	var r := _go(s["life"], a, goal)
	_check("N2 Das Wesen geht durch den Gang und bleibt auf seinem Boden (Höhe %.2f–%.2f m, Boden %.2f m)" % [float(r["min_y"]), float(r["max_y"]), float(int(s["h"])) * nav.cell],
		r["ok"] and absf(float(r["max_y"]) - float(int(s["h"])) * nav.cell) < 0.05 and absf(float(r["min_y"]) - float(int(s["h"])) * nav.cell) < 0.05, str(r["message"]))


# ── N3 ─────────────────────────────────────────

func _n03_size() -> void:
	var s := _wall(4, 5, 2)
	var ctx: LifeContext = s["ctx"]
	var nav := ctx.nav
	var a: Creature = s["a"]
	var goal := _at(ctx, Vector2i(int(s["x"]), int(s["z1"]) + 2), int(s["h"]))
	var h0 := a.body_height_m()
	a.plan.genes["height_m"] = 1.25
	var big := nav.find_path_at(a.position, goal, 0.0, a.body_cells(nav.cell))
	var nb := a.body_cells(nav.cell)
	a.plan.genes["height_m"] = h0
	var mid := nav.find_path_at(a.position, goal, 0.0, a.body_cells(nav.cell))
	var nm := a.body_cells(nav.cell)
	# Gang auf eine Zelle verengen: nur ein kleiner Körper kriecht durch
	ctx.terrain.set_material(Vector3i(int(s["x"]), int(s["h"]) + 1, int(s["z0"]) + 1), ctx.world.palette.id_of("stone"), "test")
	var mid2 := nav.find_path_at(a.position, goal, 0.0, nm)
	var small := nav.find_path_at(a.position, goal, 0.0, 1)
	_check("N3 Gang 2 Blöcke hoch: ein Körper von 1,25 m (%d Blöcke) passt nicht (%s), einer von %.2f m (%d) schon" % [nb, str(big["code"]), h0, nm], nb == 3 and not big["ok"] and mid["ok"])
	_check("N3 Engstelle von einem Block: nur noch ein Körper von einem Block Höhe kommt durch", not mid2["ok"] and small["ok"], "%s / %s" % [str(mid2["code"]), str(small["code"])])


# ── N4 ─────────────────────────────────────────

func _n04_inside() -> void:
	var s := _wall()
	var life: LifeSimulation = s["life"]
	var ctx: LifeContext = s["ctx"]
	var nav := ctx.nav
	var a: Creature = s["a"]
	var mid := _at(ctx, Vector2i(int(s["x"]), int(s["z0"]) + 3), int(s["h"]))
	var it := _piece(life, "stone", "lump", Vector3(0.08, 0.08, 0.08), mid, "Stein im Gang")
	var r := _go(life, a, mid + Vector3(0, 0, -0.4))
	var pr := TechActionUtil.check_reach(ctx, a, it.id)
	_check("N4 Ziel im Gang erreicht, der Stein dort ist in Reichweite", r["ok"] and nav.under_roof(nav.world_to_col(a.position), a.position.y) and pr.ok, "%s; %s" % [str(r["message"]), pr.message])
	var b: Creature = ctx.creatures[int(_ids(life)[1])]
	b.position = _at(ctx, Vector2i(int(s["x"]), int(s["z0"]) + 3), int(s["h"]) + 5)
	var pr2 := TechActionUtil.check_reach(ctx, b, it.id)
	_check("N4 Vom Wall darüber lässt sich nicht hinuntergreifen: %s" % pr2.message, not pr2.ok and absf(nav.stand_y(nav.world_to_col(b.position), b.position.y) - b.position.y) < 1e-6)
	var back := _go(life, a, _at(ctx, Vector2i(int(s["x"]) + 1, int(s["z0"]) - 3), int(s["h"])))
	_check("N4 Wieder hinaus ins Freie", back["ok"] and not nav.under_roof(nav.world_to_col(a.position), a.position.y), str(back["message"]))


# ── N5 ─────────────────────────────────────────

func _n05_changes() -> void:
	var s := _wall()
	var life: LifeSimulation = s["life"]
	var ctx: LifeContext = s["ctx"]
	var nav := ctx.nav
	var a: Creature = s["a"]
	var gx := int(s["x"])
	var h := int(s["h"])
	var goal := _at(ctx, Vector2i(gx, int(s["z1"]) + 2), h)
	# während des Gehens verschütten
	ctx.executor.request(a.id, "move_to", 0, goal)
	for i in 400:   # bis es im Gang ist, zwei Spalten vor dem Ende
		life.step(0.05)
		if a.position.z > float(int(s["z1"]) - 2) * nav.cell:
			break
	for y in [h, h + 1]:
		ctx.terrain.set_material(Vector3i(gx, y, int(s["z1"])), ctx.world.palette.id_of("stone"), "test")
	for i in 400:
		life.step(0.05)
		if not _busy(ctx, a.id):
			break
	var in_rock := ctx.terrain.is_solid(ctx.terrain.world_to_cell(a.position + Vector3(0, 0.1, 0)))
	_check("N5 Gang vor dem Wesen verschüttet: es geht nicht durch den Stein (steht bei z = %.2f m, Stein ab %.2f m), die Handlung endet erklärt" % [a.position.z, float(int(s["z1"])) * nav.cell],
		a.position.z < float(int(s["z1"])) * nav.cell and not in_rock and not _busy(ctx, a.id), _last(ctx, a.id))
	for z in range(int(s["z0"]), int(s["z1"]) + 1):
		for y in range(h, h + 6):
			ctx.terrain.set_material(Vector3i(gx, y, z), 0, "test")
	_check("N5 Decke ganz geöffnet: aus dem Gang wird ein Graben, keine Etagen mehr (%d), gewöhnlicher Weg" % nav.decks.floors.size(), nav.decks.is_empty() and nav.find_path(nav.world_to_col(a.position), nav.world_to_col(goal))["ok"])


# ── N6 ─────────────────────────────────────────

func _n06_save() -> void:
	var s := _wall()
	var life: LifeSimulation = s["life"]
	var ctx: LifeContext = s["ctx"]
	var a: Creature = s["a"]
	var mid := _at(ctx, Vector2i(int(s["x"]), int(s["z0"]) + 3), int(s["h"]))
	_go(life, a, mid)
	var y0 := a.position.y
	var path := "user://saves/_test_gang.json"
	var sv := SaveManager.save(life, path)
	var life2 := _env()
	var r := SaveManager.load_into(life2, path)
	var ok: bool = sv["ok"] and r["ok"]
	var b: Creature = life2.ctx.creatures.get(a.id, null) if ok else null
	var fl := life2.ctx.nav.decks.floors.size() if ok else -1
	if b != null:
		b.behavior_enabled = false
		for i in 40:
			life2.step(0.05)
	_check("N6 Im Gang gespeichert und geladen: Etagen wieder da (%d), das Wesen steht auf dem Boden des Gangs (%.2f m, vorher %.2f m)" % [fl, b.position.y if b != null else -1.0, y0], ok and fl == 6 and b != null and absf(b.position.y - y0) < 0.02, str(r.get("message", "")))
	if b != null:
		var g := _go(life2, b, _at(life2.ctx, Vector2i(int(s["x"]), int(s["z1"]) + 2), int(s["h"])))
		_check("N6 Danach geht es weiter hindurch", g["ok"], str(g["message"]))
	TestClimate._remove_with_backups(path)


# ── N7 ─────────────────────────────────────────

func _n07_dig() -> void:
	var s := _wall(5, 5, 0)
	var life: LifeSimulation = s["life"]
	var ctx: LifeContext = s["ctx"]
	var nav := ctx.nav
	var a: Creature = s["a"]
	var gx := int(s["x"])
	var h := int(s["h"])
	var pick := _bronze_pick(life, a)
	ToolUseSystem.hold(ctx, a, pick, "one")
	var from := Vector2i(gx, int(s["z0"]) - 1)
	a.position = _at(ctx, from, h)
	var pl := DigPlanner.tunnel_plan(ctx, a, from, h, Vector2i(0, 1), 5, 0, a.body_cells(nav.cell), pick)
	_check("N7 Stollen geplant: %s" % str(pl["message"]), pl["ok"] and (pl["cells"] as Array).size() == 10, str(pl))
	if not pl["ok"]:
		return
	var n_dig := 0
	var fail := ""
	for st in pl["steps"]:
		if str(st["op"]) == "goto":
			var g := _go(life, a, _at(ctx, Vector2i(int(st["col"][0]), int(st["col"][1])), int(st["floor"])), 20.0)
			if not g["ok"]:
				fail = "goto %s: %s" % [str(st["col"]), str(g["message"])]
				break
		elif str(st["op"]) == "dig":
			var cell := Vector3i(int(st["cell"][0]), int(st["cell"][1]), int(st["cell"][2]))
			# Arbeit abkürzen: das meiste ist schon gelöst (die Dauer prüft E12), der letzte Rest geschieht mit der Handlung
			var t: int = ctx.terrain.type_at(cell)
			ctx.earthworks.apply_work(cell, ctx.earthworks.required_j(t) - 1.0, a.id, a.position)
			_feed(a)
			ctx.executor.request(a.id, "dig", 0, ctx.terrain.cell_center(cell), {"cell": st["cell"]})
			for i in 400:
				life.step(0.05)
				if not _busy(ctx, a.id):
					break
			if ctx.terrain.is_solid(cell):
				fail = "dig %s: %s" % [str(st["cell"]), _last(ctx, a.id)]
				break
			n_dig += 1
	_check("N7 Stollen mit dem Bronzepickel gegraben: %d von 10 Blöcken mit der Handlung gelöst, das Wesen geht im Gang mit" % n_dig, fail == "" and n_dig == 10 and nav.decks.floors.size() == 5, fail)
	var g2 := _go(life, a, _at(ctx, Vector2i(gx, int(s["z1"]) + 1), h), 40.0)
	_check("N7 Durchbruch: auf der anderen Seite wieder im Freien", g2["ok"], str(g2["message"]))
	var probs: Array = ctx.earthworks.audit()
	_check("N7 Mengenbilanz der Erdarbeiten ohne Befund", probs.is_empty(), "; ".join(probs))
	# weicher Boden: in Erde hält ein Gang von einer Spalte Breite zwischen zwei Wänden; fehlt eine Wand, braucht es Stützen; Kies hält nicht
	var props := {}
	for mat in ["soil", "gravel"]:
		var ty: int = ctx.world.palette.id_of(mat)
		for z in range(int(s["z0"]), int(s["z1"]) + 1):
			for x in range(gx + 2, gx + 7):
				for y in range(h, h + 5):
					ctx.world.data.set_cell(x, y, z, ty)
				ctx.nav.on_terrain_changed(Vector3i(x, h, z))
		var pl2 := DigPlanner.tunnel_plan(ctx, a, Vector2i(gx + 4, int(s["z0"]) - 1), h, Vector2i(0, 1), 5, 0, 2, pick)
		props[mat] = [pl2["ok"], _props(pl2), str(pl2["message"])]
		if mat == "soil":   # beide Seitenwände weg
			for z in range(int(s["z0"]), int(s["z1"]) + 1):
				for x in [gx + 3, gx + 5]:
					for y in [h, h + 1, h + 2]:
						ctx.world.data.set_cell(x, y, z, 0)
					ctx.nav.on_terrain_changed(Vector3i(x, h, z))
			var pl3 := DigPlanner.tunnel_plan(ctx, a, Vector2i(gx + 4, int(s["z0"]) - 1), h, Vector2i(0, 1), 5, 0, 2, pick)
			props["ohne Wände"] = [pl3["ok"], _props(pl3), str(pl3["message"])]
	_check("N7 Decken: in Erde zwischen zwei Wänden ohne Stütze (%d), ohne Wände mit Holzstützen (%d), unter Kies kein Stollen (%s)" % [int(props["soil"][1]), int(props["ohne Wände"][1]), str(props["gravel"][2])],
		bool(props["soil"][0]) and int(props["soil"][1]) == 0 and bool(props["ohne Wände"][0]) and int(props["ohne Wände"][1]) == 5 and not bool(props["gravel"][0]), str(props))


func _props(pl: Dictionary) -> int:
	return (pl.get("steps", []) as Array).filter(func(x): return str(x["op"]) == "prop").size()


func _bronze_pick(life: LifeSimulation, a: Creature) -> int:
	var ctx := life.ctx
	var head := _piece(life, "bronze", "ingot", Vector3(0.2, 0.012, 0.017), a.position, "Pickel aus Bronze")
	head.lithic["kind"] = "metallkopf"
	head.lithic["tool"] = "pickel"
	head.lithic["edges"] = []
	head.lithic["tip_deg"] = 30.0
	head.lithic["socket"] = true
	var rod := _wood(life, 0.45, 0.025, a.position)
	var h := MetalCraft.haft(ctx, a, head.id, rod.id)
	return int(h.get("id", 0))


# ── N8 ─────────────────────────────────────────

func _n08_far() -> void:
	var life := _env()
	life.new_game(12345, "huegelland")
	var ctx := life.ctx
	var nav := ctx.nav
	for cid in ctx.creatures:
		(ctx.creatures[cid] as Creature).behavior_enabled = false
	# in einen Hang neben dem Startgebiet einen kurzen Gang graben (Test: direkt), dann weit weg gehen
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	var c0 := nav.world_to_col(a.position)
	var spot := {}
	for r in range(4, 60):
		for dz in range(-r, r + 1):
			for dx in [-r, r]:
				var c := c0 + Vector2i(dx, dz)
				if not nav.in_bounds(c) or not nav.is_walkable(c):
					continue
				for d in DigPlanner.DIRS:
					var ok := true
					for k in range(1, 6):
						var q: Vector2i = c + d * k
						if not nav.in_bounds(q) or nav.blocked[q.x + nav.w * q.y] == 1 or nav.ground[q.x + nav.w * q.y] < nav.ground[c.x + nav.w * c.y] + (4 if k >= 2 else 1):
							ok = false
							break
					if ok and nav.find_path(c0, c)["ok"]:
						spot = {"c": c, "d": d, "g": nav.ground[c.x + nav.w * c.y]}
						break
				if not spot.is_empty():
					break
			if not spot.is_empty():
				break
		if not spot.is_empty():
			break
	if spot.is_empty():
		_check("N8 Hang für einen Gang gefunden", false, "keiner in 60 Spalten Umkreis")
		return
	var c1: Vector2i = spot["c"]
	var dir: Vector2i = spot["d"]
	var g: int = spot["g"]
	for k in range(1, 6):
		for y in [g, g + 1]:
			ctx.terrain.set_material(Vector3i((c1 + dir * k).x, y, (c1 + dir * k).y), 0, "test")
	var inside: Vector2i = c1 + dir * 4
	var far := c0
	for r2 in range(70, 30, -1):
		var q2 := c1 - dir * r2
		if nav.in_bounds(q2) and nav.is_walkable(q2) and nav.find_path(c1, q2)["ok"]:
			far = q2
			break
	var p1 := nav.find_path_at(_at(ctx, inside, g), nav.col_center(far), 0.0, 2)
	var p2 := nav.find_path_at(nav.col_center(far), _at(ctx, inside, g), 0.0, 2)
	var cont := _steps_ok(nav, inside, g, p1) and _steps_ok(nav, far, nav.ground[far.x + nav.w * far.y], p2)
	_check("N8 Aus dem Gang ins Freie und %d Spalten weit (Weg %d Punkte), und zurück in den Gang (%d Punkte); jeder Schritt gültig" % [int(NavigationService.octile(inside, far)), (p1["path"] as Array).size(), (p2["path"] as Array).size()],
		p1["ok"] and p2["ok"] and cont and (p1["path"] as Array).back() == far and (p2["path"] as Array).back() == inside and int((p2["floors"] as PackedInt32Array)[-1]) == g, "%s / %s" % [str(p1["reason"]), str(p2["reason"])])


func _steps_ok(nav: NavigationService, from: Vector2i, g: int, p: Dictionary) -> bool:
	if not p["ok"]:
		return false
	var c := from
	var cg := g
	var fl: PackedInt32Array = p["floors"]
	for i in (p["path"] as Array).size():
		var n: Vector2i = p["path"][i]
		if absi(n.x - c.x) > 1 or absi(n.y - c.y) > 1 or not nav.decks.can_pass(c, cg, n, fl[i], 2):
			return false
		c = n
		cg = fl[i]
	return true


# ── N9 ─────────────────────────────────────────

## Vorarbeit an Zellen: alles bis auf den letzten Rest ist schon gelöst (die Dauer prüfen T- und E12-Prüfungen).
func _prework(ctx: LifeContext, cells: Array) -> void:
	for q in cells:
		var c := Vector3i(int(q[0]), int(q[1]), int(q[2]))
		var t: int = ctx.terrain.type_at(c)
		if t != 0 and ctx.earthworks.mats.has(t) and ctx.earthworks.progress(c) < 0.5 and ctx.earthworks.check_cell(c)["ok"]:
			ctx.earthworks.apply_work(c, ctx.earthworks.required_j(t) - 1.0, 0, Vector3.ZERO)


func _n09_props() -> void:
	var s := _wall(4, 5, 0)
	var life: LifeSimulation = s["life"]
	var ctx: LifeContext = s["ctx"]
	var a: Creature = s["a"]
	var gx := int(s["x"])
	var h := int(s["h"])
	life.map.terrain_work = true
	# Erde ohne Seitenwände: die Decke hält nur mit Stützen
	var soil: int = ctx.world.palette.id_of("soil")
	for z in range(int(s["z0"]), int(s["z1"]) + 1):
		for x in range(gx - 2, gx + 3):
			for y in range(h, h + 5):
				ctx.world.data.set_cell(x, y, z, soil if x == gx or y >= h + 3 else 0)
			ctx.nav.on_terrain_changed(Vector3i(x, h, z))
	var pick := _bronze_pick(life, a)
	ToolUseSystem.hold(ctx, a, pick, "one")
	var from := Vector2i(gx, int(s["z0"]) - 1)
	a.position = _at(ctx, from, h)
	var pl := DigPlanner.tunnel_plan(ctx, a, from, h, Vector2i(0, 1), 4, 0, 2, pick)
	for i in 6:
		_wood(life, 1.02, 0.05, a.position + Vector3(0.5 + 0.12 * i, 0, -0.6))
	ctx.rebuild_spatial_hash()
	_know(ctx, a)
	_prework(ctx, pl["cells"])
	var st: Dictionary = ctx.work.trigger(a, "freigraben", {"dig_plan": pl, "tool": pick}, ctx)
	var w: WorkChain = st.get("chain", null)
	for i in 12000:
		_feed(a)
		life.step(0.05)
		if w == null or not w.is_open():
			break
	var again := w.steps.filter(func(x): return str(x["op"]) == "equip" and str(x["status"]) == "erledigt").size() if w != null else 0
	var np: int = ctx.earthworks.stability.props.size()
	var dug: int = (pl["cells"] as Array).filter(func(q): return not ctx.terrain.is_solid(Vector3i(int(q[0]), int(q[1]), int(q[2])))).size()
	_check("N9 Stollen in Erde als Arbeitskette: %d Blöcke gelöst, %d Stützen geholt und gesetzt, den Pickel dazwischen %d-mal wieder aufgenommen" % [dug, np, again],
		pl["ok"] and w != null and w.status == "abgeschlossen" and np == _props(pl) and np >= 3 and dug == (pl["cells"] as Array).size() and again == np - 1,
		"%s | %s" % [str(st.get("message", "")), str(w.log.slice(maxi(0, w.log.size() - 4))) if w != null else str(pl["message"])])
	var probs: Array = ctx.earthworks.audit() + ctx.earthworks.stability.audit()
	_check("N9 Bilanz der Erdarbeiten und Stützen ohne Befund", probs.is_empty(), "; ".join(probs))


## Gegenstände in der Nähe sind dem Wesen bekannt (wie nach dem Umsehen).
func _know(ctx: LifeContext, a: Creature) -> void:
	if a.tech.is_empty():
		a.tech = {"objects": {}}
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if ctx.distance_xz(p.position, a.position) < 6.0 and not (a.tech["objects"] as Dictionary).has(id):
			a.tech["objects"][id] = {"t": ctx.now(), "pos": p.position}


# ── N10 ────────────────────────────────────────

func _n10_buried() -> void:
	var s := _wall(7, 5, 2)
	var life: LifeSimulation = s["life"]
	var ctx: LifeContext = s["ctx"]
	var nav := ctx.nav
	var a: Creature = s["a"]
	var gx := int(s["x"])
	var h := int(s["h"])
	life.map.terrain_work = true
	a.position = _at(ctx, Vector2i(gx, int(s["z0"]) + 3), h)
	var soil: int = ctx.world.palette.id_of("soil")
	var fill: Array = []
	for z in [int(s["z0"]), int(s["z1"])]:
		for y in [h, h + 1]:
			ctx.terrain.set_material(Vector3i(gx, y, z), soil, "test")
			fill.append([gx, y, z])
	ctx.work.trap_cache.clear()
	var t: Dictionary = ctx.work.trapped(a, ctx)
	_check("N10 Beide Enden verschüttet: das Wesen gilt als eingeschlossen (unter Tage, %d Spalten erreichbar)" % (t["cols"] as Dictionary).size(), t["closed"] and bool(t.get("under", false)) and (t["cols"] as Dictionary).size() == 5)
	_prework(ctx, fill)
	a.behavior_enabled = true
	var began := ctx.now()
	var chosen := false
	var out_t := -1.0
	for i in 12000:
		_feed(a)
		life.step(0.05)
		var w: WorkChain = ctx.work.active(a)
		if w != null and w.goal == "freigraben" and w.autonomous:
			chosen = true
		if not nav.under_roof(nav.world_to_col(a.position), a.position.y):
			out_t = ctx.now() - began
			break
	var ways: Array = ctx.work.of_creature(a.id)
	_check("N10 Es entscheidet sich selbst fürs Freigraben und ist nach %.0f s im Freien" % out_t, chosen and out_t > 0.0, str((ways[0] as WorkChain).log.slice(-4)) if not ways.is_empty() else "keine Kette")


# ── N11 ────────────────────────────────────────

func _n11_mining() -> void:
	var s := _wall(7, 5, 0)
	var life: LifeSimulation = s["life"]
	var ctx: LifeContext = s["ctx"]
	var nav := ctx.nav
	var a: Creature = s["a"]
	var gx := int(s["x"])
	var h := int(s["h"])
	life.map.terrain_work = true
	var ore: int = ctx.world.palette.id_of("ore_rock")
	var vein: Array = []
	for z in range(int(s["z0"]), int(s["z0"]) + 5):
		for y in [h, h + 1]:
			ctx.terrain.set_material(Vector3i(gx, y, z), ore, "test")
			vein.append([gx, y, z])
	a.position = _at(ctx, Vector2i(gx, int(s["z0"]) - 3), h)
	var seen := DigPlanner.exposed_ore(ctx, a.position, 8.0)
	_check("N11 Zu sehen ist nur, was offen liegt: %d von %d Erzblöcken" % [seen.size(), vein.size()], seen.size() == 2)
	# ohne Werkzeug für Gestein kein Anlass
	_know(ctx, a)
	var none: Dictionary = ctx.work._mine_need(a, ctx)
	var pick := _bronze_pick(life, a)
	_know(ctx, a)
	ctx.work.ore_cache.clear()
	var need: Dictionary = ctx.work._mine_need(a, ctx)
	_check("N11 Anlass nur mit passendem Werkzeug: %s" % str(need.get("why", "–")), none.is_empty() and not need.is_empty(), "ohne: %s" % str(none))
	# die Neugier entscheidet: die anderen Optionen (ruhen, erkunden, probieren) bleiben im Wettbewerb
	a.personality.values["neugier"] = 0.75
	a.personality.values["beharrlichkeit"] = 0.7
	a.behavior_enabled = true
	var began := ctx.now()
	var auto := false
	var under := false
	var w: WorkChain = null
	for i in 16000:
		_sated(a)
		if i % 20 == 0:
			_prework(ctx, vein)   # was jetzt offen liegt, ist schon fast gelöst (die Dauer prüft E12)
		life.step(0.05)
		var act: WorkChain = ctx.work.active(a)
		if act != null and act.goal == "erz_abbauen":
			w = act
			auto = act.autonomous
			under = under or nav.under_roof(nav.world_to_col(a.position), a.position.y)
		if w != null and not w.is_open():
			break
	var dug: int = vein.filter(func(q): return not ctx.terrain.is_solid(Vector3i(int(q[0]), int(q[1]), int(q[2])))).size()
	_check("N11 Aus eigenem Bedarf Erz abgebaut: %d von %d Blöcken nach %.0f s, der Ader in den Berg gefolgt (steht im Stollen)" % [dug, vein.size(), ctx.now() - began],
		w != null and auto and w.status == "abgeschlossen" and dug >= 8 and under, str(w.log.slice(-5)) if w != null else "keine Kette")
	_check("N11 Verfahren gemerkt: „graben:erz“", WorkSystem.knows_procedure(a, "graben:erz", "erfolgreich"))
	var kg := 0.0
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if p.material_id == "ore_rock" and p.shape == "heap":
			kg += p.mass_kg
	_check("N11 Das Erzgestein liegt als Haufen im Stollen oder davor (%.0f kg), Bilanz ohne Befund" % kg, kg > 100.0 and ctx.earthworks.audit().is_empty(), "; ".join(ctx.earthworks.audit()))
