class_name TestAppearance
extends RefCounted
## Alpha 1.7, Entscheidung D22 (Plan V13–V20): Anderssein fällt auf – Bewunderung, Abscheu, Gewöhnung – und Fremdteile im Körper
## (Stein, Kupfer, Holz). Gezielte Versuche (Persönlichkeit, Ort und Anlass gesetzt); was Wesen von selbst tun, misst der
## Beobachtungslauf. Regeln: Prompt 4 §4 und §8, Prompt 7 §3, §6, §11, Prompt 10 §2 und §10.

const DT := 1.0 / 60.0

var results: Array = []
var notes: Array = []
var db: DefinitionDB
var sc: MindScenarios
var c: Dictionary = {}


func run_all(only: String = "") -> Array:
	results.clear()
	notes.clear()
	db = DefinitionDB.new()
	db.load_all()
	c = db.config("mind")["appearance"]
	sc = MindScenarios.new(db)
	for f in [_t01_no_rating, _t02_norm, _t03_visible_only, _t04_build_in, _t05_shield, _t06_not_inherited, _t07_two_characters, _t08_experience,
			_t09_social_and_self, _t10_needs_first, _t11_lichtung, _t12_save_load, _t13_gestures]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		print("  Anderssein-Test: %s (%.1f s)" % [str(f.get_method()), Time.get_ticks_msec() / 1000.0])
		f.call()
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Anderssein] " + name, "ok": ok, "detail": detail})


## Karte „Lichtung“ mit n Wesen, Verhalten angehalten (wie die Versuche zum Geist).
func _env(n: int = 4, seed_v: int = 4711) -> LifeSimulation:
	return sc.env(seed_v, n)


func _ids(life: LifeSimulation) -> Array:
	var ids: Array = life.ctx.creatures.keys()
	ids.sort()
	return ids


func _character(cr: Creature, neugier: float, vorsicht: float) -> void:
	cr.personality.values["neugier"] = neugier
	cr.personality.values["vorsicht"] = vorsicht


func _build(life: LifeSimulation, cr: Creature, slot: String, material: String) -> Dictionary:
	return life.ctx.interventions.execute({"kind": "build_in", "target_id": cr.id, "slot": slot, "material_id": material})


func _regard(cr: Creature, other: Creature) -> Dictionary:
	return cr.relations.rel.get(other.id, {}).get("regard", {})


## Zwei Wesen nebeneinander im Freien, Blick aufeinander.
func _pair(life: LifeSimulation, a: Creature, b: Creature, d: float) -> bool:
	return sc.place_with_view(life, b, a.position, d)


# ── V13: keine eingebaute Bewertung ────────────────

func _t01_no_rating() -> void:
	var plus := 0
	var minus := 0
	var sum := 0.0
	var n := 400
	var cr := Creature.new()
	cr.metabolism.setup(15.0, 0.5, db.config("life"))
	for s in n:
		cr.personality = Personality.generate(9000 + s, db.config("mind"))
		var t0 := float(AppearanceSystem.first_impression(cr, c)["t0"])
		sum += t0
		var full := clampf(float(c["gain"]) * t0, -1.0, 1.0)
		if full >= float(c["category_from"]):
			plus += 1
		elif full <= -float(c["category_from"]):
			minus += 1
	_check("V13 Dasselbe ungewohnte Aussehen, %d verschiedene Betrachter: %d empfinden Bewunderung, %d Abscheu, %d nehmen es nur wahr; Mittel %+.3f (keine Schlagseite)" % [n, plus, minus, n - plus - minus, sum / n],
		plus > n / 6 and minus > n / 6 and absf(sum / n) < 0.04 and absf(float(plus - minus)) / n < 0.12)
	# Dasselbe Wesen, verschiedene Auffälligkeiten gleicher Stärke → dieselbe Haltung
	var life := _env(3)
	var ids := _ids(life)
	var mats := life.sim.materials
	var a: Creature = life.ctx.creatures[ids[0]]
	var vals := {}
	for m in ["stone", "copper", "wood"]:
		var k := AppearanceSystem.new_looks(600.0)
		var lk := {"num": {}, "skin": [0.6, -0.1, 0.1], "mat": {m: 0.1}, "where": {m: ["brust"]}, "sig": m}
		vals[m] = float(AppearanceSystem.distinct(k, lk, false, c, mats)["d"])
	_check("V13 Stein, Kupfer und Holz an derselben Stelle fallen gleich stark auf (%s) – kein Material gilt als schön oder hässlich" % str(vals), vals["stone"] == vals["copper"] and vals["copper"] == vals["wood"] and vals["stone"] > 0.9)
	# Hell und dunkel gleich weit vom Gewohnten → gleich auffällig
	var k2 := AppearanceSystem.new_looks(600.0)
	k2["w"] = 600.0
	k2["skin"] = [0.6, -0.1, 0.1, 0.0004]
	var hell := float(AppearanceSystem.distinct(k2, {"num": {}, "skin": [0.8, -0.1, 0.1], "mat": {}, "where": {}}, true, c, mats)["d"])
	var dunkel := float(AppearanceSystem.distinct(k2, {"num": {}, "skin": [0.4, -0.1, 0.1], "mat": {}, "where": {}}, true, c, mats)["d"])
	var signed: Array = []
	for f in c["features"]:
		for key in c["features"][f]:
			if not str(key) in ["min_dev", "weight", "high", "low"] or (c["features"][f][key] is float and float(c["features"][f][key]) < 0.0):
				signed.append("%s.%s" % [f, key])
	_check("V13 Hellere und dunklere Haut fallen gleich stark auf (%.3f / %.3f); in der Konfiguration hat kein Merkmal ein Vorzeichen" % [hell, dunkel], absf(hell - dunkel) < 1e-9 and hell > 0.3 and signed.is_empty(), str(signed))
	_check("V13 Persönlichkeit ist unabhängig vom eigenen Körper: derselbe Startwert ergibt mit anderer Hautfarbe dieselben Werte", JSON.stringify(Personality.generate(a.plan_seed, db.config("mind")).to_dict()) == JSON.stringify(a.personality.to_dict()))


# ── V14: gewohnt ist, was man kennt ────────────────

func _t02_norm() -> void:
	var mats: MaterialRegistry = _env(2).sim.materials
	var usual := {"num": {"groesse": 0.85, "beine": 0.37, "blattzahl": 2.0, "blattgroesse": 0.2}, "skin": AppearanceSystem._lab("#2e7d32"), "leaf": AppearanceSystem._lab("#81c784"),
		"shape": "rund", "mat": {}, "where": {}}
	var odd := usual.duplicate(true)
	odd["num"]["groesse"] = 1.05
	odd["skin"] = AppearanceSystem._lab("#c62828")
	var k := AppearanceSystem.new_looks(600.0)
	var d_first := float(AppearanceSystem.distinct(k, odd, true, c, mats)["d"])
	for i in 100:
		AppearanceSystem.learn(k, usual, 3.0, true, c)
	var r := AppearanceSystem.distinct(k, odd, true, c, mats)
	var d_usual := float(AppearanceSystem.distinct(k, usual, true, c, mats)["d"])
	_check("V14 Wer 300 s lang nur seinesgleichen gesehen hat, dem fällt ein großes rotes Wesen auf (%.2f: %s), das Gewohnte nicht (%.2f); wer noch nichts kennt, findet nichts sonderbar (%.2f)" % [float(r["d"]), ", ".join(r["why"]), d_usual, d_first],
		float(r["d"]) > 0.8 and "ungewohnte Hautfarbe" in r["why"] and "ungewohnt groß" in r["why"] and d_usual < 0.01 and d_first == 0.0)
	# Wird das Ungewohnte häufig, ist es normal
	for i in 200:
		AppearanceSystem.learn(k, odd if i % 2 == 0 else usual, 3.0, true, c)
	var d_mixed := float(AppearanceSystem.distinct(k, odd, true, c, mats)["d"])
	_check("V14 Ist jedes zweite Wesen so, fällt es nicht mehr auf (%.2f → %.2f)" % [float(r["d"]), d_mixed], d_mixed < 0.1)
	# Fremdteile: selten → auffällig, üblich → normal
	var cu := usual.duplicate(true)
	cu["mat"] = {"copper": 0.1}
	cu["where"] = {"copper": ["brust"]}
	var k3 := AppearanceSystem.new_looks(600.0)
	var d1 := float(AppearanceSystem.distinct(k3, cu, false, c, mats)["d"])
	for i in 400:
		AppearanceSystem.learn(k3, cu, 3.0, false, c)
	var d2 := float(AppearanceSystem.distinct(k3, cu, false, c, mats)["d"])
	_check("V14 Kupfer an der Brust: beim ersten Anblick ungewohnt (%.2f); wer 1200 s lang nur Kupferträger sieht, findet es üblich (%.2f)" % [d1, d2], d1 > 0.9 and d2 < 0.1)
	# Alpha 1.9 (D23): unter lauter Kupferträgern fällt auf, wer keines trägt; bei halb und halb niemand
	var bare := AppearanceSystem.distinct(k3, usual, false, c, mats)
	var k4 := AppearanceSystem.new_looks(600.0)
	for i in 400:
		AppearanceSystem.learn(k4, cu if i % 2 == 0 else usual, 3.0, false, c)
	var half := float(AppearanceSystem.distinct(k4, usual, false, c, mats)["d"])
	_check("V14 Unter lauter Kupferträgern fällt auf, wer keines trägt (%.2f: %s); bei halb und halb niemand (%.2f)" % [float(bare["d"]), ", ".join(bare["why"]), half],
		float(bare["d"]) > 0.4 and "ohne Kupfer" in bare["why"] and half < 0.01)
	_check("V14 An jeden Einzelnen gewöhnt man sich: Neuheit nach 0 / 900 / 3600 s Anblick %.2f / %.2f / %.2f" % [AppearanceSystem.habit(0.0, c), AppearanceSystem.habit(900.0, c), AppearanceSystem.habit(3600.0, c)],
		AppearanceSystem.habit(0.0, c) == 1.0 and AppearanceSystem.habit(900.0, c) < 0.6 and AppearanceSystem.habit(3600.0, c) < 0.25)


# ── V15: nur Sichtbares ────────────────────────────

func _t03_visible_only() -> void:
	var life := _env(3)
	var ids := _ids(life)
	var a: Creature = life.ctx.creatures[ids[0]]
	var s0 := str(AppearanceSystem.look(a, life.ctx)["sig"])
	a.base_genes["toughness"] = 1.3
	a.base_genes["basal_factor"] = 0.8
	a.base_genes["skin_color"] = "ff0000"          # Gen geändert, Körper nicht
	a.refresh_body(life.ctx)
	var s1 := str(AppearanceSystem.look(a, life.ctx)["sig"])
	_check("V15 Verborgene Gene fallen nicht auf: Aussehen unverändert, solange sich der Körper nicht ändert (Prompt 4 §8)", s0 == s1)
	a.plan.remove_forearm("l")
	a.refresh_body(life.ctx)
	var lk := AppearanceSystem.look(a, life.ctx)
	_check("V15 Ein fehlender Unterarm gilt nicht als ungewohntes Aussehen (Verletzungen haben eigene Ereignisse)", str(lk["sig"]) == s1 and (lk["mat"] as Dictionary).is_empty())


# ── V16: Teile einbauen und ausbauen (Göttermenü) ───

func _t04_build_in() -> void:
	var life := _env(3)
	var ctx := life.ctx
	var ids := _ids(life)
	var a: Creature = ctx.creatures[ids[0]]
	var view := CreatureGenerator.build_view(a.plan, life.sim.materials, 0.02)
	var h0 := a.metabolism.hunger()
	var cap0 := a.metabolism.energy_capacity_j
	var m0 := a.mass_kg
	var v0 := a.speed_m_s(ctx)
	var pre := GodCommands.prepare(ctx, {"kind": "build_in", "target_id": a.id, "slot": "brust", "material_id": "stone"})
	var r := _build(life, a, "brust", "stone")
	view.rebuild()
	var pid := str(r["record"]["result"]["part"]) if r["ok"] else ""
	var kg := a.plan.part_mass(pid, life.sim.materials) if pid != "" else 0.0
	_check("V16 Göttermenü „Teil einbauen“: Stein an der Brust, %.2f kg, sichtbar im Körper; Masse %.2f → %.2f kg; Vorschau nennt Nutzen und Kosten" % [kg, m0, a.mass_kg],
		r["ok"] and view.meshes.has(pid) and absf(a.mass_kg - m0 - kg) < 1e-9 and kg > 0.5 and str(pre["text"]).contains("Nutzen") and str(pre["text"]).contains("Kosten"), str(pre["text"]).replace("\n", " | "))
	_check("V16 Fremdteile leben nicht: Hunger (%.4f) und Energiespeicher unverändert, gebucht als göttliche Zufuhr (%.2f kg)" % [a.metabolism.hunger(), float(ctx.interventions.totals["material_kg"].get("stone", 0.0))],
		a.metabolism.hunger() == h0 and a.metabolism.energy_capacity_j == cap0 and absf(float(ctx.interventions.totals["material_kg"].get("stone", 0.0)) - kg) < 1e-9)
	_check("V16 Kosten: Tempo %.3f → %.3f m/s (× Lebendmasse ÷ Gesamtmasse)" % [v0, a.speed_m_s(ctx)], absf(a.speed_m_s(ctx) / v0 - m0 / a.mass_kg) < 1e-9)
	# Bewegung kostet mehr, der Grundumsatz nicht
	var b1 := Metabolism.new()
	b1.setup(10.0, 0.5, ctx.cfg)
	var b2 := Metabolism.new()
	b2.setup(10.0, 0.5, ctx.cfg)
	b1.step(1.0, 10.0, 0, 1.0, 0.0, 0.0, ctx.cfg)
	b2.step(1.0, 10.0, 0, 1.0, 0.0, 0.0, ctx.cfg, 5.0)
	_check("V16 Stoffwechsel: 5 kg Fremdteile auf 10 kg Körper erhöhen den Bewegungsaufwand × %.2f, den Grundumsatz nicht" % (b2.totals["move_j"] / b1.totals["move_j"]),
		absf(b2.totals["move_j"] / b1.totals["move_j"] - 1.5) < 1e-9 and b1.totals["basal_j"] == b2.totals["basal_j"])
	var again := _build(life, a, "brust", "copper")
	var no_arm := _build(life, a, "unterarm_l", "copper")
	var sand := _build(life, a, "stirn", "sand")
	_check("V16 Abgewiesen mit Grund: belegte Stelle (%s), vorhandener Unterarm, Material Sand" % str(again["message"]), not again["ok"] and not no_arm["ok"] and not sand["ok"])
	var heavy := true
	var msg := ""
	for s in ["stirn", "arm_l", "arm_r", "bein_l", "bein_r"]:
		_build(life, a, s, "copper")
	var t := _build(life, a, "brust", "copper")
	var out := life.ctx.interventions.execute({"kind": "take_out", "target_id": a.id, "slot": "brust"})
	var piece: MaterialPiece = ctx.material_pieces.get(int(out["record"]["result"]["piece"]), null) if out["ok"] else null
	heavy = a.foreign_kg <= a.living_kg() * float(BodyInlay.cfg(ctx)["max_ratio"]) + 1e-9
	msg = "Fremdteile %.1f kg auf %.1f kg Körper" % [a.foreign_kg, a.living_kg()]
	_check("V16 Ausbauen: das Teil liegt als Stück mit derselben Masse da (%.3f kg = %.3f kg); mehrere Teile zugleich möglich (%s)" % [piece.mass_kg if piece != null else -1.0, kg, msg],
		not t["ok"] and out["ok"] and piece != null and absf(piece.mass_kg - kg) < 1e-9 and heavy and a.plan.foreign_ids().size() == 5)
	var problems := life.audit()
	_check("V16 Konsistenzprüfung nach Ein- und Ausbau ohne Befund", problems.is_empty(), "; ".join(problems))
	view.free()


# ── V17: Schutz und Bruch ──────────────────────────

func _t05_shield() -> void:
	var life := _env(4)
	var ctx := life.ctx
	var ids := _ids(life)
	var dmg := {}
	var left := {}
	for i in 4:
		var cr: Creature = ctx.creatures[ids[i]]
		var m: String = ["", "wood", "copper", "stone"][i]
		if m != "":
			_build(life, cr, "brust", m)
		var r := cr.health.damage_part(cr.plan, "torso", 0.3, "Test: Stoß", ctx.now(), true)
		dmg[m if m != "" else "ohne"] = snappedf(cr.health.damage_of("torso"), 0.001)
		left[m if m != "" else "ohne"] = snappedf(cr.health.damage_of(cr.plan.inlay_on("torso")), 0.001) if m != "" else 0.0
		if m == "stone":
			_check("V17 Hartes schützt besser, Sprödes nutzt sich ab: Stoß 0,30 → Schaden %s; Abnutzung des Teils %s" % [str(dmg), str(left)],
				float(dmg["ohne"]) == 0.3 and float(dmg["wood"]) < 0.3 and float(dmg["copper"]) < float(dmg["wood"]) and float(dmg["stone"]) < float(dmg["copper"]) and float(left["stone"]) > float(left["copper"]) * 3.0 and float(r["absorbed"]) > 0.1)
	var st: Creature = ctx.creatures[ids[3]]
	var t0 := st.health.damage_of("torso")
	st.health.damage_part(st.plan, "torso", 0.1, "Test: Gift", ctx.now())
	_check("V17 Gegen Gift, Hitze und Mangel hilft ein Panzer nicht (Schaden +%.2f)" % (st.health.damage_of("torso") - t0), absf(st.health.damage_of("torso") - t0 - 0.1) < 1e-9)
	st.health.part_damage.erase("torso")
	var pid := st.plan.inlay_on("torso")
	var kg := st.plan.part_mass(pid, life.sim.materials)
	var n0 := ctx.material_pieces.size()
	var hits := 0
	var broken: Array = []
	while broken.is_empty() and hits < 20:
		hits += 1
		var r2 := st.health.damage_part(st.plan, "torso", 0.3, "Test: Stoß", ctx.now(), true)
		st.health.part_damage.erase("torso")
		broken = r2["broken"]
	BodyInlay.drop_broken(ctx, st, broken)
	st.refresh_body(ctx)
	var kg2 := 0.0
	for id in ctx.material_pieces:
		if str((ctx.material_pieces[id] as MaterialPiece).origin).begins_with("zerbrochen"):
			kg2 += (ctx.material_pieces[id] as MaterialPiece).mass_kg
	_check("V17 Stein zerbricht nach %d weiteren Stößen und fällt ab: kein Teil mehr am Körper, %.3f von %.3f kg liegen am Boden" % [hits, kg2, kg], broken == [pid] and not st.plan.is_present(pid) and st.foreign_kg == 0.0 and ctx.material_pieces.size() == n0 + 1 and absf(kg - kg2) < 1e-9)


# ── V18: nicht vererbt, nie Biomasse ───────────────

func _t06_not_inherited() -> void:
	var life := LifeSimulation.new()
	var sim := Simulation.new()
	var world := VoxelWorld.new()
	var objs := Node3D.new()
	sim.initialize()
	sim.set_physics_process(false)
	world.set_physics_process(false)
	sc.nodes.append_array([sim, world, objs])
	life.setup(sim, db, world, objs, AIService.disabled())
	sc.lives.append(life)
	life.new_game(12345, "lichtung_jahreslauf")
	var ctx := life.ctx
	var tm: LifeTreeModule = ctx.life_trees
	var t: LifeTree = tm.trees[0]
	var ids := _ids(life)
	for cid in ids:
		(ctx.creatures[cid] as Creature).behavior_enabled = false
	var a: Creature = ctx.creatures[ids[0]]
	_build(life, a, "brust", "copper")
	_build(life, a, "arm_l", "copper")
	var g0 := JSON.stringify(a.base_genes)
	var kids := 0
	var foreign := 0
	for s in 12:
		var k := InheritanceSystem.compose(t, 8000 + s, ctx)
		if k["ok"]:
			kids += 1
			foreign += (k["plan"] as BodyPlan).foreign_ids().size()
	_check("V18 Kupfer an Brust und Arm wird nicht vererbt: %d Baupläne, %d Fremdteile, Gene unverändert (Prompt 7 §3)" % [kids, foreign], kids == 12 and foreign == 0 and JSON.stringify(a.base_genes) == g0)
	# Toter Arm mit Kupferreif ins Wurzelbeet
	var ring := a.plan.inlay_on("arm_l_upper")
	var ring_kg := a.plan.part_mass(ring, sim.materials)
	a.position = ReproductionSystem.release_position(t, ctx, 0)
	a.die("Test (Anderssein)", ctx)
	var tissue := 0.0
	for pid in ["arm_l_upper", "arm_l_lower", "hand_l"]:
		tissue += a.plan.part_mass(pid, sim.materials)
	var bed0 := float(t.book["bed_dm"])
	tm.take_part(t, a, "arm_l_upper")
	var piece_kg := 0.0
	for id in ctx.material_pieces:
		if (ctx.material_pieces[id] as MaterialPiece).material_id == "copper":
			piece_kg += (ctx.material_pieces[id] as MaterialPiece).mass_kg
	_check("V18 Arm mit Kupferreif ins Wurzelbeet: nur das Gewebe wird Biomasse (+%.4f kg TM), der Reif bleibt als Stück liegen (%.3f = %.3f kg) – Prompt 7 §6" % [float(t.book["bed_dm"]) - bed0, piece_kg, ring_kg],
		absf(float(t.book["bed_dm"]) - bed0 - tissue * 0.25) < 1e-9 and absf(piece_kg - ring_kg) < 1e-9)
	var act := GameAction.new()
	act.type = "deposit_biological_part"
	act.actor_id = int(ids[1])
	act.target_id = a.id
	act.params = {"part": a.plan.inlay_on("torso")}
	(ctx.creatures[ids[1]] as Creature).position = a.position + Vector3(0.6, 0, 0)
	var v := ctx.executor.impls["deposit_biological_part"].validate_start(act, ctx) as ActionResult
	_check("V18 Eine Kupfereinlage selbst nimmt das Beet nicht an: %s" % v.message, not v.ok and v.code == "not_biological")


# ── V19: zwei Charaktere, ein Anblick ──────────────

func _t07_two_characters() -> void:
	var life := _env(4)
	var ctx := life.ctx
	var ids := _ids(life)
	var x: Creature = ctx.creatures[ids[0]]      # bekommt Kupfer
	var bold: Creature = ctx.creatures[ids[1]]
	var shy: Creature = ctx.creatures[ids[2]]
	_character(bold, 0.9, 0.15)
	_character(shy, 0.15, 0.9)
	for i in ids.size():
		sc.set_hunger(ctx.creatures[ids[i]], 0.3)
	sc.place(life, x, sc.center(life) + Vector3(9, 0, 9))
	_pair(life, x, bold, 2.0)
	_pair(life, x, shy, 2.6)
	sc.run(life, 6.0)
	var before := _regard(bold, x).is_empty() and _regard(shy, x).is_empty()
	_build(life, x, "brust", "copper")
	sc.run(life, 45.0)
	var rb := _regard(bold, x)
	var rs := _regard(shy, x)
	_check("V19 Derselbe Anblick, zwei Charaktere: neugierig → %s %+.2f, vorsichtig → %s %+.2f (vorher fiel nichts auf)" % [AppearanceSystem.label(str(rb.get("cat", ""))), float(rb.get("r", 0.0)), AppearanceSystem.label(str(rs.get("cat", ""))), float(rs.get("r", 0.0))],
		before and str(rb.get("cat", "")) == AppearanceSystem.ADMIRE and str(rs.get("cat", "")) == AppearanceSystem.AVERSE and str(rb["why"]).contains("Kupfer (Brust)"), AppearanceSystem.text(rb, c) if not rb.is_empty() else "")
	# Jetzt entscheiden beide selbst (Verhalten an); die Haltung wird sichtbar
	for cr in [bold, shy]:
		cr.behavior_enabled = true
	var seen := {}
	var min_d := INF
	var end_d := 0.0
	for i in int(90.0 / DT):
		life.step(DT)
		for cr in [bold, shy]:
			seen["%s:%s" % ["neugierig" if cr == bold else "vorsichtig", cr.behavior_state]] = true
		if i % 60 == 0:
			min_d = minf(min_d, ctx.distance_xz(shy.position, x.position))
	end_d = ctx.distance_xz(shy.position, x.position)
	var shown := {}
	for e in life.sim.event_log.all_entries():
		if str(e["type"]) == "regard_shown":
			shown[int(e["ids"][0])] = str(e["data"]["haltung"])
	# Ein mittlerer Charakter hat keine Haltung – dass er es bemerkt, sieht man trotzdem: er staunt genau einmal
	var mid: Creature = ctx.creatures[ids[3]]
	_character(mid, 0.5, 0.5)
	sc.set_hunger(mid, 0.45)
	_pair(life, x, mid, 2.2)
	mid.behavior_enabled = true
	sc.run(life, 60.0)
	var wonders := life.sim.event_log.all_entries().filter(func(e): return str(e["type"]) == "regard_shown" and int(e["ids"][0]) == mid.id)
	_check("V19 Mittlerer Charakter: bemerkt es, staunt genau einmal, keine Haltung (%+.2f)" % float(_regard(mid, x).get("r", 0.0)),
		wonders.size() == 1 and str(wonders[0]["data"]["haltung"]) == AppearanceSystem.WONDER and str(_regard(mid, x).get("cat", "x")) == "", str(wonders.map(func(e): return e["data"]["haltung"])))
	_check("V19 Beide zeigen es von selbst: der eine bewundert, der andere schaudert und hält Abstand (am Ende %.1f m)" % end_d,
		shown.get(bold.id, "") == AppearanceSystem.ADMIRE and shown.get(shy.id, "") == AppearanceSystem.AVERSE and seen.has("vorsichtig:hält_abstand"), str(seen.keys()))
	var bad := life.sim.event_log.all_entries().filter(func(e): return str(e["type"]) in ["creature_died", "injury_visible"])
	_check("V19 Abscheu führt nicht zu Gewalt: niemand verletzt oder tot (Prompt 10 §2)", bad.is_empty() and x.health.part_damage.is_empty())
	_check("V19 Das Wesen merkt selbst, dass es anders ist: %s" % AppearanceSystem.self_text(x), float(x.looks.get("self", {}).get("d", 0.0)) >= float(c["notice"]) and life.sim.event_log.count_type("feels_different") == 1)


# ── V20: Erfahrung überwiegt ───────────────────────

func _t08_experience() -> void:
	var life := _env(9)
	var ctx := life.ctx
	var ids := _ids(life)
	var x: Creature = ctx.creatures[ids[0]]
	var y: Creature = ctx.creatures[ids[3]]
	var shy: Creature = ctx.creatures[ids[1]]
	_character(shy, 0.3, 0.75)
	sc.place(life, x, sc.center(life) + Vector3(9, 0, 9))
	_pair(life, x, shy, 1.8)
	_pair(life, shy, y, 2.4)
	for i in [2, 4, 5, 6, 7, 8]:          # gewöhnliche Wesen ringsum: Kupfer bleibt für den Betrachter selten
		_pair(life, shy, ctx.creatures[ids[i]], 2.6 + 0.3 * i)
	_build(life, x, "brust", "copper")
	_build(life, y, "brust", "copper")
	sc.run(life, 60.0)
	var r0 := float(_regard(shy, x).get("r", 0.0))
	var y0 := float(_regard(shy, y).get("r", 0.0))
	var steps: Array = [snappedf(r0, 0.01)]
	for h in 7:
		var o := Observation.new()
		o.observer_id = shy.id
		o.t = ctx.now()
		o.event_type = "food_given"
		o.actor_id = x.id
		o.target_id = shy.id
		o.position = shy.position
		LearningSystem.on_observation(shy, o, ctx)
		sc.run(life, 40.0)
		steps.append(snappedf(float(_regard(shy, x).get("r", 0.0)), 0.01))
	var r1 := float(_regard(shy, x).get("r", 0.0))
	var y1 := float(_regard(shy, y).get("r", 0.0))
	_check("V20 Gute Erfahrungen drehen Abscheu um: nach jeder Hilfe %s (Prompt 10, Prüfpunkt 8)" % str(steps), r0 <= -0.25 and r1 >= 0.0 and r1 > r0 + 0.3)
	_check("V20 Die Erfahrung mit einem Einzelnen gilt nicht automatisch für alle mit Kupfer: anderes Kupferwesen %+.2f → %+.2f, geholfen hat %+.2f (Prompt 10 §10)" % [y0, y1, r1], y0 <= -0.25 and y1 <= -0.25 and r1 > 0.25)
	_check("V20 Vertrauen und Haltung sind getrennt: Vertrauen %.2f, Haltung %+.2f" % [shy.relations.trust(x.id), r1], shy.relations.trust(x.id) > 0.75)


func _t09_social_and_self() -> void:
	var life := _env(4)
	var ctx := life.ctx
	var ids := _ids(life)
	var x: Creature = ctx.creatures[ids[0]]
	var w: Creature = ctx.creatures[ids[1]]
	var f: Creature = ctx.creatures[ids[2]]
	_character(w, 0.5, 0.5)
	sc.set_hunger(w, 0.5)
	sc.place(life, x, sc.center(life) + Vector3(9, 0, 9))
	_pair(life, x, w, 2.0)
	_build(life, x, "brust", "stone")
	sc.run(life, 20.0)
	var g := _regard(w, x)
	w.relations.ensure(w, f, ctx.now(), ctx.mind_cfg)
	var say := func(actor: Creature, target: Creature, watcher: Creature, haltung: String) -> void:
		var o := Observation.new()
		o.observer_id = watcher.id
		o.t = ctx.now()
		o.event_type = "regard_shown"
		o.actor_id = actor.id
		o.target_id = target.id
		o.position = target.position
		o.consequences = {"haltung": haltung, "stärke": 0.8}
		LearningSystem.on_observation(watcher, o, ctx)
	w.relations.rel[f.id]["alpha"] = 1.0
	w.relations.rel[f.id]["beta"] = 6.0          # misstraut f
	say.call(f, x, w, "abscheu")
	var s_low := float(g["social"])
	w.relations.rel[f.id]["alpha"] = 9.0
	w.relations.rel[f.id]["beta"] = 1.0          # vertraut f
	say.call(f, x, w, "abscheu")
	var s_high := float(g["social"])
	for i in 30:
		say.call(f, x, w, "abscheu")
	_check("V20 Was andere zeigen, färbt ab – nach Vertrauen: Misstrauen %.2f, Vertrauen %.2f; auch 30-mal höchstens %.2f" % [s_low, s_high, float(g["social"])],
		s_low == 0.0 and s_high < -0.05 and absf(float(g["social"])) <= float(c["social_max"]) + 1e-9)
	var approach := func(cr: Creature) -> float:
		for o in DecisionSystem.evaluate(cr, ctx):
			if o["id"] == "approach":
				return float(o["u"])
		return 0.0
	sc.set_hunger(x, 0.2)
	_pair(life, x, f, 3.4)
	sc.run(life, 2.0)
	var u0: float = approach.call(x)
	for i in 4:
		say.call(w, x, x, "abscheu")
	var e1 := AppearanceSystem.esteem(x)
	var u1: float = approach.call(x)
	for i in 12:
		say.call(f, x, x, "bewunderung")
	var e2 := AppearanceSystem.esteem(x)
	var u2: float = approach.call(x)
	_check("V20 Wer gemieden wird, zieht sich zurück; wer bewundert wird, geht eher auf andere zu: Selbstbild %+.2f / %+.2f, Nutzwert „Annähern“ %.3f / %.3f / %.3f" % [e1, e2, u1, u0, u2], e1 < -0.3 and e2 > 0.1 and u1 < u0 and u2 > u1)


# ── V20: Bedürfnisse gehen vor ─────────────────────

func _t10_needs_first() -> void:
	var life := _env(3)
	var ctx := life.ctx
	var ids := _ids(life)
	var x: Creature = ctx.creatures[ids[0]]
	var shy: Creature = ctx.creatures[ids[1]]
	_character(shy, 0.1, 0.95)
	sc.place(life, x, sc.center(life) + Vector3(9, 0, 9))
	_pair(life, x, shy, 2.0)
	sc.set_hunger(shy, 0.2)
	_build(life, x, "stirn", "stone")
	sc.run(life, 60.0)
	var pick := func(h: float) -> Dictionary:
		sc.set_hunger(shy, h)
		var u := {}
		for o in DecisionSystem.evaluate(shy, ctx):
			if str(o["id"]) in ["show_regard", "keep_distance"]:
				u[o["id"]] = snappedf(float(o["u"]), 0.001)
		return u
	var sated: Dictionary = pick.call(0.2)
	var hungry: Dictionary = pick.call(0.7)
	var critical: Dictionary = pick.call(0.9)
	_check("V20 Bedürfnisse gehen vor: Nutzwerte satt %s, hungrig %s, kritisch hungrig %s" % [str(sated), str(hungry), str(critical)],
		sated.has("show_regard") and sated.has("keep_distance") and float(hungry.get("show_regard", 0.0)) < float(sated["show_regard"]) and critical.is_empty())


# ── V8/V13: „Lichtung“ ohne Fremdteile unverändert ──

func _t11_lichtung() -> void:
	var life := _env(12)
	for cid in life.ctx.creatures:
		life.ctx.creatures[cid].behavior_enabled = true
	sc.run(life, 40.0)
	var touched := 0
	for cid in life.ctx.creatures:
		var cr: Creature = life.ctx.creatures[cid]
		if not cr.looks.is_empty() or cr.to_dict()["mind"].has("looks"):
			touched += 1
		for o in cr.relations.rel:
			if cr.relations.rel[o].has("regard") or cr.relations.rel[o].has("shown_me"):
				touched += 1
	_check("V13 „Lichtung“ (Profil statisch) ohne Fremdteile: kein Wesen führt neue Daten – Verhalten und Spielstand wie bisher (Gleichheitsnachweis)", touched == 0 and not AppearanceSystem.active(life.ctx))


# ── V7: Speichern und Laden ────────────────────────

func _t12_save_load() -> void:
	var life := LifeSimulation.new()
	var sim := Simulation.new()
	var world := VoxelWorld.new()
	var objs := Node3D.new()
	sim.initialize()
	sim.set_physics_process(false)
	world.set_physics_process(false)
	sc.nodes.append_array([sim, world, objs])
	life.setup(sim, db, world, objs, AIService.disabled())
	sc.lives.append(life)
	life.new_game(12345, "lichtung_jahreslauf")
	var ids := _ids(life)
	var a: Creature = life.ctx.creatures[ids[0]]
	var b: Creature = life.ctx.creatures[ids[1]]
	_character(b, 0.9, 0.1)
	for cr in [a, b]:
		cr.behavior_enabled = false
	_pair(life, a, b, 2.0)
	_build(life, a, "brust", "copper")
	_build(life, a, "stirn", "stone")
	a.health.damage_part(a.plan, "torso", 0.1, "Test: Stoß", life.ctx.now(), true)
	sc.run(life, 30.0)
	var path := "user://test_appearance_save.json"
	SaveManager.save(life, path)
	var before := {"a": a.to_dict(), "b": b.to_dict()}
	var l2 := LifeSimulation.new()
	var s2 := Simulation.new()
	var w2 := VoxelWorld.new()
	var o2 := Node3D.new()
	s2.initialize()
	s2.set_physics_process(false)
	w2.set_physics_process(false)
	sc.nodes.append_array([s2, w2, o2])
	l2.setup(s2, db, w2, o2, AIService.disabled())
	sc.lives.append(l2)
	var r := SaveManager.load_into(l2, path)
	var ok := bool(r.get("ok", false))
	var diff := ""
	if ok:
		for k in ["plan", "health", "metabolism"]:
			diff += TestTechnology.first_diff(TestWorldLarge._n(before["a"][k]), TestWorldLarge._n(l2.ctx.creatures[a.id].to_dict()[k]), k)
		for k in ["looks", "relations"]:
			diff += TestTechnology.first_diff(TestWorldLarge._n(before["b"]["mind"][k]), TestWorldLarge._n(l2.ctx.creatures[b.id].to_dict()["mind"][k]), k)
	_check("V7 Speichern/Laden: Fremdteile mit Abnutzung, Gewohnheitsbild, Haltung und Selbstbild bleiben gleich", ok and diff == "" and before["b"]["mind"].has("looks") and not _regard(b, a).is_empty() and l2.ctx.foreign_bodies.has(a.id), str(r.get("message", "")) + diff)
	TestClimate._remove_with_backups(path)
	# Echter Spielstand aus Alpha 1.6 mit Kupferprothese: dort zählte das Metall noch zum Energiespeicher
	var fx := "res://tests/fixtures/save_v6_alpha16_prothese.json"
	var l3 := LifeSimulation.new()
	var s3 := Simulation.new()
	var w3 := VoxelWorld.new()
	var o3 := Node3D.new()
	s3.initialize()
	s3.set_physics_process(false)
	w3.set_physics_process(false)
	sc.nodes.append_array([s3, w3, o3])
	l3.setup(s3, db, w3, o3, AIService.disabled())
	sc.lives.append(l3)
	var tmp := "user://saves/_test_prothese16.json"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	DirAccess.copy_absolute(ProjectSettings.globalize_path(fx), ProjectSettings.globalize_path(tmp))
	var r3 := SaveManager.load_into(l3, tmp)
	var worn := 0
	var good := true
	if r3.get("ok", false):
		for cid in l3.ctx.creatures:
			var cr: Creature = l3.ctx.creatures[cid]
			if cr.foreign_kg > 0.0:
				worn += 1
				var want := cr.living_kg() * float(db.config("life")["metabolism"]["energy_capacity_j_per_kg"])
				good = good and absf(cr.metabolism.energy_capacity_j - want) < 1e-6 and absf(cr.metabolism.energy_balance_error()) < 1e-6 * want
		sc.run(l3, 2.0)
	_check("V7 Echter Spielstand aus Alpha 1.6 mit Prothesen lädt: %d Wesen, Speicher nur noch aus lebendem Gewebe, Energiebilanz geschlossen, läuft ohne Befund weiter" % worn, r3.get("ok", false) and worn >= 1 and good and l3.audit().is_empty(), str(r3.get("message", "")) + "; ".join(l3.audit()) if r3.get("ok", false) else str(r3.get("message", "")))
	TestClimate._remove_with_backups(tmp)


# ── V11: Gesten ────────────────────────────────────

func _t13_gestures() -> void:
	var mats: MaterialRegistry = _env(2).sim.materials
	var icfg: Dictionary = db.config("creature_defaults")["inlays"]
	var ok := true
	var worst := 0.0
	var moved := {}
	for v in 3:
		var p := CreatureGenerator.generate(1001 + v, db)
		for s in icfg["slots"]:
			ok = ok and bool(p.attach_inlay(str(s), ["stone", "copper", "wood"][v], mats, icfg)["ok"])
		if v == 2:
			p.remove_forearm("l")
		ok = ok and p.validate(mats).is_empty()
		var view := CreatureGenerator.build_view(p, mats, 0.02)
		var y0 := TestInheritance._sole_y(view)
		for anim in ["admire", "recoil", "wonder", "walk", "eat", "strike"]:
			var r := view.animator.request(anim)
			ok = ok and r["ok"]
			for i in 25:
				view.animator.update(0.1)
				if anim in ["admire", "recoil", "wonder"]:
					worst = maxf(worst, absf(TestInheritance._sole_y(view) - y0))
					for q in view.animator.used_part_ids():
						moved[q] = true
		view.free()
	_check("V11 Körper mit Fremdteilen an allen 6 Stellen: gültig, sichtbar, alle Bewegungen laufen; neue Gesten „Bewunderung“, „Zurückschrecken“ und „Staunen“ lassen die Füße am Boden (höchstens %.0f mm)" % (worst * 1000.0),
		ok and worst <= 0.045 and moved.has("torso") and moved.has("head") and moved.has("arm_r_upper"))
