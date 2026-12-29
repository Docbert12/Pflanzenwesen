class_name AnimalSystem
extends RefCounted
## Alpha 1.9 (Plan 1.9 T2–T14): Wildtiere – Arten, Bestand, Stoffwechsel, Wachstum, Stufen, Fortpflanzung, Tod, Kadaver.
## Ein Tier ist ein `Animal` (gemeinsame Akteursbasis `Actor`); sein Entscheider ist `AnimalBehavior`, seine Handlungen laufen
## über den gemeinsamen `ActionExecutor` (move_to, graze, feed, bite, wait).
##
## Bilanzen (alle geschlossen, `audit`):
##   Tiermasse:  Anfangsmasse + Geburten + Wachstum + Zuzug = lebende Masse + zu Kadavern gewordene Masse + Abzug (Kartenrand, T32)
##   Kadaver:    zu Kadavern = Rest in Kadavern + von Tieren gefressen + zerlegt (Portionen/Werkstoffe) + zerfallen (Boden)
##   Nahrung:    Nahrungsbilanz mit „von Tieren gefressen“ und „aus Kadavern“ (ResourceLedger)
##   Ökosystem:  Abweiden = Abfuhr (exported_dm), Kot und Kadaverreste = Zufuhr (added_dm) – EcologySystem.balance
## Masse entsteht nie durch einen Stufenwechsel: Wachstum, Stufe und Geburt kosten Energie aus dem Speicher (growth_j_per_kg).

var ctx: LifeContext
var cfg: Dictionary = {}
var enabled: bool = false
var map_id: String = ""
var carcasses: Dictionary = {}       # id -> Carcass
var herds: Dictionary = {}           # Alpha 1.9 (Plan T14): Herden-ID -> {id, species, members, pos, last_t} – Fernsimulation in Zone C
var next_herd_id: int = 1
var _herd_check_t: float = 0.0
var book := {"start_kg": 0.0, "born_kg": 0.0, "grown_kg": 0.0, "to_carcass_kg": 0.0,
	"carcass_eaten_kg": 0.0, "carcass_butchered_kg": 0.0, "carcass_decayed_kg": 0.0,
	"eaten_plant_kg": 0.0, "eaten_food_kg": 0.0, "eaten_meat_kg": 0.0, "grazed_dm": 0.0, "dung_dm": 0.0, "arrived_kg": 0.0, "left_kg": 0.0}
var wanted: Dictionary = {}          # Art → Startbestand der Karte aus Dichte × Fläche (Plan T32: Maß für den Zuzug)
var _mig_t: float = -1.0             # Zeit der letzten Prüfung auf Zuzug
var _edges: Array = []               # begehbare Randzellen (aus dem Gelände, bei jeder Prüfung neu)
var stats := {"born": 0, "died": 0, "arrived": 0, "left": 0, "births_blocked_technical": 0, "births_blocked_crowd": 0, "stage_ups": 0, "by_cause": {}, "kills": 0,
	"creature_bites": 0, "creature_kills": 0}      # Bisse auf Pflanzenwesen, dadurch getötete Wesen (Nachweis zu T21)
var _order: Array = []
var _order_dirty: bool = true
var _hash: Dictionary = {}           # Raster 8 m → Tier-IDs (je Takt neu)
const HASH_M := 8.0


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func species(key: String) -> Dictionary:
	return cfg.get("species", {}).get(key, {})


func playable(key: String) -> bool:
	return str(species(key).get("status", "")) == "spielbar"


## Jagt die Art Pflanzenwesen (animals.json → eats.hunts)?
func hunts_creatures(key: String) -> bool:
	return "creature" in species(key).get("eats", {}).get("hunts", [])


func bcfg() -> Dictionary:
	return cfg.get("behavior", {})


func living_ids() -> Array:
	if _order_dirty:
		_order = ctx.animals.keys()
		_order.sort()
		_order_dirty = false
	return _order


# ── Erzeugen ─────────────────────────────────────

## Neues Tier (registriert, Körper, Stoffwechsel). size = Größe relativ zur Stufe (Jungtier < 1).
func make_animal(key: String, stage: int, size: float, genes: Dictionary, pos: Vector3, sex: String, seed: int, energy_frac: float) -> Animal:
	var sp := species(key)
	var st: Array = sp.get("stages", [])
	var a := Animal.new()
	a.species_id = key
	a.stage = clampi(stage, 0, st.size() - 1)
	a.size = size
	a.genes = genes.duplicate()
	a.sex = sex
	a.rng.seed = seed
	a.boldness = a.rng.randf()
	a.position = pos
	a.home = pos
	a.heading = a.rng.randf() * TAU
	a.born_t = ctx.now()
	a.plan = AnimalBody.build(key, proportions(key), st[a.stage], size, genes, seed)
	if ctx.sim.add_entity(a, "animal") < 0:
		return null
	a.display_name = "%s %d" % [str(sp.get("name", key)), a.id]
	ctx.animals[a.id] = a
	_order_dirty = true
	refresh(a)
	a.metabolism.setup(a.mass_kg, energy_frac, {"metabolism": a.mcfg})
	a.growth = clampf((size - float(cfg.get("growth", {}).get("newborn_size", 0.45))) / maxf(0.01, 1.0 - float(cfg.get("growth", {}).get("newborn_size", 0.45))), 0.0, 1.0)
	a.next_decision_t = ctx.now() + a.rng.randf() * float(bcfg().get("decision_s", 1.5))
	a.next_perception_t = ctx.now() + a.rng.randf()
	return a


## Körperproportionen der Art: Vorgabe des Körperbaus, überschrieben durch die Art.
func proportions(key: String) -> Dictionary:
	var sp := species(key)
	var pr: Dictionary = cfg.get("proportions", {}).get(str(sp.get("body", "vierbeiner")), {})
	if sp.has("proportions"):
		pr = pr.merged(sp["proportions"], true)
	return pr


## Stoffwechselwerte je Tier (Grundumsatz ∝ Masse^0,75) und Körperfähigkeiten nach Körperänderung.
func refresh(a: Animal) -> void:
	var m: Dictionary = cfg.get("metabolism", {})
	var mass := maxf(0.05, a.plan.total_mass(ctx.sim.materials))
	a.mcfg = {"energy_capacity_j_per_kg": float(m.get("energy_capacity_j_per_kg", 1500.0)), "nutrient_capacity_g_per_kg": float(m.get("nutrient_capacity_g_per_kg", 2.0)),
		"basal_w_per_kg": float(m.get("basal_w_per_kg075", 1.95)) * pow(mass, -0.25), "leaf_upkeep_w": 0.0,
		"move_cost_j_per_kg_m": float(m.get("move_cost_j_per_kg_m", 2.0)), "nutrient_use_g_per_s_per_kg": float(m.get("nutrient_use_g_per_s_per_kg", 0.0004))}
	a.refresh_body(ctx)


## Startbestand der Karte (nur Profil „kreislauf“ und Karten in animals.json → maps). Fest aus dem Startwert der Welt.
func spawn_start(p_map_id: String, biome_at: Callable) -> int:
	map_id = p_map_id
	var mm: Dictionary = cfg.get("maps", {}).get(map_id, {})
	if mm.is_empty() or ctx.ecology == null:
		return 0
	enabled = true
	var eco: EcologySystem = ctx.ecology
	var stc: Dictionary = cfg.get("start", {})
	var rng := RandomNumberGenerator.new()
	rng.seed = int(ctx.world.world_seed) * 7351 + 91
	var keys := mm.keys()
	keys.sort()
	var size: Vector3i = ctx.terrain.size_cells()
	var cs: float = ctx.terrain.cell_size()
	var tc: Vector3i = ctx.world.generated.get("tree_cell", Vector3i.ZERO)
	var tree := Vector2((float(tc.x) + 0.5) * cs, (float(tc.z) + 0.5) * cs)
	var placed := 0
	for key in keys:
		if str(key).begins_with("_") or not playable(str(key)):
			continue
		var dens: Dictionary = mm[key]
		var want := 0.0
		var cells: Array = []
		# Plan T21: wer Pflanzenwesen jagt, hat sein Revier beim Start nicht am Lebensbaum
		var keep_m := float(stc.get("predator_min_m", 0.0)) if hunts_creatures(str(key)) else 0.0
		for gz in eco.gh:
			for gx in eco.gw:
				var i := gx + gz * eco.gw
				var b: String = biome_at.call((float(gx) + 0.5) * eco.grid_m, (float(gz) + 0.5) * eco.grid_m)
				if not dens.has(b):
					continue
				var area := eco._cell_area_at(gx, gz) * eco.land_of(i)
				if area <= 0.0:
					continue
				want += float(dens[b]) * area / 10000.0
				if keep_m > 0.0 and Vector2((float(gx) + 0.5) * eco.grid_m - tree.x, (float(gz) + 0.5) * eco.grid_m - tree.y).length() < keep_m + eco.grid_m:
					continue
				cells.append([gx, gz])
		wanted[str(key)] = snappedf(want, 0.001)
		var n := mini(int(floor(want)) + (1 if rng.randf() < want - floor(want) else 0), int(stc.get("max_per_species", 40)))
		if keep_m > 0.0 and n > 0 and cells.is_empty():
			ctx.log_event("animals_start_skipped", [], {"species": str(key), "wanted": n, "predator_min_m": keep_m})
		var st: Array = species(str(key)).get("stages", [])
		var weights: Array = (stc.get("stage_weights", [1.0]) as Array).slice(0, st.size())
		var wsum := 0.0
		for w in weights:
			wsum += float(w)
		var first_f := rng.randf() < 0.5          # Plan T31: Geschlechter abwechselnd – zwei Tiere sind ein Paar
		for k in n:
			if cells.is_empty():
				break
			var c: Array = cells[rng.randi_range(0, cells.size() - 1)]
			var pos := Vector3.ZERO
			var ok := false
			for t in 8:
				var x := clampi(int(floor(((float(c[0]) + rng.randf()) * eco.grid_m) / cs)), 0, size.x - 1)
				var z := clampi(int(floor(((float(c[1]) + rng.randf()) * eco.grid_m) / cs)), 0, size.z - 1)
				if ctx.terrain.water_depth_m(x, z) > 0.0 or not ctx.nav.is_walkable(Vector2i(x, z)):
					continue
				pos = Vector3((float(x) + 0.5) * cs, ctx.terrain.surface_y_m(x, z), (float(z) + 0.5) * cs)
				ok = true
				break
			if not ok:
				continue
			var r := rng.randf() * wsum
			var stage := 0
			for j in weights.size():
				r -= float(weights[j])
				if r <= 0.0:
					stage = j
					break
			var juvenile := rng.randf() < float(stc.get("juvenile_frac", 0.25)) and stage == 0
			var g := float(cfg.get("growth", {}).get("newborn_size", 0.45))
			var sz := lerpf(g, 1.0, rng.randf()) if juvenile else 1.0
			var a := make_animal(str(key), stage, sz, {"size_factor": snappedf(rng.randf_range(0.92, 1.08), 0.001), "speed_factor": snappedf(rng.randf_range(0.92, 1.08), 0.001)},
				pos, ("f" if k % 2 == int(first_f) else "m"), rng.randi(), rng.randf_range(float((cfg.get("metabolism", {}).get("start_fraction", [0.5, 0.8]) as Array)[0]), float((cfg.get("metabolism", {}).get("start_fraction", [0.5, 0.8]) as Array)[1])))
			if a == null:
				continue
			a.born_t = ctx.now() - rng.randf() * 600.0 * 20.0
			book["start_kg"] += a.mass_kg
			placed += 1
	ctx.log_event("animals_start", [], {"map": map_id, "animals": placed})
	return placed


# ── Takt ─────────────────────────────────────────

func tick(dt: float) -> void:
	if not enabled:
		return
	var m: Dictionary = cfg.get("metabolism", {})
	var day_s := float(ctx.c("day_night").get("day_length_s", 600.0))
	_migration_tick(day_s)
	rebuild_hash()
	_herds_tick()
	for id in living_ids():
		var a: Animal = ctx.animals.get(id, null)
		if a == null or not a.alive or a.herd_id != 0:
			continue
		var aw := _action_power(a)
		if not a.carry.is_empty():
			aw += PackAnimal.carry_power(ctx, a, dt)        # Alpha 1.11: Last kostet Bewegungsenergie wie eigene Masse
			PackAnimal.sync(ctx, a)
		if a.pull_w > 0.0:
			aw += a.pull_w                                     # Alpha 1.18: Arbeit vor dem Karren
			a.pull_w = 0.0
		var r := a.metabolism.step(dt, a.mass_kg, 0, a.tick_moved_m, aw, 0.0, {"metabolism": a.mcfg})
		a.tick_moved_m = 0.0
		if r["energy_empty"]:
			a.health.starvation = minf(1.0, a.health.starvation + float(m.get("starvation_damage_per_s", 0.002)) * dt)
		elif r["nutrients_empty"]:
			a.health.starvation = minf(1.0, a.health.starvation + float(m.get("nutrient_starvation_damage_per_s", 0.001)) * dt)
		else:
			a.health.starvation = maxf(0.0, a.health.starvation - 0.0005 * dt)
		if a.health.is_dead():
			on_death(a, "verhungert" if a.health.starvation >= 1.0 else "Verletzungen")
			continue
		# Alpha 1.10 (Plan B23): Wachstum einmal je Sekunde statt je Takt (der Körper wird dabei neu vermessen), versetzt nach Kennung
		if dt >= 1.0 or fposmod(ctx.now() + float(id) * 0.137, 1.0) < dt:
			_grow(a, maxf(1.0, dt), day_s)
		_pregnancy(a, day_s)
		if a.behavior_enabled:
			AnimalBehavior.tick(a, ctx, self)
	_decay_carcasses(dt, day_s)


func _action_power(a: Animal) -> float:
	if not ctx.executor.running.has(a.id):
		return 0.0
	var t: String = (ctx.executor.running[a.id] as GameAction).type
	return {"graze": 1.0, "feed": 1.0, "bite": 6.0}.get(t, 0.0) * a.mass_kg / 15.0


## Wachstum (Jungtier → erwachsen) und Stufenwechsel – nur mit bezahlter Wachstumsenergie.
func _grow(a: Animal, dt: float, day_s: float) -> void:
	var g: Dictionary = cfg.get("growth", {})
	var gj := float(cfg.get("metabolism", {}).get("growth_j_per_kg", 4500.0))
	if a.metabolism.energy_fraction() < float(g.get("growth_energy_frac", 0.5)):
		return
	var sp := species(a.species_id)
	var st: Array = sp.get("stages", [])
	# Stufenwechsel: genug gefressen (Excel-Erfahrungspunkte der nächsten Stufe × stage_xp_kg)?
	if a.size >= 0.999 and a.stage < st.size() - 1:
		var nxt: Dictionary = st[a.stage + 1]
		var need_p := float(nxt.get("xp_plant", 0.0)) * float(g.get("stage_xp_kg", 0.5))
		var need_m := float(nxt.get("xp_kill", 0.0)) * float(g.get("stage_xp_kg", 0.5))
		var diet := str(sp.get("diet", "herbivore"))
		var have_p := float(a.stage_progress["plant_kg"])
		var have_m := float(a.stage_progress["meat_kg"])
		var ready := false
		match diet:
			"herbivore":
				ready = need_p > 0.0 and have_p >= need_p
			"carnivore":
				ready = need_m > 0.0 and have_m >= need_m
			_:
				ready = (need_p <= 0.0 or have_p >= need_p * 0.5) and (need_m <= 0.0 or have_m >= need_m * 0.5) and have_p + have_m >= 0.5 * (need_p + need_m)
		if ready:
			# die größere Stufe beginnt bei der Größe, die der heutigen Körperlänge entspricht, und wächst dann bezahlt weiter
			var L0 := float((st[a.stage] as Dictionary).get("size_cm", 100.0))
			var L1 := float(nxt.get("size_cm", 100.0))
			a.stage += 1
			a.size = clampf(L0 / maxf(1.0, L1), 0.1, 1.0)
			a.stage_progress = {"plant_kg": 0.0, "meat_kg": 0.0}
			stats["stage_ups"] += 1
			ctx.log_event("animal_stage", [a.id], {"species": a.species_id, "stage": a.stage, "excel": nxt.get("excel", "")})
	if a.size >= 0.999:
		return
	var per_s := float(g.get("grow_per_day", 0.08)) / day_s
	var ds := minf(per_s * dt, 1.0 - a.size)
	var f := (a.size + ds) / a.size
	var m0 := a.mass_kg
	var m1 := m0 * f * f * f
	var cost := (m1 - m0) * gj
	if cost > a.metabolism.energy_j * 0.5:
		return
	a.metabolism.energy_j -= cost
	a.metabolism.totals["action_j"] += cost
	a.book["growth_j"] = float(a.book.get("growth_j", 0.0)) + cost
	AnimalBody.rescale(a.plan, f)
	a.size += ds
	refresh(a)
	var dm := a.mass_kg - m0
	book["grown_kg"] += dm
	a.book["grown_kg"] = float(a.book.get("grown_kg", 0.0)) + dm
	var ns := float(g.get("newborn_size", 0.45))
	a.growth = clampf((a.size - ns) / maxf(0.01, 1.0 - ns), 0.0, 1.0) if a.stage == 0 else 1.0


# ── Fortpflanzung (Plan T11) ─────────────────────

func can_mate(a: Animal) -> bool:
	var rc: Dictionary = cfg.get("reproduction", {})
	return a.alive and a.stage >= int(rc.get("mature_stage", 0)) and a.size >= float(rc.get("mature_size", 0.9)) \
		and a.metabolism.energy_fraction() >= float(rc.get("energy_min", 0.7)) and a.health.vitality() > 0.6 \
		and ctx.now() >= float(a.repro.get("ready_t", 0.0)) and float(a.repro.get("pregnant_until", -1.0)) < 0.0


## Paarung (Weibchen f mit Männchen m in Reichweite): Tragzeit beginnt; technische und Dichtegrenze werden hier geprüft.
func mate(f: Animal, m: Animal) -> Dictionary:
	var rc: Dictionary = cfg.get("reproduction", {})
	var day_s := float(ctx.c("day_night").get("day_length_s", 600.0))
	if f.sex != "f" or m.sex != "m" or f.species_id != m.species_id:
		return {"ok": false, "message": "kein passendes Paar"}
	if not can_mate(f) or not can_mate(m):
		return {"ok": false, "message": "nicht bereit"}
	if ctx.distance_xz(f.position, m.position) > float(rc.get("partner_m", 10.0)):
		return {"ok": false, "message": "Partner zu weit weg"}
	var cap := int(cfg.get("population", {}).get("max_animals", 400))
	if alive_count() >= cap:
		stats["births_blocked_technical"] += 1
		ctx.log_event("animal_birth_blocked", [f.id], {"reason": "technische Grenze", "max_animals": cap})
		f.repro["ready_t"] = ctx.now() + day_s
		return {"ok": false, "message": "technische Grenze erreicht (%d Tiere)" % cap}
	var crowd := float(bcfg().get("crowd_per_ha", 12.0))
	var near := 0
	for id in living_ids():
		var o: Animal = ctx.animals[id]
		if o.alive and o.species_id == f.species_id and ctx.distance_xz(o.position, f.position) <= 56.4:   # 1 ha Kreis
			near += 1
	if float(near) >= crowd:
		stats["births_blocked_crowd"] += 1
		f.repro["ready_t"] = ctx.now() + day_s
		return {"ok": false, "message": "zu dicht (%d Tiere der Art im Umkreis von 1 ha)" % near}
	var litter: Array = rc.get("litter", [1, 2])
	f.repro["pregnant_until"] = ctx.now() + float(rc.get("gestation_days", 3.0)) * day_s
	f.repro["father"] = m.id
	f.repro["litter"] = f.rng.randi_range(int(litter[0]), int(litter[1]))
	m.repro["ready_t"] = ctx.now() + float(rc.get("cooldown_days", 6.0)) * day_s * 0.5
	ctx.log_event("animal_mated", [f.id, m.id], {"species": f.species_id, "litter": f.repro["litter"]})
	return {"ok": true, "message": "trächtig (%d Junge erwartet)" % int(f.repro["litter"])}


func _pregnancy(a: Animal, day_s: float) -> void:
	var due := float(a.repro.get("pregnant_until", -1.0))
	if due < 0.0 or ctx.now() < due:
		return
	var rc: Dictionary = cfg.get("reproduction", {})
	var gj := float(cfg.get("metabolism", {}).get("growth_j_per_kg", 4500.0)) * float(rc.get("newborn_cost_factor", 1.2))
	var father: Animal = ctx.animals.get(int(a.repro.get("father", 0)), null)
	var n := int(a.repro.get("litter", 1))
	var ns := float(cfg.get("growth", {}).get("newborn_size", 0.45))
	var born := 0
	for k in n:
		var genes := AnimalGenetics.child_genes(a.genes, father.genes if father != null else a.genes, a.rng, cfg)
		var probe := AnimalBody.build(a.species_id, proportions(a.species_id), species(a.species_id)["stages"][0], ns, genes, 0)
		var mass := probe.total_mass(ctx.sim.materials)
		var cost := mass * gj
		if cost > a.metabolism.energy_j:
			ctx.log_event("animal_birth_failed", [a.id], {"reason": "zu wenig Energie", "need_j": cost, "have_j": a.metabolism.energy_j})
			break
		if alive_count() >= int(cfg.get("population", {}).get("max_animals", 400)):
			stats["births_blocked_technical"] += 1
			break
		a.metabolism.energy_j -= cost
		a.metabolism.totals["action_j"] += cost
		a.book["birth_j"] = float(a.book.get("birth_j", 0.0)) + cost
		var pos := a.position + Vector3(a.rng.randf_range(-0.4, 0.4), 0.0, a.rng.randf_range(-0.4, 0.4))
		var col := ctx.nav.world_to_col(pos)
		if not ctx.nav.is_walkable(col):
			pos = a.position
		pos.y = ctx.nav.ground_y(ctx.nav.world_to_col(pos))
		var c := make_animal(a.species_id, 0, ns, genes, pos, "f" if a.rng.randf() < 0.5 else "m", a.rng.randi(), 0.6)
		if c == null:
			break
		c.parents = [a.id, father.id if father != null else 0]
		c.generation = maxi(a.generation, father.generation if father != null else 0) + 1
		c.home = a.home
		book["born_kg"] += c.mass_kg
		a.book["born_kg"] = float(a.book.get("born_kg", 0.0)) + c.mass_kg
		stats["born"] += 1
		born += 1
		ctx.log_event("animal_born", [c.id, a.id], {"species": c.species_id, "mass_kg": snappedf(c.mass_kg, 0.001), "generation": c.generation})
	a.repro["pregnant_until"] = -1.0
	a.repro["births"] = int(a.repro.get("births", 0)) + born
	a.repro["ready_t"] = ctx.now() + float(rc.get("cooldown_days", 6.0)) * day_s


# ── Zu- und Abwanderung am Kartenrand (Plan T32) ──

func mig() -> Dictionary:
	return cfg.get("migration", {})


## Begehbare, trockene Zellen am Kartenrand: dort geht die Landschaft weiter. Eine Insel hat keine.
func edge_cells() -> Array:
	var out: Array = []
	var nav = ctx.nav
	var walls: Array = []
	for x in nav.w:
		walls.append(Vector2i(x, 0))
		walls.append(Vector2i(x, nav.d - 1))
	for z in range(1, nav.d - 1):
		walls.append(Vector2i(0, z))
		walls.append(Vector2i(nav.w - 1, z))
	for c in walls:
		if nav.is_walkable(c) and nav.water_depth(c) <= 0.0:
			out.append(c)
	return out


## Nächste Randstelle für ein Tier (Luftlinie). Vector3.INF = keine in max_m.
func nearest_edge(p: Vector3, max_m: float) -> Vector3:
	if _edges.is_empty() and _mig_t < 0.0:
		_edges = edge_cells()
	var best := Vector3.INF
	var bd := max_m
	for c in _edges:
		var q: Vector3 = ctx.nav.col_center(c)
		var d := Vector2(q.x - p.x, q.z - p.z).length()
		if d < bd:
			bd = d
			best = q
	return best


## Zuzug: gegen den Startbestand fehlende Tiere kommen mit der Zeit über den Rand nach. Der Zufall hängt nur an Welt, Art und Zeit
## (kein eigener Zustand): ein geladenes Spiel läuft weiter wie ein ununterbrochenes.
func _migration_tick(day_s: float) -> void:
	var mc := mig()
	if not bool(mc.get("enabled", false)) or wanted.is_empty():
		return
	var step := float(mc.get("check_days", 0.25)) * day_s
	var now := ctx.now()
	if _mig_t < 0.0:
		_mig_t = floorf(now / step) * step
		_edges = edge_cells()
	if now - _mig_t < step:
		return
	_mig_t += step
	_edges = edge_cells()
	if _edges.is_empty():
		return
	var n := {}
	for id in living_ids():
		var a: Animal = ctx.animals[id]
		if a.alive:
			n[a.species_id] = int(n.get(a.species_id, 0)) + 1
	var keys := wanted.keys()
	keys.sort()
	for key in keys:
		var missing := float(wanted[key]) - float(n.get(key, 0))
		if missing < 0.5 or not playable(str(key)) or alive_count() >= int(cfg.get("population", {}).get("max_animals", 400)):
			continue
		var rate := float((mc.get("in_per_missing_day", {}) as Dictionary).get(str(species(str(key)).get("diet", "herbivore")), 0.02))
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([int(ctx.world.world_seed), "zuzug", str(key), int(round(_mig_t / step))])
		if rng.randf() < 1.0 - exp(-rate * missing * float(mc.get("check_days", 0.25))):
			arrive(str(key), rng)


## Ein ausgewachsenes Tier der ersten Stufe kommt über den Rand herein, nicht dicht neben einem Wesen.
func arrive(key: String, rng: RandomNumberGenerator) -> Animal:
	var keep := float(mig().get("arrive_creature_m", 16.0))
	var pos := Vector3.INF
	for t in 12:
		var q: Vector3 = ctx.nav.col_center(_edges[rng.randi_range(0, _edges.size() - 1)])
		if ctx.nearby_creatures(q, keep).is_empty():
			pos = q
			break
	if pos == Vector3.INF:
		return null
	var sf: Array = cfg.get("metabolism", {}).get("start_fraction", [0.5, 0.8])
	var a := make_animal(key, 0, 1.0, {"size_factor": snappedf(rng.randf_range(0.92, 1.08), 0.001), "speed_factor": snappedf(rng.randf_range(0.92, 1.08), 0.001)},
		pos, "f" if rng.randf() < 0.5 else "m", rng.randi(), rng.randf_range(float(sf[0]), float(sf[1])))
	if a == null:
		return null
	var size: Vector3 = Vector3(ctx.nav.w, 0, ctx.nav.d) * ctx.terrain.cell_size()
	var inward := Vector2(size.x * 0.5 - pos.x, size.z * 0.5 - pos.z).normalized() * float(bcfg().get("territory_m", 30.0)) * 0.7
	a.home = pos + Vector3(inward.x, 0, inward.y)
	a.born_t = ctx.now() - rng.randf() * 600.0 * 20.0
	book["arrived_kg"] = float(book.get("arrived_kg", 0.0)) + a.mass_kg
	stats["arrived"] = int(stats.get("arrived", 0)) + 1
	ctx.log_event("animal_arrived", [a.id], {"species": key, "mass_kg": snappedf(a.mass_kg, 0.001), "position": [snappedf(pos.x, 0.1), snappedf(pos.z, 0.1)]})
	return a


## Alpha 1.11: Ein Tier, das einem lebenden Wesen vertraut, zieht nicht fort (Zähmung bindet an einzelne Wesen, nicht an einen Besitzer).
func may_leave(a: Animal) -> bool:
	for cid in a.known:
		var cr: Creature = ctx.creatures.get(int(cid), null)
		if cr != null and cr.alive and AnimalRelation.value(a, int(cid), "trust") >= float(mig().get("stay_trust", 0.4)):
			return false
	return true


## Ein Tier verlässt die Karte über den Rand: es lebt draußen weiter und ist hier nicht mehr dabei (Masse gebucht, kein Kadaver).
func leave(a: Animal, why: String) -> void:
	if not a.alive:
		return
	PackAnimal.drop_all(ctx, a, "Tier fortgezogen")     # Alpha 1.11: Geschirr und Last bleiben liegen
	ctx.executor.cancel(a.id, "left", "Tier ist über den Kartenrand fortgezogen.")
	ctx.executor.release_all_for(a.id, "Tier fortgezogen")
	Locomotion.stop(a)
	book["left_kg"] = float(book.get("left_kg", 0.0)) + a.mass_kg
	stats["left"] = int(stats.get("left", 0)) + 1
	ctx.log_event("animal_left", [a.id], {"species": a.species_id, "mass_kg": snappedf(a.mass_kg, 0.001), "why": why})
	a.alive = false
	ctx.animals.erase(a.id)
	ctx.sim.registry.unregister(a.id)
	_order_dirty = true


func rebuild_hash() -> void:
	_hash.clear()
	for id in living_ids():
		var a: Animal = ctx.animals[id]
		if not a.alive or a.herd_id != 0:
			continue
		var k := Vector2i(int(floor(a.position.x / HASH_M)), int(floor(a.position.z / HASH_M)))
		if not _hash.has(k):
			_hash[k] = []
		(_hash[k] as Array).append(id)


## Lebende Tiere im Umkreis r (Raster des letzten Takts, Abstand mit aktueller Lage).
func nearby_animals(pos: Vector3, r: float) -> Array:
	var out: Array = []
	var k0 := Vector2i(int(floor((pos.x - r) / HASH_M)), int(floor((pos.z - r) / HASH_M)))
	var k1 := Vector2i(int(floor((pos.x + r) / HASH_M)), int(floor((pos.z + r) / HASH_M)))
	for kz in range(k0.y, k1.y + 1):
		for kx in range(k0.x, k1.x + 1):
			for id in _hash.get(Vector2i(kx, kz), []):
				var a: Animal = ctx.animals.get(id, null)
				if a != null and a.alive and Vector2(a.position.x - pos.x, a.position.z - pos.z).length() <= r:
					out.append(id)
	out.sort()
	return out


func alive_count() -> int:
	var n := 0
	for id in living_ids():
		if (ctx.animals[id] as Animal).alive:
			n += 1
	return n


# ── Fernsimulation: Herden (Plan T14) ────────────
## In Zone C (weiter als b_radius_m + Hysterese von jedem Fokuspunkt) werden Einzeltiere einer Art, die nahe beieinander
## sind (herd.cell_m), zu einer Herde: kein Wahrnehmen, Entscheiden und Gehen mehr je Tier, sondern ein Bestandsschritt
## je herd.step_s: Stoffwechsel jedes Mitglieds (dieselbe Formel), gemeinsames Weiden an Pflanzen um die Herdenmitte
## (EcologySystem.graze, gebucht), Verhungern einzelner Mitglieder (Kadaver wie sonst); Fleischfresser-Herden reißen ein
## Mitglied einer nahen Beuteherde (Kadaver, dann Fressen daran). Geburten gibt es nur bei Einzeltieren. Steigt die Herde in
## Zone B/A auf, werden alle Mitglieder wieder Einzeltiere an ihrer gespeicherten Lage. Nichts verschwindet.

func _hcfg() -> Dictionary:
	return cfg.get("herd", {})


func _herds_tick() -> void:
	var z = ctx.zones
	var now := ctx.now()
	if z == null or not z.active:
		if not herds.is_empty():
			for hid in herds.keys():
				_dissolve(int(hid))
		return
	var pts: Array = z._last_points
	var br := float(z._cfg.get("b_radius_m", 96.0)) + float(z._cfg.get("hysteresis_m", 4.0)) + float(_hcfg().get("margin_m", 8.0))
	# Herden auflösen, die in die Nähe kommen
	for hid in herds.keys():
		var h: Dictionary = herds[hid]
		if _dist_pts(h["pos"], pts) <= br:
			_dissolve(int(hid))
	if now >= _herd_check_t:
		_herd_check_t = now + float(_hcfg().get("check_s", 5.0))
		var cell := float(_hcfg().get("cell_m", 24.0))
		for id in living_ids():
			var a: Animal = ctx.animals[id]
			if not a.alive or a.herd_id != 0 or ctx.executor.running.has(a.id) and (ctx.executor.running[a.id] as GameAction).type in ["bite", "feed", "graze"]:
				continue
			if not a.carry.is_empty() or a.goal.get("type", "") == "follow":     # Alpha 1.11: Lasttiere und folgende Tiere bleiben einzeln
				continue
			if float(a.repro.get("pregnant_until", -1.0)) >= 0.0 or _dist_pts(a.position, pts) <= br + 4.0:
				continue
			var key := "%s:%d:%d" % [a.species_id, int(floor(a.position.x / cell)), int(floor(a.position.z / cell))]
			var hid2 := 0
			for k in herds:
				if str(herds[k]["key"]) == key:
					hid2 = int(k)
			if hid2 == 0:
				hid2 = next_herd_id
				next_herd_id += 1
				herds[hid2] = {"id": hid2, "key": key, "species": a.species_id, "members": [], "pos": a.position, "last_t": now}
			_join(a, herds[hid2])
	for hid in herds.keys():
		var h2: Dictionary = herds[hid]
		if now - float(h2["last_t"]) >= float(_hcfg().get("step_s", 30.0)):
			_herd_step(h2, now - float(h2["last_t"]))
			h2["last_t"] = now


static func _dist_pts(p: Vector3, pts: Array) -> float:
	var d := INF
	for q in pts:
		d = minf(d, Vector2(p.x - q.x, p.z - q.z).length())
	return d


func _join(a: Animal, h: Dictionary) -> void:
	ctx.executor.cancel(a.id, "herd", "Tier geht in der Fernsimulation in einer Herde auf.")
	ctx.executor.release_all_for(a.id, "Herde")
	Locomotion.stop(a)
	var mem: Array = h["members"]
	var n := mem.size()
	var c: Vector3 = h["pos"]
	h["pos"] = (c * float(n) + a.position) / float(n + 1)
	mem.append(a.id)
	a.herd_id = int(h["id"])
	for mid in mem:
		var m: Animal = ctx.animals[mid]
		m.herd_offset = m.position - (h["pos"] as Vector3)
	ctx.log_event("herd_join", [a.id], {"herd": h["id"], "species": a.species_id, "members": mem.size()})


func _dissolve(hid: int) -> void:
	var h: Dictionary = herds.get(hid, {})
	if h.is_empty():
		return
	for mid in h["members"]:
		var m: Animal = ctx.animals.get(int(mid), null)
		if m == null:
			continue
		m.herd_id = 0
		m.position = (h["pos"] as Vector3) + m.herd_offset
		var col := ctx.nav.world_to_col(m.position)
		if ctx.nav.in_bounds(col):
			m.position.y = ctx.nav.ground_y(col)
		m.herd_offset = Vector3.ZERO
		m.next_decision_t = ctx.now()
		m.next_perception_t = ctx.now()
	herds.erase(hid)
	ctx.log_event("herd_split", [], {"herd": hid, "species": h["species"], "members": (h["members"] as Array).size()})
	_order_dirty = true


func _herd_step(h: Dictionary, dt: float) -> void:
	var m: Dictionary = cfg.get("metabolism", {})
	var sp := species(str(h["species"]))
	var eats: Dictionary = sp.get("eats", {})
	var alive: Array = []
	for mid in h["members"]:
		var a: Animal = ctx.animals.get(int(mid), null)
		if a == null or not a.alive:
			continue
		a.metabolism.step(dt, a.mass_kg, 0, 0.0, 0.0, 0.0, {"metabolism": a.mcfg})
		if a.metabolism.energy_j <= 0.0:
			a.health.starvation = minf(1.0, a.health.starvation + float(m.get("starvation_damage_per_s", 0.002)) * dt)
		if a.health.is_dead():
			a.position = (h["pos"] as Vector3) + a.herd_offset
			on_death(a, "verhungert (Herde, Fernsimulation)")
			continue
		# Plan T32: wer hungert und nahe am Kartenrand steht, zieht fort
		if a.health.starvation >= float(mig().get("herd_leave_starvation", 0.35)) and bool(mig().get("enabled", false)) and may_leave(a):
			a.position = (h["pos"] as Vector3) + a.herd_offset
			if nearest_edge(a.position, float(mig().get("herd_leave_m", 48.0))) != Vector3.INF:
				leave(a, "Hunger (Herde, Fernsimulation)")
				continue
		alive.append(a)
	# Weiden um die Herdenmitte (gleich verteilt auf die hungrigen Mitglieder)
	var forms: Array = eats.get("graze_forms", [])
	if not forms.is_empty() and ctx.ecology != null and ctx.ecology.enabled():
		for a in alive:
			if a.metabolism.hunger() < float(bcfg().get("hunger_eat", 0.35)):
				continue
			var want: float = (a.metabolism.energy_capacity_j - a.metabolism.energy_j) / maxf(1.0, float(m.get("leaf_energy_j_per_kg_dm", 60000.0)) * float(m.get("digest", {}).get("plant", 0.6)))
			for pid in ctx.ecology.plants_near(h["pos"], float(_hcfg().get("graze_radius_m", 12.0))):
				if want <= 1e-5:
					break
				var pl: Plant = ctx.ecology.plants[pid]
				if not str(ctx.ecology.species(pl.species).get("form", "")) in forms:
					continue
				var g: Dictionary = ctx.ecology.graze(pl, want, 0.5)
				if float(g["dm"]) > 0.0:
					want -= float(g["dm"])
					book["grazed_dm"] += float(g["dm"])
					book["eaten_plant_kg"] += float(g["dm"])
					a.position = (h["pos"] as Vector3) + a.herd_offset
					digest(a, float(g["dm"]), leaf_props(), "plant")
	# Plan T31: was dann noch hungert, frisst dürres Gras und Laub um die Herdenmitte
	if eats_litter(str(h["species"])) and ctx.ecology != null and ctx.ecology.enabled():
		var eff := float(m.get("digest", {}).get("dry", 0.25)) * float(m.get("leaf_energy_j_per_kg_dm", 60000.0))
		for a in alive:
			if a.metabolism.hunger() < float(bcfg().get("hunger_litter", 0.5)):
				continue
			a.position = (h["pos"] as Vector3) + a.herd_offset
			var g2: Dictionary = ctx.ecology.graze_litter(a.position, (a.metabolism.energy_capacity_j * 0.7 - a.metabolism.energy_j) / maxf(1.0, eff), float(bcfg().get("litter_min_kg_m2", 0.05)))
			if float(g2["dm"]) > 0.0:
				book["litter_dm"] = float(book.get("litter_dm", 0.0)) + float(g2["dm"])
				digest(a, float(g2["dm"]), litter_props(float(g2["n"]) / float(g2["dm"])), "dry")
	# Fleischfresser-Herde: hungrig → ein Mitglied einer nahen Beuteherde wird gerissen, dann gefressen
	var hunts: Array = eats.get("hunts", [])
	if not hunts.is_empty() and not alive.is_empty():
		var hungry := 0
		for a in alive:
			if a.metabolism.hunger() >= float(bcfg().get("hunger_hunt", 0.45)):
				hungry += 1
		if hungry > 0:
			for k in herds:
				var ph: Dictionary = herds[k]
				if int(ph["id"]) == int(h["id"]) or not str(species(str(ph["species"])).get("diet", "")) in hunts:
					continue
				if Vector2((ph["pos"] as Vector3).x - (h["pos"] as Vector3).x, (ph["pos"] as Vector3).z - (h["pos"] as Vector3).z).length() > float(_hcfg().get("hunt_radius_m", 40.0)):
					continue
				var victim: Animal = null
				for vid in ph["members"]:
					var v: Animal = ctx.animals.get(int(vid), null)
					if v != null and v.alive and (victim == null or v.mass_kg < victim.mass_kg):
						victim = v
				if victim != null:
					victim.position = (ph["pos"] as Vector3) + victim.herd_offset
					on_death(victim, "gerissen von %s (Herde, Fernsimulation)" % str(sp.get("name", h["species"])))
					stats["kills"] += 1
					var cc: Carcass = null
					for cid in carcasses:
						if (carcasses[cid] as Carcass).from_animal == victim.id:
							cc = carcasses[cid]
					if cc != null:
						for a in alive:
							if edible_kg(cc) <= 0.0:
								break
							a.position = (h["pos"] as Vector3) + a.herd_offset
							eat_carcass(a, cc, float(bcfg().get("eat_kg", 0.15)) * 4.0 * maxf(0.3, a.mass_kg / 15.0))
				break
	# Mitglieder bewegen sich mit der Herde (Lage für Kadaver und Rückkehr)
	var keep: Array = []
	for mid in h["members"]:
		var a2: Animal = ctx.animals.get(int(mid), null)
		if a2 != null and a2.alive:
			a2.position = (h["pos"] as Vector3) + a2.herd_offset
			keep.append(mid)
	h["members"] = keep
	if keep.is_empty():
		herds.erase(int(h["id"]))


# ── Fressen (von den Handlungen aufgerufen) ──────

## Gefressene Menge buchen und verdauen. kind: plant | food | meat. props: Energie/Nährstoffe je kg.
func digest(a: Animal, kg: float, props: Dictionary, kind: String) -> void:
	if kg <= 0.0:
		return
	var dg: Dictionary = cfg.get("metabolism", {}).get("digest", {})
	var eff := float(dg.get({"meat": "meat", "dry": "dry"}.get(kind, "plant"), 0.6))
	var assim := kg * eff
	var e := assim * float(props.get("energy_j_per_kg", 0.0))
	var n := assim * float(props.get("nutrients_g_per_kg", 0.0))
	a.metabolism.energy_j += e
	a.metabolism.nutrients_g += n
	a.metabolism.totals["food_energy_j"] += e
	a.metabolism.totals["food_nutrients_g"] += n
	a.metabolism.totals["eaten_kg"] += kg
	a.metabolism.totals["assimilated_kg"] += assim
	a.metabolism.totals["waste_kg"] += kg - assim
	a.metabolism._cap()
	a.book["eaten_kg"] = float(a.book["eaten_kg"]) + kg
	a.stats["eaten_kg"] = float(a.stats.get("eaten_kg", 0.0)) + kg
	var min_bite := float(cfg.get("growth", {}).get("min_bite_kg", 0.01))
	if kind == "meat":
		a.book["eaten_meat_kg"] = float(a.book["eaten_meat_kg"]) + kg
		if kg >= min_bite:
			a.stage_progress["meat_kg"] = float(a.stage_progress["meat_kg"]) + kg
	else:
		a.book["eaten_plant_kg"] = float(a.book["eaten_plant_kg"]) + kg
		if kg >= min_bite and kind != "dry":          # Alpha 1.11 (Plan T34): Notnahrung (dürres Gras und Laub) macht niemanden zur nächsten Stufe
			a.stage_progress["plant_kg"] = float(a.stage_progress["plant_kg"]) + kg
	# Kot: der nicht verdaute Anteil geht als Trockenmasse in die Streu (Wasseranteil der Nahrung abgezogen)
	var dung_dm := (kg - assim) * (1.0 - float(props.get("water", 0.7)))
	var dung_n := (kg - assim) * float(props.get("n_frac_fresh", 0.003))
	if ctx.ecology != null and ctx.ecology.enabled():
		ctx.ecology.add_organic(a.position, dung_dm, dung_n, "dung")
		book["dung_dm"] += dung_dm
		a.book["dung_kg"] = float(a.book.get("dung_kg", 0.0)) + dung_dm


## Energie/Nährstoffe der Nahrung (Excel- und eigene Nahrung; Fleisch aus ecology.json foods) – wie bei den Wesen:
## Energie = Nährwert × 3000 J/kg frisch.
func food_props(food_id: String) -> Dictionary:
	var d: Dictionary = ctx.db.get_def("food", food_id) if ctx.db != null else {}
	if d.is_empty():
		d = ctx.ecology_cfg("foods").get(food_id, {})
	var nut := float(d.get("nutrition", 10.0))
	var w := float(d.get("water_content", 0.7))
	return {"energy_j_per_kg": nut * 3000.0, "nutrients_g_per_kg": (1.0 - w) * 100.0, "water": w, "n_frac_fresh": 0.01 * (1.0 - w)}


func leaf_props() -> Dictionary:
	var m: Dictionary = cfg.get("metabolism", {})
	return {"energy_j_per_kg": float(m.get("leaf_energy_j_per_kg_dm", 60000.0)), "nutrients_g_per_kg": float(m.get("leaf_nutrients_g_per_kg_dm", 100.0)), "water": 0.0, "n_frac_fresh": 0.015}


## Dürres Gras und Laub (Plan T31): Energie wie Blätter, wenig Nährstoffe; Stickstoffanteil n_frac der gefressenen Streu.
func litter_props(n_frac: float) -> Dictionary:
	var m: Dictionary = cfg.get("metabolism", {})
	return {"energy_j_per_kg": float(m.get("leaf_energy_j_per_kg_dm", 60000.0)), "nutrients_g_per_kg": float(m.get("litter_nutrients_g_per_kg_dm", 40.0)), "water": 0.0, "n_frac_fresh": n_frac}


## Frisst diese Art notfalls dürres Gras und Laub? (Pflanzen- und Allesfresser)
func eats_litter(species_id: String) -> bool:
	return str(species(species_id).get("diet", "")) in ["herbivore", "omnivore"]


# ── Tod und Kadaver (Plan T13) ───────────────────

func on_death(a: Animal, cause: String) -> void:
	if not a.alive:
		return
	a.alive = false
	a.death = {"t": ctx.now(), "cause": cause, "position": [a.position.x, a.position.y, a.position.z]}
	ctx.executor.cancel(a.id, "actor_died", "Tier ist gestorben (%s)." % cause)
	ctx.executor.release_all_for(a.id, "Tier gestorben")
	Locomotion.stop(a)
	if not a.carry.is_empty():
		PackAnimal.drop_all(ctx, a, "Tier gestorben")     # Alpha 1.11: Geschirr und Last bleiben als Gegenstände liegen
	stats["died"] += 1
	var bc: Dictionary = stats["by_cause"]
	bc[cause] = int(bc.get(cause, 0)) + 1
	var c := Carcass.new()
	c.species = a.species_id
	c.from_animal = a.id
	c.position = a.position
	c.died_t = ctx.now()
	c.mass_kg = a.mass_kg
	c.stage = a.stage
	var horn := 0.0
	for pid in a.plan.parts:
		if str(a.plan.parts[pid].get("type", "")) == "horn" and a.plan.is_present(pid):
			horn += a.plan.part_mass(pid, ctx.sim.materials)
	c.parts = AnimalBody.carcass_split(a.mass_kg - horn, cfg.get("carcass", {}).get("fractions", {}))
	if horn > 0.0:
		c.parts["horn"] = horn
	c.start_parts = c.parts.duplicate()
	if ctx.sim.add_entity(c, "carcass") >= 0:
		carcasses[c.id] = c
	book["to_carcass_kg"] += a.mass_kg
	ctx.log_event("animal_died", [a.id], {"species": a.species_id, "cause": cause, "mass_kg": snappedf(a.mass_kg, 0.001), "carcass": c.id}, "warning")
	_order_dirty = true


## Am Kadaver fressen: nimmt höchstens kg aus den essbaren Teilen (Fleisch, Fett, Innereien). Rückgabe gefressene kg je Teil.
func eat_carcass(a: Animal, c: Carcass, want_kg: float) -> Dictionary:
	var out := {}
	var left := want_kg
	for part in ["innards", "meat", "fat"]:
		if left <= 0.0:
			break
		var have := float(c.parts.get(part, 0.0))
		var kg := minf(have, left)
		if kg <= 0.0:
			continue
		c.parts[part] = have - kg
		left -= kg
		out[part] = kg
		book["carcass_eaten_kg"] += kg
		book["eaten_meat_kg"] += kg
		digest(a, kg, food_props(str(cfg.get("carcass", {}).get("foods", {}).get(part, "F005"))), "meat")
	return out


func edible_kg(c: Carcass) -> float:
	return float(c.parts.get("meat", 0.0)) + float(c.parts.get("fat", 0.0)) + float(c.parts.get("innards", 0.0))


## Zerfall: essbare Teile und Rest gehen über decay_days in den Boden (Trockenmasse und N gebucht); Knochen, Haut, Sehne,
## Horn bleiben (Werkstoffe) und zerfallen dreimal langsamer.
func _decay_carcasses(dt: float, day_s: float) -> void:
	if carcasses.is_empty():
		return
	var days := maxf(0.1, float(cfg.get("carcass", {}).get("decay_days", 4.0)))
	var ids := carcasses.keys()
	ids.sort()
	for id in ids:
		var c: Carcass = carcasses[id]
		var total := 0.0
		for part in c.parts.keys():
			var have := float(c.parts[part])
			if have <= 0.0:
				continue
			var slow := 3.0 if part in ["bone", "hide", "sinew", "horn"] else 1.0
			var k := minf(have, float(c.start_parts.get(part, have)) * dt / (days * slow * day_s))
			c.parts[part] = have - k
			book["carcass_decayed_kg"] += k
			if ctx.ecology != null and ctx.ecology.enabled():
				ctx.ecology.add_organic(c.position, k * 0.3, k * 0.01, "carcass")
			total += c.parts[part]
		if total <= 1e-6:
			for part in c.parts.keys():
				book["carcass_decayed_kg"] += float(c.parts[part])
				c.parts[part] = 0.0
			carcasses.erase(id)
			ctx.sim.registry.unregister(id)
			ctx.log_event("carcass_gone", [id], {"species": c.species})


# ── Handlungs-Rückmeldung ───────────────────────

## Kein Weg zum Ziel: Das Tier merkt sich die Stelle für eine Weile und lässt vom Ziel ab. Ohne das versuchte es bis
## zum Verhungern fünfmal je Sekunde dieselbe Pflanze am anderen Ufer (Fund im Beobachtungslauf 1.9).
func on_action_finished(a: Animal, act: GameAction) -> void:
	if act.type != "move_to" or act.status != ActionDefinition.STATUS_FAILED:
		return
	var gt := str(a.goal.get("type", ""))
	if gt in ["graze", "feed", "approach_graze", "approach_feed", "search", "mate", "hunt", "leave", "flee"]:
		if act.target_pos != null and act.result_code in AnimalBehavior.NO_WAY_CODES:
			AnimalBehavior.note_no_way(a, act.target_pos, ctx, self)
		a.goal = {}


# ── Bilanzen und Prüfung ─────────────────────────

func living_mass() -> float:
	var s := 0.0
	for id in living_ids():
		var a: Animal = ctx.animals[id]
		if a.alive:
			s += a.mass_kg
	return s


func carcass_mass() -> float:
	var s := 0.0
	for id in carcasses:
		for part in (carcasses[id] as Carcass).parts:
			s += float((carcasses[id] as Carcass).parts[part])
	return s


func balance() -> Dictionary:
	var mass_err: float = book["start_kg"] + book["born_kg"] + book["grown_kg"] + float(book.get("arrived_kg", 0.0)) - living_mass() - book["to_carcass_kg"] - float(book.get("left_kg", 0.0))
	var car_err: float = book["to_carcass_kg"] - carcass_mass() - book["carcass_eaten_kg"] - book["carcass_butchered_kg"] - book["carcass_decayed_kg"]
	return {"mass_err": mass_err, "carcass_err": car_err, "living_kg": living_mass(), "carcass_kg": carcass_mass()}


func audit() -> Array:
	var p: Array = []
	if not enabled:
		return p
	var b := balance()
	var scale := maxf(1.0, float(book["start_kg"]) + float(book["born_kg"]) + float(book["grown_kg"]) + float(book.get("arrived_kg", 0.0)))
	if absf(float(b["mass_err"])) > 1e-6 * scale:
		p.append("Tiere: Massenbilanz offen (%.6f kg)" % float(b["mass_err"]))
	if absf(float(b["carcass_err"])) > 1e-6 * scale:
		p.append("Tiere: Kadaverbilanz offen (%.6f kg)" % float(b["carcass_err"]))
	for id in living_ids():
		var a: Animal = ctx.animals[id]
		if a.alive:
			var e := a.metabolism.energy_balance_error()
			if absf(e) > 1e-6 * maxf(1.0, a.metabolism.energy_capacity_j + float(a.metabolism.totals["food_energy_j"])):
				p.append("Tier #%d: Energiebilanz offen (%.4f J)" % [id, e])
		elif not a.alive and ctx.executor.running.has(id):
			p.append("Totes Tier #%d hat eine laufende Handlung" % id)
	for id in carcasses:
		for part in (carcasses[id] as Carcass).parts:
			if float((carcasses[id] as Carcass).parts[part]) < -1e-9:
				p.append("Kadaver #%d: negative Masse (%s)" % [id, part])
	return p


func metrics() -> Dictionary:
	var by := {}
	for id in living_ids():
		var a: Animal = ctx.animals[id]
		if a.alive:
			by[a.species_id] = int(by.get(a.species_id, 0)) + 1
	return {"tiere": alive_count(), "tiere_je_art": by, "kadaver": carcasses.size(), "tiermasse_kg": snappedf(living_mass(), 0.01),
		"geboren": stats["born"], "gestorben": stats["died"], "zugezogen": int(stats.get("arrived", 0)), "fortgezogen": int(stats.get("left", 0))}


# ── Spielstand ───────────────────────────────────

func save_section() -> Dictionary:
	var al: Array = []
	for id in SaveManager.sorted_keys(ctx.animals):
		al.append((ctx.animals[id] as Animal).to_dict())
	var cl: Array = []
	for id in SaveManager.sorted_keys(carcasses):
		cl.append((carcasses[id] as Carcass).to_dict())
	var hl: Array = []
	for hid in SaveManager.sorted_keys(herds):
		var h: Dictionary = herds[hid]
		hl.append({"id": h["id"], "key": h["key"], "species": h["species"], "members": (h["members"] as Array).duplicate(), "pos": [h["pos"].x, h["pos"].y, h["pos"].z], "last_t": h["last_t"]})
	return {"animals_on": enabled, "animals_map": map_id, "animals": al, "carcasses": cl, "animals_book": book.duplicate(), "animals_stats": stats.duplicate(true)}.merged(
		{"herds": hl, "next_herd_id": next_herd_id} if not herds.is_empty() else {}).merged(
		{"animals_wanted": wanted.duplicate(), "animals_mig_t": _mig_t} if not wanted.is_empty() else {})


func load_section(d: Dictionary) -> Dictionary:
	enabled = bool(d.get("animals_on", false))
	map_id = str(d.get("animals_map", ""))
	for ad in d.get("animals", []):
		var r := Animal.from_dict(ad, ctx.sim.materials)
		if not r["ok"]:
			return {"ok": false, "message": "Tier #%s: %s" % [str(ad.get("id", "?")), "; ".join(r["errors"])]}
		var a: Animal = r["animal"]
		if species(a.species_id).is_empty():
			return {"ok": false, "message": "Tier #%d: unbekannte Art „%s“." % [a.id, a.species_id]}
		if ctx.sim.add_entity(a, "animal") < 0:
			return {"ok": false, "message": "Tier #%d: ID-Konflikt." % a.id}
		ctx.animals[a.id] = a
		var m_saved := a.metabolism.to_dict()
		refresh(a)
		a.metabolism = Metabolism.from_dict(m_saved)
	for cd in d.get("carcasses", []):
		var c := Carcass.from_dict(cd)
		if ctx.sim.add_entity(c, "carcass") < 0:
			return {"ok": false, "message": "Kadaver #%d: ID-Konflikt." % c.id}
		carcasses[c.id] = c
	for k in d.get("animals_book", {}):
		book[k] = float(d["animals_book"][k])
	for hd in d.get("herds", []):
		var mem: Array = []
		for v in hd.get("members", []):
			mem.append(int(v))
		var hp: Array = hd["pos"]
		herds[int(hd["id"])] = {"id": int(hd["id"]), "key": str(hd["key"]), "species": str(hd["species"]), "members": mem, "pos": Vector3(float(hp[0]), float(hp[1]), float(hp[2])), "last_t": float(hd["last_t"])}
	next_herd_id = int(d.get("next_herd_id", 1))
	wanted.clear()
	for k in d.get("animals_wanted", {}):
		wanted[str(k)] = float(d["animals_wanted"][k])
	_mig_t = float(d.get("animals_mig_t", -1.0))
	_edges = []
	var st: Dictionary = d.get("animals_stats", {})
	for k in st:
		stats[k] = st[k].duplicate() if st[k] is Dictionary else int(st[k])
	_order_dirty = true
	return {"ok": true}
