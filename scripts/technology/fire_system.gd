class_name FireSystem
extends RefCounted
## Alpha 1.10 (Roadmap Muss 1–9, Prompt 12 §3, §6–8 vorgezogen): Feuer als begrenzte Reaktion.
##
## Brennende Stücke: ein Stück aus brennbarem Stoff (combustion.combustible und Brennwert in der Materialdatei) brennt, sobald es
##   seine Zündtemperatur erreicht. Abbrand dm = burn_rate × Oberfläche × Luftfaktor × dt (Luftfaktor 1 offen, char_air unter einer
##   Erdabdeckung); freigesetzte Energie E = dm × Brennwert. Aufteilung: ein Teil hält das Stück auf Flammentemperatur, ein Teil
##   strahlt auf Stücke und Körper im Umkreis (Anteil nach Fläche ÷ 4πr²), der Rest geht in die Umgebung – gebucht im
##   ThermalSystem (fire_energy_j als Quelle). Masse: Asche (ash_frac) bleibt als Stück am Ort, der Rest geht als Gase ins
##   Atmosphärenreservoir (gebucht: verbrannt, Sauerstoff, Kohlendioxid, Wasser; Annahme Holz ≈ CH₁,₄O₀,₆). Unter Luftabschluss
##   verkohlt Holz (char_yield) statt zu verbrennen.
## Vegetationsfeuer: eine Rasterzelle des Ökosystems brennt (Streu, Blätter, Holz der Pflanzen); Ausbreitung zu Nachbarzellen nach
##   Trockenheit, Bodenfeuchte der Nachbarzelle und Wind, höchstens max_cells gleichzeitig; es verbrennt nur der trockene Teil des
##   Bewuchses (Plan B19); Regen löscht; verbrannte Trockenmasse ist Abfuhr (exported_dm, Anzeige burned_dm), ein Teil des
##   Stickstoffs entweicht, der Rest geht in den Boden. Brennbare Stücke in der Zelle fangen Feuer (Plan B20).
## Schwelbrand (Plan B18): Regen fällt schon vor dem ersten Blitz eines Gewitters. Getroffenes Holz kann trotzdem weiterglimmen und
##   Stunden bis Tage später aufflammen, wenn es trocken ist (Moris u. a. 2023, Earth Syst. Sci. Data 15, 1151–1163).
## Zünden: Blitz (ClimateModule), Reibung (fire_drill: Reibleistung erwärmt ein Glutnest bis zur Zündung), Schlagfeuer (Feuerstein
##   auf Pyrit: Funken), Berührung eines heißen oder brennenden Stücks.
## Nutzen: Wärme (wirksame Temperatur für Wesen), Licht (Wahrnehmung in der Nacht), Garen (Portionen im Umkreis), Glut tragen
##   (brennender Stab in der Hand), Holzkohle (abgedeckte Grube). Gefahr: Verbrennungen in der Flamme (Health), Brand von Pflanzen.
## Werte: data/config/fire.json (Spielwerte), Brennstoffdaten in den Materialdateien.

var ctx: LifeContext
var cfg: Dictionary = {}
var enabled: bool = false
var burning: Dictionary = {}        # Stück-ID -> {start_t, covered, ash_id}
var cells: Dictionary = {}          # Zellindex -> {start_t, left_dm, burned_dm, why}
var burnt: Dictionary = {}          # Zellindex -> Zeit, zu der sie ausbrannte (brennt reburn_h Stunden lang nicht noch einmal: nur Asche und Feuchtes übrig)
var smolders: Dictionary = {}       # Zellindex -> {start_t, until_t, plant, piece}: Glut im Holz nach einem Blitzschlag (Plan B18)
var embers: Dictionary = {}         # Glutnest-ID (Feuerbohrer) -> {pos, temp_k, mass_kg, actor, until_t}
var next_ember_id: int = 1
var hours_since_rain: float = 48.0
var book := {"burned_kg": 0.0, "ash_kg": 0.0, "gas_kg": 0.0, "o2_kg": 0.0, "co2_kg": 0.0, "h2o_kg": 0.0, "energy_j": 0.0,
	"to_objects_j": 0.0, "to_environment_j": 0.0, "charcoal_kg": 0.0, "veg_burned_dm": 0.0, "veg_n_lost": 0.0, "veg_n_to_soil": 0.0,
	"ignitions": 0, "lightning_fires": 0, "rain_out": 0, "smolders": 0, "hearths": 0}
var _acc: float = 0.0


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func active() -> bool:
	return not burning.is_empty() or not cells.is_empty() or not embers.is_empty() or not smolders.is_empty()


# ── Brennstoffe ─────────────────────────────────

static func fuel(mp: PhysicalObject) -> Dictionary:
	if mp == null or mp.material() == null:
		return {}
	var c: Dictionary = mp.material().raw.get("combustion", {})
	if not bool(c.get("combustible", {}).get("value", false)) or not c.has("heat_of_combustion_j_kg"):
		return {}
	return {"hoc": float(c["heat_of_combustion_j_kg"]["value"]), "ignition_k": float(c.get("ignition_k", {}).get("value", 573.0)),
		"ash": float(c.get("ash_frac", {}).get("value", 0.01)), "rate": float(c.get("burn_rate_kg_m2_s", {}).get("value", 0.005)),
		"char": float(c.get("char_yield", {}).get("value", 0.0))}


func is_burning(id: int) -> bool:
	return burning.has(id)


## Ein Stück anzünden (es muss brennbar sein; Temperatur wird auf die Zündtemperatur gehoben – die Energie dafür kommt aus der
## Zündquelle und ist dort gebucht). Rückgabe ok.
func ignite_piece(mp: MaterialPiece, why: String, actor: int = 0) -> bool:
	var f := fuel(mp)
	if f.is_empty() or burning.has(mp.id) or under_water(mp.position):
		return false
	if mp.temperature_k() < float(f["ignition_k"]):
		var e_need := mp.mass_kg * mp.material().enthalpy_from_temperature(float(f["ignition_k"]), 0.0) - mp.thermal_energy_j
		if e_need > 0.0:
			mp.thermal_energy_j += e_need
			ctx.thermal.fire_energy_j += e_need
	burning[mp.id] = {"start_t": ctx.now(), "covered": _covered(mp.position), "why": why}
	book["ignitions"] = int(book["ignitions"]) + 1
	enabled = true
	ctx.publish({"type": "fire_started", "actor": actor, "target": mp.id, "position": mp.position,
		"consequences": {"piece": mp.id, "material": mp.material_id, "why": why}, "visibility_m": float(cfg.get("fire_visibility_m", 25.0))}, "warning")
	return true


## Alpha 1.11 (D19): Kerze anzünden – nur der Docht fängt Feuer (keine Erwärmung des ganzen Wachses nötig; die kleine
## Zündenergie ist vernachlässigt). Brennt danach mit der Rate des Dochts (candle_kg_s).
func ignite_candle(wax: MaterialPiece, why: String, actor: int = 0) -> bool:
	if wax == null or burning.has(wax.id) or fuel(wax).is_empty() or under_water(wax.position):
		return false
	burning[wax.id] = {"start_t": ctx.now(), "covered": false, "why": why, "candle": true}
	book["ignitions"] = int(book["ignitions"]) + 1
	enabled = true
	ctx.publish({"type": "candle_lit", "actor": actor, "target": wax.id, "position": wax.position,
		"consequences": {"piece": wax.id, "why": why}, "visibility_m": float(cfg.get("candle_visibility_m", 8.0))})
	return true


## Rate eines brennenden Stücks [kg/s]: Kerze (Wachs mit Docht) mit der Rate des Dochts, sonst Abbrand über die Oberfläche.
func burn_rate_kg_s(mp: MaterialPiece, f: Dictionary, air: float) -> float:
	if mp.material_id == "beeswax" and WaxCraft.candle_wax(ctx, mp.id) == mp:
		return float(cfg.get("candle_kg_s", 2.0e-6))
	return float(f["rate"]) * mp.surface_area_m2() * air


## Unter Wasser brennt nichts (Plan B17): Stelle tiefer als der Wasserspiegel der Spalte.
func under_water(pos: Vector3) -> bool:
	if ctx.nav == null:
		return false
	var c := ctx.nav.world_to_col(pos)
	if not ctx.nav.in_bounds(c):
		return false
	var w := ctx.nav.water_depth(c)
	return w > 0.03 and pos.y < ctx.nav.ground_y(c) + w - 0.01


## Liegt über dem Stück eine feste Zelle (Erdabdeckung einer Grube)? Dann wenig Luft → Verkohlen.
func _covered(pos: Vector3) -> bool:
	if ctx.terrain == null or not ctx.terrain.is_ready():
		return false
	var c := ctx.terrain.world_to_cell(pos)
	for dy in range(1, int(cfg.get("cover_cells", 2)) + 1):
		if ctx.terrain.type_at(c + Vector3i(0, dy, 0)) != 0:
			return true
	return false


# ── Takt ─────────────────────────────────────────

func tick(dt: float) -> void:
	if ctx.climate != null and ctx.climate.enabled:
		var rain := float(ctx.climate.weather.rain_mm_h)
		var hour_s := float(ctx.day_night.day_length_s) / 24.0
		if rain > float(cfg.get("rain_resets_mm_h", 0.2)):
			hours_since_rain = 0.0
		else:
			hours_since_rain += dt / hour_s
	if not active():
		if ctx.nav != null and not ctx.nav.hot.is_empty():
			ctx.nav.hot = {}
		return
	_acc += dt
	var step := float(cfg.get("step_s", 0.25))
	if _acc < step:
		return
	var sdt := _acc
	_acc = 0.0
	var raining: bool = ctx.climate != null and ctx.climate.enabled and float(ctx.climate.weather.rain_mm_h) >= float(cfg.get("rain_extinguish_mm_h", 1.0))
	_step_smolders(raining)
	_step_pieces(sdt, raining)
	_step_cells(sdt, raining)
	_step_embers(sdt)
	_cook(sdt)
	_burns(sdt)
	_mark_hot()


## Spalten in Flammen für die Wegsuche: brennende Zellen und Stücke, an denen man sich verbrennt.
func _mark_hot() -> void:
	if ctx.nav == null:
		return
	var h := {}
	var extra := float(cfg.get("path_cost", 8.0))
	var nav := ctx.nav
	if ctx.ecology != null:
		var per := maxi(1, roundi(ctx.ecology.grid_m / nav.cell))
		for c in cells:
			var x0: int = int(c) % ctx.ecology.gw * per
			var z0: int = int(c) / ctx.ecology.gw * per
			for dz in per:
				for dx in per:
					if x0 + dx < nav.w and z0 + dz < nav.d:
						h[x0 + dx + nav.w * (z0 + dz)] = extra
	for id in burning:
		var mp: MaterialPiece = ctx.material_pieces.get(id, null)
		if mp != null and mp.carrier_id == 0 and scorches(mp):
			var col := nav.world_to_col(mp.position)
			if nav.in_bounds(col):
				h[col.x + nav.w * col.y] = extra
	nav.hot = h


## Leistung eines brennenden Stücks groß genug, dass man sich daran verbrennt (burn_min_w)?
func scorches(mp: MaterialPiece) -> bool:
	var f := fuel(mp)
	var air := float(cfg.get("char_air", 0.08)) if bool(burning.get(mp.id, {}).get("covered", false)) else 1.0
	return not f.is_empty() and burn_rate_kg_s(mp, f, air) * float(f.get("hoc", 0.0)) > float(cfg.get("burn_min_w", 500.0))


func _step_pieces(dt: float, raining: bool) -> void:
	var ids := burning.keys()
	ids.sort()
	var flame_k := float(cfg.get("flame_k", 1000.0))
	var r_heat := float(cfg.get("heat_radius_m", 1.5))
	for id in ids:
		var mp: MaterialPiece = ctx.material_pieces.get(id, null)
		if mp == null:
			burning.erase(id)
			continue
		var f := fuel(mp)
		var st: Dictionary = burning[id]
		var covered := _covered(mp.position)
		st["covered"] = covered
		var carried := mp.carrier_id != 0 or mp.assembly_id != 0
		if under_water(mp.position):
			burning.erase(id)
			ctx.log_event("fire_out", [id], {"why": "ins Wasser gefallen"})
			continue
		# Alpha 1.12: unter dem fertigen Dach eines Unterstands erreicht der Regen das Feuer nicht (BuildingSystem.covered)
		if raining and not covered and not bool(st.get("sheltered", false)) and not (not ctx.structures.is_empty() and BuildingSystem.covered(ctx, mp.position)):
			burning.erase(id)
			book["rain_out"] = int(book["rain_out"]) + 1
			ctx.log_event("fire_out", [id], {"why": "Regen"})
			continue
		var air := float(cfg.get("char_air", 0.08)) if covered else 1.0
		if ctx.kilns != null and not covered:
			air *= ctx.kilns.air_factor(mp.position)   # Alpha 1.13: Luftzufuhr in einer Brennstelle (Blasrohr, Blasebalg)
		var dm := minf(burn_rate_kg_s(mp, f, air) * dt, mp.mass_kg)
		if dm <= 0.0:
			continue
		var de := mp.thermal_energy_j * dm / mp.mass_kg
		if covered and float(f["char"]) > 0.0:
			_char(mp, dm, de, f)
		else:
			_burn(mp, dm, de, f, r_heat, flame_k)
		if mp.mass_kg <= float(cfg.get("min_kg", 0.002)):
			_finish(mp, "abgebrannt")


## Verbrennung von dm kg: Energie verteilen, Asche ansammeln, Gase buchen.
func _burn(mp: MaterialPiece, dm: float, de: float, f: Dictionary, r_heat: float, flame_k: float) -> void:
	var e := dm * float(f["hoc"])
	ctx.thermal.fire_energy_j += e
	book["energy_j"] += e
	book["burned_kg"] += dm
	var ash := dm * float(f["ash"]) if mp.carrier_id == 0 else 0.0          # unterwegs verweht die Asche (zählt zu den Gasen), sonst lägen überall Häufchen
	var gas := dm - ash
	book["ash_kg"] += ash
	book["gas_kg"] += gas
	book["o2_kg"] += dm * float(cfg.get("o2_per_kg", 1.4))
	book["co2_kg"] += dm * float(cfg.get("co2_per_kg", 1.8))
	book["h2o_kg"] += dm * float(cfg.get("h2o_per_kg", 0.6))
	# Masse und mitgeführte Wärme des verbrannten Anteils verlassen das Stück (Gase → Umgebung)
	mp.mass_kg -= dm
	mp.thermal_energy_j -= de
	ctx.thermal.environment_energy_j += de * (gas / dm)
	if ash > 0.0:
		_ash_at(mp.position, ash, de * (ash / dm))
	# 1) das Stück selbst bis Flammentemperatur
	var e_left := e
	var cap := mp.mass_kg * mp.material().enthalpy_from_temperature(flame_k, 0.0) - mp.thermal_energy_j
	var to_self := clampf(cap, 0.0, e_left * float(cfg.get("self_frac", 0.3)))
	mp.thermal_energy_j += to_self
	e_left -= to_self
	# 2) Strahlung auf Stücke im Umkreis (Fläche ÷ 4πr², höchstens rad_frac der Energie)
	var rad := e * float(cfg.get("rad_frac", 0.3))
	var given := 0.0
	for oid in ctx.material_pieces:
		if oid == mp.id:
			continue
		var o: MaterialPiece = ctx.material_pieces[oid]
		var r := maxf(0.05, o.position.distance_to(mp.position))
		if r > r_heat:
			continue
		if ctx.kilns != null and ctx.kilns.blocks_radiation(mp.position, o.position):
			continue   # Alpha 1.13: die Ofenwand hält die Strahlung in der Kammer
		var share := minf(0.25, o.surface_area_m2() / (4.0 * PI * r * r))
		var q := minf(rad * share, rad - given)
		if q <= 0.0:
			break
		var room := o.mass_kg * o.material().enthalpy_from_temperature(minf(flame_k, o.material().valid_max_k), 0.0) - o.thermal_energy_j
		q = clampf(q, 0.0, maxf(0.0, room))
		o.thermal_energy_j += q
		given += q
		var of := fuel(o)
		# Fremdzündung an der Flamme: entzündet bei der Zündtemperatur – oder, wenn die Stoffdaten nur bis valid_max_k gelten
		# (Holz: Zersetzung ab 500 K), dort: die Zersetzungsgase brennen an der benachbarten Flamme (Annahme, Plan 1.10 B2)
		if not of.is_empty() and o.material_id == "charcoal" and SmeltSystem.in_crucible(ctx, o):
			continue   # Alpha 1.15: Holzkohle im Tiegel bekommt keine Luft – sie glüht und reduziert, sie brennt nicht
		if not of.is_empty() and not burning.has(o.id) and o.temperature_k() >= minf(float(of["ignition_k"]), o.material().valid_max_k) - 0.5:
			ignite_piece(o, "Hitze des Feuers #%d" % mp.id)
	e_left -= given
	book["to_objects_j"] += to_self + given
	ctx.thermal.environment_energy_j += e_left
	book["to_environment_j"] += e_left


## Verkohlen unter Luftabschluss: dm kg Holz → char_yield × dm Holzkohle (ein Stück je Grube), Rest als Gase.
func _char(mp: MaterialPiece, dm: float, de: float, f: Dictionary) -> void:
	var ck := dm * float(f["char"])
	var gas := dm - ck
	mp.mass_kg -= dm
	mp.thermal_energy_j -= de
	book["gas_kg"] += gas
	book["charcoal_kg"] += ck
	# Pyrolyse braucht wenig Energie; vereinfacht: die mitgeführte Wärme bleibt in der Kohle bzw. geht mit den Gasen
	var st: Dictionary = burning[mp.id]
	var cid := int(st.get("char_id", 0))
	var ch: MaterialPiece = ctx.material_pieces.get(cid, null)
	if ch == null:
		var m := ctx.sim.materials.get_material("charcoal")
		ch = MaterialPiece.new()
		ch.bind_material(m)
		ch.material_id = "charcoal"
		ch.shape = "lump"
		ch.mass_kg = 0.0
		ch.thermal_energy_j = 0.0
		ch.dims_m = Vector3(0.01, 0.01, 0.01)
		ch.position = mp.position + Vector3(0.05, 0, 0)
		ch.label = "Holzkohle"
		ch.origin = "verkohlt:#%d" % mp.id
		ch.created_t = ctx.now()
		ch.mass_kg = ck
		ch.thermal_energy_j = de * (ck / dm)
		ch.rescale_to_mass()
		cid = ConstructionSystem.add_piece(ctx, ch)
		st["char_id"] = cid
	else:
		ch.mass_kg += ck
		ch.thermal_energy_j += de * (ck / dm)
		ch.rescale_to_mass()
	ctx.thermal.environment_energy_j += de * (gas / dm)


func _ash_at(pos: Vector3, kg: float, e: float) -> void:
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if p.material_id == "ash" and p.carrier_id == 0 and p.position.distance_to(pos) < 0.4:
			p.mass_kg += kg
			p.thermal_energy_j += e
			p.rescale_to_mass()
			return
	var m := ctx.sim.materials.get_material("ash")
	var a := MaterialPiece.new()
	a.bind_material(m)
	a.material_id = "ash"
	a.shape = "lump"
	a.mass_kg = kg
	a.thermal_energy_j = e
	a.dims_m = Vector3.ONE * pow(kg / m.density, 1.0 / 3.0)
	a.position = Vector3(pos.x, pos.y, pos.z)
	if ctx.nav != null:
		var col := ctx.nav.world_to_col(pos)
		if ctx.nav.in_bounds(col):
			a.position.y = ctx.nav.stand_y(col, pos.y)
	a.label = "Asche"
	a.origin = "feuer"
	a.created_t = ctx.now()
	ConstructionSystem.add_piece(ctx, a)


func _finish(mp: MaterialPiece, why: String) -> void:
	burning.erase(mp.id)
	ctx.log_event("fire_out", [mp.id], {"why": why})
	if mp.mass_kg <= 0.0:
		ctx.thermal.environment_energy_j += maxf(0.0, mp.thermal_energy_j)
		mp.thermal_energy_j = 0.0
	# Reste unter der Mindestmenge: verbrennen restlos (gebucht wie oben)
	if mp.mass_kg > 0.0:
		var f := fuel(mp)
		if not f.is_empty():
			_burn(mp, mp.mass_kg, mp.thermal_energy_j, f, 0.0, float(cfg.get("flame_k", 1000.0)))
	ctx.thermal.environment_energy_j += maxf(0.0, mp.thermal_energy_j)
	mp.thermal_energy_j = 0.0
	ConstructionSystem.lose_piece(ctx, mp, "verbrannt")


# ── Vegetationsfeuer ─────────────────────────────

## Trockenheit 0..1: Stunden seit dem letzten Regen und Jahreszeit (Schnee: 0).
func dryness() -> float:
	if ctx.climate == null or not ctx.climate.enabled:
		return 0.0
	if bool(ctx.climate.weather.snowing):
		return 0.0
	var season: int = ctx.day_night.calendar.season_index(ctx.now())
	var sf := float((cfg.get("season_dryness", [0.5, 1.0, 0.9, 0.2]) as Array)[season])
	return clampf(hours_since_rain / float(cfg.get("dry_after_h", 24.0)), 0.0, 1.0) * sf


func cell_fuel_dm(c: int) -> float:
	var eco: EcologySystem = ctx.ecology
	if eco == null:
		return 0.0
	var s := float(eco.litter[c])
	for pid in eco._cell_ids.get(c, []):
		var pl: Plant = eco.plants.get(pid, null)
		if pl != null and pl.alive():
			s += pl.leaf + pl.wood
	return s


func ignite_cell(pos: Vector3, why: String) -> bool:
	var eco: EcologySystem = ctx.ecology
	if eco == null or not eco.enabled():
		return false
	if eco._idx_dirty:
		eco._rebuild_index()
	var c := eco.cell_of(pos)
	if cells.has(c) or cells.size() >= int(cfg.get("max_cells", 60)) or under_water(cell_center(c)):
		return false
	if burnt.has(c):
		if ctx.now() - float(burnt[c]) < float(cfg.get("reburn_h", 240.0)) * float(ctx.day_night.day_length_s) / 24.0:
			return false
		burnt.erase(c)
	var fuel_dm := cell_fuel_dm(c)
	if fuel_dm < float(cfg.get("cell_min_fuel_kg", 0.05)) or dryness() < float(cfg.get("min_dryness", 0.5)):
		return false
	cells[c] = {"start_t": ctx.now(), "burned_dm": 0.0, "left_dm": burnable_dm(c), "start_dm": dry_matter(c), "why": why}
	enabled = true
	book["ignitions"] = int(book["ignitions"]) + 1
	ctx.publish({"type": "fire_started", "actor": 0, "target": 0, "position": pos,
		"consequences": {"cell": c, "fuel_dm": snappedf(fuel_dm, 0.001), "why": why}, "visibility_m": float(cfg.get("fire_visibility_m", 25.0))}, "warning")
	return true


## Wie gut Feuer in dieser Zelle läuft, 0…1 (Plan B19): Streu auf feuchtem Boden zieht Wasser. Voll bis moist_dry des Bodenspeichers,
## ab moist_out springt nichts mehr über. Ohne Klima 1.
func cell_dry(c: int) -> float:
	if ctx.climate == null or not ctx.climate.enabled or ctx.nav == null:
		return 1.0
	var col := ctx.nav.world_to_col(cell_center(c))
	var m: float = ctx.climate.hydro.soil_fraction_at(col.x, col.y)
	if m < 0.0:
		return 1.0
	var out := float(cfg.get("moist_out", 0.5))
	return clampf((out - m) / maxf(0.01, out - float(cfg.get("moist_dry", 0.1))), 0.0, 1.0)


## Brennbare Trockenmasse der Zelle [kg]: Streu, Blätter und wood_burn_frac des Holzes.
func dry_matter(c: int) -> float:
	var eco: EcologySystem = ctx.ecology
	var s := float(eco.litter[c])
	for pid in eco._cell_ids.get(c, []):
		var pl: Plant = eco.plants.get(pid, null)
		if pl != null and pl.alive():
			s += pl.leaf + float(cfg.get("wood_burn_frac", 0.25)) * pl.wood
	return s


## Davon verbrennt ein Feuer burn_frac[0] (feuchter Boden) bis burn_frac[1] (dürr).
func burnable_dm(c: int) -> float:
	var bf: Array = cfg.get("burn_frac", [0.3, 0.9])
	return lerpf(float(bf[0]), float(bf[1]), cell_dry(c)) * dry_matter(c)


func cell_center(c: int) -> Vector3:
	var eco: EcologySystem = ctx.ecology
	var gx: int = int(c) % eco.gw
	var gz: int = int(c) / eco.gw
	var x := (float(gx) + 0.5) * eco.grid_m
	var z := (float(gz) + 0.5) * eco.grid_m
	var y := 0.0
	if ctx.nav != null:
		var col := ctx.nav.world_to_col(Vector3(x, 0, z))
		if ctx.nav.in_bounds(col):
			y = ctx.nav.ground_y(col)
	return Vector3(x, y, z)


## Abstand einer Stelle zum Rand einer Zelle [m], 0 = darin.
func cell_gap(c: int, pos: Vector3) -> float:
	var eco: EcologySystem = ctx.ecology
	var cx := (float(c % eco.gw) + 0.5) * eco.grid_m
	var cz := (float(c / eco.gw) + 0.5) * eco.grid_m
	var h := eco.grid_m * 0.5
	return Vector2(maxf(0.0, absf(pos.x - cx) - h), maxf(0.0, absf(pos.z - cz) - h)).length()


func _step_cells(dt: float, raining: bool) -> void:
	if cells.is_empty():
		return
	var eco: EcologySystem = ctx.ecology
	if raining:
		for c in cells.keys():
			cells.erase(c)
			book["rain_out"] = int(book["rain_out"]) + 1
		ctx.log_event("fire_out", [], {"why": "Regen löscht das Vegetationsfeuer"})
		return
	if eco._idx_dirty:
		eco._rebuild_index()
	var rate := float(cfg.get("cell_burn_kg_s", 0.02)) * (0.5 + dryness())
	var n_lost := float(cfg.get("veg_n_volatile", 0.5))
	var wf := float(cfg.get("wood_burn_frac", 0.25))
	_ignite_in_cells()
	var keys := cells.keys()
	keys.sort()
	var rng := ctx.rng_streams.stream("fire")
	for c in keys:
		# Streu, Blätter und ein Teil des Holzes brennen nebeneinander, jede Art nach ihrem Anteil am Brennbaren
		var here: Array = []
		var total := float(eco.litter[c])
		for pid in eco._cell_ids.get(c, []):
			var pl: Plant = eco.plants.get(pid, null)
			if pl != null and pl.alive() and pl.leaf + pl.wood > 1e-9:
				here.append(pl)
				total += pl.leaf + wf * pl.wood
		var took := minf(minf(rate * dt, float(cells[c]["left_dm"])), total)
		if took > 0.0:
			var k := took / total
			var lit := float(eco.litter[c]) * k
			if lit > 0.0:
				var ln := float(eco.litter_n[c]) * k
				eco.litter[c] -= lit
				eco.litter_n[c] -= ln
				_book_veg(lit, ln, n_lost, c)
			for pl2 in here:
				var p2: Plant = pl2
				var above := p2.leaf + p2.wood
				var gone := 0.0
				for part in ["leaf", "wood"]:
					var dk := float(p2.get(part)) * k * (1.0 if part == "leaf" else wf)
					if dk <= 0.0:
						continue
					var nn := minf(p2.n, dk * float(eco.species(p2.species).get("n_frac", {}).get(part, 0.0)))
					p2.set(part, float(p2.get(part)) - dk)
					p2.n -= nn
					_book_veg(dk, nn, n_lost, c)
					gone += dk
				# verbrannter Anteil am Anfangsbestand (gone ÷ above gilt für den heutigen); Wurzel und Reserve bleiben: die meisten treiben wieder aus
				p2.damage = clampf(p2.damage + float(cfg.get("veg_damage", 0.6)) * gone / above * total / maxf(total, float(cells[c]["start_dm"])), 0.0, 1.0)
			cells[c]["burned_dm"] = float(cells[c]["burned_dm"]) + took
			cells[c]["left_dm"] = float(cells[c]["left_dm"]) - took
		if took < rate * dt * 0.05 or float(cells[c]["left_dm"]) <= 1e-6:
			cells.erase(c)
			burnt[c] = snappedf(ctx.now(), 0.1)
			ctx.log_event("fire_out", [], {"why": "abgebrannt", "cell": c})
			continue
		# Ausbreitung: Nachbarzellen, wahrscheinlicher mit dem Wind und bei Trockenheit; feuchter Boden bremst (Plan B19)
		var p := float(cfg.get("spread_per_s", 0.03)) * dryness() * dt
		var wto: Vector2 = ctx.climate.weather.blows_to() if ctx.climate != null and ctx.climate.enabled else Vector2(1, 0)          # Alpha 1.17: eine Umrechnung für alle
		var wv := float(ctx.climate.weather.wind_m_s) if ctx.climate != null and ctx.climate.enabled else 0.0
		var gx: int = int(c) % eco.gw
		var gz: int = int(c) / eco.gw
		for off in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = gx + off.x
			var nz: int = gz + off.y
			if nx < 0 or nz < 0 or nx >= eco.gw or nz >= eco.gh:
				continue
			var align := Vector2(off).normalized().dot(wto)
			var pp := p * (1.0 + float(cfg.get("wind_spread", 0.15)) * wv * maxf(0.0, align)) * cell_dry(nx + nz * eco.gw)
			if rng.randf() < pp:
				ignite_cell(cell_center(nx + nz * eco.gw), "Ausbreitung von Zelle %d" % c)


## Brennbare Stücke am Boden einer brennenden Zelle fangen Feuer (Plan B20), sobald die Flammen lange genug auf sie wirken.
func _ignite_in_cells() -> void:
	for id in ctx.material_pieces.keys():
		var mp: MaterialPiece = ctx.material_pieces.get(id, null)
		if mp == null or burning.has(id) or mp.carrier_id != 0:
			continue
		var c: int = ctx.ecology.cell_of(mp.position)
		if cells.has(c) and ctx.now() - float(cells[c]["start_t"]) >= ignition_time_s(mp):
			ignite_piece(mp, "Vegetationsfeuer")


## Zeit bis zur Fremdzündung in den Flammen [s]: dicke Stücke t = π/4 · k·ρ·c · (ΔT/q″)² (nur die Oberfläche wird heiß), dünne t = ρ·c·d/2 · ΔT/q″;
## es gilt die kürzere. q″ = cell_flux_w_m2 (Annahme für ein niedriges Streufeuer). Unbrennbares: unendlich.
func ignition_time_s(mp: MaterialPiece) -> float:
	var f := fuel(mp)
	if f.is_empty():
		return INF
	var m := mp.material()
	var dt := maxf(0.0, float(f["ignition_k"]) - mp.temperature_k())
	var q := maxf(1.0, float(cfg.get("cell_flux_w_m2", 30000.0)))
	var thick := PI * 0.25 * m.conductivity * m.density * m.cp_solid * (dt / q) * (dt / q)
	var thin := m.density * m.cp_solid * 0.5 * minf(mp.dims_m.y, mp.dims_m.z) * dt / q
	return minf(thick, thin)


func _book_veg(dm: float, n: float, n_lost_frac: float, c: int) -> void:
	var eco: EcologySystem = ctx.ecology
	eco.book["exported_dm"] += dm
	eco.book["burned_dm"] = float(eco.book.get("burned_dm", 0.0)) + dm
	var lost := n * n_lost_frac
	eco.book["n_exported"] += lost
	eco.soil_n[c] += n - lost
	book["veg_burned_dm"] += dm
	book["veg_n_lost"] += lost
	book["veg_n_to_soil"] += n - lost
	var e := dm * float(cfg.get("veg_hoc_j_kg", 1.6e7))
	ctx.thermal.fire_energy_j += e
	ctx.thermal.environment_energy_j += e
	book["energy_j"] += e
	book["to_environment_j"] += e


# ── Zünden ───────────────────────────────────────

## Ein Blitz schlägt ein. Ist es trocken, brennt es sofort. Meist hat es aber schon geregnet: dann kann nur getroffenes Holz weiterglimmen (Plan B18).
func on_lightning(pos: Vector3) -> Dictionary:
	if ctx.ecology == null or not ctx.ecology.enabled():
		return {"ok": false, "message": "kein Ökosystem"}
	var d := dryness()
	var hit := {}
	for id in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[id]
		if mp.position.distance_to(pos) < 1.0 and not fuel(mp).is_empty() and d >= float(cfg.get("min_dryness", 0.5)):
			ignite_piece(mp, "Blitz")
			hit = {"piece": id}
	if ignite_cell(pos, "Blitz"):
		book["lightning_fires"] = int(book["lightning_fires"]) + 1
		return {"ok": true, "message": "Blitz zündet trockene Vegetation (Trockenheit %.2f)" % d, "dryness": d}.merged(hit)
	var c := _smolder_at(pos)
	return {"ok": not hit.is_empty(), "message": "Blitz zündet nicht (Trockenheit %.2f, Brennstoff %.3f kg)%s" % [d, cell_fuel_dm(ctx.ecology.cell_of(pos)), ", im Holz glimmt es weiter" if c >= 0 else ""],
		"dryness": d, "smolder": c}.merged(hit)


## Getroffenes Holz: der nächste Strauch mit genug Holz oder ein toter Ast am Boden im Umkreis strike_radius_m (der Blitz sucht sich, was in der Nähe
## aufragt oder trocken daliegt). Der Lebensbaum leitet den Blitz ab, ohne zu glimmen (Annahme).
func _struck_wood(pos: Vector3) -> Dictionary:
	var r := float(cfg.get("strike_radius_m", 6.0))
	var best := {}
	for pl in NatureFinds.woody_plants(ctx, pos, r, 1):
		best = {"plant": int(pl.id), "piece": 0, "pos": pl.position, "d": ctx.distance_xz(pos, pl.position)}
	for id in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[id]
		if mp.shape != "rod" or mp.mass_kg < 0.1 or not mp.is_free() or fuel(mp).is_empty() or burning.has(id) or under_water(mp.position):
			continue
		var d := ctx.distance_xz(pos, mp.position)
		if d <= r and (best.is_empty() or d < float(best["d"])):
			best = {"plant": 0, "piece": int(id), "pos": mp.position, "d": d}
	return best


func _smolder_at(pos: Vector3) -> int:
	var w := _struck_wood(pos)
	if w.is_empty():
		return -1
	var c: int = ctx.ecology.cell_of(w["pos"])
	if smolders.has(c) or cells.has(c) or under_water(cell_center(c)):
		return -1
	var rng := ctx.rng_streams.stream("fire")
	if rng.randf() >= float(cfg.get("smolder_p", 0.25)):
		return -1
	var h: Array = cfg.get("smolder_h", [12.0, 72.0])
	smolders[c] = {"start_t": ctx.now(), "until_t": ctx.now() + rng.randf_range(float(h[0]), float(h[1])) * float(ctx.day_night.day_length_s) / 24.0,
		"plant": int(w["plant"]), "piece": int(w["piece"])}
	enabled = true
	book["smolders"] = int(book["smolders"]) + 1
	ctx.publish({"type": "wood_smolders", "actor": 0, "target": int(w["piece"]), "position": cell_center(c),
		"consequences": {"cell": c, "plant": int(w["plant"]), "piece": int(w["piece"])}, "visibility_m": float(cfg.get("fire_visibility_m", 25.0))}, "info")
	return c


## Glut im Holz: flammt auf, sobald es nicht mehr regnet und trocken genug ist, sonst verglimmt sie.
func _step_smolders(raining: bool) -> void:
	if smolders.is_empty():
		return
	var ks := smolders.keys()
	ks.sort()
	for c in ks:
		var s: Dictionary = smolders[c]
		if ctx.now() >= float(s["until_t"]):
			smolders.erase(c)
			ctx.log_event("fire_out", [], {"why": "Glut nach Blitzschlag verglommen", "cell": c})
		elif not raining and dryness() >= float(cfg.get("min_dryness", 0.5)):
			smolders.erase(c)
			if ignite_cell(cell_center(int(c)), "Glut nach Blitzschlag"):
				book["lightning_fires"] = int(book["lightning_fires"]) + 1
			_burning_branches(int(s["plant"]), int(s["piece"]), cell_center(int(c)))


## Vom getroffenen Strauch fallen brennende Äste (Holz und Stickstoff werden ihm abgebucht wie beim Brechen); ein toter Ast brennt selbst.
func _burning_branches(plant_id: int, piece_id: int, pos: Vector3) -> void:
	var mp: MaterialPiece = ctx.material_pieces.get(piece_id, null)
	if mp != null and mp.carrier_id == 0:
		ignite_piece(mp, "Glut nach Blitzschlag")
	var pl: Plant = ctx.ecology.plants.get(plant_id, null)
	if pl == null or not pl.alive():
		return
	for i in int(cfg.get("lightning_branches", 2)):
		var r := NatureFinds.fallen_branch(ctx, pl, pl.position + Vector3(0.35 if i % 2 == 0 else -0.35, 0, 0.25), float(cfg.get("lightning_branch_frac", 0.4)))
		if r.get("ok", false):
			ignite_piece(ctx.material_pieces[int(r["piece_id"])], "Glut nach Blitzschlag")


## Feuerbohrer: Reibleistung P = μ · F · v erwärmt ein Glutnest (Bohrmehl) auf dem Brett; Verlust ∝ Übertemperatur.
## Ein Schritt über dt; Rückgabe {temp_k, ember (true, wenn Glut entsteht)}. Arbeit = P · dt aus dem Stoffwechsel (Handlung).
func drill_step(nest: Dictionary, power_w: float, dt: float) -> Dictionary:
	var c := cfg.get("drill", {}) as Dictionary
	var m := float(c.get("dust_kg", 0.0005))
	var cp := float(c.get("dust_cp", 1700.0))
	var g := float(c.get("loss_w_k", 0.02))
	var air := float(nest.get("air_k", 288.15))
	var t := float(nest.get("temp_k", air))
	var eta := float(c.get("heat_frac", 0.5))
	var dT := (power_w * eta - g * (t - air)) / (m * cp) * dt
	t += dT
	nest["temp_k"] = t
	nest["work_j"] = float(nest.get("work_j", 0.0)) + power_w * dt
	var ign := float(c.get("ember_k", 673.0))
	return {"temp_k": t, "ember": t >= ign}


## Reibleistung des Wesens; mit einem Bogen in der Hand (BowSystem) als Bogenbohrer schneller.
func friction_power(cr: Creature, bow: bool = false) -> float:
	var c := cfg.get("drill", {}) as Dictionary
	var f := float(c.get("press_n_per_kg", 3.0)) * cr.mass_kg * minf(1.0, float(cr.caps.get("grasp", 0.0)))
	var v := float(cfg.get("bow_drill_speed_m_s", 1.5)) if bow else float(c.get("surface_speed_m_s", 0.4))
	return float(c.get("mu", 0.4)) * f * v


## Glut ins Zunderbündel: das Zunderstück entzündet sich (Energie der Glut, gebucht in der Zündung).
func ember_to_tinder(tinder: MaterialPiece, actor: int) -> bool:
	return ignite_piece(tinder, "Glut aus dem Feuerbohrer", actor)


## Schlagfeuer: Feuerstein auf Pyrit, Funken treffen den Zunder mit spark_p je Schlag (trockener Zunder, Pflanzenfaser).
func strike_spark(flint: MaterialPiece, pyrite: MaterialPiece, tinder: MaterialPiece, rng: RandomNumberGenerator, actor: int) -> Dictionary:
	if flint == null or pyrite == null or tinder == null:
		return {"ok": false, "message": "Feuerstein, Pyrit und Zunder nötig"}
	var hard := flint.material_id == "flint" and pyrite.material_id == "pyrite"
	if not hard:
		return {"ok": true, "spark": false, "lit": false, "message": "keine Funken (nur Feuerstein auf Pyrit sprüht Funken)"}
	if tinder.material_id != "plant_fiber":
		return {"ok": true, "spark": true, "lit": false, "message": "Funken, aber kein feiner Zunder"}
	var p := float(cfg.get("spark_p", 0.12)) * (0.5 + 0.5 * dryness()) if ctx.climate != null and ctx.climate.enabled else float(cfg.get("spark_p", 0.12))
	if rng.randf() < p:
		ignite_piece(tinder, "Funke (Schlagfeuer)", actor)
		return {"ok": true, "spark": true, "lit": true, "message": "Funke entzündet den Zunder"}
	return {"ok": true, "spark": true, "lit": false, "message": "Funken, Zunder fängt nicht"}


func _step_embers(_dt: float) -> void:
	pass


# ── Wärme, Licht, Garen, Verbrennungen ───────────

## Leistung [W] der Feuer im Umkreis r um pos und Abstand des nächsten Feuers.
func power_near(pos: Vector3, r: float) -> Dictionary:
	var p := 0.0
	var dmin := INF
	for id in burning:
		var mp: MaterialPiece = ctx.material_pieces.get(id, null)
		if mp == null:
			continue
		var d := mp.position.distance_to(pos)
		if d <= r:
			var f := fuel(mp)
			p += burn_rate_kg_s(mp, f, float(cfg.get("char_air", 0.08)) if bool(burning[id].get("covered", false)) else (ctx.kilns.air_factor(mp.position) if ctx.kilns != null else 1.0)) * float(f.get("hoc", 0.0))
			dmin = minf(dmin, d)
	if not cells.is_empty() and ctx.ecology != null:
		for c in cells:
			var d2 := cell_gap(int(c), pos)
			if d2 <= r:
				p += float(cfg.get("cell_burn_kg_s", 0.02)) * float(cfg.get("veg_hoc_j_kg", 1.6e7))
				dmin = minf(dmin, d2)
	return {"power_w": p, "dist_m": dmin}


## Erwärmung am Ort durch Feuer [K] (Strahlung): ΔT = rad_frac · P ÷ (4π r²) ÷ h_body, gekappt.
func warmth_k(pos: Vector3) -> float:
	if burning.is_empty() and cells.is_empty():
		return 0.0
	var pn := power_near(pos, float(cfg.get("warmth_radius_m", 4.0)))
	if float(pn["power_w"]) <= 0.0:
		return 0.0
	var r := maxf(0.5, float(pn["dist_m"]))
	return minf(float(cfg.get("warmth_max_k", 25.0)), float(cfg.get("rad_frac", 0.3)) * float(pn["power_w"]) / (4.0 * PI * r * r) / float(cfg.get("body_h_w_m2k", 10.0)))


## Licht am Ort (0..1) für die Wahrnehmung in der Nacht.
func light_at(pos: Vector3) -> float:
	if burning.is_empty() and cells.is_empty():
		return 0.0
	var pn := power_near(pos, float(cfg.get("light_radius_m", 10.0)))
	if float(pn["power_w"]) <= 0.0:
		return 0.0
	return clampf(1.0 - float(pn["dist_m"]) / float(cfg.get("light_radius_m", 10.0)), 0.0, 1.0)


func _cook(dt: float) -> void:
	if burning.is_empty() and cells.is_empty():
		return
	var r := float(cfg.get("cook_radius_m", 0.6))
	var rate := float(cfg.get("cook_per_s", 0.004))
	# Alpha 1.13: Kochgefäß – gebranntes Tongefäß mit Wasser am Feuer; Portionen daneben (≤ pot_reach_m) garen im Wasser
	# schneller und ohne Röstverlust, das Wasser verdampft (Gefäßwasser, Landwirtschaftsbuch „verarbeitet“)
	var pots: Array = []
	if ctx.farm != null and not ctx.farm.water_in.is_empty():
		for vid in SaveManager.sorted_keys(ctx.farm.water_in):
			var v: MaterialPiece = ctx.material_pieces.get(int(vid), null)
			# Salzwasser und Auszüge kochen bis zur Trockne ein (Salzsieden, Pottasche); sonst bleibt ein Rest
			var w_min := 0.0 if ctx.farm.salt_in.has(vid) or (ctx.kilns != null and ctx.kilns.extract.vessels.has(int(vid))) else 0.05
			if v == null or v.carrier_id != 0 or not ClaySystem.holds_water(v) or float(ctx.farm.water_in[vid]) <= w_min:
				continue
			var pv := power_near(v.position, r)
			if float(pv["power_w"]) < float(cfg.get("cook_min_w", 200.0)):
				continue
			var boil := minf(float(ctx.farm.water_in[vid]), float(cfg.get("pot_boil_l_s", 0.0005)) * dt * minf(2.0, float(pv["power_w"]) / 1000.0))
			ctx.farm.water_in[vid] = float(ctx.farm.water_in[vid]) - boil
			ctx.farm.book["water_used_l"] = float(ctx.farm.book.get("water_used_l", 0.0)) + boil
			pots.append(v)
			if ctx.farm.salt_in.has(vid):
				# Alpha 1.13 (D19): Salzsieden – das nächste Wesen am Gefäß (höchstens 3 m) siedet (Chronik)
				var by := 0
				var bdd := 3.0
				for cid3 in SaveManager.sorted_keys(ctx.creatures):
					var c3: Creature = ctx.creatures[cid3]
					if c3.alive and c3.position.distance_to(v.position) < bdd:
						bdd = c3.position.distance_to(v.position)
						by = int(cid3)
				ctx.farm.concentrate(int(vid), by)
	for iid in ctx.items:
		var it: FoodItem = ctx.items[iid]
		if it.carrier_id != 0 or float(it.cooked) >= 1.0:
			continue
		var pn := power_near(it.position, r)
		if float(pn["power_w"]) < float(cfg.get("cook_min_w", 200.0)):
			continue
		var before := float(it.cooked)
		var in_pot := false
		for pv2 in pots:
			if (pv2 as MaterialPiece).position.distance_to(it.position) <= float(cfg.get("pot_reach_m", 0.3)):
				in_pot = true
		it.cooked = minf(1.0, before + rate * dt * minf(2.0, float(pn["power_w"]) / 1000.0) * (float(cfg.get("pot_factor", 1.5)) if in_pot else 1.0))
		# Rösten: Wasser verdampft (Masse sinkt, Energie bleibt → mehr Energie je kg); im Kochgefäß kein Röstverlust
		var loss := 0.0 if in_pot else it.mass_kg * float(cfg.get("cook_water_loss", 0.2)) * (it.cooked - before)
		if loss > 0.0:
			var e_tot := it.energy_j_per_kg * it.mass_kg
			var n_tot := it.nutrients_g_per_kg * it.mass_kg
			it.mass_kg -= loss
			it.energy_j_per_kg = e_tot / it.mass_kg
			it.nutrients_g_per_kg = n_tot / it.mass_kg
			ctx.ledger.cooking_loss_kg += loss
		if before < 1.0 and it.cooked >= 1.0 and in_pot:
			# Kochgefäß: das nächste Wesen am Gefäß (höchstens 3 m) hat gekocht (Chronik)
			var cook_by := 0
			var cbd := 3.0
			for cid2 in SaveManager.sorted_keys(ctx.creatures):
				var cc2: Creature = ctx.creatures[cid2]
				if cc2.alive and cc2.position.distance_to(it.position) < cbd:
					cbd = cc2.position.distance_to(it.position)
					cook_by = int(cid2)
			if cook_by != 0:
				ctx.publish({"type": "pot_cooked", "actor": cook_by, "target": it.id, "position": it.position, "consequences": {"food": it.food_id}, "visibility_m": 4.0})
		if before < 1.0 and it.cooked >= 1.0:
			ctx.publish({"type": "food_cooked", "actor": 0, "target": it.id, "position": it.position, "consequences": {"food": it.food_id, "im_gefaess": in_pot} if in_pot else {"food": it.food_id}, "visibility_m": 4.0})


## Verbrennung am Ort, Anteil des vollen Schadens 0…1: in der Flamme eines Stücks voll, in einer brennenden Zelle anteilig (die Flammen
## füllen sie nie ganz, Annahme). Das eigene gehaltene Stück (Fackel) verbrennt seinen Träger nicht.
func burn_share(pos: Vector3, own: int = 0) -> float:
	var r := float(cfg.get("flame_radius_m", 0.35))
	var p := 0.0
	for id in burning:
		var mp: MaterialPiece = ctx.material_pieces.get(id, null)
		if mp == null or (own != 0 and mp.carrier_id == own) or mp.position.distance_to(pos) > r:
			continue
		if ctx.kilns != null and not ctx.kilns.kilns.is_empty() and mp.carrier_id == 0:          # Alpha 1.19: die Wand eines Ofens hält die Flammen – wer daneben steht, verbrennt nicht
			var kw: int = ctx.kilns.walled_at(mp.position)
			if kw != 0 and ctx.distance_xz(ctx.kilns.center(kw), pos) > ctx.kilns.radius(kw):
				continue
		var f := fuel(mp)
		p += burn_rate_kg_s(mp, f, float(cfg.get("char_air", 0.08)) if bool(burning[id].get("covered", false)) else 1.0) * float(f.get("hoc", 0.0))
	if p > float(cfg.get("burn_min_w", 500.0)):
		return 1.0
	if not cells.is_empty() and ctx.ecology != null and cells.has(ctx.ecology.cell_of(pos)):
		return float(cfg.get("cell_flame_share", 0.4))
	return 0.0


func _burns(dt: float) -> void:
	if burning.is_empty() and cells.is_empty():
		return
	var dmg := float(cfg.get("burn_damage_per_s", 0.05))
	for cid in ctx.creatures:
		var cr: Creature = ctx.creatures[cid]
		if not cr.alive:
			continue
		var sh := burn_share(cr.position, cr.id)
		if sh > 0.0:
			cr.health.damage_part(cr.plan, "torso", dmg * sh * dt, "Verbrennung", ctx.now())
			cr.refresh_body(ctx)
	if not ctx.animals.is_empty():
		for aid in ctx.animals:
			var an: Animal = ctx.animals[aid]
			if not an.alive or an.herd_id != 0:
				continue
			var sh2 := burn_share(an.position)
			if sh2 > 0.0:
				an.health.damage_part(an.plan, "torso", dmg * sh2 * dt, "Verbrennung", ctx.now())


# ── Wissen der Wesen: Feuer gesehen ─────────────

## Jedes Wesen in Sichtweite eines Feuers merkt es sich (organischer Anlass, Roadmap Muss 3).
func note_seen() -> void:
	if burning.is_empty() and cells.is_empty():
		return
	var vis := float(cfg.get("fire_visibility_m", 25.0))
	for cid in ctx.creatures:
		var cr: Creature = ctx.creatures[cid]
		if not cr.alive:
			continue
		var pn := power_near(cr.position, vis)
		if float(pn["power_w"]) > 0.0:
			var fs: Dictionary = cr.tech.get("fire", {})
			if not fs.has("seen_t"):
				ctx.log_event("fire_seen", [cr.id], {"dist_m": snappedf(float(pn["dist_m"]), 0.1)})
			fs["seen_t"] = snappedf(ctx.now(), 0.1)
			fs["seen_n"] = int(fs.get("seen_n", 0)) + 1
			cr.tech["fire"] = fs


# ── Prüfung und Spielstand ───────────────────────

func audit() -> Array:
	var p: Array = []
	for id in burning:
		if not ctx.material_pieces.has(id):
			p.append("Feuer: brennendes Stück #%d fehlt" % id)
	return p


func to_dict() -> Dictionary:
	var bl: Array = []
	for id in SaveManager.sorted_keys(burning):
		var st: Dictionary = burning[id]
		bl.append({"id": id, "start_t": st["start_t"], "covered": st.get("covered", false), "why": str(st.get("why", "")), "char_id": int(st.get("char_id", 0)), "sheltered": bool(st.get("sheltered", false))})
	var cl: Array = []
	for c in SaveManager.sorted_keys(cells):
		cl.append({"cell": c, "start_t": cells[c]["start_t"], "burned_dm": cells[c]["burned_dm"], "left_dm": cells[c]["left_dm"], "start_dm": cells[c]["start_dm"], "why": str(cells[c].get("why", ""))})
	var sl: Array = []
	for c in SaveManager.sorted_keys(smolders):
		sl.append({"cell": c, "start_t": smolders[c]["start_t"], "until_t": smolders[c]["until_t"], "plant": smolders[c]["plant"], "piece": smolders[c]["piece"]})
	var ol: Array = []
	for c in SaveManager.sorted_keys(burnt):
		ol.append([c, burnt[c]])
	return {"fire_on": true, "burning": bl, "cells": cl, "smolders": sl, "burnt": ol, "hours_since_rain": hours_since_rain, "fire_book": book.duplicate(), "acc": _acc}


func from_dict(d: Dictionary) -> Array:
	burning.clear()
	cells.clear()
	smolders.clear()
	burnt.clear()
	for e in d.get("burnt", []):
		burnt[int(e[0])] = float(e[1])
	for b in d.get("burning", []):
		burning[int(b["id"])] = {"start_t": float(b["start_t"]), "covered": bool(b.get("covered", false)), "why": str(b.get("why", "")), "char_id": int(b.get("char_id", 0)), "sheltered": bool(b.get("sheltered", false))}
	for c in d.get("cells", []):
		cells[int(c["cell"])] = {"start_t": float(c["start_t"]), "burned_dm": float(c["burned_dm"]), "left_dm": float(c.get("left_dm", 0.0)), "start_dm": float(c.get("start_dm", 0.0)), "why": str(c.get("why", ""))}
	for g in d.get("smolders", []):
		smolders[int(g["cell"])] = {"start_t": float(g["start_t"]), "until_t": float(g["until_t"]), "plant": int(g.get("plant", 0)), "piece": int(g.get("piece", 0))}
	hours_since_rain = float(d.get("hours_since_rain", 48.0))
	for k in d.get("fire_book", {}):
		book[k] = d["fire_book"][k]
	_acc = float(d.get("acc", 0.0))
	enabled = true
	var errs: Array = []
	for id in burning:
		if not ctx.material_pieces.has(id):
			errs.append("Feuer: Stück #%d fehlt" % id)
	return errs
