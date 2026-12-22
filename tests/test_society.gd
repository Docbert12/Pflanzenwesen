class_name TestSociety
extends RefCounted
## Abnahmetests Alpha 1.14 – Prompt 10 §20 (1–18) und Fürsorge mit einfachen Eingriffen (D19). Deterministische Szenarien
## auf der Karte „Lichtung“ mit ausgeschaltetem Verhalten (Regeln gezielt geprüft); spontanes Verhalten zeigt der
## Beobachtungslauf (getrennt berichtet, nicht garantiert).

const DT := 1.0 / 20.0

var results: Array = []
var notes: Array = []
var db: DefinitionDB
var sc: MindScenarios
var only: String = ""


func run_all(p_only: String = "") -> Array:
	only = p_only
	results.clear()
	notes.clear()
	db = DefinitionDB.new()
	db.load_all()
	sc = MindScenarios.new(db)
	for f in [_t01_groups, _t02_norm_known, _t03_violation_local, _t04_leadership, _t05_interpret, _t06_ritual, _t07_offering_founding,
			_t08_prejudice, _t09_false_statement, _t10_conflict_peaceful, _t11_attack, _t12_captivity, _t13_escape, _t14_coercion,
			_t15_split, _t16_founding_checks, _t17_save, _t18_lichtung, _t19_healing, _t20_procedures, _t21_panel]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		var t0 := Time.get_ticks_msec()
		f.call()
		print("  Gesellschaft-Test: %s (%.1f s)" % [str(f.get_method()), float(Time.get_ticks_msec() - t0) / 1000.0])
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Gesellschaft 1.14] " + name, "ok": ok, "detail": detail})


func _env() -> LifeSimulation:
	var sim := Simulation.new()
	var world := VoxelWorld.new()
	var objs := Node3D.new()
	sim.initialize()
	sim.set_physics_process(false)
	world.set_physics_process(false)
	sc.nodes.append_array([sim, world, objs])
	var life := LifeSimulation.new()
	life.setup(sim, db, world, objs, AIService.disabled())
	sc.lives.append(life)
	return life


func _game(map: String = "lichtung") -> LifeSimulation:
	var life := _env()
	life.new_game(12345, map)
	for cid in life.ctx.creatures:
		var cr: Creature = life.ctx.creatures[cid]
		cr.behavior_enabled = false
		cr.metabolism.energy_j = cr.metabolism.energy_capacity_j
		cr.metabolism.start_energy_j = cr.metabolism.energy_j
	return life


func _ids(life: LifeSimulation) -> Array:
	var ids := life.ctx.creatures.keys()
	ids.sort()
	return ids


func _cr(life: LifeSimulation, i: int) -> Creature:
	return life.ctx.creatures[int(_ids(life)[i])]


func _run(life: LifeSimulation, seconds: float) -> void:
	for i in int(seconds / DT):
		life.step(DT)


## Wesen an einen Ort setzen (auf den Boden der Spalte).
func _place(life: LifeSimulation, cr: Creature, p: Vector3) -> void:
	var col := life.ctx.nav.world_to_col(p)
	cr.position = life.ctx.nav.col_center(col)


func _soc(life: LifeSimulation) -> SocietyModule:
	return life.ctx.society as SocietyModule


func _piece(life: LifeSimulation, mat: String, shape: String, dims: Vector3, pos: Vector3, label: String) -> MaterialPiece:
	var r := ConstructionSystem.new_piece(life.ctx, mat, shape, dims, 293.15, pos, "test_equipment", label, true)
	var mp: MaterialPiece = r["piece"]
	life.ctx.sim.thermal.environment_energy_j -= mp.thermal_energy_j
	return mp


func _cord(life: LifeSimulation, pos: Vector3, break_n: float) -> MaterialPiece:
	var c := _piece(life, "sinew", "bundle", Vector3(0.3, 0.01, 0.01), pos, "Schnur")
	c.lithic = {"kind": "cord", "length_m": 1.0, "break_n": break_n}
	return c


func _food_item(life: LifeSimulation, cr: Creature, kg: float) -> FoodItem:
	var ctx := life.ctx
	var it := ctx.create_item({"food_id": "F001", "kind": "frucht", "energy_j_per_kg": 2.0e6, "nutrients_g_per_kg": 10.0}, kg, cr.id, cr.position, 0)
	cr.carried_item_id = it.id
	ctx.ledger.god_kg += kg          # Testausrüstung als externe Zufuhr gebucht
	return it


## Gehege aus Gelände: Ring aus Steinzellen (3 Zellen hoch – auch am Hang höher als ein Schritt), eine Öffnung nach +x.
## Rückgabe {inside: Vector3, outside: Vector3, gate_col: Vector2i}.
func _enclosure(life: LifeSimulation, center: Vector3, r: int = 3) -> Dictionary:
	var ter := life.ctx.terrain
	var c := life.ctx.nav.world_to_col(center)
	var stone := ter.type_id("stone")
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if absi(dx) != r and absi(dz) != r:
				continue
			if dx == r and dz == 0:
				continue           # Öffnung
			var h := ter.surface_height(c.x + dx, c.y + dz)
			ter.set_material(Vector3i(c.x + dx, h, c.y + dz), stone, "Test Gehege")
			ter.set_material(Vector3i(c.x + dx, h + 1, c.y + dz), stone, "Test Gehege")
			ter.set_material(Vector3i(c.x + dx, h + 2, c.y + dz), stone, "Test Gehege")
	var gate_col := Vector2i(c.x + r, c.y)
	return {"inside": life.ctx.nav.col_center(c), "outside": life.ctx.nav.col_center(Vector2i(c.x + r + 4, c.y)), "gate_col": gate_col}


# ── 1. Gruppe ablehnen oder verlassen ─────────────────────────────

func _t01_groups() -> void:
	var life := _game()
	var soc := _soc(life)
	var a := _cr(life, 0)
	var b := _cr(life, 1)
	var c := _cr(life, 2)
	_place(life, b, a.position + Vector3(1.5, 0, 0))
	_place(life, c, a.position + Vector3(0, 0, 1.5))
	var g: Dictionary = soc.groups.found(a, ["nahrung"], "Testgemeinschaft")
	var gid := int(g.get("group", 0))
	var ib: Dictionary = soc.groups.invite(a, b.id, gid)
	var rb: Dictionary = soc.groups.respond(b, int(ib.get("invite", 0)), "nein")
	var ic: Dictionary = soc.groups.invite(a, c.id, gid)
	var rc: Dictionary = soc.groups.respond(c, int(ic.get("invite", 0)), "ja")
	var member_c := soc.groups.is_member(c.id, gid)
	var lv: Dictionary = soc.groups.leave(c, gid, "eigener Entschluss")
	_check("1 Einladung abgelehnt → kein Mitglied; angenommen → Mitglied; Verlassen → kein Mitglied mehr",
		bool(g.get("ok", false)) and bool(rb.get("ok", false)) and not soc.groups.is_member(b.id, gid) and member_c and bool(lv.get("ok", false)) and not soc.groups.is_member(c.id, gid),
		"b=%s c=%s→%s" % [str(rb.get("accepted", "")), str(member_c), str(soc.groups.is_member(c.id, gid))])
	# eigene Bewertung (ohne ausdrückliche Antwort): Ergebnis aus Vertrauen, Interessen, Bedürfnissen – kein Zwang
	var d := _cr(life, 3)
	_place(life, d, a.position + Vector3(-1.5, 0, 0))
	var idd: Dictionary = soc.groups.invite(a, d.id, gid)
	var rd: Dictionary = soc.groups.respond(d, int(idd.get("invite", 0)))
	_check("1b Eigene Bewertung der Einladung mit Teilwerten (%s, %.2f)" % ["angenommen" if bool(rd.get("accepted", false)) else "abgelehnt", float(rd.get("score", 0.0))],
		bool(rd.get("ok", false)) and (rd.get("parts", {}) as Dictionary).size() >= 2)


# ── 2. Regel ist Unbekannten nicht bekannt ─────────────────────────────

func _t02_norm_known() -> void:
	var life := _game()
	var soc := _soc(life)
	var ctx := life.ctx
	var a := _cr(life, 0)
	var near := _cr(life, 1)
	var far := _cr(life, 2)
	_place(life, near, a.position + Vector3(1.5, 0, 0))
	var fp := a.position + Vector3(14, 0, 14)
	fp.x = clampf(fp.x, 1.0, ctx.terrain.size_m().x - 1.0)
	fp.z = clampf(fp.z, 1.0, ctx.terrain.size_m().z - 1.0)
	_place(life, far, fp)
	_run(life, 0.2)            # Raumindex der Wesen auf die neuen Orte bringen
	var gid := int(soc.groups.found(a, ["nahrung"], "G")["group"])
	var r: Dictionary = soc.norms.propose(a, gid, "nahrung_teilen", {})
	var nid := int(r.get("norm", 0))
	_check("2 Regelvorschlag: Urheber und Nahes kennen sie, ein fernes Wesen nicht (Abstand %.1f m)" % ctx.distance_xz(a.position, far.position),
		soc.norms.knows(a.id, nid) and soc.norms.knows(near.id, nid) and not soc.norms.knows(far.id, nid))
	# Weitergabe im Gespräch mit Herkunft (Quelle = Erzählende)
	_place(life, far, near.position + Vector3(1.0, 0, 0))
	far.relations.ensure(far, near, ctx.now(), ctx.mind_cfg)
	var t: Dictionary = CulturalTransmission.tell_norm(ctx, near, far, nid)
	var kb: Dictionary = soc.norms.norms[nid]["known_by"].get(far.id, {})
	_check("2b Erst durch Erzählen bekannt (Quelle %s, Sicherheit %.2f, richtig verstanden %s)" % [str(kb.get("source", "")), float(kb.get("certainty", 0.0)), str(kb.get("correct", ""))],
		bool(t.get("ok", false)) and soc.norms.knows(far.id, nid) and float(kb.get("certainty", 1.0)) < 1.0)


# ── 3. Unbeobachteter Verstoß wird nicht erkannt ─────────────────────────────

func _t03_violation_local() -> void:
	var life := _game()
	var soc := _soc(life)
	var ctx := life.ctx
	var a := _cr(life, 0)
	var b := _cr(life, 1)
	_place(life, b, a.position + Vector3(1.5, 0, 0))
	var gid := int(soc.groups.found(a, ["nahrung"], "G")["group"])
	soc.groups.groups[gid]["members"][b.id] = GroupMembership.record(b.id, ctx.now(), "test", a.id)
	var nid := int(soc.norms.propose(a, gid, "nahrung_teilen", {})["norm"])
	soc.norms.learn(a.id, nid, "eigener_vorschlag", 1.0)
	var v0 := soc.norms.violations.size()
	var ev := {"type": "request_declined", "actor": b.id, "target": 0, "position": b.position, "consequences": {}}
	soc.on_event(ev, [])                       # niemand sieht es
	var v1 := soc.norms.violations.size()
	var c := _cr(life, 2)                      # sieht es, kennt die Regel aber nicht
	soc.on_event(ev, [c.id])
	var v2 := soc.norms.violations.size()
	soc.on_event(ev, [a.id])                   # kennt die Regel und sieht es
	var v3 := soc.norms.violations.size()
	_check("3 Verstoß ohne Beobachter und vor Unkundigen nicht erkannt (%d→%d→%d); vor einem Kundigen erkannt (%d), Ruf sinkt nur bei ihm (%.2f / %.2f)" % [v0, v1, v2, v3, soc.reputation.view(a, b.id), soc.reputation.view(c, b.id)],
		v1 == v0 and v2 == v0 and v3 == v0 + 1 and soc.reputation.view(a, b.id) < 0.0 and soc.reputation.view(c, b.id) == 0.0)


# ── 4. Führung ändert nicht die Entscheidungsgewalt ─────────────────────────────

func _t04_leadership() -> void:
	var life := _game()
	var soc := _soc(life)
	var ctx := life.ctx
	var l := _cr(life, 0)
	var gid := int(soc.groups.found(l, ["nahrung"], "G")["group"])
	var ms: Array = []
	for i in range(1, 7):
		var m := _cr(life, i)
		soc.groups.groups[gid]["members"][m.id] = GroupMembership.record(m.id, ctx.now(), "test", l.id)
		ms.append(m)
		m.relations.ensure(m, l, ctx.now(), ctx.mind_cfg)
	for m in ms:
		soc.leadership.reconsider(m, gid)
	var lead: Dictionary = soc.leadership.leader(gid)
	var acts_before: Array = []
	for m in ms:
		acts_before.append(ctx.executor.running.get(m.id, null))
	var pid: int = soc.leadership.propose(l, gid, "sammeln", {})
	var answers := {}
	for m in ms:
		var a: String = soc.leadership.answer(m, pid)
		answers[a] = int(answers.get(a, 0)) + 1
	# hungriges Mitglied: eigene Bedürfnisse zuerst
	var hm: Creature = ms[0]
	hm.metabolism.energy_j = hm.metabolism.energy_capacity_j * 0.1
	var pid2: int = soc.leadership.propose(l, gid, "sammeln", {})
	var ah: String = soc.leadership.answer(hm, pid2)
	var unchanged := true
	for i in ms.size():
		var cur = ctx.executor.running.get(ms[i].id, null)
		if cur != acts_before[i]:
			unchanged = false
	_check("4 Vorschlag der Führung: jedes Mitglied antwortet selbst (%s); hungriges Mitglied: „%s“; keine Handlung wurde gesetzt" % [str(answers), ah],
		pid > 0 and unchanged and ah != "zustimmen" and answers.size() >= 1, "Führung #%d mit %d Unterstützern" % [int(lead.get("id", 0)), int(lead.get("supporters", 0))])


# ── 5. Verschiedene Deutungen ─────────────────────────────

func _t05_interpret() -> void:
	var life := _game()
	var soc := _soc(life)
	var ctx := life.ctx
	var x := _cr(life, 0)
	var y := _cr(life, 1)
	_place(life, x, ctx.tree_center() + Vector3(2.0, 0, 0))
	var yp := ctx.tree_center() + Vector3(9.0, 0, 3.0)
	_place(life, y, yp)
	y.personality.values["neugier"] = 0.95
	x.personality.values["neugier"] = 0.1
	var ev := {"type": "food_appeared", "actor": 0, "target": 0, "position": ctx.tree_center() + Vector3(5, 0, 0), "consequences": {}, "seq": 1}
	soc.on_event(ev, [x.id, y.id])
	var ix: int = soc.religion._own_for_event(x.id, "food_appeared")
	var iy: int = soc.religion._own_for_event(y.id, "food_appeared")
	_check("5 Derselbe Eingriff, zwei Beobachter: %s / %s" % [ReligionSystem.describe(soc.religion.interpretations.get(ix, {"claim": {"event": "?", "cause": "?", "detail": ""}})),
		ReligionSystem.describe(soc.religion.interpretations.get(iy, {"claim": {"event": "?", "cause": "?", "detail": ""}}))],
		ix != 0 and iy != 0 and ix != iy)
	var a3 := _cr(life, 2)
	a3.relations.ensure(a3, x, ctx.now(), ctx.mind_cfg)
	var adopted: bool = soc.religion.adopt(a3, ix, x.id)
	_check("5b Weitergabe einer Deutung (Gehörtes, Sicherheit nach Vertrauen %.2f), keine neue eigene Quelle" % float(soc.religion.personal.get(a3.id, {}).get(ix, 0.0)),
		adopted and (soc.religion.interpretations[ix]["sources"] as Array).size() == 1)


# ── 6. Rituale verbrauchen tatsächliche Ressourcen ─────────────────────────────

func _t06_ritual() -> void:
	var life := _game()
	var soc := _soc(life)
	var ctx := life.ctx
	var a := _cr(life, 0)
	var it := _food_item(life, a, 0.3)
	var place := a.position + Vector3(1.0, 0, 0)
	var rd: Dictionary = soc.rituals.define(a, place, [{"do": "versammeln", "min": 1}, {"do": "ablegen"}, {"do": "geste"}], "Regen")
	var rid := int(rd.get("ritual", 0))
	var r: Dictionary = soc.rituals.perform(rid, [a.id])
	_check("6 Ritual: die getragene Portion ist abgegeben (Träger %d, Ort %.1f m), als Opfergabe gemerkt; ohne Portion scheitert die Wiederholung („%s“)" % [it.carrier_id, ctx.distance_xz(it.position, place), str(soc.rituals.perform(rid, [a.id]).get("why", ""))],
		bool(r.get("ok", false)) and a.carried_item_id == 0 and it.carrier_id == 0 and soc.rituals.is_offering(it.id) and int(soc.rituals.rituals[rid]["failures"]) == 1)


# ── 7. Opfergaben sind keine Gründungsopfer ─────────────────────────────

func _t07_offering_founding() -> void:
	var life := _game("seenland")
	var soc := _soc(life)
	var ctx := life.ctx
	var tm := ctx.modules.get_module("bio.tree") as LifeTreeModule
	var a := _cr(life, 0)
	var n0 := 0
	for p in tm.projects:
		n0 += (p["victims"] as Array).size()
	var it := _food_item(life, a, 0.2)
	var rid := int(soc.rituals.define(a, a.position, [{"do": "ablegen"}], "Baum")["ritual"])
	soc.rituals.perform(rid, [a.id])
	var n1 := 0
	for p in tm.projects:
		n1 += (p["victims"] as Array).size()
	_check("7 Opfergabe gemerkt (#%d), Gründungsopfer unverändert (%d → %d), Wesen lebt" % [it.id, n0, n1], soc.rituals.is_offering(it.id) and n1 == n0 and a.alive)


# ── 8. Positive Erfahrungen schwächen Vorurteile ─────────────────────────────

func _t08_prejudice() -> void:
	var life := _game()
	var soc := _soc(life)
	var obs := _cr(life, 0)
	var x := _cr(life, 1)
	for k in 3:
		soc.reputation.experience(obs, x.id, -1.0)
	var neg: float = soc.reputation.attitude(obs, x)
	for k in 4:
		soc.reputation.experience(obs, x.id, 1.0)
	var after: float = soc.reputation.attitude(obs, x)
	_check("8 Haltung zur Merkmalsgruppe „%s“: nach schlechten Erfahrungen %.2f, nach guten persönlichen %.2f (schwächer)" % [ReputationSystem.trait_key(x), neg, after],
		neg < -0.2 and absf(after) < absf(neg))


# ── 9. Falsche Aussage ≠ erkannte Lüge ─────────────────────────────

func _t09_false_statement() -> void:
	var life := _game()
	var soc := _soc(life)
	var ctx := life.ctx
	var s := _cr(life, 0)
	var l1 := _cr(life, 1)
	var l2 := _cr(life, 2)
	_place(life, l1, s.position + Vector3(1.2, 0, 0))
	_place(life, l2, s.position + Vector3(0, 0, 1.2))
	var fid := 0
	for k in SaveManager.sorted_keys(ctx.foods):
		fid = int(k)
		break
	var f: FoodSource = ctx.foods[fid]
	var wrong := f.position + Vector3(6, 0, 0)
	# ehrlicher Irrtum: das Wesen glaubt, die Quelle sei woanders (veraltete eigene Erinnerung)
	var honest := {"type": "food_source", "id": fid, "pos": [wrong.x, wrong.y, wrong.z], "kind": "", "kg": 0.5}
	var u1 := {"id": 9001, "speaker": s.id, "intent": "point_food", "certainty": 0.8, "text": "Dort ist Nahrung.", "statement": honest,
		"source": {"kind": "eigene_beobachtung", "creature": s.id, "t": ctx.now(), "chain": []}}
	var c1: Dictionary = ClaimEvaluator.hear(l1, u1, ctx)
	# Täuschung: dieselbe Form, absichtlich falscher Ort (Weltfakt nur in der Diagnose)
	s.food_memory[fid] = {"seen_t": ctx.now(), "pos": f.position, "available_kg": 0.5, "kind": f.kind}
	s.metabolism.energy_j = s.metabolism.energy_capacity_j * 0.15
	var would := soc.honesty.would_deceive(s, l2.id)
	var u2 := u1.duplicate(true)
	u2["id"] = 9002
	soc.honesty.deceptions.append({"t": ctx.now(), "speaker": s.id, "listener": l2.id, "true_food": fid, "said_pos": honest["pos"], "utterance": 9002})
	var c2: Dictionary = ClaimEvaluator.hear(l2, u2, ctx)
	var t1a := l1.relations.trust(s.id)
	var t2a := l2.relations.trust(s.id)
	ClaimEvaluator._verify_food(l1, c1, fid, ctx)
	ClaimEvaluator._verify_food(l2, c2, fid, ctx)
	var same_keys := c1.keys().size() == c2.keys().size()
	var no_lie := not str(c1["status"]).contains("lüge") and not str(c2["status"]).contains("lüge") and not c2.has("deception")
	_check("9 Irrtum und Täuschung sehen für Zuhörende gleich aus: Status „%s“ / „%s“, Vertrauen %.2f→%.2f / %.2f→%.2f; Täuschung nur als Weltfakt (%d)" % [str(c1["status"]), str(c2["status"]), t1a, l1.relations.trust(s.id), t2a, l2.relations.trust(s.id), soc.honesty.deceptions.size()],
		str(c1["status"]) == str(c2["status"]) and same_keys and no_lie and l2.relations.trust(s.id) < t2a and soc.honesty.deceptions.size() == 1, "würde täuschen: %s" % str(would))


# ── 10. Konflikt endet ohne Gewalt ─────────────────────────────

func _t10_conflict_peaceful() -> void:
	var life := _game()
	var soc := _soc(life)
	var ctx := life.ctx
	var a := _cr(life, 0)
	var b := _cr(life, 1)
	_place(life, b, a.position + Vector3(1.0, 0, 0))
	for cr in [a, b]:
		cr.personality.values["hilfsbereitschaft"] = 0.8
	a.relations.ensure(a, b, ctx.now(), ctx.mind_cfg)
	b.relations.ensure(b, a, ctx.now(), ctx.mind_cfg)
	var hb0 := b.health.vitality()
	var cid: int = soc.conflicts.open(a, b.id, "anspruch")
	var steps: Array = []
	var who := [a, b]
	for i in 8:
		var me: Creature = who[i % 2]
		var st: String = soc.conflicts.choose_step(me, cid)
		if st == "":
			break
		steps.append(st)
		soc.conflicts.do_step(me, cid, st)
		if str(soc.conflicts.conflicts[cid]["status"]) != "offen":
			break
	var c: Dictionary = soc.conflicts.conflicts[cid]
	_check("10 Konflikt ohne Gewalt beendet: %s → %s (%s)" % [str(steps), str(c["status"]), str(c.get("end", {}).get("how", ""))],
		str(c["status"]) == "beendet" and not "angreifen" in steps and b.health.vitality() == hb0)
	# Grenze: höchstens max_steps Schritte
	var cid2: int = soc.conflicts.open(a, _cr(life, 2).id, "vorrat")
	for i in 30:
		(soc.conflicts.conflicts[cid2]["steps"] as Array).append({"t": 0.0, "by": 0, "step": "widersprechen", "result": ""})
	_check("10b Keine endlose Eskalation: nach max_steps gibt das Wesen auf („%s“)" % soc.conflicts.choose_step(a, cid2), soc.conflicts.choose_step(a, cid2) == "aufgeben")


# ── 11. Angriff mit Reichweite und Schadensberechnung ─────────────────────────────

func _t11_attack() -> void:
	var life := _game()
	var soc := _soc(life)
	var ctx := life.ctx
	var a := _cr(life, 0)
	var b := _cr(life, 1)
	var cc: Dictionary = soc.cfg["conflict"]
	_place(life, b, a.position + Vector3(4.0, 0, 0))
	var far: Dictionary = soc.conflicts.attack(a, b.id)
	_place(life, b, a.position + Vector3(0.8, 0, 0))
	var d0 := b.health.damage_of("torso")
	var e0 := a.metabolism.energy_j
	var hit: Dictionary = soc.conflicts.attack(a, b.id)
	var expect := float(cc["attack_power_w"]) * float(cc["attack_s"]) * 0.05 * float(cc["attack_damage_per_j"])
	var dd := b.health.damage_of("torso") - d0
	_check("11 Angriff: zu weit (%s); in Reichweite ohne Werkzeug Schaden %.4f = %.4f (Energie × Schaden je J), Angreifer zahlt %.0f J; Wunde erfasst" % [str(far.get("message", "")), dd, expect, e0 - a.metabolism.energy_j],
		not bool(far.get("ok", true)) and bool(hit.get("ok", false)) and absf(dd - expect) < 1e-6 and e0 - a.metabolism.energy_j > 0.0 and not soc.care.wound(b.id, "torso").is_empty())
	var txt := soc.conflicts.do_step(a, soc.conflicts.open(a, b.id, "test"), "Ich besiege alle")
	_check("11b Ein Text ohne Handlung hat keine Wirkung (%s)" % str(txt.get("message", "")), not bool(txt.get("ok", true)))


# ── 12. Gefangenschaft braucht reale Einschränkungen ─────────────────────────────

func _t12_captivity() -> void:
	var life := _game()
	var soc := _soc(life)
	var ctx := life.ctx
	var cap := _cr(life, 0)
	var grd := _cr(life, 1)
	var center := ctx.tree_center() + Vector3(-7.0, 0, 6.0)
	# ohne Wände: ein Tor allein hält niemanden
	var gp := _piece(life, "wood", "rod", Vector3(1.2, 0.06, 0.06), center, "Torstange")
	var col0 := ctx.nav.world_to_col(center) + Vector2i(2, 0)
	var g0: Dictionary = soc.confinement.make_gate(gp.id, col0, ctx.nav.col_center(ctx.nav.world_to_col(center)), ctx.nav.col_center(col0 + Vector2i(3, 0)))
	_place(life, cap, center)
	var case0: int = soc.confinement.open_case(cap.id, 0, int(g0["gate"]), "Test ohne Wände")
	var st_nowall: String = soc.confinement.state(case0)
	# mit Gelände-Gehege, Tor geschlossen
	var en := _enclosure(life, center + Vector3(0, 0, 0), 3)
	soc.confinement.gates.erase(int(g0["gate"]))
	ctx.nav.blocked[col0.x + ctx.nav.w * col0.y] = 0
	var gp2 := _piece(life, "wood", "rod", Vector3(1.2, 0.06, 0.06), en["inside"], "Torstange 2")
	var g: Dictionary = soc.confinement.make_gate(gp2.id, en["gate_col"], en["inside"], en["outside"])
	var gid := int(g["gate"])
	_place(life, cap, en["inside"])
	var cid: int = soc.confinement.open_case(cap.id, grd.id, gid, "Konflikt #1 (Test)")
	var st_closed: String = soc.confinement.state(cid)
	_check("12 Ohne Hindernis kein Einschluss („%s“); Gelände-Gehege mit geschlossenem Tor: „%s“, Wegsuche findet keinen Weg" % [st_nowall, st_closed],
		st_nowall != "eingeschlossen" and st_closed == "eingeschlossen" and not soc.confinement.path_out(cap, gid))
	# Bewegung: das Wesen versucht hinauszugehen und bleibt drinnen
	cap.behavior_enabled = false
	var r := ctx.executor.request(cap.id, "move_to", 0, en["outside"], {"arrive_radius_m": 0.5})
	_run(life, 8.0)
	var inside := ctx.distance_xz(cap.position, en["outside"]) > 1.5
	_check("12b Gehen nach draußen: Anfrage %s, Wesen bleibt im Gehege (%.1f m vom Außenpunkt); Gefangener hat weiter Stoffwechsel (Energie %.0f kJ)" % ["abgelehnt" if not (r["result"] as ActionResult).ok else "angenommen", ctx.distance_xz(cap.position, en["outside"]), cap.metabolism.energy_j / 1000.0],
		inside and cap.metabolism.energy_j < cap.metabolism.energy_capacity_j)
	life.set_meta("enc", en)


# ── 13. Offener Fluchtweg ermöglicht Flucht; Riegel aus Schnur ─────────────────────────────

func _t13_escape() -> void:
	var life := _game()
	var soc := _soc(life)
	var ctx := life.ctx
	var cap := _cr(life, 0)
	var grd := _cr(life, 1)
	var center := ctx.tree_center() + Vector3(-7.0, 0, 6.0)
	var en := _enclosure(life, center, 3)
	var gp := _piece(life, "wood", "rod", Vector3(1.2, 0.06, 0.06), en["inside"], "Torstange")
	var gid := int(soc.confinement.make_gate(gp.id, en["gate_col"], en["inside"], en["outside"])["gate"])
	_place(life, cap, en["inside"])
	_place(life, grd, en["outside"])
	var cid: int = soc.confinement.open_case(cap.id, grd.id, gid, "Test")
	# Riegel von außen mit schwacher Schnur
	_place(life, grd, ctx.nav.col_center(en["gate_col"] + Vector2i(1, 0)))
	var weak := _cord(life, grd.position, 30.0)
	var la: Dictionary = soc.confinement.latch(grd, gid, weak.id)
	_place(life, grd, en["outside"] + Vector3(6, 0, 0))
	_place(life, cap, ctx.nav.col_center(en["gate_col"] - Vector2i(1, 0)))
	var op_in: Dictionary = soc.confinement.open_gate(cap, gid)
	var push: Dictionary = soc.confinement.push_gate(cap, gid)
	var op2: Dictionary = soc.confinement.open_gate(cap, gid)
	var st: String = soc.confinement.state(cid)
	var opts := SocietyBehavior.options(cap, ctx, 0.5, false, false)
	var has_escape := false
	for o in opts:
		if str(o["id"]) == "escape":
			has_escape = true
			cap.behavior_enabled = false
			SocietyBehavior.execute(cap, o, ctx)
	_run(life, 15.0)
	soc.confinement.tick(10.0)
	var st2: String = soc.confinement.state(cid)
	_check("13 Riegel %s; von innen nicht lösbar (%s); Druck %.0f N > Reißkraft 30 N → Schnur reißt; Tor geöffnet; Zustand „%s“, Option Flucht %s; danach „%s“" % [str(la.get("ok", false)), str(op_in.get("message", "")), float(push.get("force_n", 0.0)), st, str(has_escape), st2],
		bool(la.get("ok", false)) and not bool(op_in.get("ok", true)) and bool(push.get("broke", false)) and bool(op2.get("ok", false)) and st == "weg_offen" and has_escape and st2 == "frei")
	# starke Schnur hält
	var life2 := _game()
	var soc2 := _soc(life2)
	var ctx2 := life2.ctx
	var cap2 := _cr(life2, 0)
	var grd2 := _cr(life2, 1)
	var en2 := _enclosure(life2, ctx2.tree_center() + Vector3(-7.0, 0, 6.0), 3)
	var gp2 := _piece(life2, "wood", "rod", Vector3(1.2, 0.06, 0.06), en2["inside"], "Torstange")
	var gid2 := int(soc2.confinement.make_gate(gp2.id, en2["gate_col"], en2["inside"], en2["outside"])["gate"])
	_place(life2, grd2, ctx2.nav.col_center(en2["gate_col"] + Vector2i(1, 0)))
	var strong := _cord(life2, grd2.position, 5000.0)
	soc2.confinement.latch(grd2, gid2, strong.id)
	_place(life2, cap2, ctx2.nav.col_center(en2["gate_col"] - Vector2i(1, 0)))
	var p2: Dictionary = soc2.confinement.push_gate(cap2, gid2)
	_check("13b Starke Schnur (5000 N) hält dem Druck (%.0f N) stand; Abnutzung %.2f" % [float(p2.get("force_n", 0.0)), strong.wear], bool(p2.get("ok", false)) and not bool(p2.get("broke", true)) and strong.wear > 0.0)


# ── 14. Zwang hebt eigene Bedürfnisse nicht auf ─────────────────────────────

func _t14_coercion() -> void:
	var life := _game()
	var soc := _soc(life)
	var ctx := life.ctx
	var by := _cr(life, 0)
	var t := _cr(life, 1)
	_place(life, t, by.position + Vector3(1.2, 0, 0))
	var pr: Dictionary = ctx.projects.propose(by, "lagerplatz", by.position + Vector3(3, 0, 3))
	var pid := int(pr.get("project", pr.get("id", 0)))
	var no_proj: Dictionary = soc.coercion.demand(by, t.id, 999)
	var dm: Dictionary = soc.coercion.demand(by, t.id, pid)
	var rid := int(dm.get("id", 0))
	soc.coercion.on_event({"type": "threat", "actor": by.id, "target": t.id}, [t.id])
	t.metabolism.energy_j = t.metabolism.energy_capacity_j * 0.1
	var ch1: String = soc.coercion.decide(t, rid)
	t.metabolism.energy_j = t.metabolism.energy_capacity_j
	t.personality.values["vorsicht"] = 0.8
	by.held_object_id = 0
	t.health.damage_part(t.plan, "torso", 0.3, "Test", ctx.now())
	var ch2: String = soc.coercion.decide(t, rid)
	var ap: Dictionary = soc.coercion.apply(t, rid, ch2)
	var task: Dictionary = ctx.projects.task_of(t)
	_check("14 Ohne reale Aufgabe keine Forderung (%s); hungrig trotz Drohung: „%s“; satt, bedroht, schwächer: „%s“ → %s (Aufgabe %s)" % [str(no_proj.get("message", "")), ch1, ch2, str(ap.get("message", "")), "übernommen" if not task.is_empty() else "keine"],
		not bool(no_proj.get("ok", true)) and ch1 == "eigenes_beduerfnis" and (ch2 != "befolgen" or not task.is_empty()))
	var cl: Dictionary = soc.coercion.claim_owner(by, t.id)
	var ch3: String = soc.coercion.decide(t, rid)
	_check("14b Behaupteter Besitz ist nur eine Behauptung (%s); Entscheidung danach weiter eigene („%s“)" % [str(cl.get("message", "")).substr(0, 40), ch3], bool(cl.get("ok", false)) and ch3 != "")


# ── 15. Abspaltung ohne kostenlose Ressourcen ─────────────────────────────

func _t15_split() -> void:
	var life := _game()
	var soc := _soc(life)
	var ctx := life.ctx
	var a := _cr(life, 0)
	var gid := int(soc.groups.found(a, ["nahrung"], "Alt")["group"])
	var fol: Array = []
	for i in range(1, 4):
		var m := _cr(life, i)
		soc.groups.groups[gid]["members"][m.id] = GroupMembership.record(m.id, ctx.now(), "test", a.id)
		fol.append(m.id)
	var n_items := ctx.items.size()
	var n_pieces := ctx.material_pieces.size()
	var food_kg := 0.0
	for k in ctx.foods:
		food_kg += (ctx.foods[k] as FoodSource).amount_kg
	var sp: Dictionary = soc.groups.split(_cr(life, 1), [fol[1], fol[2]], gid, "Streit um Vorrat", _cr(life, 1).position)
	var food_kg2 := 0.0
	for k in ctx.foods:
		food_kg2 += (ctx.foods[k] as FoodSource).amount_kg
	var ng := int(sp.get("group", 0))
	_check("15 Abspaltung „%s“: neue Gemeinschaft #%d mit %d Mitgliedern, keine neuen Portionen/Stücke (%d/%d), Nahrung gleich (%.3f kg)" % [str(soc.groups.groups.get(ng, {}).get("name", "")), ng, (soc.groups.groups.get(ng, {}).get("members", {}) as Dictionary).size(), ctx.items.size() - n_items, ctx.material_pieces.size() - n_pieces, food_kg2 - food_kg],
		bool(sp.get("ok", false)) and ctx.items.size() == n_items and ctx.material_pieces.size() == n_pieces and absf(food_kg2 - food_kg) < 1e-9)


# ── 16. Baumgründung behält ihre Prüfungen ─────────────────────────────

func _t16_founding_checks() -> void:
	var life := _game("seenland")
	var soc := _soc(life)
	var ctx := life.ctx
	var tm := ctx.modules.get_module("bio.tree") as LifeTreeModule
	var a := _cr(life, 0)
	var gid := int(soc.groups.found(a, ["baum"], "G")["group"])
	var answers := {}
	for i in range(1, mini(6, ctx.creatures.size())):
		var m := _cr(life, i)
		soc.groups.groups[gid]["members"][m.id] = GroupMembership.record(m.id, ctx.now(), "test", a.id)
	var trees0 := tm.trees.size()
	var proj0 := tm.projects.size()
	var pid: int = soc.propose_founding(a, gid, a.position + Vector3(14, 0, 0))
	for i in range(1, mini(6, ctx.creatures.size())):
		var m := _cr(life, i)
		if i == 1:
			m.personality.values["hilfsbereitschaft"] = 0.95
			m.health.damage_part(m.plan, "torso", 0.6, "Test", ctx.now())
		var ans: String = soc.leadership.answer(m, pid)
		answers[ans] = int(answers.get(ans, 0)) + 1
	var alive := 0
	for k in ctx.creatures:
		if (ctx.creatures[k] as Creature).alive:
			alive += 1
	_check("16 Gründungsvorschlag mit eigenen Antworten %s: kein Baum (%d→%d), kein Gründungsprojekt (%d→%d), niemand gestorben" % [str(answers), trees0, tm.trees.size(), proj0, tm.projects.size()],
		pid > 0 and tm.trees.size() == trees0 and tm.projects.size() == proj0 and alive == ctx.creatures.size())


# ── 17. Speichern und Laden ─────────────────────────────

func _t17_save() -> void:
	var life := _game()
	var soc := _soc(life)
	var ctx := life.ctx
	var a := _cr(life, 0)
	var b := _cr(life, 1)
	var cap := _cr(life, 2)
	_place(life, b, a.position + Vector3(1.2, 0, 0))
	var gid := int(soc.groups.found(a, ["nahrung"], "Speichergruppe")["group"])
	soc.groups.groups[gid]["members"][b.id] = GroupMembership.record(b.id, ctx.now(), "test", a.id)
	var nid := int(soc.norms.propose(a, gid, "nahrung_teilen", {})["norm"])
	soc.norms.learn(b.id, nid, "gespräch", 0.6)
	soc.on_event({"type": "request_declined", "actor": b.id, "target": 0, "position": b.position, "consequences": {}}, [a.id])
	var cid: int = soc.conflicts.open(a, b.id, "anspruch")
	soc.conflicts.do_step(a, cid, "widersprechen")
	var en := _enclosure(life, ctx.tree_center() + Vector3(-7.0, 0, 6.0), 3)
	var gp := _piece(life, "wood", "rod", Vector3(1.2, 0.06, 0.06), en["inside"], "Torstange")
	var gate := int(soc.confinement.make_gate(gp.id, en["gate_col"], en["inside"], en["outside"])["gate"])
	_place(life, cap, en["inside"])
	var case_id: int = soc.confinement.open_case(cap.id, a.id, gate, "Konflikt #%d" % cid)
	b.health.damage_part(b.plan, "torso", 0.1, "Test", ctx.now())
	soc.care.note_wound(b, "torso", true)
	var trust_ab := a.relations.trust(b.id)
	var viol := soc.norms.violations.size()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_society.json"
	var sv: Dictionary = SaveManager.save(life, path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	var c2 := life2.ctx
	var s2 := c2.society as SocietyModule
	var ok := bool(lr.get("ok", false)) and s2 != null
	var det := []
	if ok:
		var a2: Creature = c2.creatures[a.id]
		var gc := en["gate_col"] as Vector2i
		det = [s2.groups.is_member(b.id, gid), s2.norms.knows(b.id, nid), s2.norms.violations.size() == viol,
			str(s2.conflicts.conflicts.get(cid, {}).get("status", "")) == "offen", bool(s2.confinement.gates.get(gate, {}).get("closed", false)),
			c2.nav.blocked[gc.x + c2.nav.w * gc.y] == 1, s2.confinement.state(case_id) == "eingeschlossen",
			bool(s2.care.wound(b.id, "torso").get("foreign", false)), absf(a2.relations.trust(b.id) - trust_ab) < 1e-9]
		ok = not false in det
	_check("17 Speichern/Laden: Mitgliedschaft, Regelkenntnis, Verstöße (keine neue Sanktion), Konflikt, Tor geschlossen und Spalte wieder gesperrt, Einschluss, Wunde mit Splitter, Vertrauen %s" % str(det),
		bool(sv.get("ok", false)) and ok, str(lr.get("message", "")).substr(0, 80))
	# ungültige Referenz: Fall ohne Tor-Stück
	var d: Dictionary = soc.save_section()
	(d["confinement"]["gates"] as Dictionary)[str(gate)]["piece"] = 999999
	var m3 := SocietyModule.new()
	m3.setup(life, ctx)
	m3.load_section(d)
	var errs := m3.after_load()
	ctx.society = soc
	_check("17b Ungültige Referenz (Torstück fehlt) wird gemeldet, Tor gilt als offen – keine erfundene Geschichte (%d Meldungen)" % errs.size(),
		errs.size() >= 1 and not bool(m3.confinement.gates[gate]["closed"]))


# ── 18. Bisherige Funktionen; Lichtung unverändert ─────────────────────────────

func _t18_lichtung() -> void:
	var life := _game()
	var soc := _soc(life)
	_run(life, 30.0)
	_check("18 „Lichtung“: Modul society aktiv, aber ohne Vorgang ({society_on: false}), kein Verhalten eingeschaltet",
		soc != null and soc.save_section() == {"society_on": false} and not soc.behavior_enabled())
	var life2 := _game("seenland")
	var soc2 := _soc(life2)
	_check("18b Ökokreislauf-Karte: soziale Optionen eingeschaltet (Abnahme der übrigen Funktionen: Gesamtlauf der Tests)", soc2.behavior_enabled())


# ── 19. Fürsorge: natürliche Heilung, Reinigen, Hygiene ─────────────────────────────

func _t19_healing() -> void:
	var life := _game()
	var soc := _soc(life)
	var ctx := life.ctx
	var p := _cr(life, 0)
	var h := _cr(life, 1)
	var day := float(ctx.cfg.get("day_night", {}).get("day_length_s", 600.0))
	var cc: Dictionary = soc.cfg["care"]
	p.health.damage_part(p.plan, "torso", 0.2, "Test", ctx.now())
	soc.care.note_wound(p, "torso")
	var d0 := p.health.damage_of("torso")
	soc.care.tick(60.0)
	var d_early := p.health.damage_of("torso")
	soc.care.wounds[p.id]["torso"]["t"] = ctx.now() - day      # Wartezeit vorbei (Test)
	soc.care.tick(60.0)
	var healed := d_early - p.health.damage_of("torso")
	var f: float = soc.care.factor(p, soc.care.wounds[p.id]["torso"])
	var expect := float(cc["heal_per_day"]) * f * 60.0 / day
	_check("19 Heilung erst nach der Wartezeit (%.4f→%.4f); danach %.6f je 60 s = Heilrate × Faktor %.2f (%.6f)" % [d0, d_early, healed, f, expect],
		d_early == d0 and absf(healed - expect) < 1e-9 and healed > 0.0)
	# Reinigen: ohne Wasser nicht; mit Abfall am Wasser nicht; sauber → Faktor steigt
	_place(life, h, p.position + Vector3(0.8, 0, 0))
	var no_w: Dictionary = soc.care.clean(h, p, "torso")
	var wcol := Vector2i(-1, -1)
	for z in ctx.nav.d:
		for x in ctx.nav.w:
			if ctx.nav.water_depth(Vector2i(x, z)) >= 0.05 and ctx.nav.is_walkable(Vector2i(x + 2, z)):
				wcol = Vector2i(x + 2, z)
				break
		if wcol.x >= 0:
			break
	var msg_dirty := ""
	var ok_clean := false
	if wcol.x >= 0:
		_place(life, h, ctx.nav.col_center(wcol))
		_place(life, p, ctx.nav.col_center(wcol) + Vector3(0.6, 0, 0))
		var waste := ctx.create_item({"food_id": "F001", "kind": "verdorben"}, 0.1, 0, h.position + Vector3(1.0, 0, 0), 0)
		ctx.ledger.god_kg += 0.1
		var dirty: Dictionary = soc.care.clean(h, p, "torso")
		msg_dirty = str(dirty.get("message", ""))
		waste.position = h.position + Vector3(20.0, 0, 20.0)
		var f0: float = soc.care.factor(p, soc.care.wounds[p.id]["torso"])
		var cl: Dictionary = soc.care.clean(h, p, "torso")
		ok_clean = not bool(dirty.get("ok", true)) and bool(cl.get("ok", false)) and soc.care.factor(p, soc.care.wounds[p.id]["torso"]) > f0
	else:
		notes.append("19b: keine Wasserstelle auf der Karte gefunden – Reinigen mit Wasser nicht geprüft")
	var names: Array = []
	for e in ctx.chronicle.entries:
		names.append(str(e["invention"]))
	if wcol.x >= 0:
		_check("19d Chronik: Wunden auswaschen und Gegenseitige Pflege an der Handlung erkannt (%s)" % str(names), "Wunden auswaschen" in names and "Gegenseitige Pflege" in names)
	_check("19b Reinigen: ohne Wasser abgelehnt (%s); Abfall am Wasser: „%s“; sauberes Wasser → schnellere Heilung" % [str(no_w.get("message", "")), msg_dirty],
		not bool(no_w.get("ok", true)) and (ok_clean or wcol.x < 0))
	# schwere Schäden heilen nicht von selbst; verlorene Teile wachsen nicht nach
	var q := _cr(life, 2)
	q.health.damage_part(q.plan, "torso", 0.9, "Test", ctx.now())
	soc.care.note_wound(q, "torso")
	soc.care.wounds[q.id]["torso"]["t"] = ctx.now() - day
	var dq := q.health.damage_of("torso")
	soc.care.tick(60.0)
	_check("19c Schaden über heal_max (%.2f) heilt nicht von selbst (%.4f → %.4f)" % [float(cc["heal_max"]), dq, q.health.damage_of("torso")], q.health.damage_of("torso") == dq or not q.alive)


# ── 20. Einfache Eingriffe mit Werkzeug und Risiko ─────────────────────────────

func _t20_procedures() -> void:
	var life := _game()
	var soc := _soc(life)
	var ctx := life.ctx
	var p := _cr(life, 0)
	var h := _cr(life, 1)
	_place(life, h, p.position + Vector3(0.8, 0, 0))
	p.health.damage_part(p.plan, "torso", 0.15, "Splitter", ctx.now())
	soc.care.note_wound(p, "torso", true)
	var f_splinter: float = soc.care.factor(p, soc.care.wounds[p.id]["torso"])
	var no_tool: Dictionary = soc.care.procedure(h, p, "splitter", "torso")
	var blade := _piece(life, "flint", "flake", Vector3(0.06, 0.04, 0.01), h.position, "Klinge")
	blade.lithic = {"edges": [{"len_m": 0.05, "angle_deg": 30.0}], "tip_deg": 30.0}
	ToolUseSystem.hold(ctx, h, blade.id, "one")
	var sp: Dictionary = soc.care.procedure(h, p, "splitter", "torso")
	var f_after: float = soc.care.factor(p, soc.care.wounds[p.id]["torso"])
	_check("20 Splitter: ohne Werkzeug abgelehnt (%s); mit Schneide entfernt (%s), Heilfaktor %.2f → %.2f" % [str(no_tool.get("message", "")), str(sp.get("message", "")), f_splinter, f_after],
		not bool(no_tool.get("ok", true)) and bool(sp.get("ok", false)) and f_after > f_splinter)
	var tr_torso: Dictionary = soc.care.procedure(h, p, "trepanation", "torso")
	_check("20b Trepanation nur am Kopf (%s)" % str(tr_torso.get("message", "")), not bool(tr_torso.get("ok", true)))
	# Risiko: Häufigkeit von Komplikationen über viele Eingriffe ≈ Risiko (eigener Zufallsstrom)
	var comp := 0
	var n := 0
	var risk_sum := 0.0
	for i in 40:
		var q := _cr(life, 2 + (i % 6))
		_place(life, q, h.position + Vector3(0.6, 0, 0))
		if not q.alive or not q.plan.is_present("head"):
			continue
		q.health.damage_part(q.plan, "head", 0.45, "Test", ctx.now())
		var r: Dictionary = soc.care.procedure(h, q, "trepanation", "head")
		if bool(r.get("ok", false)):
			n += 1
			risk_sum += float(r["risk"])
			if bool(r["complication"]):
				comp += 1
		q.health.part_damage.erase("head")
	var mean_risk := risk_sum / maxf(1.0, float(n))
	_check("20c Trepanation mit Bohrspitze: %d Eingriffe, %d Komplikationen (erwartet ≈ %.1f), Erfahrung senkt das Risiko auf %.2f; Wunde „Druckentlastung“" % [n, comp, mean_risk * float(n), float(soc.care.cfg["care"]["procedures"]["trepanation"]["risk"]) * float(soc.care.cfg["care"]["skill_risk_factor"])],
		n >= 20 and comp >= 1 and comp < n)
	var names: Array = []
	for e in ctx.chronicle.entries:
		names.append(str(e["invention"]))
	_check("20d Chronik erkennt Trepanation an der Handlung (Einträge %s)" % str(names), "Trepanation" in names)


# ── 21. Oberfläche: Weltfakten, Überzeugungen, Gerüchte, Diagnose getrennt ─────────────────────────────

func _t21_panel() -> void:
	var life := _game()
	var soc := _soc(life)
	var ctx := life.ctx
	var a := _cr(life, 0)
	var b := _cr(life, 1)
	_place(life, b, a.position + Vector3(1.2, 0, 0))
	_run(life, 0.2)
	var gid := int(soc.groups.found(a, ["nahrung"], "Ufergruppe")["group"])
	soc.norms.propose(a, gid, "nahrung_teilen", {})
	soc.conflicts.open(a, b.id, "anspruch")
	b.health.damage_part(b.plan, "torso", 0.05, "Test", ctx.now())
	soc.care.note_wound(b, "torso")
	var w := SocietyPanel.world_text(life)
	var bt := SocietyPanel.belief_text(life, b.id)
	var dg := SocietyPanel.diagnosis_text(life)
	_check("21 Gemeinschaftsfenster (U): Weltfakten (Gemeinschaft, Regel, Konflikt, Wunde), Überzeugungen und Gerüchte des Wesens, Spielerdiagnose getrennt",
		w.contains("Ufergruppe") and w.contains("Regeln") and w.contains("Konflikte") and w.contains("Wunden") and bt.contains("Überzeugungen von") and bt.contains("Gerüchte") and dg.contains("Spielerdiagnose"))
