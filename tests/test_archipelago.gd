class_name TestArchipelago
extends TestBoats
## Abnahmetests Alpha 1.17, Teil 2 – Weltkarte und Inselwelt (Plan: docs/plan_alpha_1_17.md; D3, D13 b).
##   I1  Weltkarte: gleicher Startwert = gleiche Welt; Inseln im Meer mit Abstand; jede Insel ist eine gültige Kartenvorlage
##   I2  Breiten: südlich des Äquators liegen die Jahreszeiten ein halbes Jahr versetzt; überall derselbe Sternenhimmel; Wärme nach Breite
##   I3  Eine später begonnene Insel startet zur Weltzeit, ohne Nachholen und mit geschlossenen Bilanzen
##   I4  Horizont: eine Nachbarinsel sieht nur, wer bei Tag und klarem Wetter am Ufer der richtigen Seite steht
##   I5  Überfahrt: Boot, Besatzung und Ladung kommen drüben an – nichts fehlt, nichts doppelt, Bilanzen auf beiden Inseln geschlossen
##   I6  Wissen: Können reist mit, Wissen über Orte und Wesen der alten Insel ruht und gilt nach der Rückkehr wieder; gleiche Nummer daheim
##   I7  Genau einmal: Abbruch nach jedem Schritt (gespeichert, Datei geschrieben, angekommen) verliert und verdoppelt nichts
##   I9  Fernrechnung: andere Inseln laufen mit demselben Modell in groben Schritten mit; Boote dazwischen kommen an; höchstens drei im Speicher
##   I10 Der Fernrechner als eigener Prozess: Auftrag, Stand, Wechsel, Ende
##   I11 Ein Wesen reist aus eigenem Entschluss: Insel gesehen → Vorrat aufs Boot → einsteigen → hinaus; ein Freund fährt mit
##   I12 Der Gast lebt drüben, plant die Heimfahrt und kommt mit derselben Nummer wieder heim
##   I13 Tausch aus eigenem Antrieb: anbieten, antworten, übergeben – nur wenn es beiden nützt
##   I14 Überfall: nur auf Inseln, die nach der Regel dürfen; Beute kommt aufs Boot, Schaden nur durch Angriffe
##   I15 Ein Boot erreicht eine unberührte Insel: sie beginnt mit den Ankömmlingen; Siedler bleiben
##   I8  Auf See: Zeit aus Entfernung und Fahrt; ohne Vorrat verhungert die Besatzung; ein flacher Einbaum geht im Sturm unter

const SEED := 4711


func run_all(p_only: String = "") -> Array:
	only = p_only
	results.clear()
	notes.clear()
	db = DefinitionDB.new()
	db.load_all()
	sc = MindScenarios.new(db)
	WorldStore.root = "user://saves/_test_welten"
	_wipe(WorldStore.root)
	for f in [_i01_map, _i02_latitude, _i03_start_time, _i04_horizon, _i05_crossing, _i06_knowledge, _i07_exactly_once, _i08_at_sea, _i09_far, _i10_far_process,
			_i11_own_voyage, _i12_guest_home, _i13_trade, _i14_raid, _i15_settle]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		var t0 := Time.get_ticks_msec()
		f.call()
		print("  Inselwelt-Test: %s (%.1f s)" % [str(f.get_method()), float(Time.get_ticks_msec() - t0) / 1000.0])
		sc.cleanup()
	_wipe(WorldStore.root)
	WorldStore.root = WorldStore.ROOT
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Inselwelt] " + name, "ok": ok, "detail": detail})


## Eigenen Testordner leeren (nur unterhalb von user://saves/_test_welten).
func _wipe(path: String) -> void:
	if not path.begins_with("user://saves/_test_welten"):
		return
	var da := DirAccess.open(path)
	if da == null:
		return
	for f in da.get_files():
		da.remove(f)
	for d in da.get_directories():
		_wipe(path + "/" + d)
		da.remove(d)


# ── Hilfen ────────────────────────────────────────

func _world(name: String = "Prüfwelt") -> Dictionary:
	return WorldStore.create(name, SEED, true)


## Insel nr der Welt als laufendes Spiel (ohne Darstellung). n < 0: übliche Startzahl.
func _island(idx: Dictionary, nr: int, t0: float = 0.0, n: int = -1) -> LifeSimulation:
	var life := _env()
	var r := Archipelago.begin_island(life, idx, nr, t0, n)
	if not r.get("ok", false):
		_check("Insel %d startet" % nr, false, str(r) + str(life.errors))
		return null
	(idx["islands"] as Dictionary)[str(nr)] = {"started_t": t0}
	WorldStore.save_index(idx)
	for cid in life.ctx.creatures:
		(life.ctx.creatures[cid] as Creature).behavior_enabled = false
	return life


## Floß am Kartenrand vor der Zielinsel, mit Besatzung. Rückgabe Boot-ID.
func _boat_at_edge(life: LifeSimulation, to: int, crew: Array, logs: int = 7, d: float = 0.16) -> int:
	var ctx := life.ctx
	var bs: BoatSystem = ctx.boats
	var p: Vector3 = ctx.archipelago.edge_point(ctx.archipelago.dir_to(to), 0.4)
	var e := {"life": life, "ctx": ctx, "bs": bs, "a": crew[0], "p": p}
	var ids := _logs(e, p, logs, 1.9, d)
	var r := bs.build_raft(crew[0], ids, [_cord(e, p, 0.012 * float(logs)).id])
	var id := int(r.get("id", 0))
	if not bs.boats.has(id):
		bs.launch(crew[0], id)
	if not bs.boats.has(id):
		return 0
	bs.boats[id]["pos"] = [p.x, p.z]
	for cr in crew:
		cr.position = p
		(bs.boats[id]["crew"] as Array).append(cr.id)
		cr.tech["aboard"] = id
	bs._place(id)
	return id


func _food(life: LifeSimulation, kg: float, pos: Vector3) -> FoodItem:
	var f: FoodSource = life.ctx.foods[life.ctx.foods.keys()[0]]
	var it := FoodItem.new()
	it.food_id = f.food_id
	it.kind = f.kind
	it.energy_j_per_kg = float(f.props()["energy_j_per_kg"])
	it.nutrients_g_per_kg = float(f.props()["nutrients_g_per_kg"])
	it.mass_kg = kg
	it.position = pos
	life.ctx.sim.add_entity(it, "food_item")
	life.ctx.items[it.id] = it
	life.ctx.ledger.god_kg += kg
	return it


## Energievorrat setzen, ohne die Bilanz des Wesens zu öffnen (der Unterschied gilt als Anfangsbestand).
func _energy(cr: Creature, f: float) -> void:
	var e := cr.metabolism.energy_capacity_j * f
	cr.metabolism.start_energy_j += e - cr.metabolism.energy_j
	cr.metabolism.energy_j = e


func _nutrients(cr: Creature, f: float) -> void:
	var n := cr.metabolism.nutrient_capacity_g * f
	cr.metabolism.start_nutrients_g += n - cr.metabolism.nutrients_g
	cr.metabolism.nutrients_g = n


## Jedem ein Paddel in die Hand.
func _paddles(life: LifeSimulation, crew: Array) -> Array:
	var out: Array = []
	for cr in crew:
		var pad := _piece(life, "wood", "block", Vector3(0.6, 0.02, 0.1), cr.position, "Paddel")
		cr.held_object_id = pad.id
		cr.hold_mode = "one"
		ConstructionSystem.set_carrier(life.ctx, pad.id, cr.id)
		out.append(pad)
	return out


func _alive(life: LifeSimulation) -> Array:
	var out: Array = []
	for cid in SaveManager.sorted_keys(life.ctx.creatures):
		if (life.ctx.creatures[cid] as Creature).alive:
			out.append(life.ctx.creatures[cid])
	return out


# ── I1–I4 ─────────────────────────────────────────

func _i01_map() -> void:
	var a := WorldMap.new()
	a.generate(12345)
	var b := WorldMap.new()
	b.generate(12345)
	var c := WorldMap.new()
	c.generate(54321)
	_check("I1 Gleicher Startwert = gleiche Welt, anderer = andere", a.height == b.height and str(a.islands) == str(b.islands) and str(a.islands) != str(c.islands))
	var land := 0
	for v in a.height:
		if v >= a.sea_level:
			land += 1
	var dmin := INF
	var sea := true
	var north := 0
	var south := 0
	var trop := 0
	for e in a.islands:
		sea = sea and a.is_sea(int(e["x"]), int(e["y"]))
		north += 1 if float(e["lat"]) > 20.0 else 0
		south += 1 if float(e["lat"]) < -20.0 else 0
		trop += 1 if absf(float(e["lat"])) <= 20.0 else 0
		for f in a.islands:
			if e != f:
				dmin = minf(dmin, a.distance_m(int(e["nr"]), int(f["nr"])))
	_check("I1 %d Inseln im offenen Meer, %.0f %% Land, kleinster Abstand %.1f km, Norden/Tropen/Süden %d/%d/%d" % [a.islands.size(), 100.0 * float(land) / float(a.height.size()), dmin / 1000.0, north, trop, south],
		a.islands.size() >= 10 and sea and dmin >= 150.0 and north > 0 and south > 0 and trop > 0)
	var bad: Array = []
	for s in [12345, 7, 4711]:
		for e in WorldMap.of(s).islands:
			var t := MapTemplate.load_id(str(e["id"]))
			var cfg := t.world_cfg(db.config("world")) if t.errors.is_empty() else {}
			if not t.errors.is_empty() or not t.check_cfg(cfg).is_empty() or t.id != str(e["id"]) or t.latitude_deg != float(e["lat"]) or not t.sea:
				bad.append("%s: %s" % [e["id"], str(t.errors)])
	_check("I1 Jede Insel dreier Welten ist eine gültige Kartenvorlage (Meer, eigene Breite); unbekannte Kennungen bleiben Fehler", bad.is_empty() and not MapTemplate.load_id("welt12345_77").errors.is_empty() and not MapTemplate.load_id("weltx_01").errors.is_empty(), str(bad).left(300))
	var im := a.image(6)
	_check("I1 Die Weltkarte lässt sich zeichnen", im.get_width() == a.w * 6 and im.get_height() == a.h * 6)


func _i02_latitude() -> void:
	var m := WorldMap.of(12345)
	var n := 0
	var s := 0
	var t := 0
	for e in m.islands:
		if float(e["lat"]) > 40.0 and n == 0: n = int(e["nr"])
		if float(e["lat"]) < -25.0 and s == 0: s = int(e["nr"])
		if absf(float(e["lat"])) < 12.0 and t == 0: t = int(e["nr"])
	var dn := {}
	for k in [n, s, t]:
		var tp := MapTemplate.load_id(WorldMap.template_id(12345, k))
		var x := DayNightSystem.new()
		x.setup(db.config("life"))
		x.setup_climate(db.config("climate"))
		x.apply_profile(tp.climate_profile, DayNightSystem.template_overrides(tp.climate, tp.latitude_deg))
		x.set_world_seed(tp.default_seed)
		dn[k] = x
	var day := 600.0
	var midsummer := 12.0 * day
	_check("I2 Tag 12: im Norden %s, im Süden %s" % [dn[n].season_name(midsummer), dn[s].season_name(midsummer)], dn[n].season_name(midsummer) == "Sommer" and dn[s].season_name(midsummer) == "Winter")
	var cm := ClimateModel.new()
	cm.setup(db.config("climate").get("temperature", {}))
	var yf: float = dn[n].calendar.year_fraction(midsummer)
	var tn := cm.day_mean_c(dn[n].sky, yf)
	var ts := cm.day_mean_c(dn[s].sky, yf)
	var tt := cm.day_mean_c(dn[t].sky, yf)
	_check("I2 Tagesmittel zur selben Weltzeit: Norden %.0f °C (Sommer), Süden %.0f °C (Winter), Tropen %.0f °C" % [tn, ts, tt], tt > tn and tn > ts)
	_check("I2 Derselbe Sternenhimmel auf allen Inseln", str(dn[n].stars.stars).hash() == str(dn[s].stars.stars).hash() and dn[n].stars.stars.size() > 10)
	_check("I2 Tageslänge zur selben Weltzeit: Norden %.1f h, Süden %.1f h" % [dn[n].day_length_h(midsummer), dn[s].day_length_h(midsummer)], dn[n].day_length_h(midsummer) > 12.5 and dn[s].day_length_h(midsummer) < 11.5)


func _i03_start_time() -> void:
	var idx := _world()
	var t0 := 40.0 * 600.0
	var life := _island(idx, 2, t0)
	if life == null:
		return
	var ctx := life.ctx
	var born: bool = absf(ctx.now() - t0) < 1e-6
	var u0 := Time.get_ticks_usec()
	life.step(DT2)
	var first := float(Time.get_ticks_usec() - u0) / 1000.0
	for i in 240:
		life.step(DT2)
	var au := life.audit()
	_check("I3 Insel beginnt zur Weltzeit (%s) mit %d Wesen, ohne Vergangenheit nachzuholen; eine Minute später Prüfung ohne Befund" % [ctx.day_night.date_text(t0), _alive(life).size()],
		born and _alive(life).size() == 3 and au.is_empty() and ctx.day_night.date_text(ctx.now()).begins_with("Jahr 2"), "%s; erster Schritt %.0f ms" % [str(au).left(200), first])
	notes.append("I3: erster Schritt %.1f ms" % first)
	var r := Archipelago.save_island(life)
	var l2 := _env()
	var lr := SaveManager.load_into(l2, WorldStore.island_path(str(idx["slug"]), 2))
	_check("I3 Gespeichert im Ordner der Welt und wieder geladen: Nummer, Welt und Zeit stimmen", r["ok"] and lr["ok"] and l2.ctx.archipelago.nr == 2 and l2.ctx.archipelago.slug == str(idx["slug"]) and absf(l2.ctx.now() - ctx.now()) < 1e-6 and l2.map.id == life.map.id,
		"%s | %s" % [r["message"], lr["message"]])
	var es := _island(idx, 3, t0, 0)
	_check("I3 Eine Insel kann auch leer beginnen (für Siedler)", es != null and _alive(es).is_empty() and es.audit().is_empty())


func _i04_horizon() -> void:
	var idx := _world()
	var life := _island(idx, 1, 0.12 * 600.0)
	if life == null:
		return
	var ctx := life.ctx
	var ar: Archipelago = ctx.archipelago
	var cr: Creature = _alive(life)[0]
	var near := ar.map().neighbours(1)
	var to := int(near[0]["nr"])
	ctx.climate.weather.kind = "klar"
	var d := ar.dir_to(to)
	var shore: Vector3 = ar.landing(ar.edge_point(d, 0.4))
	var mid := ctx.nav.col_center(ctx.nav.world_to_col(Vector3(ar.size_m().x * 0.5, 0, ar.size_m().y * 0.5)))
	cr.position = mid
	var inland := ar.look_out(cr)
	cr.position = ar.landing(ar.edge_point(-d, 0.4))
	var behind: bool = to in ar.look_out(cr)
	cr.position = shore
	ctx.climate.weather.kind = "gewitter"
	var storm := ar.look_out(cr)
	ctx.climate.weather.kind = "klar"
	var clear := ar.look_out(cr)
	var again := ar.look_out(cr)
	var kn: Dictionary = ar.known(cr).get(str(to), {})
	_check("I4 Vom Ufer der zugewandten Seite ist bei klarem Wetter „%s“ zu sehen (geschätzt %.1f km, wirklich %.1f km)" % [ar.name_of(to), float(kn.get("dist_m", 0.0)) / 1000.0, float(near[0]["dist_m"]) / 1000.0],
		to in clear and again.is_empty() and absf(float(kn.get("dist_m", 0.0)) - float(near[0]["dist_m"])) <= 0.27 * float(near[0]["dist_m"]), str(clear))
	_check("I4 Nicht zu sehen: im Landesinneren, von der abgewandten Seite, im Gewitter", inland.is_empty() and not behind and storm.is_empty(), "%s %s %s" % [str(inland), str(behind), str(storm)])
	ctx.sim.clock.sim_time_s = 0.75 * 600.0
	var c2: Creature = _alive(life)[1]
	c2.position = shore
	_check("I4 Nachts sieht man nichts", ctx.day_night.light(ctx.now()) < 0.3 and ar.look_out(c2).is_empty(), str(ctx.day_night.light(ctx.now())))


# ── I5–I7 ─────────────────────────────────────────

## Zwei Inseln, auf der ersten ein beladenes Floß mit zwei Wesen am Rand.
func _pair() -> Dictionary:
	var idx := _world()
	var a := _island(idx, 1)
	var to := int(WorldMap.of(SEED, true).neighbours(1)[0]["nr"])
	var b := _island(idx, to)
	if a == null or b == null:
		return {}
	Archipelago.save_island(b)
	var cr := _alive(a)
	return {"idx": idx, "a": a, "b": b, "to": to, "c1": cr[0], "c2": cr[1], "c3": cr[2]}


func _i05_crossing() -> void:
	var e := _pair()
	if e.is_empty():
		return
	var a: LifeSimulation = e["a"]
	var b: LifeSimulation = e["b"]
	var ctx := a.ctx
	var c1: Creature = e["c1"]
	var c2: Creature = e["c2"]
	var id := _boat_at_edge(a, e["to"], [c1, c2])
	var p: Vector3 = ctx.boats.pos3(ctx.boats.boats[id])
	var food := _food(a, 14.0, p)
	var axe := _piece(a, "flint", "block", Vector3(0.12, 0.05, 0.08), p, "Faustkeil")
	axe.lithic = {"kind": "core_tool", "edges": [{"name": "links", "len_m": 0.1, "angle_deg": 50.0, "retouch": 6, "faces": ["A", "B"]}], "tip_deg": 45.0}
	var pads := _paddles(a, [c1, c2])
	var pad: MaterialPiece = pads[0]
	ProceduralKnowledge.record_own(ctx, c1, KEY, true, ["wood", "stone"], 0, "Test")
	ctx.boats.boats[id]["load"] = [food.id, axe.id]
	var kg_a := _mass(ctx)
	var boat_kg := ConstructionSystem.mass_of(ctx, id)
	var part_n: int = (ctx.assemblies[id] as Assembly).part_ids.size()
	var th0 := float(ctx.sim.thermal.ledger(ctx.sim.registry)["balance_j"])
	var tb0 := float(b.ctx.sim.thermal.ledger(b.ctx.sim.registry)["balance_j"])
	var name1 := c1.display_name
	var mass1 := c1.mass_kg
	var dep: Dictionary = ctx.archipelago.depart(id, e["to"], "erkunden")
	var au := a.audit()
	_check("I5 Abfahrt: Boot, Ladung und beide Wesen sind von der Insel; Nummern bleiben als „verreist“ stehen; Bilanzen geschlossen", dep["ok"] and not ctx.assemblies.has(id) and not ctx.items.has(food.id) and not ctx.material_pieces.has(axe.id)
		and not c1.alive and c1.death.has("verreist") and au.is_empty() and absf(kg_a - _mass(ctx) - boat_kg - axe.mass_kg - 2.0 * pad.mass_kg) < 1e-9 and absf(float(ctx.sim.thermal.ledger(ctx.sim.registry)["balance_j"]) - th0) < 1e-3, "%s %s" % [str(dep), str(au).left(200)])
	var v: Dictionary = ctx.archipelago.outbox[0]
	var days := (float(v["t1"]) - float(v["t0"])) / 600.0
	var sv := Archipelago.save_island(a)
	var files := WorldStore.voyages(str(e["idx"]["slug"]))
	_check("I5 Nach dem Speichern liegt genau eine Reisedatei vor (%.1f km, %.1f Tage)" % [float(v["dist_m"]) / 1000.0, days], sv["ok"] and files.size() == 1 and ctx.archipelago.outbox.is_empty() and days > 0.5 and days < 30.0, str(v["log"]))
	# drüben: erst zur Ankunftszeit
	var cb := b.ctx
	cb.sim.clock.sim_time_s = float(v["t1"]) - 20.0
	b.step(DT2)
	var n0: int = cb.creatures.size()
	var early: int = cb.boats.boats.size()
	cb.sim.clock.sim_time_s = float(v["t1"]) + 0.1
	cb.archipelago._scan_t = -1.0
	cb.archipelago.tick(0.1)
	var bid := int(cb.boats.boats.keys()[0]) if not cb.boats.boats.is_empty() else 0
	_check("I5 Das Boot kommt nicht vor der Zeit und dann genau einmal an, auf See vor der Insel", early == 0 and bid != 0 and cb.archipelago.at_edge(cb.boats.pos3(cb.boats.boats[bid])))
	if bid == 0:
		return
	var crew: Array = (cb.boats.boats[bid]["crew"] as Array).map(func(c): return cb.creatures[int(c)])
	var n1: Creature = crew[0]
	var load: Array = cb.boats.boats[bid]["load"]
	var axe2: MaterialPiece = null
	var food2: FoodItem = null
	for oid in load:
		if cb.material_pieces.has(int(oid)): axe2 = cb.material_pieces[int(oid)]
		if cb.items.has(int(oid)): food2 = cb.items[int(oid)]
	var held: MaterialPiece = cb.material_pieces.get(n1.held_object_id, null)
	_check("I5 Drüben: dasselbe Floß (%d Teile, %.2f kg), zwei Wesen, Faustkeil mit seiner Schneide, Paddel in der Hand" % [part_n, boat_kg], (cb.assemblies[bid] as Assembly).part_ids.size() == part_n and absf(ConstructionSystem.mass_of(cb, bid) - boat_kg) < 1e-9 and crew.size() == 2
		and cb.creatures.size() == n0 + 2 and n1.display_name == name1 and absf(n1.mass_kg - mass1) < 1e-6 and axe2 != null and LithicForm.can(axe2, "hacken", cb) and held != null and held.label == "Paddel" and held.carrier_id == n1.id,
		"Teile %d, %.4f kg, Wesen %d+%d, Name %s/%s, Masse %.4f/%.4f, Keil %s, gehalten %s" % [(cb.assemblies[bid] as Assembly).part_ids.size(), ConstructionSystem.mass_of(cb, bid), n0, cb.creatures.size() - n0, n1.display_name, name1, n1.mass_kg, mass1, str(axe2 != null and LithicForm.can(axe2, "hacken", cb)), held.label if held != null else "-"])
	_check("I5 Vom Vorrat ist gegessen worden, der Rest ist da: 14,00 kg = %.2f gegessen + %.2f übrig" % [float(v["eaten_kg"]), food2.mass_kg if food2 != null else 0.0], absf(14.0 - float(v["eaten_kg"]) - (food2.mass_kg if food2 != null else 0.0)) < 1e-6)
	var ab := b.audit()
	_check("I5 Bilanzen der Ankunftsinsel geschlossen (Nahrung, Stücke, Boote, Wärme %.4f J)" % (float(cb.sim.thermal.ledger(cb.sim.registry)["balance_j"]) - tb0), ab.is_empty() and absf(float(cb.sim.thermal.ledger(cb.sim.registry)["balance_j"]) - tb0) < 1.0, str(ab).left(300))
	# an Land
	for cr in crew:
		cr.behavior_enabled = true
	var k := 0
	while cb.boats.boat_of(n1) != 0 and k < 2400:
		b.step(DT2)
		k += 1
	_check("I5 Die Ankömmlinge fahren ans Ufer und gehen an Land (%.0f s)" % (float(k) * DT2), cb.boats.boat_of(n1) == 0 and cb.nav.is_walkable(cb.nav.world_to_col(n1.position)) and n1.alive, "%s %s" % [n1.behavior_state, n1.behavior_reason])


## Alle ganzen Zahlen eines Datensatzes, die wie eine Nummer der alten Insel aussehen (Schlüssel und Werte), mit Pfad.
func _refs(v, ids: Dictionary, path: String, out: Array) -> void:
	match typeof(v):
		TYPE_DICTIONARY:
			for k in v:
				if str(k).is_valid_int() and ids.has(int(str(k))):
					out.append(path + "/" + str(k))
				_refs(v[k], ids, path + "/" + str(k), out)
		TYPE_ARRAY:
			for i in (v as Array).size():
				_refs(v[i], ids, path + "[%d]" % i, out)
		TYPE_INT:
			if ids.has(v):
				out.append("%s = %d" % [path, v])


func _i06_knowledge() -> void:
	var e := _pair()
	if e.is_empty():
		return
	var a: LifeSimulation = e["a"]
	var b: LifeSimulation = e["b"]
	var ctx := a.ctx
	var c1: Creature = e["c1"]
	var c3: Creature = e["c3"]
	# Wissen auf der ersten Insel: Orte, Wesen, Dinge, ein Verfahren vom anderen gelernt, ein Zeichensystem
	for i in 40:
		a.step(DT2)
	var stone := _piece(a, "stone", "lump", Vector3(0.1, 0.1, 0.1), c1.position, "Stein")
	ProceduralKnowledge.see_object(ctx, c1, stone.id, 0.3)
	ProceduralKnowledge.record_own(ctx, c1, KEY, true, ["wood", "stone"], 0, "Test")
	c1.tech["procedures"][KEY]["observed"]["by"] = [c3.id]
	c1.relations.ensure(c1, c3, ctx.now(), ctx.mind_cfg)
	c1.relations.trust_update(c3.id, true, 3.0, ctx.mind_cfg)
	var trust0 := c1.relations.trust(c3.id)
	var foods0 := c1.food_memory.size()
	var home_id := c1.id
	var id := _boat_at_edge(a, e["to"], [c1])
	var p: Vector3 = ctx.boats.pos3(ctx.boats.boats[id])
	ctx.boats.boats[id]["load"] = [_food(a, 9.0, p).id]
	_paddles(a, [c1])
	ctx.archipelago.depart(id, e["to"], "erkunden")
	var v1: Dictionary = ctx.archipelago.outbox[0]
	Archipelago.save_island(a)
	b.ctx.sim.clock.sim_time_s = float(v1["t1"]) + 0.1
	b.ctx.archipelago._scan_t = -1.0
	b.ctx.archipelago.tick(0.1)
	Archipelago.save_island(b)
	var bid := int(b.ctx.boats.boats.keys()[0]) if not b.ctx.boats.boats.is_empty() else 0
	if bid == 0:
		_check("I6 Ankunft", false, str(v1["log"]))
		return
	var g: Creature = b.ctx.creatures[int((b.ctx.boats.boats[bid]["crew"] as Array)[0])]
	# keine Nummer der alten Insel in aktivem Wissen
	var ids := {}
	for x in ctx.creatures: ids[int(x)] = true
	for x in ctx.material_pieces: ids[int(x)] = true
	ids[stone.id] = true
	for x in ctx.foods: ids[int(x)] = true
	for x in ids.keys():
		if int(x) < 40 or b.ctx.sim.registry.has_id(int(x)):
			ids.erase(x)
	var d := g.to_dict()
	(d["mind"]["tech"] as Dictionary).erase("islands")
	var hits: Array = []
	_refs(d, ids, "", hits)
	_check("I6 Drüben kennt es das Verfahren (%s), aber keine Orte, Dinge und Wesen der alten Insel" % ProceduralKnowledge.level(g, KEY), ProceduralKnowledge.level(g, KEY) == "erfolgreich" and g.food_memory.is_empty() and g.relations.rel.is_empty() and (g.tech["objects"] as Dictionary).is_empty() and hits.is_empty(), str(hits).left(300))
	var by: Array = g.tech["procedures"][KEY]["observed"]["by"]
	_check("I6 Von wem es das hat, bleibt als fremde Kennung stehen (%s)" % str(by), by.size() == 1 and int(by[0]) == CargoTransfer.foreign_id(1, c3.id))
	# drüben etwas lernen, dann zurück
	ProceduralKnowledge.record_own(b.ctx, g, "anspitzen:flint>wood", true, ["flint", "wood"], 0, "Test")
	var native: Creature = _alive(b)[0] if _alive(b)[0] != g else _alive(b)[1]
	g.relations.ensure(g, native, b.ctx.now(), b.ctx.mind_cfg)
	var land: Vector3 = b.ctx.archipelago.edge_point(b.ctx.archipelago.dir_to(1), 0.4)
	b.ctx.boats.boats[bid]["pos"] = [land.x, land.z]
	b.ctx.boats._place(bid)
	(b.ctx.boats.boats[bid]["load"] as Array).append(_food(b, 9.0, land).id)
	var dep: Dictionary = b.ctx.archipelago.depart(bid, 1, "heimkehr")
	var v2: Dictionary = b.ctx.archipelago.outbox[0]
	Archipelago.save_island(b)
	ctx.sim.clock.sim_time_s = float(v2["t1"]) + 0.1
	ctx.archipelago._scan_t = -1.0
	ctx.archipelago.tick(0.1)
	var h: Creature = ctx.creatures.get(home_id, null)
	_check("I6 Zurück daheim: dieselbe Nummer, Vertrauen (%.2f) und Nahrungsorte (%d) wieder da, das drüben Gelernte auch" % [h.relations.trust(c3.id), h.food_memory.size()], dep["ok"] and h != null and h.alive and absf(h.relations.trust(c3.id) - trust0) < 1e-9
		and h.food_memory.size() == foods0 and ProceduralKnowledge.knows(h, "anspitzen:flint>wood") and (h.tech["objects"] as Dictionary).has(stone.id) and int(h.tech["procedures"][KEY]["observed"]["by"][0]) == c3.id, "%s | %s" % [str(dep), str(v2["log"])])
	_check("I6 Prüfung beider Inseln ohne Befund", a.audit().is_empty() and b.audit().is_empty(), str(a.audit()).left(200) + str(b.audit()).left(200))
	# Speichern und Laden mit ruhendem Wissen
	Archipelago.save_island(a)
	var l2 := _env()
	var lr := SaveManager.load_into(l2, WorldStore.island_path(str(e["idx"]["slug"]), 1))
	var h2: Creature = l2.ctx.creatures.get(home_id, null)
	_check("I6 Gespeichert und geladen: das ruhende Wissen über die andere Insel bleibt erhalten", lr["ok"] and h2 != null and JSON.stringify(h2.tech["islands"]) == JSON.stringify(JSON.parse_string(JSON.stringify(h.tech["islands"]))), str(lr["message"]).left(200))


func _i07_exactly_once() -> void:
	var e := _pair()
	if e.is_empty():
		return
	var slug := str(e["idx"]["slug"])
	var a: LifeSimulation = e["a"]
	var b: LifeSimulation = e["b"]
	var pa := WorldStore.island_path(slug, 1)
	var pb := WorldStore.island_path(slug, e["to"])
	var id := _boat_at_edge(a, e["to"], [e["c1"]])
	a.ctx.boats.boats[id]["load"] = [_food(a, 9.0, a.ctx.boats.pos3(a.ctx.boats.boats[id])).id]
	_paddles(a, [e["c1"]])
	a.ctx.archipelago.depart(id, e["to"], "erkunden")
	var v: Dictionary = a.ctx.archipelago.outbox[0]
	var t1 := float(v["t1"])
	# Abbruch 1: Insel gespeichert, Reisedatei nicht mehr geschrieben
	SaveManager.save(a, pa)
	var none := WorldStore.voyages(slug).size()
	var a2 := _env()
	SaveManager.load_into(a2, pa)
	var again: bool = a2.ctx.archipelago.want_save and a2.ctx.archipelago.outbox.size() == 1 and not (a2.ctx.creatures[e["c1"].id] as Creature).alive
	Archipelago.save_island(a2)
	_check("I7 Abbruch zwischen Speichern und Reisedatei: nach dem Laden wird die Datei nachgeholt, das Wesen ist nicht noch einmal da", none == 0 and again and WorldStore.voyages(slug).size() == 1)
	# Abbruch 2: angekommen, aber die Ankunftsinsel nicht gespeichert
	b.ctx.sim.clock.sim_time_s = t1 + 0.1
	b.ctx.archipelago._scan_t = -1.0
	b.ctx.archipelago.tick(0.1)
	var n1 := _alive(b).size()
	var still := WorldStore.voyages(slug).size()
	var b2 := _env()
	SaveManager.load_into(b2, pb)
	var n0 := _alive(b2).size()
	b2.ctx.sim.clock.sim_time_s = t1 + 0.1
	b2.ctx.archipelago.tick(0.1)
	_check("I7 Abbruch vor dem Speichern der Ankunft: die Datei ist noch da, das Boot kommt nach dem Laden wieder an (%d → %d Wesen)" % [n0, _alive(b2).size()], still == 1 and n1 == n0 + 1 and _alive(b2).size() == n0 + 1)
	# Abbruch 3: Ankunft gespeichert, Datei nicht mehr gelöscht
	var keep := WorldStore.voyages(slug)[0] as Dictionary
	Archipelago.save_island(b2)
	var gone := WorldStore.voyages(slug).size()
	WorldStore.put_voyage(slug, keep)
	var b3 := _env()
	SaveManager.load_into(b3, pb)
	b3.ctx.archipelago.tick(0.1)
	_check("I7 Abbruch vor dem Aufräumen: die Datei wird erkannt und verworfen, niemand kommt doppelt an", gone == 0 and _alive(b3).size() == n0 + 1 and b3.ctx.boats.boats.size() == 1 and WorldStore.voyages(slug).is_empty())


func _i08_at_sea() -> void:
	var e := _pair()
	if e.is_empty():
		return
	var a: LifeSimulation = e["a"]
	var ctx := a.ctx
	var c1: Creature = e["c1"]
	var c2: Creature = e["c2"]
	_energy(c1, 1.0)
	_energy(c2, 1.0)
	var id := _boat_at_edge(a, e["to"], [c1])
	var est: Dictionary = ctx.archipelago.estimate(id, [c1], e["to"])
	_check("I8 Schätzung vor der Fahrt: %.1f Tage bei %.2f m/s, Bedarf %.0f kJ" % [float(est.get("t_s", 0.0)) / 600.0, float(est.get("v", 0.0)), float(est.get("need_j", 0.0)) / 1000.0], est["ok"] and float(est["t_s"]) > 600.0 and absf(float(est["t_s"]) * float(est["v"]) - ctx.archipelago.map().distance_m(1, e["to"])) < 1.0)
	_energy(c1, 0.05)
	c1.health.starvation = 0.6
	var dep: Dictionary = ctx.archipelago.depart(id, e["to"], "erkunden")
	var v: Dictionary = ctx.archipelago.outbox[0]
	_check("I8 Ohne Vorrat und fast verhungert aufgebrochen: niemand kommt an", dep["ok"] and v["lost"] and str(v["crew"][0]["dead"]) == "verhungert", str(v["log"]))
	Archipelago.save_island(a)
	ctx.sim.clock.sim_time_s = float(v["t1"]) + 0.1
	ctx.archipelago._scan_t = -1.0
	ctx.archipelago.tick(0.1)
	_check("I8 Zu Hause gilt es danach als verschollen, die Datei ist nach dem Speichern weg", (ctx.creatures[c1.id] as Creature).death.get("verschollen", false) and Archipelago.save_island(a)["ok"] and WorldStore.voyages(str(e["idx"]["slug"])).is_empty() and a.audit().is_empty(), str(c1.death))
	# flacher Einbaum im Sturm
	var p: Vector3 = ctx.archipelago.edge_point(ctx.archipelago.dir_to(e["to"]), 0.4)
	var can := _piece(a, "wood", "rod", Vector3(1.8, 0.25, 0.25), p, "Einbaum")
	can.mass_kg *= 0.4
	can.lithic = {"canoe": true, "hollow_m3": 0.03}
	ctx.boats.launch(c2, can.id)
	ctx.boats.boats[can.id]["pos"] = [p.x, p.z]
	(ctx.boats.boats[can.id]["crew"] as Array).append(c2.id)
	c2.tech["aboard"] = can.id
	c2.position = p
	ctx.climate.weather.wind_m_s = 2.0
	var calm: bool = ctx.boats.state_of(can.id)["ok"]
	if not calm:
		notes.append("I8: Einbaum %s, Last %.1f kg" % [str(ctx.boats.state_of(can.id)), ctx.boats.load_kg(ctx.boats.boats[can.id])])
	ctx.climate.weather.kind = "gewitter"
	ctx.climate.weather.wind_m_s = 11.0
	ctx.climate.weather.until_t = ctx.now() + 5000.0
	ctx.archipelago.depart(can.id, e["to"], "erkunden")
	var v2: Dictionary = ctx.archipelago.outbox[0]
	_check("I8 Ein flacher Einbaum, der bei ruhigem Wetter trägt (%s), läuft im Sturm voll" % str(calm), calm and v2["lost"] and str(v2["crew"][0]["dead"]) == "ertrunken", str(v2["log"]))


# ── I9, I10 ───────────────────────────────────────

func _i09_far() -> void:
	var idx := _world()
	var slug := str(idx["slug"])
	var to := int(WorldMap.of(SEED, true).neighbours(1)[0]["nr"])
	var a := _island(idx, 1)
	var b := _island(idx, to)
	if a == null or b == null:
		return
	for l in [a, b]:
		for cid in l.ctx.creatures:
			(l.ctx.creatures[cid] as Creature).behavior_enabled = true
	Archipelago.save_island(b)
	# ein Boot der ersten Insel ist unterwegs zur zweiten
	var c1: Creature = _alive(a)[0]
	var id := _boat_at_edge(a, to, [c1])
	_paddles(a, [c1])
	a.ctx.boats.boats[id]["load"] = [_food(a, 9.0, a.ctx.boats.pos3(a.ctx.boats.boats[id])).id]
	a.ctx.archipelago.depart(id, to, "erkunden")
	var v: Dictionary = a.ctx.archipelago.outbox[0]
	Archipelago.save_island(a)
	# grob gegen fein: zwei Spielstunden derselben Insel
	var fine := _env()
	SaveManager.load_into(fine, WorldStore.island_path(slug, to))
	_run(fine, 50.0)
	var coarse := _env()
	SaveManager.load_into(coarse, WorldStore.island_path(slug, to))
	_run(coarse, 50.0, DT2)
	var mf := 0.0
	var mc := 0.0
	for x in fine.ctx.foods: mf += (fine.ctx.foods[x] as FoodSource).amount_kg
	for x in coarse.ctx.foods: mc += (coarse.ctx.foods[x] as FoodSource).amount_kg
	_check("I9 Grobe Schritte rechnen dasselbe Modell: Nahrung nach zwei Spielstunden %.3f kg fein, %.3f kg grob" % [mf, mc], absf(mf - mc) < 0.01 * mf + 0.05 and coarse.audit().is_empty(), str(coarse.audit()).left(200))
	var run := FarRunner.new()
	run.setup(slug, db, 1)
	var goal := float(v["t1"]) + 30.0
	var u0 := Time.get_ticks_msec()
	var part := run.advance(60.0, 40.0)
	var r := run.advance(goal)
	var ms := float(Time.get_ticks_msec() - u0)
	run.dispose()
	var chk := _env()
	var lr := SaveManager.load_into(chk, WorldStore.island_path(slug, to))
	var names := _alive(chk).map(func(c): return c.display_name)
	_check("I9 Die zweite Insel ist bis zur Weltzeit nachgerechnet (%.1f Tage), das Boot ist angekommen" % (goal / 600.0), not part["done"] and r["done"] and lr["ok"] and absf(chk.ctx.now() - goal) < 0.3 and int(chk.ctx.archipelago.stats["arrived"]) == 1 and WorldStore.voyages(slug).is_empty() and run.errors.is_empty(),
		"%s %s %s" % [str(run.errors), str(chk.ctx.now()), str(names)])
	_check("I9 Prüfung der nachgerechneten Insel ohne Befund", chk.audit().is_empty(), str(chk.audit()).left(300))
	_check("I9 Die bespielte Insel rührt die Fernrechnung nicht an", not run.times.has(1))
	notes.append("I9: %.1f Spieltage kleine Insel in %.1f s nachgerechnet (%d Schritte, %.1f ms je Schritt)" % [goal / 600.0, ms / 1000.0, run.steps, ms / maxf(1.0, float(run.steps))])
	# mehr Inseln, als in den Speicher dürfen
	var r2 := FarRunner.new()
	r2.max_loaded = 1
	r2.setup(slug, db, 0)
	r2.advance(goal + 20.0)
	var both: bool = absf(float(r2.times[1]) - goal - 20.0) < 0.3 and absf(float(r2.times[to]) - goal - 20.0) < 0.3 and r2.loaded.size() == 1
	r2.dispose()
	_check("I9 Zwei Inseln, nur eine im Speicher: beide erreichen die Weltzeit", both and r2.errors.is_empty(), str(r2.times) + str(r2.errors))


func _i10_far_process() -> void:
	var idx := _world("Prozesswelt")
	var slug := str(idx["slug"])
	var a := _island(idx, 1)
	var b := _island(idx, 2)
	if a == null or b == null:
		return
	Archipelago.save_island(a)
	Archipelago.save_island(b)
	FarRunner.write_order(slug, 40.0, 1, 0, false, 1)
	var args: Array = ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", FarMain.PREFIX + slug, "--welten=" + WorldStore.root]
	var pid := OS.create_process(OS.get_executable_path(), args)
	if pid <= 0:
		_check("I10 Fernrechner startet", false, "kein Prozess")
		return
	var ok1 := _wait_state(slug, func(s): return float((s.get("times", {}) as Dictionary).get("2", 0.0)) >= 39.7, 90.0)
	var st := WorldStore.read_json(FarRunner.state_path(slug))
	_check("I10 Ein eigener Prozess rechnet die andere Insel bis zur Weltzeit und meldet seinen Stand", ok1 and str(st["status"]) == "läuft" and int(st["pid"]) == pid and (st["errors"] as Array).is_empty(), str(st))
	FarRunner.write_order(slug, 60.0, 1, 2, true, 2)
	var ok2 := _wait_state(slug, func(s): return str(s.get("status", "")) == "fertig", 90.0)
	var sm := WorldStore.read_json(Archipelago.summary_path(slug, 2))
	for i in 50:
		if not OS.is_process_running(pid):
			break
		OS.delay_msec(100)
	_check("I10 Auf „Schluss“ rechnet er die verlangte Insel fertig (%.1f s), speichert und endet" % float(sm.get("t", 0.0)), ok2 and absf(float(sm.get("t", 0.0)) - 60.0) < 0.3 and not OS.is_process_running(pid), str(WorldStore.read_json(FarRunner.state_path(slug))))
	if OS.is_process_running(pid):
		OS.kill(pid)


func _wait_state(slug: String, cond: Callable, max_s: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		var s := WorldStore.read_json(FarRunner.state_path(slug))
		if not s.is_empty() and cond.call(s):
			return true
		OS.delay_msec(200)
	return false


# ── I11–I15: eigenes Verhalten ────────────────────

## Heller Tag bei klarem Wetter; h = Stunden seit Spielbeginn des Tages (0 = 7:12 Uhr).
func _fair(life: LifeSimulation, day: int, h: float) -> void:
	var ctx := life.ctx
	ctx.sim.clock.sim_time_s = (float(day) + h / 24.0) * 600.0
	ctx.climate.weather.kind = "klar"


## Floß im Wasser am Ufer, das zur Insel to zeigt; das Wesen steht daneben. Rückgabe {"boat", "land"}.
func _boat_at_shore(life: LifeSimulation, cr: Creature, to: int) -> Dictionary:
	var ctx := life.ctx
	var ar: Archipelago = ctx.archipelago
	var bs: BoatSystem = ctx.boats
	var id := _boat_at_edge(life, to, [cr])
	(bs.boats[id]["crew"] as Array).clear()
	cr.tech.erase("aboard")
	var land := ar.landing(ar.edge_point(ar.dir_to(to), 0.4))
	var lc := ctx.nav.world_to_col(land)
	var best := Vector3.INF
	var bd := 1e9
	for dz in range(-8, 9):
		for dx in range(-8, 9):
			var q := lc + Vector2i(dx, dz)
			if not ctx.nav.in_bounds(q) or ctx.nav.water_depth(q) < 0.35:
				continue
			var d := Vector2(dx, dz).length()
			if d < bd:
				bd = d
				best = ctx.nav.col_center(q)
	if best == Vector3.INF:
		return {"boat": 0, "land": land}
	bs.boats[id]["pos"] = [best.x, best.z]
	bs._place(id)
	cr.position = land
	return {"boat": id, "land": land}


## Nahrung in Portionen um eine Stelle legen.
func _larder(life: LifeSimulation, at: Vector3, n: int, kg: float) -> void:
	var nav := life.ctx.nav
	var k := 0
	for r in range(2, 14):
		for a in 12:
			if k >= n:
				return
			var q := at + Vector3(cos(float(a) * 0.52) * r * 0.5, 0, sin(float(a) * 0.52) * r * 0.5)
			var c := nav.world_to_col(q)
			if nav.in_bounds(c) and nav.is_walkable(c) and nav.water_depth(c) <= 0.0:
				_food(life, kg, nav.col_center(c))
				k += 1


func _mind(cr: Creature, traits: Dictionary) -> void:
	for k in traits:
		cr.personality.values[k] = traits[k]


func _events(life: LifeSimulation, type: String) -> int:
	var n := 0
	for e in life.sim.event_log.all_entries():
		if str(e.get("type", "")) == type:
			n += 1
	return n


func _i11_own_voyage() -> void:
	var e := _pair()
	if e.is_empty():
		return
	var a: LifeSimulation = e["a"]
	var ctx := a.ctx
	var ar: Archipelago = ctx.archipelago
	var to: int = e["to"]
	var c1: Creature = e["c1"]
	var c2: Creature = e["c2"]
	_fair(a, 2, 8.0)
	var bt := _boat_at_shore(a, c1, to)
	if int(bt["boat"]) == 0:
		_check("I11 Boot am Ufer", false)
		return
	c2.position = ctx.nav.col_center(ctx.nav.world_to_col(c1.position))
	(e["c3"] as Creature).position = ar.landing(ar.edge_point(-ar.dir_to(to), 0.4))
	_mind(c1, {"neugier": 0.95, "vorsicht": 0.1})
	_mind(c2, {"neugier": 0.9, "vorsicht": 0.2})
	c2.relations.ensure(c2, c1, ctx.now(), ctx.mind_cfg)
	for k in 3:
		c2.relations.trust_update(c1.id, true, 1.0, ctx.mind_cfg)          # c1 hat ihm geholfen
	_energy(c1, 0.9)
	_energy(c2, 0.9)
	var seen: Array = ar.look_out(c1)
	ar.known(c1)[str(to)]["t0"] = ctx.now() - 700.0
	var kg0 := 0.45
	_larder(a, c1.position, 34, kg0)
	var dcfg: Dictionary = ar.cfg["decision"]
	var w0 := float(dcfg["weight"])
	dcfg["weight"] = 4.0          # gezielt ausgelöst: der Gedanke hat hier Vorrang vor Umherziehen und Ausruhen
	for c in [c1, c2]:
		c.behavior_enabled = true
		c.next_decision_t = ctx.now()
	var log: Array = []
	var last := ""
	var plan := {}
	var cargo: Array = []
	for i in 900:
		_run(a, 1.0)
		if c1.tech.has("sea") and ctx.boats.boats.has(int(bt["boat"])):
			plan = (c1.tech["sea"] as Dictionary).duplicate()
			cargo = (ctx.boats.boats[int(bt["boat"])]["load"] as Array).map(func(o): return [snappedf(float(ctx.items[int(o)].mass_kg), 0.01), ctx.items[int(o)].energy_j_per_kg, ctx.items[int(o)].kind] if ctx.items.has(int(o)) else [int(o)])
		var st := "%s|%s" % [c1.behavior_state, str(c1.tech.get("sea", {}).get("stage", "-"))]
		if st != last and log.size() < 60:
			log.append("%.0f %s %s" % [ctx.now(), st, c1.behavior_reason.left(60)])
			last = st
		if not ar.outbox.is_empty():
			break
	dcfg["weight"] = w0
	var ok: bool = ar.outbox.size() == 1
	var v: Dictionary = ar.outbox[0] if ok else {}
	var food := 0.0
	for l in v.get("load", []):
		if str(l["t"]) == "nahrung":
			food += float(l["d"]["mass_kg"]) * float(l["d"]["energy_j_per_kg"]) * ctx.ledger.digest_efficiency
	_check("I11 Ein Wesen reist aus eigenem Entschluss: Insel gesehen, geplant, %d kJ Vorrat verladen, zum Kartenrand gefahren und nach %.0f s aufgebrochen (Grund „%s“)" % [int(food / 1000.0), ctx.now() - (2.0 + 8.0 / 24.0) * 600.0, str(v.get("why", ""))],
		seen.has(to) and ok and _events(a, "voyage_planned") >= 1 and str(v.get("why", "")) == "erkunden" and int(v.get("to", 0)) == to and food > 20000.0 and a.audit().is_empty(), "\n    ".join(log) + str(a.audit()).left(200))
	_check("I11 Ein Freund fährt mit (%d an Bord)" % (v.get("crew", []) as Array).size(), (v.get("crew", []) as Array).size() == 2 and _events(a, "voyage_joined") == 1,
		"c2: %s %s, Vertrauen %.2f, sieht %d" % [c2.behavior_state, c2.behavior_reason, c2.relations.trust(c1.id), c2.visible_creatures.size()])
	notes.append("I11 Plan: %s Ladung %s" % [str(plan), str(cargo)])
	if ok:
		notes.append("I11: Überfahrt %.1f Tage, %.0f m, Vorrat %.0f kJ, Protokoll: %s" % [(float(v["t1"]) - float(v["t0"])) / 600.0, float(v["dist_m"]), food / 1000.0, str(v["log"]).left(200)])


func _i12_guest_home() -> void:
	var e := _pair()
	if e.is_empty():
		return
	var a: LifeSimulation = e["a"]
	var b: LifeSimulation = e["b"]
	var to: int = e["to"]
	var c1: Creature = e["c1"]
	var id1 := c1.id
	_energy(c1, 0.9)
	_fair(a, 2, 8.0)
	var id := _boat_at_edge(a, to, [c1])
	var pad := _paddles(a, [c1])
	a.ctx.boats.boats[id]["load"] = [_food(a, 6.0, a.ctx.boats.pos3(a.ctx.boats.boats[id])).id]
	a.ctx.archipelago.depart(id, to, "erkunden")
	var v: Dictionary = a.ctx.archipelago.outbox[0]
	Archipelago.save_island(a)
	var bc := b.ctx
	var day := ceili(float(v["t1"]) / 600.0)
	_fair(b, day, 6.0)
	b.step(DT)
	var g: Creature = null
	for c in _alive(b):
		if (c as Creature).tech.has("sea"):
			g = c
	if g == null:
		_check("I12 Gast ist angekommen", false, str(v["log"]))
		return
	var stage := str(g.tech["sea"]["stage"])
	g.behavior_enabled = true
	_energy(g, 0.8)
	# an Land gehen, dann Heimfahrt: der Aufenthalt ist hier auf eine halbe Minute gekürzt
	for i in 240:
		_run(b, 1.0)
		if int(g.tech.get("aboard", 0)) == 0:
			break
	var ashore := int(g.tech.get("aboard", 0)) == 0
	_larder(b, g.position, 14, 0.45)
	g.tech["sea"]["until"] = bc.now() + 30.0
	_fair(b, day + 1, 7.0)
	g.tech["sea"]["until"] = bc.now() + 5.0
	var log: Array = []
	var last := ""
	for i in 900:
		_run(b, 1.0)
		var st := "%s|%s" % [g.behavior_state, str(g.tech.get("sea", {}).get("stage", "-"))]
		if st != last and log.size() < 50:
			log.append("%.0f %s %s" % [bc.now(), st, g.behavior_reason.left(70)])
			last = st
		if not bc.archipelago.outbox.is_empty():
			break
	var ok: bool = bc.archipelago.outbox.size() == 1
	_check("I12 Der Gast geht an Land, lebt dort und bricht dann von selbst nach Hause auf", stage == "gast" and ashore and ok and str(bc.archipelago.outbox[0]["why"]) == "heim" and int(bc.archipelago.outbox[0]["to"]) == 1 and b.audit().is_empty(),
		"an Land %s\n    %s %s" % [str(ashore), "\n    ".join(log), str(b.audit()).left(200)])
	if not ok:
		return
	var v2: Dictionary = bc.archipelago.outbox[0]
	Archipelago.save_island(b)
	a.ctx.sim.clock.sim_time_s = float(v2["t1"]) + 0.5
	a.step(DT)
	var back: Creature = a.ctx.creatures.get(id1, null)
	_check("I12 Zu Hause dieselbe Nummer #%d, kein Gast mehr, kennt die andere Insel als besucht" % id1, back != null and back.alive and not back.tech.has("sea") and bool(a.ctx.archipelago.known(back).get(str(to), {}).get("visited", false)) and a.audit().is_empty(),
		str(a.audit()).left(200))


func _i13_trade() -> void:
	var idx := _world()
	var life := _island(idx, 1, 2.3 * 600.0)
	if life == null:
		return
	var ctx := life.ctx
	var al := _alive(life)
	var c1: Creature = al[0]
	var c2: Creature = al[1]
	var spot := _dry(ctx, c1.position)
	c1.position = spot
	c2.position = _dry(ctx, spot + Vector3(2.0, 0, 0))
	(al[2] as Creature).position = _dry(ctx, spot + Vector3(12.0, 0, 9.0))
	_energy(c1, 0.98)
	_nutrients(c1, 0.98)
	_energy(c2, 0.5)
	var tool := _piece(life, "flint", "block", Vector3(0.12, 0.05, 0.08), spot, "Faustkeil")
	tool.lithic = {"kind": "core_tool", "edges": [{"name": "links", "len_m": 0.1, "angle_deg": 45.0, "retouch": 0, "faces": ["A", "B"]}], "tip_deg": 45.0}
	c2.held_object_id = tool.id
	c2.hold_mode = "one"
	ConstructionSystem.set_carrier(ctx, tool.id, c2.id)
	var food := _food(life, 0.72, c1.position)
	food.carrier_id = c1.id
	c1.carried_item_id = food.id
	var gain := [snappedf(ctx.trades.value_for(c1, tool.id) - ctx.trades.value_for(c1, food.id), 0.01), snappedf(ctx.trades.value_for(c2, food.id) - ctx.trades.value_for(c2, tool.id), 0.01)]
	for c in [c1, c2]:
		_mind(c, {"geselligkeit": 0.9})
		c.behavior_enabled = true
		c.next_decision_t = ctx.now()
	var log: Array = []
	var opts: Array = []
	for i in 60:
		_run(life, 1.0)
		if log.is_empty() or str(log.back()) != "%s / %s" % [c1.behavior_state, c2.behavior_state]:
			log.append("%s / %s" % [c1.behavior_state, c2.behavior_state])
		if i == 2:
			opts = DecisionSystem.evaluate(c1, ctx).map(func(o): return "%s %.2f" % [o["id"], float(o["u"])])
		if int(ctx.trades.stats["completed"]) > 0:
			break
	_check("I13 Tausch aus eigenem Antrieb: Nahrung gegen einen Faustkeil (Nutzen %s und %s), ein Angebot, eine Übergabe, nichts doppelt" % [str(gain[0]), str(gain[1])],
		int(ctx.trades.stats["proposed"]) == 1 and int(ctx.trades.stats["completed"]) == 1 and ctx.trades.holder(tool.id) == c1.id and (not ctx.items.has(food.id) or ctx.trades.holder(food.id) == c2.id) and life.audit().is_empty(),
		"%s %s %s | hält %d, sieht %s, Optionen %s" % [str(ctx.trades.stats), str(log.slice(0, 30)), str(life.audit()).left(200), c1.held_object_id, str(c1.visible_creatures.map(func(v): return [v["id"], snappedf(float(v["d"]), 0.1), v["carrying"]])), str(opts)])
	# kein Nutzen, kein Angebot
	var before := int(ctx.trades.stats["proposed"])
	c1.tech["trade_t"] = -1e9
	c2.tech["trade_t"] = -1e9
	_energy(c1, 0.98)
	_run(life, 20.0)
	_check("I13 Nützt es nicht beiden Seiten, bietet niemand etwas an", int(ctx.trades.stats["proposed"]) == before, str(ctx.trades.stats))


func _dry(ctx: LifeContext, p: Vector3) -> Vector3:
	var c0 := ctx.nav.world_to_col(p)
	for r in 20:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q := c0 + Vector2i(dx, dz)
				if maxi(absi(dx), absi(dz)) == r and ctx.nav.in_bounds(q) and ctx.nav.is_walkable(q) and ctx.nav.water_depth(q) <= 0.0:
					return ctx.nav.col_center(q)
	return p


func _i14_raid() -> void:
	var idx := _world()
	var slug := str(idx["slug"])
	var to := int(WorldMap.of(SEED, true).neighbours(1)[0]["nr"])
	var a := _island(idx, 1, 40.0 * 600.0)
	if a == null:
		return
	var ar: Archipelago = a.ctx.archipelago
	var sum := func(started: float, alive: int, dev: int) -> void:
		WorldStore.write_json(Archipelago.summary_path(slug, to), {"nr": to, "t": a.ctx.now(), "started_t": started, "alive": alive, "development": dev})
	var none: Dictionary = ar.may_raid(to)
	sum.call(39.0 * 600.0, 20, 0)
	var young: Dictionary = ar.may_raid(to)
	sum.call(0.0, 5, 0)
	var few: Dictionary = ar.may_raid(to)
	sum.call(0.0, 20, 0)
	for i in 12:
		a.ctx.chronicle.entries.append({"id": "probe%d" % i, "t": 0.0, "own": false})
	var weak: Dictionary = ar.may_raid(to)
	sum.call(0.0, 20, 9)
	var ok: Dictionary = ar.may_raid(to)
	ar.cfg["fairness"]["enabled"] = false
	sum.call(39.0 * 600.0, 2, 0)
	var off: Dictionary = ar.may_raid(to)
	ar.cfg["fairness"]["enabled"] = true
	for i in 12:
		a.ctx.chronicle.entries.pop_back()
	_check("I14 Regel für Überfälle: leer („%s“), jung („%s“), zu klein („%s“), viel weniger weit („%s“) – nein; sonst ja; abschaltbar" % [none["why"], young["why"], few["why"], weak["why"]],
		not none["ok"] and not young["ok"] and not few["ok"] and not weak["ok"] and ok["ok"] and off["ok"])
	# drüben: Räuber nimmt herumliegende Nahrung und bringt sie aufs Boot
	var al := _alive(a)
	var r: Creature = al[0]
	var w: Creature = al[1]
	_fair(a, 41, 9.0)
	var bt := _boat_at_shore(a, r, to)
	if int(bt["boat"]) == 0:
		_check("I14 Boot am Ufer", false)
		return
	r.tech["islands"] = {"home": to, "ids": {}, "parked": {}, "known": {}}
	r.tech["sea"] = {"stage": "gast", "why": "überfall", "home": to, "boat": bt["boat"], "t": a.ctx.now(), "until": a.ctx.now() + 3000.0, "captain": r.id}
	(al[2] as Creature).position = ar.landing(ar.edge_point(-ar.dir_to(to), 0.4))
	_mind(r, {"hilfsbereitschaft": 0.1, "vorsicht": 0.2})
	_energy(r, 0.95)
	_energy(w, 0.95)
	w.position = _dry(a.ctx, r.position + Vector3(2.5, 0, 0))
	_larder(a, r.position, 6, 0.3)
	ar.cfg["decision"]["max_loot"] = 2
	r.behavior_enabled = true
	r.next_decision_t = a.ctx.now()
	var hp0 := w.health.vitality()
	var log: Array = []
	for i in 400:
		_run(a, 1.0)
		if log.is_empty() or str(log.back()) != r.behavior_state:
			log.append(r.behavior_state)
		if str(r.tech.get("sea", {}).get("stage", "")) != "gast":
			break
	ar.cfg["decision"]["max_loot"] = 4
	var loot := 0
	for oid in a.ctx.boats.boats.get(int(bt["boat"]), {}).get("load", []):
		loot += int(a.ctx.items.has(int(oid)))
	var cf := 0
	var hits := 0
	for k in a.ctx.society.conflicts.conflicts:
		var c: Dictionary = a.ctx.society.conflicts.conflicts[k]
		cf += int(str(c["cause"]) == "überfall")
		for st in c["steps"]:
			hits += int(str(st["step"]) == "angreifen")
	_check("I14 Der Räuber bringt %d Portionen aufs Boot und will dann heim; %d Streit, %d Angriffe – Schaden nur durch Angriffe" % [loot, cf, hits],
		loot == 2 and _events(a, "raid") >= 2 and cf >= 1 and str(r.tech.get("sea", {}).get("stage", "")) == "heim" and (hits > 0 or absf(w.health.vitality() - hp0) < 0.02) and a.audit().is_empty(),
		str(log.slice(0, 40)) + str(a.audit()).left(200))


func _i15_settle() -> void:
	var idx := _world()
	var slug := str(idx["slug"])
	var a := _island(idx, 1)
	var to := int(WorldMap.of(SEED, true).neighbours(1)[0]["nr"])
	if a == null:
		return
	var al := _alive(a)
	var c1: Creature = al[0]
	var c2: Creature = al[1]
	_energy(c1, 0.95)
	_energy(c2, 0.95)
	var id := _boat_at_edge(a, to, [c1, c2])
	_paddles(a, [c1, c2])
	a.ctx.boats.boats[id]["load"] = [_food(a, 12.0, a.ctx.boats.pos3(a.ctx.boats.boats[id])).id]
	for c in [c1, c2]:
		c.behavior_enabled = true
	a.ctx.archipelago.depart(id, to, "siedeln")
	var v: Dictionary = a.ctx.archipelago.outbox[0]
	Archipelago.save_island(a)
	var run := FarRunner.new()
	run.setup(slug, db, 1)
	var before := run.advance(float(v["t1"]) - 60.0)
	var not_yet: bool = not WorldStore.has_island(slug, to)
	run.refresh()
	run.advance(float(v["t1"]) + 400.0)
	run.dispose()
	var b := _env()
	var lr := SaveManager.load_into(b, WorldStore.island_path(slug, to))
	var home: bool = lr["ok"]
	for c in _alive(b):
		home = home and int((c as Creature).tech["islands"]["home"]) == to and not (c as Creature).tech.has("sea")
	_check("I15 Bis das Boot da ist, gibt es die Insel nicht; dann beginnt sie zur Weltzeit der Ankunft und die %d Siedler sind ihre einzigen Wesen und dort zu Hause" % _alive(b).size(),
		before["done"] and not_yet and lr["ok"] and _alive(b).size() == 2 and home and absf(b.ctx.archipelago.started_t - float(v["t1"])) < 1.0 and b.audit().is_empty(), "%s %s %s %s" % [str(run.errors), str(b.ctx.archipelago.started_t), str(b.audit()).left(200), str(_alive(b).map(func(c): return [c.tech.get("islands", {}).get("home", -1), c.tech.get("sea", {}), c.tech.get("aboard", 0), c.behavior_enabled, c.behavior_state]))])
	var ws := WorldSession.new()
	WorldSession.use_process = false
	var life := _env()
	var o := ws.open(life, slug, 1)
	var ov := ws.overview()
	var st := ""
	for x in ov:
		if int(x["nr"]) == to:
			st = "%s %d" % [str(x["state"]), int(x["alive"])]
	var txt := WorldPanel.world_text(ws, to)
	_check("I15 Das Spiel findet die neue Insel im Weltfenster (%s Wesen)" % st, o["ok"] and st == "begonnen 2" and txt.contains("läuft mit") and txt.contains(ws.island_name(to)), str(o))
	# Wechsel ohne eigenen Prozess: speichern, nachrechnen, fertig
	life.ctx.sim.clock.sim_time_s = float(v["t1"]) + 460.0          # die Weltzeit ist die Zeit der bespielten Insel; die anderen liegen nie davor
	_run(life, 5.0)
	var rq := ws.request_switch(to)
	var n := 0
	while not ws.process(0.02) and n < 4000:
		n += 1
	var idx2 := WorldStore.load_index(slug)
	var t_to := float(WorldStore.read_json(Archipelago.summary_path(slug, to)).get("t", 0.0))
	_check("I15 Inselwechsel: die alte Insel ist gespeichert, die neue steht zur Weltzeit bereit (%d Bilder)" % n, rq["ok"] and n < 4000 and str(ws.switching.get("phase", "")) == "fertig" and absf(t_to - life.ctx.now()) < 0.3 and float(idx2["time_s"]) >= life.ctx.now() - 0.5,
		"%s %.2f %.2f" % [str(ws.switching), t_to, life.ctx.now()])
	WorldSession.use_process = true
