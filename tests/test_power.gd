class_name TestPower
extends TestSociety
## Abnahmetests Alpha 1.14, Teil 2 – Entscheidung D23 des Nutzers (Plan S21–S26): Einfluss, eigene Linie („nur Kupferwesen“ / „zurück zum
## Ursprung“), Opferung am Lebensbaum, Widerstand und Rückkehr. Szenarien auf „Lichtung im Jahreslauf“ mit gestellten Beziehungen; was die
## Wesen daraus machen, rechnet das Spiel. Spontanes Vorkommen misst nur der Beobachtungslauf.

func run_all(p_only: String = "") -> Array:
	only = p_only
	results.clear()
	notes.clear()
	db = DefinitionDB.new()
	db.load_all()
	sc = MindScenarios.new(db)
	for f in [_m01_influence, _m02_wish, _m03_line, _m04_copper_to_tree, _m05_sacrifice, _m06_resistance, _m07_origin, _m08_split, _m09_save, _m10_no_effect, _m11_self_built, _m12_adapt]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		var t0 := Time.get_ticks_msec()
		f.call()
		print("  Macht-Test: %s (%.1f s)" % [str(f.get_method()), float(Time.get_ticks_msec() - t0) / 1000.0])
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Macht 1.14] " + name, "ok": ok, "detail": detail})


## Spiel mit n Wesen auf der „Lichtung im Jahreslauf“ (Lebensbaum mit Nachwuchs), Verhalten aus, alle satt.
func _world(n: int) -> LifeSimulation:
	var life := _env()
	life.sim.settings["initial_population"] = n
	life.start_choice = n
	life.new_game(12345, "lichtung_jahreslauf")
	for cid in life.ctx.creatures:
		var cr: Creature = life.ctx.creatures[cid]
		cr.behavior_enabled = false
		cr.metabolism.energy_j = cr.metabolism.energy_capacity_j
		cr.metabolism.start_energy_j = cr.metabolism.energy_j
	return life


## Gemeinschaft aus allen Wesen, einander bekannt.
func _group(life: LifeSimulation, crs: Array) -> int:
	var soc := _soc(life)
	var gid := int(soc.groups.found(crs[0], ["nahrung"], "Baumgruppe")["group"])
	for m in crs:
		soc.groups.groups[gid]["members"][m.id] = GroupMembership.record(m.id, life.ctx.now(), "test", crs[0].id)
		for o in crs:
			if o.id != m.id:
				m.relations.ensure(m, o, life.ctx.now(), life.ctx.mind_cfg)
	return gid


func _trust(a: Creature, b: Creature, good: int, bad: int, life: LifeSimulation) -> void:
	a.relations.ensure(a, b, life.ctx.now(), life.ctx.mind_cfg)
	for i in good:
		a.relations.trust_update(b.id, true, 1.0, life.ctx.mind_cfg)
	for i in bad:
		a.relations.trust_update(b.id, false, 1.0, life.ctx.mind_cfg)


func _mark(life: LifeSimulation, cr: Creature, mat: String = "copper") -> void:
	for slot in ["brust", "stirn"]:
		BodyInlay.attach(life.ctx, cr, slot, mat)
	cr.refresh_body(life.ctx)


## Wesen im Kreis um einen freien Platz neben dem Baum aufstellen.
func _circle(life: LifeSimulation, crs: Array, dist: float = 5.0, r: float = 1.5) -> Vector3:
	var ctx := life.ctx
	var c := ctx.tree_center() + Vector3(dist, 0, 0)
	for turn in 24:
		var p := ctx.tree_center() + Vector3(dist, 0, 0).rotated(Vector3.UP, TAU * float(turn) / 24.0)
		var ok := true
		for i in 8:
			var q := p + Vector3(r, 0, 0).rotated(Vector3.UP, TAU * float(i) / 8.0)
			var col := ctx.nav.world_to_col(q)
			ok = ok and ctx.nav.in_bounds(col) and ctx.nav.is_walkable(col) and absf(ctx.nav.ground_y(col) - ctx.nav.ground_y(ctx.nav.world_to_col(p))) < 0.6
		if ok:
			c = p
			break
	for i in crs.size():
		_place(life, crs[i], c + Vector3(r, 0, 0).rotated(Vector3.UP, TAU * float(i) / float(crs.size())))
	ctx.rebuild_spatial_hash()
	return c


func _all(life: LifeSimulation) -> Array:
	return _ids(life).map(func(i): return life.ctx.creatures[int(i)])


# ── M1: Einfluss wächst mit angenommenen Vorschlägen und schwindet wieder ─────────

func _m01_influence() -> void:
	var life := _world(8)
	var soc := _soc(life)
	var crs := _all(life)
	var gid := _group(life, crs)
	var a: Creature = crs[0]
	var b: Creature = crs[1]
	for m in crs.slice(1):
		m.personality.values["hilfsbereitschaft"] = 0.8
		m.personality.values["geselligkeit"] = 0.8
		_trust(m, a, 6, 0, life)
	for m in crs.slice(2):
		_trust(m, b, 0, 8, life)
	var course: Array = [0.0]
	for k in 5:
		var pid: int = soc.leadership.propose(a, gid, "sammeln", {})
		for m in crs.slice(1):
			soc.leadership.answer(m, pid)
		course.append(soc.leadership.influence_of(a.id, gid))
	var grows := true
	for i in range(1, course.size()):
		grows = grows and float(course[i]) > float(course[i - 1])
	var pb: int = soc.leadership.propose(b, gid, "sammeln", {})
	for m in crs.slice(2):
		m.personality.values["hilfsbereitschaft"] = 0.1
		soc.leadership.answer(m, pb)
	# dieselbe knappe Bitte: mit Einfluss eher angenommen als ohne
	var u: Creature = crs[5]
	u.personality.values["hilfsbereitschaft"] = 0.45
	u.personality.values["geselligkeit"] = 0.3
	u.relations.rel[a.id]["trust"] = u.relations.rel[a.id].get("trust", 0.5)
	var with_infl: String = soc.leadership.answer(u, soc.leadership.propose(a, gid, "sammeln", {}))
	var keep: Dictionary = soc.leadership.influence.duplicate(true)
	soc.leadership.influence.clear()
	var without: String = soc.leadership.answer(u, soc.leadership.propose(a, gid, "sammeln", {}))
	soc.leadership.influence = keep
	var top := soc.leadership.influence_of(a.id, gid)
	for m in crs.slice(1):
		soc.leadership.reconsider(m, gid)
	var led: Dictionary = soc.leadership.leader(gid)
	soc.leadership.decay(16.0)
	var later := soc.leadership.influence_of(a.id, gid)
	_check("M1 Wessen Vorschläge angenommen werden, dessen Einfluss wächst (%s); wer abgelehnt wird, bekommt keinen (%.2f); nach 16 Tagen ohne Vorschläge schwindet er (%.2f → %.2f)" % [
		" → ".join(course.map(func(x): return "%.2f" % x)), soc.leadership.influence_of(b.id, gid), top, later],
		grows and float(course.back()) > 0.6 and soc.leadership.influence_of(b.id, gid) < 0.05 and later < top * 0.45 and later > 0.0)
	_check("M1 Dieselbe Bitte an dasselbe Wesen: mit Einfluss „%s“, ohne „%s“ – Einfluss gewichtet, er befiehlt nicht" % [with_infl, without], with_infl == "zustimmen" and without != "zustimmen")
	_check("M1 Aus Vertrauen und Einfluss wird anerkannte Führung (#%d mit %d Unterstützern)" % [int(led["id"]), int(led["supporters"])], int(led["id"]) == a.id and int(led["supporters"]) >= 3)


# ── M2: Der Wunsch nach einer Linie entsteht nur aus eigener Ablehnung ─────────

func _m02_wish() -> void:
	var life := _world(8)
	var soc := _soc(life)
	var ctx := life.ctx
	var crs := _all(life)
	_group(life, crs)
	var cu: Creature = crs[0]
	_mark(life, cu)
	_mark(life, crs[1])
	var none: Dictionary = soc.ideals.wish(cu)
	var plain_none: Dictionary = soc.ideals.wish(crs[4])
	# die Unveränderten zeigen dem Kupferwesen Abscheu und behandeln es schlecht; das andere Kupferwesen hilft ihm
	_circle(life, crs)
	for m in crs.slice(2):
		_trust(cu, m, 0, 3, life)
		for k in 2:
			ctx.publish({"type": "regard_shown", "actor": m.id, "target": cu.id, "position": m.position, "consequences": {"haltung": "abscheu", "stärke": 1.0, "an": ["Kupfer (Brust)"]}, "visibility_m": 8.0})
	_trust(cu, crs[1], 5, 0, life)
	var kin: Dictionary = soc.ideals.wish(cu)
	_check("M2 Ohne Erfahrungen will niemand eine Linie (Kupferwesen: %s, Unverändertes: %s); wer für sein Kupfer gemieden wurde und nur seinesgleichen vertraut, will nur noch Wesen mit Kupfer (%s; %s)" % [
		str(none), str(plain_none), str(kin.get("kind", "-")), str(kin.get("why", ""))],
		none.is_empty() and plain_none.is_empty() and str(kin.get("kind", "")) == IdealSystem.KIN and kin.get("marks", []) == ["stoff:copper"] and AppearanceSystem.esteem(cu) < -0.3)
	# ein Unverändertes, das vor Kupfer schaudert → zurück zum Ursprung; eines, das es bewundert → nichts
	var c1 := ctx.m("appearance")
	var averse: Creature = crs[3]
	var fond: Creature = crs[4]
	for x in [averse, fond]:
		var g := {"r": -0.6 if x == averse else 0.6, "t0": 0.0, "open": 0.0, "mood": 0.0, "d": 0.9, "why": ["Kupfer (Brust)"], "sig": "x", "seen": 0.0, "social": 0.0,
			"cat": AppearanceSystem.category(-0.6 if x == averse else 0.6, c1), "shown_t": -1.0e9, "wondered": true, "t": 0.0}
		for o in [cu, crs[1]]:
			x.relations.rel[o.id]["regard"] = g.duplicate(true)
	var origin: Dictionary = soc.ideals.wish(averse)
	var open_mind: Dictionary = soc.ideals.wish(fond)
	_check("M2 Ein Unverändertes, das vor Kupfer schaudert, will zurück zum Ursprung (%s); eines, das Kupfer bewundert, will nichts (%s)" % [str(origin.get("kind", "-")), str(open_mind)],
		str(origin.get("kind", "")) == IdealSystem.ORIGIN and open_mind.is_empty())
	var t := JSON.stringify(soc.cfg["ideal"]) + JSON.stringify(soc.cfg["sacrifice"])
	_check("M2 Kein Material und kein Merkmal ist in der Konfiguration genannt", not t.contains("copper") and not t.contains("hoerner") and not t.contains("stone"))
	# Verbundenheit: gemiedene Kupferträger stehen einander näher als ein Unverändertes dem Kupferträger
	var fi_kin := AppearanceSystem.first_impression(cu, c1, crs[1], ctx)
	var fi_other := AppearanceSystem.first_impression(cu, c1, crs[5], ctx)
	_check("M2 Geteilte Erfahrung verbindet: erster Eindruck von einem anderen Kupferträger %.2f, von einem Unveränderten %.2f" % [float(fi_kin["t0"]), float(fi_other["t0"])],
		float(fi_kin.get("kin", 0.0)) > 0.1 and float(fi_kin["t0"]) > float(fi_other["t0"]) and not fi_other.has("kin"))


## Gestellte Lage „Kupferlinie“: crs[0] führt (Einfluss), crs[0..3] mit Kupfer, der Rest unverändert; die Kupferwesen lehnen die Unveränderten ab.
func _copper_case(life: LifeSimulation, n_cu: int = 4) -> Dictionary:
	var soc := _soc(life)
	var ctx := life.ctx
	var crs := _all(life)
	var gid := _group(life, crs)
	var a: Creature = crs[0]
	for i in n_cu:
		_mark(life, crs[i])
		crs[i].personality.values["hilfsbereitschaft"] = 0.2
		crs[i].personality.values["vorsicht"] = 0.4
		crs[i].personality.values["beharrlichkeit"] = 0.8
		for j in range(n_cu, crs.size()):
			_trust(crs[i], crs[j], 0, 4, life)
		for j in n_cu:
			if i != j:
				_trust(crs[i], crs[j], 4, 0, life)
	for i in range(n_cu, crs.size()):      # die Unveränderten trauen sich nicht, einander beizustehen (Beistand prüft M6 a)
		crs[i].personality.values["vorsicht"] = 0.95
		crs[i].personality.values["hilfsbereitschaft"] = 0.1
	soc.leadership.influence[gid] = {a.id: 0.6}
	for i in range(1, crs.size()):
		soc.leadership.reconsider(crs[i], gid)
	_circle(life, crs)
	return {"gid": gid, "a": a, "crs": crs, "cu": crs.slice(0, n_cu), "plain": crs.slice(n_cu), "soc": soc, "ctx": ctx}


# ── M3: Vorschlag, Stellungnahme, Geltung ─────────

func _m03_line() -> void:
	var life := _world(8)
	var s := _copper_case(life)
	var soc: SocietyModule = s["soc"]
	var w: Dictionary = soc.ideals.wish(s["a"])
	var r: Dictionary = soc.ideals.propose(s["a"], s["gid"], w)
	var d: Dictionary = soc.ideals.ideals.get(int(r.get("line", 0)), {"stances": {}, "status": "-"})
	var yes: Array = soc.ideals.supporters(d)
	var no: Array = soc.ideals.supporters(d, IdealSystem.AGAINST)
	var plain_yes: int = yes.filter(func(c): return life.ctx.creatures[c] in s["plain"]).size()
	_check("M3 Führung schlägt „%s“ vor: %d dafür, %d dagegen – jedes Mitglied für sich, kein Betroffener stimmt zu; Linie: %s" % [soc.ideals.title(d) if r["ok"] else "?", yes.size(), no.size(), str(d["status"])],
		r["ok"] and yes.size() == 4 and no.size() == 4 or (yes.size() >= 3 and no.size() >= 1 and plain_yes == 0))
	# Gleichstand gilt nicht; mit einem fünften Kupferwesen schon
	var life2 := _world(8)
	var s2 := _copper_case(life2, 5)
	var r2: Dictionary = s2["soc"].ideals.propose(s2["a"], s2["gid"], s2["soc"].ideals.wish(s2["a"]))
	var d2: Dictionary = s2["soc"].ideals.ideals[int(r2["line"])]
	_check("M3 Die Mehrheit entscheidet, ob eine Linie gilt: bei 4 gegen 4 „%s“, bei 5 gegen 3 „%s“" % [str(d["status"]), str(d2["status"])], str(d["status"]) == "vorgeschlagen" and str(d2["status"]) == "gilt")
	# Ein Freund unter den Betroffenen ändert die Antwort
	var f: Creature = s2["cu"][1]
	var before: Dictionary = s2["soc"].ideals.stance(f, d2)
	_trust(f, s2["plain"][0], 14, 0, life2)
	var after: Dictionary = s2["soc"].ideals.stance(f, d2)
	_check("M3 Wer unter den Betroffenen einen Freund hat, trägt die Linie weniger (%.2f → %.2f, Grund „%s“)" % [float(before["u"]), float(after["u"]), str(after["why"])], float(after["u"]) < float(before["u"]) - 0.2)
	var small: Dictionary = {"ok": true}
	var life3 := _world(4)
	var s3 := _copper_case(life3, 3)
	small = s3["soc"].ideals.propose(s3["a"], s3["gid"], s3["soc"].ideals.wish(s3["a"]))
	_check("M3 In einer kleinen Gemeinschaft gibt es keine Linie (%s)" % str(small.get("message", "")), not small["ok"])


# ── M4: „nur Kupferwesen“ – Anhänger bringen Kupfer zum Baum, der Nachwuchs trägt Kupfer ─────────

func _m04_copper_to_tree() -> void:
	var life := _world(8)
	var s := _copper_case(life, 5)
	var soc: SocietyModule = s["soc"]
	var ctx := life.ctx
	var r: Dictionary = soc.ideals.propose(s["a"], s["gid"], soc.ideals.wish(s["a"]))
	var t: LifeTree = ctx.life_trees.trees[0]
	var helper: Creature = s["cu"][1]
	var cu := MaterialPiece.make(ctx.sim.materials, "copper", "block", Vector3(0.09, 0.07, 0.07), 293.15, [])
	cu.position = helper.position + Vector3(0.6, 0, 0)
	cu.position.y = ctx.nav.ground_y(ctx.nav.world_to_col(cu.position))
	ConstructionSystem.add_piece(ctx, cu)
	var states := {}
	helper.behavior_enabled = true
	helper.metabolism.energy_j = helper.metabolism.energy_capacity_j
	for i in int(240.0 / DT):
		life.step(DT)
		states[helper.behavior_state] = true
		if t.minerals.has("copper") and not ctx.material_pieces.has(cu.id):
			break
	_check("M4 Eine Anhängerin sieht Kupfer (%.1f kg), holt es und gibt es in den Lebensbaum (Vorrat %.1f kg; Zustände %s)" % [cu.mass_kg, float(t.minerals.get("copper", 0.0)), ", ".join(states.keys())],
		r["ok"] and absf(float(t.minerals.get("copper", 0.0)) - cu.mass_kg) < 1e-9 and states.has("bringt_metall"))
	var kids := _births(life, 2)
	_check("M4 Der Nachwuchs trägt das Kupfer von Geburt an (%s kg) und gehört nach der Linie dazu" % ", ".join(kids.map(func(k): return "%.1f" % k.foreign_kg)),
		kids.size() >= 1 and kids[0].foreign_kg > 0.0 and soc.ideals.fits(soc.ideals.ideals[int(r["line"])], kids[0]))


## Nachwuchs mit aufgefülltem Baumvorrat aufziehen (wie TestAnimals._births).
func _births(life: LifeSimulation, n: int, days: int = 60) -> Array:
	var tm: LifeTreeModule = life.ctx.life_trees
	var t: LifeTree = tm.trees[0]
	var known := life.ctx.creatures.keys()
	tm._cfg = tm._cfg.duplicate(true)
	tm._cfg["population_limit"] = 400
	tm._cfg["start"]["food_kj_per_creature_min"] = 0.0
	tm._cfg["start"]["seasons"] = [0, 1, 2, 3]
	var out: Array = []
	for h in 24 * days:
		for k in [["bio_dm", 20.0, "fixed"], ["n_kg", 0.8, "n_soil"]]:
			var add := float(k[1]) - float(t.get(k[0]))
			if add > 0.0:
				t.set(k[0], float(t.get(k[0])) + add)
				t.book[k[2]] += add
		tm._hour()
		out = life.ctx.creatures.keys().filter(func(c): return not c in known)
		if out.size() >= n:
			break
	out.sort()
	return out.map(func(c): return life.ctx.creatures[c])


# ── M5: Opferung – Forderung, eigene Entscheidung, Kraft, Weg, Baum ─────────

func _m05_sacrifice() -> void:
	var life := _world(8)
	var s := _copper_case(life, 5)
	var soc: SocietyModule = s["soc"]
	var ctx := life.ctx
	var tm: LifeTreeModule = ctx.life_trees
	var t: LifeTree = tm.trees[0]
	var victim: Creature = s["plain"][0]
	BodyInlay.attach(ctx, victim, "arm_l", "stone")
	victim.refresh_body(ctx)
	var no_line: Dictionary = soc.sacrifices.demand(s["a"], victim.id, 1)
	var r: Dictionary = soc.ideals.propose(s["a"], s["gid"], soc.ideals.wish(s["a"]))
	var kin_no: Dictionary = soc.sacrifices.demand(s["a"], s["cu"][1].id, int(r["line"]))
	var proj: Dictionary = tm.create_project(t.id, ctx.tree_center() + Vector3(14, 0, 0), false)
	var dm0 := t.bed_dm()
	var pieces0 := ctx.material_pieces.size()
	var kg := victim.living_kg()
	for m in s["crs"]:
		m.behavior_enabled = true
	var dem: Dictionary = soc.sacrifices.demand(s["a"], victim.id, int(r["line"]))
	var c: Dictionary = soc.sacrifices.cases.get(int(dem.get("case", 0)), {"phase": "-", "captors": [], "history": []})
	var joined: int = (c["captors"] as Array).size()
	var phases: Array = []
	var states := {}
	var problems: Array = []
	for i in int(420.0 / DT):
		life.step(DT)
		for m in s["cu"]:
			m.metabolism.energy_j = maxf(m.metabolism.energy_j, 0.8 * m.metabolism.energy_capacity_j)
			states[m.behavior_state] = true
		states[victim.behavior_state] = true
		if phases.is_empty() or phases.back() != str(c["phase"]):
			phases.append(str(c["phase"]))
		if not str(c["phase"]) in SacrificeSystem.OPEN:
			break
	problems.append_array(tm.audit())
	_check("M5 Ohne geltende Linie keine Opferung (%s); wer dazugehört, wird nicht gefordert (%s)" % [str(no_line["message"]), str(kin_no["message"])], not no_line["ok"] and not kin_no["ok"])
	_check("M5 Die Führung fordert, %d machen aus eigener Entscheidung mit; Verlauf: %s" % [joined - 1, " → ".join(phases)], dem["ok"] and joined >= 3 and phases.has("fuehren") and str(c["phase"]) == "geopfert",
		" | ".join((c["history"] as Array).map(func(h): return str(h["text"])).slice(0, 8)) + " | Zustände " + ", ".join(states.keys()))
	_check("M5 Das Opfer wehrt sich, die anderen laufen nach und halten es fest (Zustände %s)" % ", ".join(states.keys()), states.has("wehrt_sich") and states.has("läuft_nach") and states.has("hält_fest"))
	var gone: bool = not victim.alive and victim.death.has("im_baum") and str(victim.death["cause"]).contains("geopfert")
	ctx.rebuild_spatial_hash()
	_check("M5 Der Baum nimmt es auf: Biomasse gebucht (%.2f kg TM aus %.1f kg), der Stein bleibt als Stück liegen, kein Körper mehr in der Welt, keine Merkmale übertragen" % [t.bed_dm() - dm0 + float(t.book["bed_loss_dm"]), kg],
		gone and float(t.book["bed_dm"]) >= kg * 0.24 and ctx.material_pieces.size() == pieces0 + 1 and not victim.id in ctx.nearby_creatures(victim.position, 3.0) and t.traits.is_empty() and problems.is_empty(), "; ".join(problems))
	_check("M5 Ein offenes Gründungsprojekt zählt es genau einmal (%s)" % str(proj["victims"]), proj["victims"] == [victim.id] and int(c.get("founding", 0)) == int(proj["id"]))


# ── M6: Widerstand – ablehnen, beistehen, losreißen ─────────

func _m06_resistance() -> void:
	# (a) Freunde des Ziels stehen bei → zu wenig Kraft, die Forderung scheitert und kostet Einfluss
	var life := _world(8)
	var s := _copper_case(life, 5)
	var soc: SocietyModule = s["soc"]
	var victim: Creature = s["plain"][0]
	var r: Dictionary = soc.ideals.propose(s["a"], s["gid"], soc.ideals.wish(s["a"]))
	for m in [s["plain"][1], s["plain"][2], s["cu"][3], s["cu"][4]]:
		_trust(m, victim, 14, 0, life)
		m.personality.values["hilfsbereitschaft"] = 0.9
		m.personality.values["vorsicht"] = 0.1
	var infl0: float = soc.leadership.influence_of(s["a"].id, s["gid"])
	var dem: Dictionary = soc.sacrifices.demand(s["a"], victim.id, int(r["line"]))
	var c: Dictionary = soc.sacrifices.cases[int(dem["case"])]
	_check("M6 Freunde stehen dem Ziel bei (%d gegen %d): die Forderung scheitert („%s“), das Ziel lebt, die Führung verliert Einfluss (%.2f → %.2f)" % [
		(c["helpers"] as Array).size(), (c["captors"] as Array).size(), str(c["phase"]), infl0, soc.leadership.influence_of(s["a"].id, s["gid"])],
		str(c["phase"]) == "verweigert" and victim.alive and (c["helpers"] as Array).size() >= 2 and soc.leadership.influence_of(s["a"].id, s["gid"]) < infl0)
	# (b) unterwegs lassen Haltende los → das Ziel reißt sich los (Kraft, kein Statusfeld)
	var life2 := _world(8)
	var s2 := _copper_case(life2, 5)
	var soc2: SocietyModule = s2["soc"]
	var v2: Creature = s2["plain"][0]
	var r2: Dictionary = soc2.ideals.propose(s2["a"], s2["gid"], soc2.ideals.wish(s2["a"]))
	var d2: Dictionary = soc2.sacrifices.demand(s2["a"], v2.id, int(r2["line"]))
	var c2: Dictionary = soc2.sacrifices.cases[int(d2["case"])]
	for m in s2["crs"]:
		m.behavior_enabled = true
	for i in int(120.0 / DT):
		life2.step(DT)
		if str(c2["phase"]) == "fuehren":
			break
	var was := str(c2["phase"])
	for cid in c2["captors"]:
		if int(cid) != s2["a"].id:
			soc2.ideals.ideals[int(r2["line"])]["stances"][int(cid)]["a"] = IdealSystem.AGAINST
	for i in int(10.0 / DT):
		life2.step(DT)
	_check("M6 Unterwegs lassen die Mitläufer los: das Ziel reißt sich los (%s → %s; %s)" % [was, str(c2["phase"]), str((c2["history"] as Array).back()["text"])],
		was == "fuehren" and str(c2["phase"]) == "losgerissen" and v2.alive and s2["a"].drag_kg == 0.0)
	# (c) hungrige Mitglieder machen nicht mit
	var life3 := _world(8)
	var s3 := _copper_case(life3, 5)
	var r3: Dictionary = s3["soc"].ideals.propose(s3["a"], s3["gid"], s3["soc"].ideals.wish(s3["a"]))
	for m in s3["cu"].slice(1):
		m.metabolism.energy_j = 0.2 * m.metabolism.energy_capacity_j
	var d3: Dictionary = s3["soc"].sacrifices.demand(s3["a"], s3["plain"][0].id, int(r3["line"]))
	_check("M6 Wer hungrig ist, macht nicht mit („%s“)" % str((s3["soc"].sacrifices.cases[int(d3["case"])]["history"] as Array).back()["text"]), str(s3["soc"].sacrifices.cases[int(d3["case"])]["phase"]) == "verweigert")
	# (d) Zeugen, die die Linie nicht tragen, verlieren Vertrauen
	var witness: Creature = s["plain"][1]
	var t0 := witness.relations.trust(s["a"].id)
	life.ctx.publish({"type": "creature_sacrificed", "actor": s["a"].id, "target": victim.id, "position": witness.position, "consequences": {"case": int(dem["case"])}, "visibility_m": 12.0})
	_check("M6 Wer eine Opferung sieht und die Linie nicht trägt, verliert Vertrauen zur Führung (%.2f → %.2f)" % [t0, witness.relations.trust(s["a"].id)], witness.relations.trust(s["a"].id) < t0)


# ── M7: Zurück zum Ursprung ─────────

func _m07_origin() -> void:
	var life := _world(8)
	var soc := _soc(life)
	var ctx := life.ctx
	var tm: LifeTreeModule = ctx.life_trees
	var t: LifeTree = tm.trees[0]
	var crs := _all(life)
	var gid := _group(life, crs)
	var a: Creature = crs[0]
	var marked: Creature = crs[7]
	_mark(life, marked)
	for m in crs.slice(0, 7):
		m.personality.values["hilfsbereitschaft"] = 0.2
		_trust(m, marked, 0, 4, life)
		for o in crs.slice(0, 7):
			if o != m:
				_trust(m, o, 3, 0, life)
	soc.leadership.influence[gid] = {a.id: 0.6}
	_circle(life, crs)
	var w: Dictionary = soc.ideals.wish(a)
	var r: Dictionary = soc.ideals.propose(a, gid, w)
	var d: Dictionary = soc.ideals.ideals[int(r["line"])]
	_check("M7 Ein Unverändertes, das Veränderte ablehnt, bekommt eine Mehrheit für „%s“ (%d dafür, %d dagegen, „%s“)" % [soc.ideals.title(d), soc.ideals.supporters(d).size(), soc.ideals.supporters(d, IdealSystem.AGAINST).size(), str(d["status"])],
		str(w.get("kind", "")) == IdealSystem.ORIGIN and str(d["status"]) == "gilt")
	# Tiermerkmal im Baum und ein letzter Rest Kupfer: nach der Opferung der Träger führt der Weg zurück
	t.traits = [{"trait": "hoerner", "value": 0.8, "source": "Tier Test", "part": "horn", "t": ctx.now(), "origin": "tier", "used": true}]
	TreeMinerals.add(t, "copper", 4.5)
	for m in crs:
		m.behavior_enabled = true
	var dem: Dictionary = soc.sacrifices.demand(a, marked.id, int(r["line"]))
	var c: Dictionary = soc.sacrifices.cases[int(dem["case"])]
	for i in int(420.0 / DT):
		life.step(DT)
		for m in crs.slice(0, 7):
			m.metabolism.energy_j = maxf(m.metabolism.energy_j, 0.8 * m.metabolism.energy_capacity_j)
		if not str(c["phase"]) in SacrificeSystem.OPEN:
			break
	var dropped := ctx.material_pieces.values().filter(func(p): return p.material_id == "copper").size()
	for m in crs:
		m.behavior_enabled = false
	# Anhänger des Ursprungs tragen das liegen gebliebene Kupfer nicht zum Baum
	var helper: Creature = crs[1]
	helper.position = ctx.tree_center() + Vector3(2.4, 0, 0)
	_place(life, helper, helper.position)
	helper.perceive_now(ctx) if helper.has_method("perceive_now") else Perception.scan(helper, ctx)
	var opts := SocietyBehavior.options(helper, ctx, 1.0, false, false)
	var no_feed := opts.filter(func(o): return str(o["id"]) == "feed_mineral").is_empty()
	# Nachwuchs: erst noch Kupfer aus dem Rest und Hörner aus dem Baum. Werden auch diese geopfert, vergisst der Baum das Tiermerkmal.
	var row := ""
	for n in 24:
		for k in _births(life, 1, 30):
			row += "V" if not soc.ideals.fits(d, k) else "u"
			if not soc.ideals.fits(d, k):
				tm.take_body(t, k, "geopfert (Prüfung M7)")
		if row.ends_with("uuuuuu") and t.traits.is_empty():
			break
	_check("M7 Das veränderte Wesen ist geopfert (%s), sein Kupfer liegt am Baum (%d Stücke) und wird nicht wieder hineingegeben; der Nachwuchs kehrt zum Ursprung zurück (V verändert, u unverändert: %s; Tiermerkmal im Baum: %s)" % [
		str(c["phase"]), dropped, row, "vergessen" if t.traits.is_empty() else "noch %.0f %%" % (100.0 * float(t.traits[0].get("strength", 1.0)))],
		str(c["phase"]) == "geopfert" and dropped == 2 and no_feed and row.contains("V") and row.ends_with("uuuuuu") and t.traits.is_empty() and float(t.minerals.get("copper", 0.0)) < 0.5)      # ein Rest, der für keine Platte reicht, bleibt im Baum


# ── M8: Abspaltung der Betroffenen ─────────

func _m08_split() -> void:
	var life := _world(8)
	var s := _copper_case(life, 5)
	var soc: SocietyModule = s["soc"]
	var ctx := life.ctx
	var r: Dictionary = soc.ideals.propose(s["a"], s["gid"], soc.ideals.wish(s["a"]))
	for x in s["plain"]:
		for y in s["plain"]:
			if x != y:
				_trust(x, y, 4, 0, life)
		Perception.scan(x, ctx)
	var p: Creature = s["plain"][0]
	var opts := SocietyBehavior.options(p, ctx, 1.0, false, false)
	var o: Array = opts.filter(func(q): return str(q["id"]) == "leave_line")
	var done := {"ok": false}
	if not o.is_empty():
		done = SocietyBehavior.execute(p, o[0], ctx)
	var g2: Array = soc.groups.groups_of(p.id)
	_check("M8 Betroffene gründen eine eigene Gemeinschaft (%s; Mitglieder %d), die Linie gilt für sie nicht mehr" % [str(done.get("reason", "keine Option")), (soc.groups.groups[int(g2.back())]["members"] as Dictionary).size() if not g2.is_empty() else 0],
		done["ok"] and g2.size() == 1 and int(g2[0]) != int(s["gid"]) and soc.ideals.of_creature(p.id).is_empty() and r["ok"])


# ── M9: Speichern mitten in der Opferung ─────────

func _m09_save() -> void:
	var life := _world(8)
	var s := _copper_case(life, 5)
	var soc: SocietyModule = s["soc"]
	var ctx := life.ctx
	var r: Dictionary = soc.ideals.propose(s["a"], s["gid"], soc.ideals.wish(s["a"]))
	for m in s["crs"]:
		m.behavior_enabled = true
	var dem: Dictionary = soc.sacrifices.demand(s["a"], s["plain"][0].id, int(r["line"]))
	var c: Dictionary = soc.sacrifices.cases[int(dem["case"])]
	for i in int(120.0 / DT):
		life.step(DT)
		if str(c["phase"]) == "fuehren":
			break
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_macht.json"
	var sv: Dictionary = SaveManager.save(life, path)
	var life2 := _env()
	var lr: Dictionary = SaveManager.load_into(life2, path)
	var ok := false
	var end := "-"
	if lr["ok"]:
		var s2: SocietyModule = life2.ctx.society
		ok = JSON.stringify(s2.ideals.to_dict()) == JSON.stringify(soc.ideals.to_dict()) and JSON.stringify(s2.sacrifices.to_dict()) == JSON.stringify(soc.sacrifices.to_dict()) \
			and JSON.stringify(s2.leadership.to_dict()) == JSON.stringify(soc.leadership.to_dict()) and s2.audit().is_empty() and str(c["phase"]) == "fuehren"
		var c2: Dictionary = s2.sacrifices.cases[int(dem["case"])]
		for i in int(300.0 / DT):
			life2.step(DT)
			if not str(c2["phase"]) in SacrificeSystem.OPEN:
				break
		end = str(c2["phase"])
	_check("M9 Speichern und Laden mitten in der Opferung (Phase „%s“): Linie, Einfluss und Fall gleich, der Ablauf geht weiter (endet mit „%s“)" % [str(c["phase"]) , end], sv["ok"] and lr["ok"] and ok and not end in SacrificeSystem.OPEN and end != "-", str(lr.get("message", "")).substr(0, 160))


# ── M10: Ohne Gemeinschaft und Linie passiert nichts ─────────

func _m10_no_effect() -> void:
	var life := _game("lichtung")
	var soc := _soc(life)
	_run(life, 10.0)
	var d: Dictionary = soc.save_section()
	_check("M10 „Lichtung“ ohne Vorgang: keine Linie, keine Opferung, Abschnitt %s" % str(d), d == {"society_on": false} and not soc.ideals.active() and not soc.sacrifices.active())
	var life2 := _world(8)
	var crs := _all(life2)
	_group(life2, crs)
	for m in crs:
		m.behavior_enabled = true
	_run(life2, 90.0)
	var d2: Dictionary = _soc(life2).save_section()
	_check("M10 Eine Gemeinschaft allein führt zu keiner Linie (90 s, 8 Wesen): Linien %d, Opferungen %d" % [_soc(life2).ideals.ideals.size(), _soc(life2).sacrifices.cases.size()],
		_soc(life2).ideals.ideals.is_empty() and _soc(life2).sacrifices.cases.is_empty() and not d2.has("ideals") and crs.all(func(m): return m.alive))


# ── M11: Wesen bauen Fremdteile selbst ein und aus (D22 d) ─────────

func _m11_self_built() -> void:
	var life := _world(8)
	var soc := _soc(life)
	var ctx := life.ctx
	var crs := _all(life)
	_group(life, crs)
	_circle(life, crs, 5.0, 0.6)
	var a: Creature = crs[0]
	var b: Creature = crs[1]
	var st := TestStoneTools.new()
	var cu := MaterialPiece.make(ctx.sim.materials, "copper", "block", Vector3(0.12, 0.09, 0.08), 293.15, [])
	cu.position = a.position
	ConstructionSystem.add_piece(ctx, cu)
	var kg0 := cu.mass_kg
	var no_tool: Dictionary = soc.care.build_in(a, a, "brust", cu.id)
	st._flake(ctx, a.position)           # Abschlag mit scharfer Kante liegt bereit
	_trust(b, a, 0, 5, life)
	var no_consent: Dictionary = soc.care.build_in(a, b, "brust", cu.id)
	_trust(b, a, 14, 0, life)
	for i in 3:                            # Nahkontakt herstellen (Kreis mit 0,6 m Radius reicht nicht für alle)
		_place(life, b, a.position + Vector3(0.6, 0, 0))
	var r: Dictionary = ctx.executor.request(a.id, "care_procedure", b.id, null, {"kind": "einbau", "slot": "stirn", "piece": cu.id})
	_run(life, 95.0)
	var pid := b.plan.inlay_at("stirn")
	var rest := 0.0
	for p in ctx.material_pieces.values():
		if p.material_id == "copper":
			rest += p.mass_kg
	_check("M11 Einbau durch ein Wesen: ohne Werkzeug nicht (%s), ohne Vertrauen nicht (%s), sonst sitzt Kupfer an der Stirn (%.2f kg), der Rest bleibt liegen (%.2f + %.2f = %.2f kg), der Eingriff hinterlässt eine Wunde" % [
		str(no_tool["message"]), str(no_consent["message"]), b.foreign_kg, b.foreign_kg, rest, kg0],
		not no_tool["ok"] and not no_consent["ok"] and (r["result"] as ActionResult).ok and pid != "" and absf(b.foreign_kg + rest - kg0) < 1e-6 and not soc.care.wound(b.id, "head").is_empty())
	var piece0 := ctx.material_pieces.size()
	var out: Dictionary = soc.care.take_out(a, b, "stirn")
	_check("M11 Ausbau: das Teil liegt daneben, die Haltung der anderen kann sich wieder legen (%s)" % str(out["message"]), out["ok"] and b.foreign_kg == 0.0 and ctx.material_pieces.size() == piece0 + 1)
	var chest: Dictionary = {}
	var small := MaterialPiece.make(ctx.sim.materials, "copper", "block", Vector3(0.03, 0.03, 0.03), 293.15, [])
	small.position = a.position
	ConstructionSystem.add_piece(ctx, small)
	chest = soc.care.build_in(a, a, "brust", small.id)
	_check("M11 Ein zu kleines Stück reicht nicht (%s)" % str(chest["message"]), not chest["ok"] and ctx.material_pieces.has(small.id))


# ── M12: Anpassen statt geopfert werden, nachahmen aus Bewunderung ─────────

func _m12_adapt() -> void:
	# (a) unter der Kupferlinie baut sich ein Betroffenes Kupfer ein und gehört danach dazu
	var life := _world(8)
	var s := _copper_case(life, 5)
	var soc: SocietyModule = s["soc"]
	var ctx := life.ctx
	var r: Dictionary = soc.ideals.propose(s["a"], s["gid"], soc.ideals.wish(s["a"]))
	var d: Dictionary = soc.ideals.ideals[int(r["line"])]
	var p: Creature = s["plain"][1]
	var st := TestStoneTools.new()
	var cu := MaterialPiece.make(ctx.sim.materials, "copper", "block", Vector3(0.1, 0.09, 0.07), 293.15, [])
	cu.position = p.position + Vector3(0.4, 0, 0)
	ConstructionSystem.add_piece(ctx, cu)
	st._flake(ctx, p.position)
	var out_before: bool = soc.ideals.fits(d, p)
	Perception.scan(p, ctx)
	var o: Array = SocietyBehavior.options(p, ctx, 1.0, false, false).filter(func(q): return str(q["id"]) == "adopt_mark")
	var done := {"reason": "keine Option", "ok": false}
	if not o.is_empty():
		done = SocietyBehavior.execute(p, o[0], ctx)
	_run(life, 95.0)
	var dem: Dictionary = soc.sacrifices.demand(s["a"], p.id, int(r["line"]))
	_check("M12 Unter der Kupferlinie baut sich ein Betroffenes selbst Kupfer ein (%s) und gehört dazu – es wird nicht mehr gefordert (%s)" % [str(done["reason"]), str(dem["message"])],
		done["ok"] and not out_before and soc.ideals.fits(d, p) and not dem["ok"])
	# (b) unter „zurück zum Ursprung“ legt ein Kupferträger sein Teil ab
	var life2 := _world(8)
	var soc2 := _soc(life2)
	var c2 := life2.ctx
	var crs := _all(life2)
	var gid := _group(life2, crs)
	var m: Creature = crs[7]
	BodyInlay.attach(c2, m, "stirn", "copper")
	m.refresh_body(c2)
	for x in crs.slice(0, 7):
		x.personality.values["hilfsbereitschaft"] = 0.2
		_trust(x, m, 0, 4, life2)
		for y in crs.slice(0, 7):
			if x != y:
				_trust(x, y, 3, 0, life2)
	soc2.leadership.influence[gid] = {crs[0].id: 0.6}
	_circle(life2, crs)
	var r2: Dictionary = soc2.ideals.propose(crs[0], gid, soc2.ideals.wish(crs[0]))
	st._flake(c2, m.position)
	Perception.scan(m, c2)
	var o2: Array = SocietyBehavior.options(m, c2, 1.0, false, false).filter(func(q): return str(q["id"]) == "shed_mark")
	if not o2.is_empty():
		SocietyBehavior.execute(m, o2[0], c2)
	_run(life2, 70.0)
	_check("M12 Unter „zurück zum Ursprung“ nimmt sich ein Kupferträger das Teil heraus und bleibt am Leben", r2["ok"] and not o2.is_empty() and m.foreign_kg == 0.0 and m.alive and soc2.ideals.fits(soc2.ideals.ideals[int(r2["line"])], m))
	# (c) ohne Linie: wer Kupfer an anderen bewundert, ahmt es nach; wer schaudert, nicht
	var life3 := _world(4)
	var c3 := life3.ctx
	var w := _all(life3)
	_group(life3, w)
	_mark(life3, w[0])
	_circle(life3, w, 5.0, 1.0)
	var fans := {}
	for k in [1, 2]:
		var f: Creature = w[k]
		f.personality.values["neugier"] = 0.95
		var piece := MaterialPiece.make(c3.sim.materials, "copper", "block", Vector3(0.1, 0.09, 0.07), 293.15, [])
		piece.position = f.position
		ConstructionSystem.add_piece(c3, piece)
		st._flake(c3, f.position)
		f.relations.ensure(f, w[0], c3.now(), c3.mind_cfg)
		f.relations.rel[w[0].id]["regard"] = {"r": 0.7 if k == 1 else -0.7, "t0": 0.0, "open": 0.0, "mood": 0.0, "d": 0.9, "why": ["Kupfer (Brust)"], "sig": "x", "seen": 0.0, "social": 0.0,
			"cat": AppearanceSystem.ADMIRE if k == 1 else AppearanceSystem.AVERSE, "shown_t": -1.0e9, "wondered": true, "t": 0.0}
		Perception.scan(f, c3)
		f.relations.rel[w[0].id]["regard"]["cat"] = AppearanceSystem.ADMIRE if k == 1 else AppearanceSystem.AVERSE
		fans[k] = not SocietyBehavior.options(f, c3, 1.0, false, false).filter(func(q): return str(q["id"]) == "adopt_mark").is_empty()
	_check("M12 Ohne Linie: wer Kupfer an einem anderen bewundert, will es selbst tragen (%s); wer davor schaudert, nicht (%s)" % [str(fans[1]), str(fans[2])], fans[1] and not fans[2])
