class_name LifeTreeModule
extends SimModule
## Alpha 1.6 (Plan docs/plan_alpha_1_6.md, docs/reproduction_and_trees.md): Lebensbaum und Nachwuchs (Prompt 7, Teil 1).
## Nur im Ökosystem-Profil „kreislauf“ (Plan L1): auf der „Lichtung“ (statisch) tut das Modul nichts und schreibt nur
## {"tree_on": false} – Gleichheitsnachweis. Ein Spielstand ohne diesen Abschnitt lädt ohne Nachwuchs.
## Je Spielstunde: Licht der Krone → Vorrat, Erhaltung, Stickstoff aus dem Boden unter der Krone, Entwicklung der
## Keimlinge, Freigabe fertiger Jungwesen, Start neuer Keime (wenn Vorrat, Jahreszeit, Nahrung und Grenze es erlauben),
## Jugendzeit der Jungwesen. Das Wurzelbeet verarbeitet eingebrachte Biomasse fortlaufend.

var trees: Array = []                  # LifeTree; [0] = Baum der Karte
var lineage := LineageRegistry.new()
var projects: Array = []               # Gründungsprojekte (TreeFounding)
var next_project: int = 1
var enabled: bool = false
var done_h: int = -1
var born: int = 0                      # Zähler für Namen der Jungwesen
var food_n: Dictionary = {}            # Plan L11: Stickstoff in geernteter Nahrung (NutrientReturn), {} = noch nicht begonnen
var _cfg: Dictionary = {}
var _armed: bool = false
var _founders_done: bool = false
var forced_mutation: String = ""       # Alpha 1.7: Entwicklermodus – nächster Keim mit dieser Mutation (gekennzeichnet)


func _init() -> void:
	id = "bio.tree"
	title = "Lebensbaum und Nachwuchs"
	depends_on = ["ecology.fish"]
	has_section = true
	section_optional = true
	load_order = 14


func setup(p_life, p_ctx: LifeContext) -> void:
	super.setup(p_life, p_ctx)
	ctx.life_trees = self


func on_world_built() -> void:
	_cfg = life.db.config("life_tree")
	trees.clear()
	projects.clear()
	lineage = LineageRegistry.new()
	next_project = 1
	enabled = false
	done_h = -1
	born = 0
	_founders_done = false
	food_n = {}
	_armed = true


func hour_s() -> float:
	return ctx.day_night.day_length_s / 24.0


func bio_per_hour() -> float:
	var eco: EcologySystem = ctx.ecology
	return eco.bio_per_day / 24.0 if eco != null else 365.0 / 32.0 / 24.0


func on_new_game() -> void:
	if not _armed:
		return
	_armed = false
	if ctx.ecology == null or not ctx.ecology.enabled() or _cfg.is_empty():
		return
	var t := LifeTree.new()
	t.id = 1
	t.label = "Lebensbaum"
	t.position = life.tree_node.position if life.tree_node != null else ctx.tree_center()
	_set_crown(t, ctx.shade_cols.keys())
	var pc: Dictionary = _cfg.get("pool", {})
	t.bio_dm = float(pc.get("start_dm_kg", 2.0))
	t.n_kg = float(pc.get("start_n_kg", 0.06))
	t.start_dm = t.bio_dm
	t.start_n = t.n_kg
	t.created_t = ctx.now()
	t.base_genes = CreatureGenerator.make_genes(int(life.world.world_seed) * 13 + 707, life.db)   # Alpha 1.7: Grundbauplan
	for i in int(_cfg.get("slots", 3)):
		t.slots.append({})
	trees.append(t)
	enabled = true
	done_h = int(floor(ctx.now() / hour_s()))
	ctx.log_event("tree_start", [], {"crown_m2": t.crown_m2, "cells": t.crown_cells.size(), "dm": t.bio_dm})


func _set_crown(t: LifeTree, cols: Array) -> void:
	var cs := ctx.terrain.cell_size()
	var eco: EcologySystem = ctx.ecology
	var cells := {}
	for c in cols:
		var cc: Vector2i = c
		cells[eco.cell_of(Vector3((cc.x + 0.5) * cs, 0, (cc.y + 0.5) * cs))] = true
	var keys := cells.keys()
	keys.sort()
	t.crown_cells = PackedInt32Array(keys)
	t.crown_m2 = maxf(4.0, float(cols.size()) * cs * cs)


func generation_of(t: LifeTree) -> int:
	var g := 1
	var cur := t
	var guard := 0
	while cur.founded_by != 0 and guard < 50:
		guard += 1
		var p := TreeFounding.find(projects, cur.founded_by)
		if p.is_empty():
			break
		g += 1
		cur = tree_by_id(int(p["tree"]))
		if cur == null:
			break
	return g


func tree_by_id(tid: int) -> LifeTree:
	for t in trees:
		if (t as LifeTree).id == tid:
			return t
	return null


func tick(dt: float, _zone: int) -> void:
	if not enabled:
		return
	if not _founders_done:
		lineage.ensure_founders(ctx.creatures, 1)
		_founders_done = true
	for t in trees:
		var tr: LifeTree = t
		if not tr.bed.is_empty():
			_return_n(tr, RootBed.process(tr, dt, _cfg))
	var h := int(floor(ctx.now() / hour_s()))
	while done_h < h:
		done_h += 1
		_hour()


## Ein Stundenschritt aller Bäume.
## Bisher insgesamt aus Portionen in die Wurzelbeete gegebener Stickstoff.
func _bed_n_total() -> float:
	var s := 0.0
	for t in trees:
		s += float((t as LifeTree).book["bed_n"])
	return s


func _hour() -> void:
	var bio := bio_per_hour()
	if food_n.is_empty():
		food_n = NutrientReturn.fresh(ctx, _bed_n_total())
	else:
		NutrientReturn.step(ctx, food_n, _bed_n_total())
	var alive := 0
	for cid in ctx.creatures:
		if (ctx.creatures[cid] as Creature).alive:
			alive += 1
	var food_kj := available_food_kj()
	var season: int = ctx.day_night.calendar.season_index(ctx.now()) if ctx.day_night.seasons else 1
	for t in trees:
		var tr: LifeTree = t
		_light_and_upkeep(tr, bio)
		_soil_n(tr, bio)
		var ready := DevelopmentSystem.step(tr, bio, _cfg)
		for slot in ready:
			born += 1
			var cr := ReproductionSystem.release(tr, int(slot), ctx, _cfg, lineage, generation_of(tr), 50 + born)
			if cr == null:
				born -= 1
			else:
				alive += 1
		var why := ReproductionSystem.start_blocker(tr, ctx, _cfg, alive, food_kj, season)
		tr.status_text = why
		if why == "":
			var rng: RandomNumberGenerator = ctx.rng_streams.stream("bio.tree")
			var fm := forced_mutation
			var sl := ReproductionSystem.start(tr, ctx, _cfg, int(life.world.world_seed) * 31 + 900000 + int(tr.book["seedlings"] + tr.book["nonviable"]) * 7919 + tr.id * 104729 + rng.randi_range(0, 9999), fm)
			if sl >= 0 and fm != "":
				forced_mutation = ""
				ctx.log_event("mutation_forced", [], {"tree": tr.id, "trait": fm, "note": "ENTWICKLERMODUS – ausdrücklich ausgelöst, keine Strahlung"}, "warning")
		_fade_traits(tr)
	_juvenile_growth()


## Licht der Krone (gebucht als „gebunden“), Anteil in den Vorrat; Erhaltung des Vorrats (veratmet).
func _light_and_upkeep(t: LifeTree, bio: float) -> void:
	var lc: Dictionary = _cfg.get("light", {})
	var eco: EcologySystem = ctx.ecology
	var light: float = ctx.day_night.light(ctx.now() - hour_s() * 0.5)
	var par_mj: float = float(eco.p.get("par_max_w_m2", 450.0)) * light * 3600.0 * eco.bio_per_day / 1.0e6
	var t_c: float = float(ctx.climate.air_c(t.position)) if ctx.climate != null else 15.0
	var f_t := _temp_factor(t_c, lc)
	var moist: float = eco.env_moist.call(t.position) if eco.env_moist.is_valid() else 0.6
	var f_w := clampf((moist - float(lc.get("water_wilt", 0.2))) / maxf(1e-6, float(lc.get("water_crit", 0.5)) - float(lc.get("water_wilt", 0.2))), 0.0, 1.0)
	var gross := float(lc.get("lue_kg_per_mj", 0.0025)) * par_mj * t.crown_m2 * f_t * f_w
	var pc: Dictionary = _cfg.get("pool", {})
	var to_pool := minf(gross * float(lc.get("alloc_to_pool", 0.25)), maxf(0.0, float(pc.get("dm_max_kg", 40.0)) - t.bio_dm))
	var maint := minf(t.bio_dm + to_pool, t.bio_dm * float(pc.get("rm_per_bioday", 0.002)) * bio)
	t.bio_dm += to_pool - maint
	t.book["fixed"] += to_pool
	t.book["respired"] += maint


static func _temp_factor(t_c: float, lc: Dictionary) -> float:
	var lo := float(lc.get("t_min_c", 3.0))
	var opt := float(lc.get("t_opt_c", 20.0))
	var hi := float(lc.get("t_max_c", 35.0))
	if t_c <= lo or t_c >= hi:
		return 0.0
	return (t_c - lo) / (opt - lo) if t_c < opt else (hi - t_c) / (hi - opt)


## Stickstoff aus den Rasterzellen unter der Krone (Abfuhr in der Stickstoffbilanz des Ökosystems).
func _soil_n(t: LifeTree, bio: float) -> void:
	var pc: Dictionary = _cfg.get("pool", {})
	var eco: EcologySystem = ctx.ecology
	var room := maxf(0.0, float(pc.get("n_max_kg", 1.2)) - t.n_kg)
	var frac := minf(1.0, float(pc.get("n_uptake_per_bioday", 0.01)) * bio)
	for c in root_cells(t):
		if room <= 0.0:
			break
		var u := minf(room, maxf(0.0, eco.soil_n[c]) * frac)
		if u <= 0.0:
			continue
		eco.soil_n[c] -= u
		eco.book["n_to_tree"] += u
		t.n_kg += u
		t.book["n_soil"] += u
		room -= u


## Stickstoff aus Verlusten des Beets zurück in den Boden unter der Krone (Zufuhr in der Bilanz des Ökosystems).
## Plan L11: Wurzelraum – Rasterzellen bis root_radius_factor × Kronenradius um den Stamm (Wurzeln reichen weiter als die
## Krone), mindestens die Zellen unter der Krone. Feste Reihenfolge; aus der Lage bestimmt, nicht im Spielstand.
func root_cells(t: LifeTree) -> PackedInt32Array:
	if not t.root_cells.is_empty():
		return t.root_cells
	var eco: EcologySystem = ctx.ecology
	var r := sqrt(t.crown_m2 / PI) * float(_cfg.get("pool", {}).get("root_radius_factor", 1.0))
	var cells := {}
	for c in t.crown_cells:
		cells[int(c)] = true
	for gz in eco.gh:
		for gx in eco.gw:
			if Vector2((float(gx) + 0.5) * eco.grid_m - t.position.x, (float(gz) + 0.5) * eco.grid_m - t.position.z).length() <= r:
				cells[gx + gz * eco.gw] = true
	var keys := cells.keys()
	keys.sort()
	t.root_cells = PackedInt32Array(keys)
	return t.root_cells


func _return_n(t: LifeTree, n: float) -> void:
	if n <= 0.0 or t.crown_cells.is_empty():
		return
	var eco: EcologySystem = ctx.ecology
	var each := n / float(t.crown_cells.size())
	for c in t.crown_cells:
		eco.soil_n[c] += each
	eco.book["n_from_tree"] += n


## Jugendzeit: Fähigkeiten der Jungwesen wachsen linear auf 1.
func _juvenile_growth() -> void:
	var jc: Dictionary = _cfg.get("juvenile", {})
	var days := maxf(0.01, float(jc.get("days", 4.0)))
	var g0 := float(jc.get("growth_start", 0.6))
	for cid in lineage.records:
		var cr: Creature = ctx.creatures.get(int(cid), null)
		if cr == null or not cr.alive or cr.growth >= 1.0:
			continue
		var age_d := (ctx.now() - float(lineage.records[cid]["born_t"])) / ctx.day_night.day_length_s
		var g := clampf(g0 + (1.0 - g0) * age_d * Genome.growth_rate(cr.base_genes) / days, g0, 1.0)
		if g >= 0.999:
			g = 1.0
		if absf(g - cr.growth) > 0.02 or g == 1.0:
			cr.growth = g
			cr.refresh_body(ctx)


## Nahrung der Karte [kJ]: Quellen + Vorräte + Fische (für „Nachwuchs nur, wenn die Nahrung reicht“).
func available_food_kj() -> float:
	var e := 0.0
	for fid in ctx.foods:
		var f: FoodSource = ctx.foods[fid]
		e += f.amount_kg * f.energy_j_per_kg / 1000.0
	e += FoodStoreSystem.stock_kj(ctx)
	if ctx.fish != null and ctx.fish.enabled:
		var fd: Dictionary = life.db.config("ecology").get("foods", {}).get("F004", {})
		e += ctx.fish.total_kg() * float(fd.get("nutrition", 24.0)) * 3.0
	return e


## Wasser und Stickstoffanteil einer Nahrung fürs Beet.
func food_props(food_id: String) -> Dictionary:
	var pm = life.modules.get_module("ecology.plants")
	var fd: Dictionary = pm.food_def(food_id) if pm != null else {}
	var nb: Dictionary = _cfg.get("bed", {}).get("n_frac_of_dm", {})
	return {"water": float(fd.get("water_content", 0.5)), "n_frac": float(nb.get(food_id, nb.get("default", 0.02)))}


## Nächster Baum mit Wurzelbeet in Reichweite (null = keiner).
func tree_near(pos: Vector3, reach: float) -> LifeTree:
	var best: LifeTree = null
	var bd := INF
	for t in trees:
		var d := ctx.distance_xz(pos, (t as LifeTree).position)
		if d <= reach and d < bd:
			bd = d
			best = t
	return best


# ── Merkmalsaufnahme (Alpha 1.7, Prompt 7 §7) ───────

## Nimmt einen biologischen Teil eines toten Wesens ins Beet: Teil (mit Anhängen) vom Körper entfernen, Masse als Biomasse
## verarbeiten, Merkmale des Teiltyps (genetics.json → part_types) mit Quelle in den Merkmalsvorrat des Baums.
## Geburtszeit eines Jungwesens [s]; −1 = Startbevölkerung oder unbekannt (Alpha 1.7, D22).
func born_t(cid: int) -> float:
	var r: Dictionary = lineage.records.get(cid, {})
	return float(r["born_t"]) if int(r.get("generation", 0)) > 0 else -1.0


func take_part(t: LifeTree, corpse: Creature, pid: String) -> Dictionary:
	var gcfg: Dictionary = life.db.config("genetics")
	var uc: Dictionary = gcfg.get("uptake", {})
	var types := {}
	var mass := 0.0
	var ids: Array = [pid]
	var plan: BodyPlan = corpse.plan
	# Teil und alles, was daran hängt
	var i := 0
	while i < ids.size():
		for q in plan.parts:
			if str(plan.parts[q]["parent"]) == str(ids[i]) and plan.is_present(q) and not q in ids:
				ids.append(q)
		i += 1
	for q in ids:
		if DepositPartAction.is_biological(plan, q):
			mass += plan.part_mass(q, ctx.sim.materials)
			types[str(plan.parts[q]["type"])] = true
	var foreign: Array = ids.filter(func(q): return str(plan.parts[q]["type"]) in BodyPlan.FOREIGN_TYPES)
	plan.remove_part(pid, "ins Wurzelbeet gegeben")
	for q in foreign:        # Alpha 1.7 (D22): Stein und Metall am Teil werden nie Biomasse – sie bleiben als Stück liegen
		BodyInlay.drop(ctx, corpse, str(q), "ausgebaut:%d" % corpse.id)
	corpse.refresh_body(ctx)
	var dm := mass * float(uc.get("dm_frac", 0.25))
	var n := dm * float(uc.get("n_frac_of_dm", 0.03))
	t.bed.append({"food": "teil:" + pid, "fresh_kg": mass, "dm": dm, "n": n, "left_s": float(_cfg.get("bed", {}).get("process_s_per_kg", 60.0)) * mass, "t": snappedf(ctx.now(), 0.1)})
	t.book["bed_dm"] += dm
	t.book["bed_n"] += n
	var defs: Dictionary = TraitDefinition.load_all(life.db)
	var got: Array = []
	for tid in TraitDefinition.supported(defs):
		var td: Dictionary = defs[tid]
		var hit := false
		for ty in td.get("part_types", []):
			if types.has(str(ty)):
				hit = true
		if not hit:
			continue
		var v = TraitDefinition.value_of(td, corpse.base_genes)
		if v == null:
			continue
		t.traits.append({"trait": tid, "value": v, "source": "%s (#%d, %s)" % [corpse.display_name, corpse.id, pid], "part": pid, "t": snappedf(ctx.now(), 0.1)})
		got.append(tid)
	while t.traits.size() > int(uc.get("max_traits", 12)):
		t.traits.pop_front()
	lineage.note_change(corpse.id, ctx.now(), "Teil „%s“ ins Wurzelbeet von %s gegeben (Merkmale: %s)" % [pid, t.label, ", ".join(got)])
	ctx.log_event("part_to_bed", [corpse.id], {"tree": t.id, "part": pid, "kg": mass, "traits": got})
	return {"message": "Teil „%s“ (%.2f kg) im Wurzelbeet; Merkmale: %s" % [pid, mass, ", ".join(got) if not got.is_empty() else "keine"], "traits": got, "kg": mass}


## Alpha 1.9 (Roadmap Muss 10, Plan T18, Prompt 8 §16): ein Teil eines Tieres (Werkstoff-Stück aus dem Zerlegen) ins
## Wurzelbeet. Masse wie Biomasse (dm_frac), das Stück verschwindet (nicht verdoppelt). Merkmale nur nach der Zuordnung
## animals.json → uptake (z. B. Haut → Widerstandsfähigkeit, Wert aus der Verteidigung der Tierstufe im Bereich des
## Merkmals); nicht unterstützte Merkmale werden mit Grund gemeldet, aber nie aktiviert. Herkunft „Tier“.
func take_animal_piece(t: LifeTree, mp: MaterialPiece) -> Dictionary:
	var gcfg: Dictionary = life.db.config("genetics")
	var uc: Dictionary = gcfg.get("uptake", {})
	var acfg: Dictionary = life.db.config("animals")
	var part := str(mp.lithic.get("part", ""))
	var sp_key := str(mp.lithic.get("from", ""))
	var mass := mp.mass_kg
	var dm := mass * float(uc.get("dm_frac", 0.25))
	var n := dm * float(uc.get("n_frac_of_dm", 0.03))
	t.bed.append({"food": "tierteil:" + part, "fresh_kg": mass, "dm": dm, "n": n, "left_s": float(_cfg.get("bed", {}).get("process_s_per_kg", 60.0)) * mass, "t": snappedf(ctx.now(), 0.1)})
	t.book["bed_dm"] += dm
	t.book["bed_n"] += n
	var rule: Dictionary = acfg.get("uptake", {}).get(part, {})
	var got: Array = []
	var shown: Array = []
	var defs: Dictionary = TraitDefinition.load_all(life.db)
	var tid := str(rule.get("trait", ""))
	if tid != "" and defs.has(tid) and tid in TraitDefinition.supported(defs):
		var td: Dictionary = defs[tid]
		var rg: Array = td.get("range", [1.0, 1.0])
		var st: Array = acfg.get("species", {}).get(sp_key, {}).get("stages", [])
		var stage := clampi(int(mp.lithic.get("stage", 0)), 0, maxi(0, st.size() - 1))
		var lo := 1e9
		var hi := -1e9
		for sd in st:
			lo = minf(lo, float(sd.get(str(rule.get("from", "defense")), 0.0)))
			hi = maxf(hi, float(sd.get(str(rule.get("from", "defense")), 0.0)))
		var f := 0.5 if st.is_empty() or hi <= lo else (float(st[stage].get(str(rule.get("from", "defense")), lo)) - lo) / (hi - lo)
		var v := snappedf(lerpf(float(rg[0]), float(rg[1]), clampf(0.5 + 0.5 * f, 0.0, 1.0)), 0.001)
		t.traits.append({"trait": tid, "value": v, "source": "Tier %s (%s, Kadaver %s)" % [str(acfg.get("species", {}).get(sp_key, {}).get("name", sp_key)), part, mp.origin], "part": part, "t": snappedf(ctx.now(), 0.1), "origin": "tier"})
		got.append(tid)
	elif str(rule.get("unsupported", "")) != "":
		shown.append(str(rule["unsupported"]))
	while t.traits.size() > int(uc.get("max_traits", 12)):
		t.traits.pop_front()
	ConstructionSystem.remove_piece(ctx, mp.id)
	ctx.log_event("animal_part_to_bed", [mp.id], {"tree": t.id, "part": part, "species": sp_key, "kg": mass, "traits": got, "not_supported": shown})
	return {"message": "Tierteil „%s“ (%.2f kg) im Wurzelbeet; Merkmale: %s%s" % [part, mass, ", ".join(got) if not got.is_empty() else "keine", (" – nicht unterstützt: " + "; ".join(shown)) if not shown.is_empty() else ""],
		"traits": got, "not_supported": shown, "kg": mass}


## Alpha 1.14 (Entscheidung D23 d, Prompt 7 §7: „lebende Wesen nur über einen gesonderten, ausdrücklichen Vorgang“): der Baum nimmt ein ganzes
## Wesen auf – lebend nur aus SacrificeSystem (es stirbt dabei), sonst eine Leiche. Reine Ressourcenaufnahme: Biomasse des lebenden
## Gewebes ins Beet gebucht, KEINE Merkmalsaufnahme. Fremdteile werden nie Biomasse, sie bleiben als Stücke am Baum liegen. Der Körper
## ist danach nicht mehr in der Welt (death.im_baum); Datensatz und Abstammung bleiben. Ein offenes Gründungsprojekt dieses Baums zählt ein
## geopfertes (nicht: schon totes) Wesen genau einmal – über den vorhandenen Zähler TreeFounding.register.
func take_body(t: LifeTree, cr: Creature, cause: String) -> Dictionary:
	var was_alive := cr.alive
	if was_alive:
		cr.die(cause, ctx)
	var kg := cr.plan.total_mass(ctx.sim.materials) - cr.plan.foreign_mass(ctx.sim.materials)
	for q in cr.plan.foreign_ids():
		BodyInlay.drop(ctx, cr, str(q), "vom Baum zurückgelassen:%d" % cr.id)
		cr.plan.remove_part(str(q), "vom Baum nicht aufgenommen")
	var uc: Dictionary = life.db.config("genetics").get("uptake", {})
	var dm := kg * float(uc.get("dm_frac", 0.25))
	var n := dm * float(uc.get("n_frac_of_dm", 0.03))
	t.bed.append({"food": "wesen:%d" % cr.id, "fresh_kg": kg, "dm": dm, "n": n, "left_s": float(_cfg.get("bed", {}).get("process_s_per_kg", 60.0)) * kg, "t": snappedf(ctx.now(), 0.1)})
	t.book["bed_dm"] += dm
	t.book["bed_n"] += n
	cr.death["im_baum"] = t.id
	cr.death["kg_im_baum"] = kg
	cr.refresh_body(ctx)
	var pid := 0
	if was_alive:
		for p in projects:
			if int(p["tree"]) == t.id and str(p["status"]) == "sammelt" and bool(TreeFounding.register(projects, int(p["id"]), cr.id, _cfg)["ok"]):
				pid = int(p["id"])
				break
	lineage.note_change(cr.id, ctx.now(), "%s aufgenommen (%s)" % [t.label, cause])
	ctx.log_event("body_to_tree", [cr.id], {"tree": t.id, "kg": kg, "dm": dm, "project": pid})
	return {"message": "%s nimmt #%d auf (%.1f kg)" % [t.label, cr.id, kg], "kg": kg, "project": pid}


## Alpha 1.9 (D23 a): Metall oder Stein ins Wurzelbeet – eigener Vorrat des Baums, keine Biomasse, kein Merkmal (TreeMinerals).
func take_mineral_piece(t: LifeTree, mp: MaterialPiece) -> Dictionary:
	var kg := mp.mass_kg
	var mat := mp.material_id
	TreeMinerals.add(t, mat, kg)
	ConstructionSystem.remove_piece(ctx, mp.id)
	ctx.log_event("mineral_to_tree", [mp.id], {"tree": t.id, "material": mat, "kg": kg})
	return {"message": "%s (%.2f kg) im Lebensbaum – er baut es in den Nachwuchs ein" % [AppearanceSystem.material_name(life.sim.materials, mat), kg], "traits": [], "kg": kg}


## Alpha 1.9 (D23 a): aufgenommene Tiermerkmale verblassen. Solange ein lebendes Wesen oder ein Keimling das Merkmal trägt, bleibt es
## frisch (strength → 1); trägt es niemand mehr, sinkt die Stärke über fade_days bis zum Vergessen – so führt ein Weg zurück zum
## Ursprung. Ein noch nie vererbtes Merkmal hat vorher fade_wait_days Zeit. Merkmale von Wesen (1.7) verblassen nicht.
func _fade_traits(t: LifeTree) -> void:
	if not t.traits.any(func(a): return str(a.get("origin", "")) == "tier"):
		return
	var uc: Dictionary = life.db.config("genetics").get("uptake", {})
	var day: float = ctx.day_night.day_length_s
	var step := hour_s() / (maxf(0.1, float(uc.get("fade_days", 16.0))) * day)
	var carried := {}
	for cid in ctx.creatures:
		if (ctx.creatures[cid] as Creature).alive:
			for s in lineage.records.get(cid, {}).get("sources", []):
				carried["%s|%s" % [s["trait"], s["from"]]] = true
	for sl in t.slots:
		for s in (sl as Dictionary).get("sources", []):
			carried["%s|%s" % [s["trait"], s["from"]]] = true
	var keep: Array = []
	for a in t.traits:
		if str(a.get("origin", "")) == "tier":
			var st := float(a.get("strength", 1.0))
			if carried.has("%s|%s" % [a["trait"], a["source"]]):
				st = minf(1.0, st + step)
				a["used"] = true
			elif bool(a.get("used", false)) or ctx.now() - float(a["t"]) > float(uc.get("fade_wait_days", 32.0)) * day:
				st -= step
			if st <= 0.0:
				ctx.log_event("trait_forgotten", [], {"tree": t.id, "trait": a["trait"], "source": a["source"]})
				continue
			if st < 1.0 or a.has("strength"):
				a["strength"] = st
		keep.append(a)
	t.traits = keep


# ── Gründungsprojekte (Plan L7) ─────────────────

## Standortprüfung: auf der Karte, begehbar, trocken, Abstand zu allen Bäumen. "" = in Ordnung.
func site_problem(site: Vector3) -> String:
	var col := ctx.nav.world_to_col(site)
	if not ctx.nav.in_bounds(col):
		return "außerhalb der Karte"
	if ctx.terrain.water_depth_m(col.x, col.y) > 0.0:
		return "im Wasser"
	if not ctx.nav.is_walkable(col):
		return "nicht begehbar"
	var md := float(_cfg.get("founding", {}).get("min_dist_m", 12.0))
	for t in trees:
		if ctx.distance_xz(site, (t as LifeTree).position) < md:
			return "zu nah an %s (%.1f m, mindestens %.0f m)" % [(t as LifeTree).label, ctx.distance_xz(site, (t as LifeTree).position), md]
	return ""


func create_project(tree_id: int, site: Vector3, test: bool) -> Dictionary:
	var p := TreeFounding.new_project(projects, next_project, tree_id, site, ctx.now(), test)
	next_project += 1
	ctx.log_event("founding_project", [], {"id": p["id"], "test": test, "site": p["site"]}, "warning" if test else "info")
	return p


## Gründung prüfen und – nur wenn alles erfüllt ist – atomar ausführen. Rückgabe {ok, missing, tree}.
func try_found(pid: int) -> Dictionary:
	var p := TreeFounding.find(projects, pid)
	if p.is_empty():
		return {"ok": false, "missing": ["kein Projekt"], "tree": 0}
	if str(p["status"]) == "gegründet":
		return {"ok": false, "missing": ["schon gegründet (Baum %d)" % int(p["result_tree"])], "tree": int(p["result_tree"])}
	var site := Vector3(float(p["site"][0]), float(p["site"][1]), float(p["site"][2]))
	var miss := TreeFounding.missing(p, _cfg, site_problem(site))
	p["missing"] = miss
	if not miss.is_empty():
		p["status"] = "fehlt" if (p["victims"] as Array).size() >= int(_cfg.get("founding", {}).get("victims", 50)) else "sammelt"
		return {"ok": false, "missing": miss, "tree": 0}
	# atomar: ein Baum, Ressourcen einmal
	var t := LifeTree.new()
	t.id = 1 + _max_tree_id()
	t.label = "Lebensbaum %d" % t.id
	t.position = Vector3(site.x, ctx.nav.ground_y(ctx.nav.world_to_col(site)), site.z)
	t.founded_by = pid
	t.created_t = ctx.now()
	var parent := tree_by_id(int(p["tree"]))
	t.base_genes = parent.base_genes.duplicate(true) if parent != null else {}
	var fc: Dictionary = _cfg.get("founding", {})
	var r := sqrt(float(fc.get("crown_m2", 20.0)) / PI)
	var cols: Array = []
	var cs := ctx.terrain.cell_size()
	var c0 := ctx.nav.world_to_col(t.position)
	var rc := int(ceil(r / cs))
	for dz in range(-rc, rc + 1):
		for dx in range(-rc, rc + 1):
			if Vector2(dx, dz).length() * cs <= r and ctx.nav.in_bounds(Vector2i(c0.x + dx, c0.y + dz)):
				cols.append(Vector2i(c0.x + dx, c0.y + dz))
	_set_crown(t, cols)
	t.bio_dm = float(p["dm"])
	t.n_kg = float(p["n"])
	t.start_dm = t.bio_dm
	t.start_n = t.n_kg
	p["dm"] = 0.0
	p["n"] = 0.0
	for i in int(_cfg.get("slots", 3)):
		t.slots.append({})
	trees.append(t)
	_block_trunk(t)
	p["status"] = "gegründet"
	p["result_tree"] = t.id
	p["missing"] = []
	ctx.log_event("tree_founded", [], {"project": pid, "tree": t.id, "test": bool(p["test"])}, "warning" if bool(p["test"]) else "info")
	return {"ok": true, "missing": [], "tree": t.id}


## Stamm eines gegründeten Baums ist ein Hindernis für die Wegsuche (Radius 0,75 m).
func _block_trunk(t: LifeTree) -> void:
	var nav: NavigationService = ctx.nav
	var c0 := nav.world_to_col(t.position)
	var rc := int(ceil(0.75 / nav.cell))
	for dz in range(-rc, rc + 1):
		for dx in range(-rc, rc + 1):
			var c := Vector2i(c0.x + dx, c0.y + dz)
			if nav.in_bounds(c) and Vector2(dx, dz).length() * nav.cell <= 0.75:
				nav.blocked[c.x + nav.w * c.y] = 1
	nav.invalidate_all()


func _max_tree_id() -> int:
	var m := 0
	for t in trees:
		m = maxi(m, (t as LifeTree).id)
	return m


## GEKENNZEICHNETE TESTAUSFÜHRUNG (Prompt 7 §12): registriert die angegebenen Wesen als Opfer ohne Handlung –
## nur für Tests und den Entwicklermodus, Ereignis „founding_test_victim“ als Warnung. Jedes Wesen stirbt mit der
## Ursache „Opfer (Gründungsprojekt #n, Test)“.
## Alpha 1.7 (Prompt 7 §10): Entwicklermodus – der nächste Keim erhält eine Mutation dieses Merkmals. Ausdrücklich
## ausgelöst und so gekennzeichnet (Ereignis „warning“, Abstammung „ENTWICKLERMODUS“); keine Strahlung, keine Physik.
func force_mutation(tid: String) -> Dictionary:
	var defs: Dictionary = TraitDefinition.load_all(life.db)
	if not enabled:
		return {"ok": false, "message": "Kein Lebensbaum mit Nachwuchs (Profil „statisch“)."}
	if not defs.has(tid) or not bool(defs[tid].get("supported", false)):
		return {"ok": false, "message": "Merkmal „%s“ ist nicht unterstützt%s." % [tid, (" (" + str(defs[tid].get("reason", "")) + ")") if defs.has(tid) else ""]}
	forced_mutation = tid
	ctx.log_event("mutation_armed", [], {"trait": tid, "note": "ENTWICKLERMODUS – ausdrücklich ausgelöst, keine Strahlung"}, "warning")
	return {"ok": true, "message": "ENTWICKLERMODUS: der nächste Keim erhält eine Mutation von „%s“." % str(defs[tid]["name"])}


func test_register(pid: int, cids: Array) -> Array:
	var out: Array = []
	for cid in cids:
		var cr: Creature = ctx.creatures.get(int(cid), null)
		if cr == null or not cr.alive:
			out.append({"ok": false, "code": "not_alive", "message": "Wesen #%d lebt nicht." % int(cid)})
			continue
		var r := TreeFounding.register(projects, pid, int(cid), _cfg)
		if r["ok"]:
			_sacrifice(cr, pid, true)
		out.append(r)
	return out


## Ein registriertes Opfer stirbt (Körper bleibt als Leiche, zählt nicht als Biomasse des Projekts).
func _sacrifice(cr: Creature, pid: int, test: bool) -> void:
	ctx.executor.cancel(cr.id, "founding", "Gründungsprojekt")
	cr.alive = false
	cr.death = {"cause": "Opfer (Gründungsprojekt #%d%s)" % [pid, ", Test" if test else ""], "t": snappedf(ctx.now(), 0.1), "project": pid}
	ctx.log_event("founding_test_victim" if test else "founding_victim", [cr.id], {"project": pid}, "warning" if test else "info")
	lineage.note_change(cr.id, ctx.now(), "Opfer für Gründungsprojekt #%d" % pid)


func save_section() -> Dictionary:
	if not enabled:
		return {"tree_on": false}
	var tl: Array = []
	for t in trees:
		tl.append((t as LifeTree).to_dict())
	return {"tree_on": true, "tree_trees": tl, "tree_lineage": lineage.to_dict(), "tree_projects": projects.duplicate(true),
		"tree_next_project": next_project, "tree_done_h": done_h, "tree_born": born, "tree_founders": _founders_done, "tree_food_n": food_n.duplicate()}.merged({"tree_forced_mutation": forced_mutation} if forced_mutation != "" else {})


func load_section(d: Dictionary) -> Dictionary:
	_armed = false
	if not bool(d.get("tree_on", false)):
		return {"ok": true}
	trees.clear()
	for td in d.get("tree_trees", []):
		trees.append(LifeTree.from_dict(td))
	# Migration Alpha 1.6 → 1.7: Bäume ohne Grundbauplan erhalten denselben wie in einem neuen Spiel (Startwert der Welt)
	for t in trees:
		if (t as LifeTree).base_genes.is_empty():
			(t as LifeTree).base_genes = CreatureGenerator.make_genes(int(life.world.world_seed) * 13 + 707, life.db)
	lineage.from_list(d.get("tree_lineage", []))
	projects = (d.get("tree_projects", []) as Array).duplicate(true)
	for p in projects:
		var v: Array = []
		for c in p["victims"]:
			v.append(int(c))
		p["victims"] = v
	next_project = int(d.get("tree_next_project", 1))
	done_h = int(d.get("tree_done_h", -1))
	born = int(d.get("tree_born", 0))
	food_n = {}
	for k in d.get("tree_food_n", {}):
		food_n[k] = float(d["tree_food_n"][k])
	_founders_done = bool(d.get("tree_founders", false))
	forced_mutation = str(d.get("tree_forced_mutation", ""))
	enabled = true
	for t in trees:
		if (t as LifeTree).founded_by != 0:
			_block_trunk(t)
	for t in trees:
		var b := (t as LifeTree).balance()
		if absf(float(b["dm_err"])) > 1e-6 or absf(float(b["n_err"])) > 1e-8:
			return {"ok": false, "code": "invalid", "message": "Abschnitt bio.tree: Bilanz von Baum %d weicht ab." % (t as LifeTree).id}
		if TreeMinerals.balance_err(t) > 1e-6:
			return {"ok": false, "code": "invalid", "message": "Abschnitt bio.tree: Metall und Stein von Baum %d stimmen nicht." % (t as LifeTree).id}
	return {"ok": true}


func after_load() -> Array:
	_armed = false
	return []


func metrics() -> Dictionary:
	if not enabled:
		return {"aktiv": false}
	var t: LifeTree = trees[0]
	var growing := 0
	for tr in trees:
		growing += (tr as LifeTree).busy_slots()
	return {"aktiv": true, "baeume": trees.size(), "vorrat_tm_kg": t.bio_dm, "vorrat_n_kg": t.n_kg, "keimlinge": growing,
		"geboren": int(t.book["released"]), "grund": t.status_text, "projekte": projects.size()}


func audit() -> Array:
	var problems: Array = []
	if not enabled:
		return problems
	for t in trees:
		var tr: LifeTree = t
		var b := tr.balance()
		var sc := maxf(1.0, tr.start_dm + float(tr.book["fixed"]) + float(tr.book["bed_dm"]))
		if absf(float(b["dm_err"])) > 1e-9 * sc:
			problems.append("Lebensbaum %d: Trockenmasse – Buchungsfehler %s kg" % [tr.id, str(b["dm_err"])])
		if absf(float(b["n_err"])) > 1e-9 * maxf(0.01, tr.start_n + float(tr.book["n_soil"]) + float(tr.book["bed_n"])):
			problems.append("Lebensbaum %d: Stickstoff – Buchungsfehler %s kg" % [tr.id, str(b["n_err"])])
		if TreeMinerals.balance_err(tr) > 1e-6:
			problems.append("Lebensbaum %d: Metall und Stein – Buchungsfehler %s kg" % [tr.id, str(TreeMinerals.balance_err(tr))])
		if tr.bio_dm < -1e-12 or tr.n_kg < -1e-12:
			problems.append("Lebensbaum %d: negativer Vorrat" % tr.id)
	var seen := {}
	for p in projects:
		for c in p["victims"]:
			if seen.has(c):
				problems.append("Opfer #%d zählt für zwei Projekte" % int(c))
			seen[c] = true
	return problems


func dispose() -> void:
	if ctx != null and ctx.life_trees == self:
		ctx.life_trees = null
