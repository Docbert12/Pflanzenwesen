class_name PlantsModule
extends SimModule
## Ökologie, Teil Pflanzen und Pilze (Alpha 1.5, docs/ecology.md): verbindet das Modell EcologySystem mit der Welt
## (Licht, Temperatur, Bodenfeuchte, Jahreszeit, Nahrungsquellen) und besitzt den optionalen Speicherabschnitt.
##
## Profil je Karte (Plan E1): „statisch“ – das Modul tut nichts, die Nahrung bleibt endlich wie bis Alpha 1.4
## (Karte „Lichtung“, Gleichheitsnachweis über die Prüfsummen). „kreislauf“ – Pflanzen wachsen und zerfallen.
## Ein Spielstand ohne diesen Abschnitt lädt im Profil „statisch“: er läuft so weiter, wie er gespeichert wurde.

var eco := EcologySystem.new()
var _drift_day: int = -1          # Alpha 1.10: zuletzt auf Treibholz geprüfter Spieltag (−1 = keiner; nur Karten mit Meer)
var _armed: bool = false        # nach build_world: wartet auf on_new_game (neues Spiel) oder after_load (Laden)
var _cfg: Dictionary = {}
var _cell_m: float = 0.5


func _init() -> void:
	id = "ecology.plants"
	title = "Ökologie: Pflanzen und Pilze"
	depends_on = ["ecology.food", "world.climate"]
	has_section = true
	section_optional = true
	load_order = 12


func setup(p_life, p_ctx: LifeContext) -> void:
	super.setup(p_life, p_ctx)
	ctx.ecology = eco


func on_world_built() -> void:
	_cfg = life.db.config("ecology")
	_setup(EcologySystem.STATIC)
	_armed = true


func _setup(profile: String) -> void:
	var size: Vector3i = ctx.terrain.size_cells()
	_cell_m = ctx.terrain.cell_size()
	var dn: DayNightSystem = ctx.day_night
	var dpy := maxi(1, dn.calendar.days_per_year())
	eco.setup(_cfg, profile, float(size.x) * _cell_m, float(size.z) * _cell_m, dn.day_length_s / 24.0, 365.0 / float(dpy))
	if profile == EcologySystem.CYCLE:
		eco.set_land(_land_at)
	for sid in _cfg.get("species", {}):
		var sp := eco.species(str(sid), life.db.get_def("plants", str(sid)))
		var fid := str(sp.get("food_id", ""))
		if fid != "":
			eco.set_food_water(fid, float(food_def(fid).get("water_content", 0.0)))
	_bind_env()


## Nahrungsdefinition: Excel-Nahrung, sonst eigene Nahrung aus ecology.json → foods (Alpha 1.5.1, Plan F2).
func food_def(fid: String) -> Dictionary:
	var d: Dictionary = life.db.get_def("food", fid)
	if d.is_empty():
		d = _cfg.get("foods", {}).get(fid, {})
	return d


## Name einer Art: Excel-Pflanze, sonst der Name der eigenen Art.
func species_name(sid: String) -> String:
	var e: Dictionary = life.db.get_def("plants", sid)
	if not e.is_empty():
		return str(e.get("name", sid))
	return str(eco.species(sid).get("name", sid))


func _bind_env() -> void:
	var dn: DayNightSystem = ctx.day_night
	eco.env_light = func(t: float) -> float: return dn.light(t)
	eco.env_season = func(t: float) -> int: return dn.calendar.season_index(t) if dn.seasons else 1
	eco.env_season_frac = func(t: float) -> float:
		var cal: GameCalendar = dn.calendar
		return clampf((float(cal.day_of_season(t)) + dn.time_of_day(t)) / float(maxi(1, cal.days_per_season)), 0.0, 1.0)
	eco.env_air_c = func(pos: Vector3) -> float: return _air_c(pos)
	eco.env_soil_c = func() -> float: return _soil_c()
	eco.env_moist = func(pos: Vector3) -> float: return _moist(pos)
	eco.env_wind = func() -> Vector2: return _wind()
	eco.env_shade = func(pos: Vector3) -> float: return Photosynthesis.shade_at(ctx, pos)
	eco.env_near_points = func() -> Array: return _near_points()
	eco.food_factory = func(pl: Plant) -> FoodSource: return _make_food(pl)


## Orte, um die voll gerechnet wird (AP9): lebende Wesen, aufsteigend nach ID.
func _near_points() -> Array:
	var pts: Array = []
	for id in SaveManager.sorted_keys(ctx.creatures):
		var cr: Creature = ctx.creatures[id]
		if cr.alive:
			pts.append(cr.position)
	return pts


## Windbewegung in x/z [m/s]: wohin der Wind weht (Wetter: woher er kommt, 0° = Norden = −z, 90° = Osten = +x).
func _wind() -> Vector2:
	if ctx.climate != null and ctx.climate.enabled and ctx.climate.weather != null:
		var to := deg_to_rad(float(ctx.climate.weather.wind_dir_deg) + 180.0)
		return Vector2(sin(to), -cos(to)) * float(ctx.climate.weather.wind_m_s)
	return Vector2(2.0, 0.0)


## Nahrungsquelle für eine neue Pflanze, die zum ersten Mal Frucht bildet (gleiche Werte wie beim Spielstart,
## Menge 0 – die Frucht wächst aus der Pflanze). Sichtbar wird sie mit der Anzeige der Pflanzen (AP10).
func _make_food(pl: Plant) -> FoodSource:
	var sp := eco.species(pl.species)
	var fid := str(sp.get("food_id", ""))
	var food: Dictionary = food_def(fid)
	if food.is_empty():
		return null
	var fc: Dictionary = ctx.c("food")
	var f := FoodSource.new()
	f.kind = pl.species
	f.food_id = fid
	f.display_name = "%s (%s)" % [str(food.get("name", fid)), species_name(pl.species)]
	f.position = pl.position
	f.initial_kg = float(sp.get("fruit_max_kg_dm", 0.5)) * eco.fresh_per_dm(sp)
	f.amount_kg = 0.0
	f.energy_j_per_kg = float(food.get("nutrition", 10.0)) * float(fc.get("energy_j_per_kg_per_nutrition_point", 3000.0))
	f.nutrients_g_per_kg = (1.0 - float(food.get("water_content", 0.5))) * float(fc.get("nutrient_g_per_kg_dry_matter", 100.0))
	f.plant_kind = "bush" if str(sp.get("kind", "")) != EcologySystem.KIND_FUNGUS else ("mushroom_red" if pl.species == "P009" else "mushroom_brown")
	if str(sp.get("model", "")) != "":
		f.plant_kind = str(sp["model"])
	if life.sim.add_entity(f, "food_source") < 0:
		return null
	ctx.foods[f.id] = f
	return f


func _air_c(pos: Vector3) -> float:
	if ctx.climate != null:
		return float(ctx.climate.air_c(pos))
	return 15.0


func _soil_c() -> float:
	if ctx.climate != null:
		return float(ctx.climate.ground_base_c())
	return 10.0


func _moist(pos: Vector3) -> float:
	if ctx.climate != null and ctx.climate.enabled and ctx.climate.hydro != null:
		var f: float = ctx.climate.hydro.soil_fraction_at(int(pos.x / _cell_m), int(pos.z / _cell_m))
		if f >= 0.0:
			return f
	return float(_cfg.get("moist_without_hydrology", 0.6))


## Neues Spiel: im Profil „kreislauf“ Bodenraster anlegen und Pflanzen an die Nahrungsquellen binden.
func on_new_game() -> void:
	if not _armed:
		return
	_armed = false
	_drift_day = -1
	var prof: String = life.map.ecology_profile if life.map != null else EcologySystem.STATIC
	if prof != EcologySystem.CYCLE:
		return
	_setup(EcologySystem.CYCLE)
	eco.rng.seed = int(life.world.world_seed) * 7919 + 1500
	eco.init_soil(_biome_at)
	var rng := RandomNumberGenerator.new()
	var season: int = eco.env_season.call(ctx.now())
	# Alpha 1.5 (AP7): jeder Standort des Kartengenerators wird ein Datensatz seiner Art (spot_species); Nahrungsquellen
	# der Sträucher und Pilze gibt es schon (gleicher Startwert), Kräuter mit Ernteteil bekommen hier ihre.
	var by_seed := {}
	for fid in SaveManager.sorted_keys(ctx.foods):
		by_seed[(ctx.foods[fid] as FoodSource).plant_seed] = ctx.foods[fid]
	for spot in life._plants_from_objects():
		var seed_v := int(spot["spot"]["seed"])
		var sid := spot_species(str(spot["kind"]), str(spot["spot"].get("biome", "-")), seed_v)
		if sid == "" or eco.species(sid).is_empty():
			continue
		var f: FoodSource = by_seed.get(seed_v, null)
		if f != null and f.kind != sid:
			_relabel_food(f, sid)
		elif f == null and str(eco.species(sid).get("food_id", "")) != "":
			f = _start_food(sid, spot, season)
			if f != null:
				life.plant_nodes[f.id] = spot["node"]
		rng.seed = int(life.world.world_seed) * 1000003 + seed_v + 7717
		var pos: Vector3 = f.position if f != null else spot["position"]
		eco.add_plant(sid, pos, Vector2i(int(pos.x / _cell_m), int(pos.z / _cell_m)), rng, f, "reif", season)
	var wild := _plant_wild_stand(season)
	eco.begin_balance(ctx.foods)
	ctx.log_event("ecology_start", [], {"profile": eco.profile, "plants": eco.plants.size(), "grid": eco.gw * eco.gh, "wild": wild})
	NatureFinds.spawn_start(ctx, int(life.world.world_seed), life.map != null and str(life.map.geology_profile) == "schichten")      # Alpha 1.10 (B15)


## Alpha 1.5.1 (Plan F3): Wildbestand essbarer Kräuter und Gräser zusätzlich zu den Standorten des Generators – je Biom eine
## Dichte (Pflanzen je m² Land), Rasterzellen nach Entfernung vom Lebensbaum, höchstens max_plants; Lage fest aus dem
## Startwert der Welt, nur auf trockenen, begehbaren Spalten und wo in der Rasterzelle Platz für die ausgewachsene Pflanze
## ist. Gebucht im Anfangsbestand (begin_balance danach); Kräuter mit Ernteteil bekommen ihre Nahrungsquelle wie beim
## Spielstart (halber höchster Ernteteil, im Winter keiner). Rückgabe: Anzahl gesetzter Pflanzen.
func _plant_wild_stand(season: int) -> int:
	var ws: Dictionary = _cfg.get("wild_stand", {})
	var by_b: Dictionary = ws.get("by_biome", {})
	if by_b.is_empty():
		return 0
	var max_n := int(ws.get("max_plants", 900))
	var min_land := float(ws.get("min_land", 0.5))
	var center: Vector3 = life.tree_node.position if life.tree_node != null else Vector3(eco.map_w_m * 0.5, 0, eco.map_d_m * 0.5)
	var order: Array = []
	for gz in eco.gh:
		for gx in eco.gw:
			var i := gx + gz * eco.gw
			if eco.land_of(i) < min_land:
				continue
			var cx := (float(gx) + 0.5) * eco.grid_m
			var cz := (float(gz) + 0.5) * eco.grid_m
			order.append([Vector2(cx - center.x, cz - center.z).length_squared(), i, gx, gz])
	order.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(life.world.world_seed) * 92821 + 15151
	var occ := eco._occupancy()
	var size: Vector3i = ctx.terrain.size_cells()
	var placed := 0
	var water := 0
	for o in order:
		if placed >= max_n:
			break
		var i: int = o[1]
		var gx: int = o[2]
		var gz: int = o[3]
		var area := eco._cell_area_at(gx, gz) * eco.land_of(i)
		var b := _biome_at((float(gx) + 0.5) * eco.grid_m, (float(gz) + 0.5) * eco.grid_m)
		var mix: Dictionary = by_b.get(b, by_b.get("-", {}))
		var sids := mix.keys()
		sids.sort()
		for sid in sids:
			var sp := eco.species(str(sid))
			if sp.is_empty():
				continue
			# erwartete Anzahl = Dichte × Landfläche; der Bruchteil entscheidet der Zufall (fest)
			var want := float(mix[sid]) * area
			var n := int(floor(want)) + (1 if rng.randf() < want - floor(want) else 0)
			for k in n:
				if placed >= max_n:
					break
				var spc := float(sp.get("space_m2", 1.0))
				if eco._free_area(i, occ) < spc:
					continue
				var pos := Vector3.ZERO
				var ok := false
				for t in 6:
					var x := clampi(int(floor(((float(gx) + rng.randf()) * eco.grid_m) / _cell_m)), 0, size.x - 1)
					var z := clampi(int(floor(((float(gz) + rng.randf()) * eco.grid_m) / _cell_m)), 0, size.z - 1)
					if ctx.terrain.water_depth_m(x, z) > 0.0 or not ctx.nav.is_walkable(Vector2i(x, z)):
						water += 1
						continue
					pos = Vector3((float(x) + 0.5) * _cell_m, ctx.terrain.surface_y_m(x, z), (float(z) + 0.5) * _cell_m)
					ok = true
					break
				if not ok:
					continue
				var f: FoodSource = null
				if str(sp.get("food_id", "")) != "":
					var pl0 := Plant.new()
					pl0.species = str(sid)
					pl0.position = pos
					f = _make_food(pl0)
					if f != null:
						f.amount_kg = 0.0 if season == 3 else snappedf(float(sp.get("harvest_start_frac", 0.5)) * float(sp.get("fruit_max_kg_dm", 0.0)) * eco.fresh_per_dm(sp), 0.0001)
						f.initial_kg = maxf(f.initial_kg, f.amount_kg)
						ctx.ledger.initial_kg += f.amount_kg
				var prng := RandomNumberGenerator.new()
				prng.seed = rng.randi()
				eco.add_plant(str(sid), pos, Vector2i(int(pos.x / _cell_m), int(pos.z / _cell_m)), prng, f, "reif", season)
				var okey := "%d:%s" % [i, EcologySystem.KIND_PLANT]
				occ[okey] = float(occ.get(okey, 0.0)) + spc
				placed += 1
	return placed


## Landanteil einer Rasterzelle: Anteil ihrer Spalten ohne Wasser in der Ausgangslage der Karte (Meer, Seen, Bäche).
func _land_at(gx: int, gz: int) -> float:
	var g: Dictionary = life.world.generated
	if not g.has("water"):
		return 1.0
	var water: PackedFloat64Array = g["water"]
	var size: Vector3i = ctx.terrain.size_cells()
	var per := maxi(1, int(round(eco.grid_m / _cell_m)))
	var n := 0
	var dry := 0
	for z in range(gz * per, mini((gz + 1) * per, size.z)):
		for x in range(gx * per, mini((gx + 1) * per, size.x)):
			n += 1
			if water[x + size.x * z] <= 0.0:
				dry += 1
	return float(dry) / float(maxi(1, n))


## Art eines Generator-Standorts (ecology.json → spot_species): Modell → Art, je Biom feste Ausnahme oder Anteile
## (fest aus dem Startwert des Standorts). "" = nicht im Ökosystem.
func spot_species(kind: String, biome: String, seed_v: int) -> String:
	var m: Dictionary = _cfg.get("spot_species", {}).get(kind, {})
	if m.is_empty():
		return ""
	var bb: Dictionary = m.get("by_biome", {})
	if bb.has(biome):
		return str(bb[biome])
	var mix: Dictionary = m.get("mix", {}).get(biome, {})
	if not mix.is_empty():
		var u := float(posmod(seed_v * 2654435761 + 12345, 1000003)) / 1000003.0
		var acc := 0.0
		var keys := mix.keys()
		keys.sort()
		for k in keys:
			acc += float(mix[k])
			if u < acc:
				return str(k)
	return str(m.get("default", ""))


## Nahrungsquelle eines Strauchs, dessen Art sich mit dem Biom ändert (Himbeerstrauch statt Beerenstrauch): gleiche
## Menge und Nahrung, nur Art und Name.
func _relabel_food(f: FoodSource, sid: String) -> void:
	f.kind = sid
	var food: Dictionary = food_def(f.food_id)
	f.display_name = "%s (%s)" % [str(food.get("name", f.food_id)), species_name(sid)]


## Nahrungsquelle eines Krauts mit Ernteteil beim neuen Spiel: halber höchster Ernteteil (im Winter keiner), als
## Anfangsmenge in der Nahrungsbilanz.
func _start_food(sid: String, spot: Dictionary, season: int) -> FoodSource:
	var pl := Plant.new()
	pl.species = sid
	pl.position = spot["position"]
	var f := _make_food(pl)
	if f == null:
		return null
	var sp := eco.species(sid)
	f.plant_seed = int(spot["spot"]["seed"])
	f.plant_kind = str(spot["kind"])
	f.amount_kg = 0.0 if season == 3 else snappedf(float(sp.get("harvest_start_frac", 0.5)) * float(sp.get("fruit_max_kg_dm", 0.0)) * eco.fresh_per_dm(sp), 0.0001)
	ctx.ledger.initial_kg += f.amount_kg
	return f


func _biome_at(x_m: float, z_m: float) -> String:
	var g: Dictionary = life.world.generated
	if not g.has("biomes") or not g.has("biome_names"):
		return ""
	var size: Vector3i = ctx.terrain.size_cells()
	var x := clampi(int(x_m / _cell_m), 0, size.x - 1)
	var z := clampi(int(z_m / _cell_m), 0, size.z - 1)
	var bi := int((g["biomes"] as PackedByteArray)[x + size.x * z])
	var names: Array = g["biome_names"]
	return str(names[bi]) if bi >= 0 and bi < names.size() else ""


func tick(_dt: float, _zone: int) -> void:
	if eco.enabled():
		eco.run_due(ctx.now(), ctx.foods, ctx.ledger)
		if not life.world.sea_mask.is_empty() and ctx.day_night != null:      # Alpha 1.10 (B15): Treibholz, einmal je Spieltag geprüft
			var day := ctx.day_night.day_number(ctx.now())
			if day != _drift_day:
				if _drift_day >= 0:
					NatureFinds.driftwood(ctx, int(life.world.world_seed), day)
				_drift_day = day


## AP11: Sandbox-Modus ausdrücklich ein- oder ausschalten (Göttermenü). Das Umschalten steht im Protokoll des
## Ökosystems und als Warnung im Ereignisprotokoll.
func set_sandbox(on: bool) -> Dictionary:
	var was := eco.sandbox
	var r := eco.set_sandbox(on, ctx.now())
	if r["ok"] and was != eco.sandbox:
		ctx.sim.event_log.add("eco_sandbox", [], {"on": eco.sandbox, "message": str(r["message"])}, "warning")
	return r


func save_section() -> Dictionary:
	if not eco.enabled():
		return {"eco_profile": EcologySystem.STATIC}
	var d := eco.to_dict()
	if _drift_day >= 0:
		d["drift_day"] = _drift_day
	return d


func load_section(d: Dictionary) -> Dictionary:
	var prof := str(d.get("eco_profile", EcologySystem.STATIC))
	if not prof in EcologySystem.PROFILES:
		return {"ok": false, "code": "invalid", "message": "Abschnitt ecology.plants: unbekanntes Profil '%s'." % prof}
	_setup(prof)
	var errs := eco.from_dict(d)
	if not errs.is_empty():
		return {"ok": false, "code": "invalid", "message": "Abschnitt ecology.plants: " + "; ".join(errs)}
	for id in eco.plants:
		var pl: Plant = eco.plants[id]
		if pl.food_id != 0 and not ctx.foods.has(pl.food_id):
			return {"ok": false, "code": "invalid", "message": "Abschnitt ecology.plants: Pflanze #%d verweist auf die fehlende Nahrungsquelle #%d." % [pl.id, pl.food_id]}
	_armed = false
	_drift_day = int(d.get("drift_day", -1))
	return {"ok": true}


func after_load() -> Array:
	_armed = false        # ohne Abschnitt: Profil „statisch“ (Plan E1)
	return []


func metrics() -> Dictionary:
	if not eco.enabled():
		return {"profil": eco.profile}
	var b := eco.balance(ctx.foods)
	var t: Dictionary = b["totals"]
	return {"profil": eco.profile, "pflanzen": eco.plants.size(), "lebend": eco.living_count(), "raster": eco.gw * eco.gh, "schritte": eco.steps,
		"pflanzen_tm_kg": t["plants_dm"], "frucht_tm_kg": t["fruit_dm"], "streu_tm_kg": t["litter_dm"], "boden_n_kg": t["soil_n"],
		"gebunden_kg": eco.book["fixed"], "veratmet_kg": eco.book["respired"], "zersetzt_kg": eco.book["decomposed"], "geerntet_tm_kg": eco.book["harvested_dm"],
		"bilanzfehler_tm_kg": b["dm_err"], "bilanzfehler_n_kg": b["n_err"]}.merged({"sandbox": eco.sandbox, "sandbox_ergaenzungen": int(eco.sandbox_totals()["count"])} if not eco.sandbox_log.is_empty() else {})


func audit() -> Array:
	var problems: Array = []
	if not eco.enabled():
		return problems
	var b := eco.balance(ctx.foods)
	var scale_dm := maxf(1.0, eco.start_dm + float(eco.book["fixed"]) + float(eco.book["respired"]))
	if absf(float(b["dm_err"])) > 1e-9 * scale_dm:
		problems.append("Ökosystem: Trockenmasse – Buchungsfehler %s kg" % str(b["dm_err"]))
	var scale_n := maxf(0.01, eco.start_n + float(eco.book["n_dep"]) + float(eco.book["n_uptake"]))
	if absf(float(b["n_err"])) > 1e-9 * scale_n:
		problems.append("Ökosystem: Stickstoff – Buchungsfehler %s kg" % str(b["n_err"]))
	for id in eco.plants:
		var pl: Plant = eco.plants[id]
		if pl.leaf < -1e-12 or pl.wood < -1e-12 or pl.root < -1e-12 or pl.reserve < -1e-12 or pl.n < -1e-12:
			problems.append("Ökosystem: Pflanze #%d mit negativer Masse" % pl.id)
			break
	return problems


func dispose() -> void:
	if ctx != null and ctx.ecology == eco:
		ctx.ecology = null
	eco.env_light = Callable()
	eco.env_season = Callable()
	eco.env_season_frac = Callable()
	eco.env_air_c = Callable()
	eco.env_soil_c = Callable()
	eco.env_moist = Callable()
	eco.env_wind = Callable()
	eco.env_shade = Callable()
	eco.env_near_points = Callable()
	eco.food_factory = Callable()
	eco.plants.clear()
