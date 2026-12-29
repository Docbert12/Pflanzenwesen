class_name ClimateModule
extends SimModule
## Welt: Klima (Alpha 1.3, AP4/AP5) – Temperatur der Luft, der Gewässer und des Bodens an jedem Ort der Karte
## und das Wetter der Karte (WeatherSystem: Bewölkung, Regen, Wind, Gewitter, Schnee).
## Erreichbar als `ctx.climate`. Nur in Welten mit Jahreszeiten aktiv (Klimaprofil „jahreslauf“); im Profil
## „gleichmaessig“ liefert das Modul überall die feste Temperatur bis Alpha 1.2 (20 °C) und tut sonst nichts.
## Die Temperatur ist eine Funktion von Zeit, Ort und Wetter (ClimateModel). Das Wetter hat Zustand und zieht
## Zufall nur aus dem eigenen Strom `ctx.rng_streams.stream("world.climate")`. Der Speicherabschnitt (optional)
## trägt die Werte des Temperaturmodells und den Wetterzustand dieser Welt. Gewässernähe: aus der Ausgangslage der Karte beim Weltaufbau
## (Raster 4 m), für Neu und Laden gleich – spätere Wasserbewegung ändert sie nicht (dokumentierte Grenze).

const GRID_M := 4.0
const WET_DEPTH_M := 0.05

var model := ClimateModel.new()
var weather := WeatherSystem.new()
var hydro := HydrologySystem.new()   # Wasserkreislauf (AP6)
var tide := TideSystem.new()         # Gezeiten (AP9), nur auf Karten mit Meer
var enabled: bool = false
var cloud: float = 0.0            # Bewölkung 0…1 (vom Wetter)
var _yf: float = 0.0
var _tod: float = 0.0
var _base_c: float = 20.0
var _water_c: float = 20.0
var _ground_c: float = 20.0
var _wet := PackedFloat32Array()   # Anteil nasser Spalten je Rasterzelle in der Ausgangslage der Karte
var _near := PackedFloat32Array()  # Gewässernähe 0…1 je Rasterzelle
var _gw: int = 0
var _gh: int = 0
var _hydro_seen: int = 0           # Stand von HydrologySystem.structure_count, zu dem _wet und _near gehören
var _level_m: float = 0.0
var _overrides: Dictionary = {}
## Wirkung der Temperatur auf Lebewesen (AP7), Werte aus climate.json → organisms.
const ORGANISM_DEFAULTS := {"q10": 2.0, "reference_c": 20.0, "rate_min": 0.15, "rate_max": 3.0,
	"photo_zero_c": 0.0, "photo_full_c": 12.0, "photo_hot_start_c": 32.0, "photo_hot_zero_c": 45.0}
var bio: Dictionary = ORGANISM_DEFAULTS.duplicate()


static func check_organisms(d: Dictionary) -> Array:
	var errs: Array = []
	for k in d:
		if str(k).begins_with("_"):
			continue
		if not ORGANISM_DEFAULTS.has(k):
			errs.append("Lebewesen und Temperatur: unbekannter Wert '%s'." % str(k))
		elif typeof(d[k]) != TYPE_FLOAT and typeof(d[k]) != TYPE_INT:
			errs.append("Lebewesen und Temperatur: '%s' muss eine Zahl sein." % str(k))
	if errs.is_empty():
		var m := ORGANISM_DEFAULTS.duplicate()
		for k in d:
			if not str(k).begins_with("_"):
				m[k] = float(d[k])
		if float(m["q10"]) <= 0.0 or float(m["rate_min"]) <= 0.0 or float(m["rate_max"]) < float(m["rate_min"]):
			errs.append("Lebewesen und Temperatur: q10 und rate_min müssen positiv sein, rate_max mindestens rate_min.")
		if float(m["photo_full_c"]) <= float(m["photo_zero_c"]) or float(m["photo_hot_zero_c"]) <= float(m["photo_hot_start_c"]):
			errs.append("Lebewesen und Temperatur: photo_full_c muss über photo_zero_c liegen und photo_hot_zero_c über photo_hot_start_c.")
	return errs


func _setup_bio(d: Dictionary) -> void:
	bio = ORGANISM_DEFAULTS.duplicate()
	for k in d:
		if not str(k).begins_with("_") and ORGANISM_DEFAULTS.has(k):
			bio[k] = float(d[k])


## Faktor der Stoffwechselrate bei der Lufttemperatur t_c (Q10-Regel; 1 bei der Bezugstemperatur 20 °C).
func metabolic_factor_c(t_c: float) -> float:
	return clampf(pow(float(bio["q10"]), (t_c - float(bio["reference_c"])) / 10.0), float(bio["rate_min"]), float(bio["rate_max"]))


## Faktor der Photosynthese bei der Lufttemperatur t_c: 0 bei Frost, voll ab photo_full_c, Abfall bei großer Hitze.
func photosynthesis_factor_c(t_c: float) -> float:
	var cold := clampf((t_c - float(bio["photo_zero_c"])) / (float(bio["photo_full_c"]) - float(bio["photo_zero_c"])), 0.0, 1.0)
	var hot := 1.0 - clampf((t_c - float(bio["photo_hot_start_c"])) / (float(bio["photo_hot_zero_c"]) - float(bio["photo_hot_start_c"])), 0.0, 1.0)
	return cold * hot
var _weather_overrides: Dictionary = {}


func _init() -> void:
	id = "world.climate"
	title = "Welt: Klima (Temperatur, Wetter)"
	depends_on = ["time.sky"]
	has_section = true
	section_optional = true


func setup(p_life, p_ctx: LifeContext) -> void:
	super.setup(p_life, p_ctx)
	ctx.climate = self


func dispose() -> void:
	if life != null and life.world != null and is_instance_valid(life.world) and life.world.terrain_changed.is_connected(_on_terrain_changed):
		life.world.terrain_changed.disconnect(_on_terrain_changed)
	if ctx != null and ctx.climate == self:
		ctx.climate = null
	super.dispose()


func _cfg() -> Dictionary:
	var d: Dictionary = (life.db.config("climate").get("temperature", {}) as Dictionary).duplicate(true)
	for k in _overrides:
		d[k] = _overrides[k]
	return d


## Neues Spiel oder Laden: Werte der Vorlage, Gewässernähe aus der Ausgangslage.
func on_world_built() -> void:
	_overrides = {}
	var t: MapTemplate = life.map
	if t != null and typeof(t.climate.get("temperature", {})) == TYPE_DICTIONARY:
		_overrides = (t.climate.get("temperature", {}) as Dictionary).duplicate(true)
	model.setup(_cfg())
	_weather_overrides = {}
	if t != null and typeof(t.climate.get("weather", {})) == TYPE_DICTIONARY:
		_weather_overrides = (t.climate.get("weather", {}) as Dictionary).duplicate(true)
	var wc: Dictionary = (life.db.config("climate").get("weather", {}) as Dictionary).duplicate(true)
	for k in _weather_overrides:
		wc[k] = _weather_overrides[k]
	weather.setup(wc)
	weather.reset()
	cloud = weather.cloud if ctx.day_night.seasons else 0.0
	var hc: Dictionary = (life.db.config("climate").get("hydrology", {}) as Dictionary).duplicate(true)
	if t != null and typeof(t.climate.get("hydrology", {})) == TYPE_DICTIONARY:
		for k in (t.climate.get("hydrology", {}) as Dictionary):
			hc[k] = t.climate["hydrology"][k]
	hydro.setup(hc)
	_apply_rest()
	var oc: Dictionary = (life.db.config("climate").get("organisms", {}) as Dictionary).duplicate(true)
	if t != null and typeof(t.climate.get("organisms", {})) == TYPE_DICTIONARY:
		for k in (t.climate.get("organisms", {}) as Dictionary):
			oc[k] = t.climate["organisms"][k]
	_setup_bio(oc)
	var tc: Dictionary = (life.db.config("climate").get("tides", {}) as Dictionary).duplicate(true)
	if t != null and typeof(t.climate.get("tides", {})) == TYPE_DICTIONARY:
		for k in (t.climate.get("tides", {}) as Dictionary):
			tc[k] = t.climate["tides"][k]
	tide.setup(tc)
	_build_tide()          # vor dem Wasserkreislauf: der zählt das Gezeitengebiet als Meer
	_scan_wet()
	hydro.reset()
	_compute_near()
	_refresh()
	# Alpha 1.4 (AP6): Gezeitengebiet und Gewässer folgen Geländeänderungen
	var w: VoxelWorld = life.world
	if w != null and not w.terrain_changed.is_connected(_on_terrain_changed):
		w.terrain_changed.connect(_on_terrain_changed)


## Alpha 1.4 (AP6, E7): eine Zelle des Geländes hat sich geändert (Graben, Bauen, Rutschen, Einsturz).
## Das Gezeitengebiet wird sofort nachgeführt (TideSystem.update_column); Spalten, die es verlassen, rechnet wieder
## das gewöhnliche Wassermodell. Liegt die Spalte am Wasser, misst der Wasserkreislauf in seinen nächsten Schritten
## nach, welche Spalten Gewässer sind (HydrologySystem.survey).
func _on_terrain_changed(cell: Vector3i) -> void:
	var w: VoxelWorld = life.world
	if w == null or w.water == null or w.water.amount.is_empty():
		return
	var wa: WaterSystem = w.water
	if cell.x < 0 or cell.z < 0 or cell.x >= wa.w or cell.z >= wa.d:
		return
	var i := cell.x + wa.w * cell.z
	if tide._h_max >= 0:
		var was_mask := tide.mask[i]
		var ch := tide.update_column(wa, i)
		if not ch.is_empty():
			var fz := wa.frozen.size() == wa.amount.size()
			for c in ch:
				if tide.domain[c] == 1:
					if fz:
						wa.frozen[c] = 1
					wa.active.erase(c)
				else:
					if fz:
						wa.frozen[c] = 0
					if wa.amount[c] > 0.0:
						wa.active[c] = true          # das Wasser der Spalte fließt wieder nach dem gewöhnlichen Modell
			hydro.note_sea_changed(ch)
			if ctx.nav != null:
				ctx.nav.on_water_changed(Array(ch))
		if not ch.is_empty() or tide.mask[i] != was_mask:
			w.set_sea(tide.mask if tide.enabled else PackedByteArray(), tide.level_m)
	if hydro.gw > 0:
		hydro.note_ground(wa, i)
		var wet := wa.amount[i] > 0.0 or hydro.col_body[i] != -1
		if not wet:
			for nb in [i - 1 if cell.x > 0 else -1, i + 1 if cell.x + 1 < wa.w else -1, i - wa.w, i + wa.w]:
				var j: int = nb
				if j >= 0 and j < wa.amount.size() and (wa.amount[j] > 0.0 or hydro.col_body[j] != -1):
					wet = true
					break
		if wet:
			hydro.mark_survey(i)


## Aufbau des Wasserkreislaufs übernehmen (Raster, Anteil nasser Spalten) und die Gewässernähe neu bestimmen.
func _take_hydro() -> void:
	_gw = hydro.gw
	_gh = hydro.gh
	_wet = hydro.wet_frac
	_hydro_seen = hydro.structure_count
	_compute_near()


## Nasse Spalten der Ausgangslage (direkt nach dem Erzeugen der Welt, vor dem Laden von Wasserständen):
## Grundlage für Gewässernähe (Temperatur) und Wasserkreislauf (Gewässerspalten, Landflächen, Abflussziele).
func _scan_wet() -> void:
	_wet = PackedFloat32Array()
	_near = PackedFloat32Array()
	_gw = 0
	_gh = 0
	hydro.gw = 0
	var w: VoxelWorld = life.world
	if w == null or w.data == null or w.water.amount.is_empty():
		return
	var cs := ctx.terrain.cell_size()
	var size := ctx.terrain.size_cells()
	_level_m = float(ctx.terrain.water_level_cells()) * cs
	hydro.build(w.water, size.x, size.z, cs, GRID_M, WET_DEPTH_M, _level_m, tide.domain if tide.enabled else PackedByteArray())
	_gw = hydro.gw
	_gh = hydro.gh
	_wet = hydro.wet_frac
	_hydro_seen = hydro.structure_count


## Ruheschwelle des Wassermodells: Welten mit Wasserkreislauf nehmen `hydrology.rest_mm`, alle anderen bleiben
## beim Wert bis Alpha 1.2 (bitgleich).
func _apply_rest() -> void:
	ctx.sim.thermal.calm_interval_s = 1.0 if ctx.day_night.seasons else 0.0      # Alpha 1.9 (Leistung): fast umgebungswarme Stücke jede Sekunde
	var w: VoxelWorld = life.world
	if w == null or w.water == null:
		return
	w.water.rest_m = maxf(1e-9, float(hydro.p.get("rest_mm", 0.0)) * 0.001) if ctx.day_night.seasons else 1e-9


## Meeresspalten bestimmen (Karte mit Meer UND Klimaprofil mit Mond) und der Darstellung melden.
func _build_tide() -> void:
	var w: VoxelWorld = life.world
	var t: MapTemplate = life.map
	if w == null or w.data == null or w.water.amount.is_empty():
		tide.build(null, 1.0, 0.0, false, "sued")
		return
	_level_m = float(ctx.terrain.water_level_cells()) * ctx.terrain.cell_size()
	var with_sea: bool = t != null and t.sea and ctx.day_night.seasons
	var pl: Dictionary = ctx.terrain.landscape_plan()
	var side := str((pl.get("p", {}) as Dictionary).get("coast_side", "sued"))
	# Tiefengrenzen der Navigation (wie WaterModule._set_marks): das Gezeitengebiet meldet Kreuzungen selbst
	var marks := {}
	if ctx.nav != null:
		marks[snappedf(ctx.nav.max_water, 1e-9)] = true
		for cname in ctx.nav.size_classes:
			marks[snappedf(float(ctx.nav.size_classes[cname].get("max_water_depth_m", 0.25)), 1e-9)] = true
	var arr: Array = marks.keys()
	arr.sort()
	tide.depth_marks = PackedFloat64Array(arr)
	tide.build(w.water, ctx.terrain.cell_size(), _level_m, with_sea, side)
	w.water.set_frozen(tide.domain if tide.enabled else PackedByteArray())
	w.set_sea(tide.mask if tide.enabled else PackedByteArray(), tide.level_m)


## Gewässernähe je Rasterzelle aus den nassen Zellen im Umkreis water_radius_m (linear abfallend).
func _compute_near() -> void:
	_near = PackedFloat32Array()
	if _gw == 0:
		return
	_near.resize(_gw * _gh)
	var r_cells := int(ceil(float(model.p["water_radius_m"]) / GRID_M))
	var radius := maxf(float(model.p["water_radius_m"]), GRID_M)
	for gz in _gh:
		for gx in _gw:
			var best := 0.0
			for dz in range(-r_cells, r_cells + 1):
				var nz := gz + dz
				if nz < 0 or nz >= _gh:
					continue
				for dx in range(-r_cells, r_cells + 1):
					var nx := gx + dx
					if nx < 0 or nx >= _gw:
						continue
					var f := _wet[nx + nz * _gw]
					if f <= 0.0:
						continue
					var dist := sqrt(float(dx * dx + dz * dz)) * GRID_M
					best = maxf(best, minf(1.0, f * 2.0) * maxf(0.0, 1.0 - dist / radius))
			_near[gx + gz * _gw] = best


func tick(dt: float, _zone: int) -> void:
	enabled = ctx.day_night.seasons
	if not enabled:
		return
	var now := ctx.now()
	var dn: DayNightSystem = ctx.day_night
	var yf := dn.calendar.year_fraction(now)
	# Wetter: Temperatur ohne Regenkühlung entscheidet über Gewitter und Schnee
	var dry_c := model.air_base_c(dn.sky, yf, dn.time_of_day(now), weather.cloud)
	weather.tick(ctx.rng_streams.stream(id), now, dt, dn.day_length_s / 24.0, dn.calendar.season_index(now), dry_c, ctx.terrain.size_m())
	for ev in weather.events:
		if ev["type"] == "lightning":
			var lp: Vector3 = ev["pos"]
			var cell := ctx.terrain.world_to_cell(lp)
			lp.y = ctx.terrain.surface_y_m(cell.x, cell.z)
			last_flash = {"t": float(ev["t"]), "pos": lp}
			ctx.log_event("lightning", [], {"pos": [snappedf(lp.x, 0.01), snappedf(lp.y, 0.01), snappedf(lp.z, 0.01)], "t": float(ev["t"])})
			if ctx.fire != null:
				ctx.fire.on_lightning(lp)        # Alpha 1.10: ein Blitz zündet trockenen Brennstoff
		else:
			ctx.log_event("weather_changed", [], {"from": ev["from"], "to": ev["to"], "t": float(ev["t"])})
	# Wasserkreislauf: Niederschlag vormerken, fällige Schritte rechnen (vor dem Wassermodul dieses Takts)
	var hour_s := dn.day_length_s / 24.0
	hydro.add_precip(weather.rain_mm_h * dt / hour_s, weather.snowing)
	var w: VoxelWorld = life.world
	if w != null and w.data != null and not w.water.amount.is_empty():
		hydro.run_due(now, dt, w.water, hour_s, dry_c - weather.rain_cooling_c(), weather.wind_m_s, weather.cloud)
		if hydro.structure_count != _hydro_seen:
			_take_hydro()           # Gewässer nachgemessen (Geländeänderung am Wasser): Gewässernähe neu
		if not hydro.changed_cols.is_empty() and w.is_inside_tree():
			w.water_changed_cols(hydro.changed_cols)
		if not hydro.crossed.is_empty() and ctx.nav != null:
			ctx.nav.on_water_changed(Array(hydro.crossed))        # Regen oder Trockenheit hat eine Furt geöffnet oder geschlossen (Alpha 1.9)
		# Gezeiten: nach dem Wasserkreislauf, vor dem Wassermodul dieses Takts – das Meer ist ein unerschöpflicher Vorrat
		if tide.enabled:
			tide.tick(dt, dn.time_of_day(now), dn.moon_phase(now), w.water)
			w.sea_level_m = tide.level_m
			if not tide.last_crossed.is_empty():
				if ctx.nav != null:
					ctx.nav.on_water_changed(Array(tide.last_crossed))      # Strand wird begehbar oder überflutet
				if w.is_inside_tree():
					w.water_changed_cols(Array(tide.last_crossed))        # Tümpel im Kachelnetz
	_refresh()


## Letzter Blitz {"t", "pos"} (leer = noch keiner). Ereignis mit Licht und Schall; zündet seit Alpha 1.10 trockenen Brennstoff (FireSystem).
var last_flash: Dictionary = {}


func _refresh() -> void:
	enabled = ctx.day_night.seasons
	if not enabled:
		return
	var t := ctx.now()
	_yf = ctx.day_night.calendar.year_fraction(t)
	_tod = ctx.day_night.time_of_day(t)
	var sky: SkyModel = ctx.day_night.sky
	cloud = weather.cloud
	ctx.day_night.cloud_dim = weather.light_factor()
	_base_c = model.air_base_c(sky, _yf, _tod, cloud) - weather.rain_cooling_c()
	_water_c = model.water_c(sky, _yf)
	_ground_c = model.ground_base_c(sky, _yf, _tod, cloud)


## Gewässernähe 0…1 an einem Ort (bilinear aus dem Raster).
func water_near(pos: Vector3) -> float:
	if _gw == 0:
		return 0.0
	var fx := clampf(pos.x / GRID_M - 0.5, 0.0, float(_gw - 1))
	var fz := clampf(pos.z / GRID_M - 0.5, 0.0, float(_gh - 1))
	var x0 := int(floor(fx))
	var z0 := int(floor(fz))
	var x1 := mini(x0 + 1, _gw - 1)
	var z1 := mini(z0 + 1, _gh - 1)
	var ax := fx - float(x0)
	var az := fz - float(z0)
	return lerpf(lerpf(_near[x0 + z0 * _gw], _near[x1 + z0 * _gw], ax), lerpf(_near[x0 + z1 * _gw], _near[x1 + z1 * _gw], ax), az)


## Lufttemperatur an einem Ort [°C].
func air_c(pos: Vector3) -> float:
	if not enabled:
		return float(model.p["legacy_c"])
	return model.local_c(_base_c, _water_c, pos.y - _level_m, water_near(pos))


## Bodentemperatur an einem Ort [°C].
func ground_c(pos: Vector3) -> float:
	if not enabled:
		return float(model.p["legacy_c"])
	return model.local_c(_ground_c, _water_c, pos.y - _level_m, water_near(pos))


## Alpha 1.5: Bodentemperatur auf Höhe des Wasserspiegels, fern von Gewässern [°C] (Streuzersetzung).
func ground_base_c() -> float:
	return _ground_c if enabled else float(model.p["legacy_c"])


## Temperatur der Gewässer [°C].
func water_c() -> float:
	return _water_c if enabled else float(model.p["legacy_c"])


## Lufttemperatur auf Höhe des Wasserspiegels, fern von Gewässern [°C] (Anzeige).
func base_air_c() -> float:
	return _base_c if enabled else float(model.p["legacy_c"])


## Pegel des Meeres über Mittelwasser [m] (0 ohne Meer).
func tide_offset_m() -> float:
	return tide.level_m - tide.mean_level_m if tide.enabled else 0.0


## Gezeiten in Worten, z. B. „Flut (steigt) · Pegel +0,4 m“ ("" ohne Meer). Flut = das Wasser steigt, Ebbe = es fällt.
func tide_text() -> String:
	if not enabled or not tide.enabled:
		return ""
	var dn: DayNightSystem = ctx.day_night
	var now := ctx.now()
	var rate := tide.rate_m_per_day(dn.time_of_day(now), dn.moon_phase(now), 1.0 / dn.sky.moon_period_days)
	var off := tide_offset_m()
	return "%s · Pegel %s%s m" % ["Flut (steigt)" if rate > 0.0 else "Ebbe (fällt)", "+" if off >= 0.0 else "−", ("%.1f" % absf(off)).replace(".", ",")]


## Wetter in Worten für den Spieler, z. B. „Regen · Wind 6 m/s aus W“ ("" ohne Wetter).
func weather_text() -> String:
	if not enabled:
		return ""
	return "%s · Wind %.0f m/s aus %s" % [weather.title(), weather.wind_m_s, WeatherSystem.compass(weather.wind_dir_deg)]


func save_section() -> Dictionary:
	var d := {"temperature": model.to_dict(), "weather": weather.to_dict(), "hydro": hydro.to_dict(), "organisms": bio.duplicate()}
	if tide.enabled:
		d["tide"] = tide.to_dict()      # nur auf Karten mit Meer – der Abschnitt aller anderen Welten bleibt unverändert
	return SaveManager.with_exact(d)          # Alpha 1.9 (T29, Nachtrag 2): Regen, Wind und Mengen auf das letzte Bit gleich


func load_section(p_d: Dictionary) -> Dictionary:
	var d := SaveManager.from_exact(p_d)
	var td = d.get("temperature", {})
	if typeof(td) != TYPE_DICTIONARY:
		return {"ok": false, "code": "invalid", "message": "Abschnitt world.climate: temperature muss ein Objekt sein."}
	var errs := ClimateModel.check(td)
	if not errs.is_empty():
		return {"ok": false, "code": "invalid", "message": "Abschnitt world.climate: " + "; ".join(errs)}
	model.setup(td)
	if d.has("weather"):
		if typeof(d["weather"]) != TYPE_DICTIONARY:
			return {"ok": false, "code": "invalid", "message": "Abschnitt world.climate: weather muss ein Objekt sein."}
		var werr := weather.from_dict(d["weather"])
		if not werr.is_empty():
			return {"ok": false, "code": "invalid", "message": "Abschnitt world.climate: " + "; ".join(werr)}
	if d.has("organisms"):
		if typeof(d["organisms"]) != TYPE_DICTIONARY or not check_organisms(d["organisms"]).is_empty():
			return {"ok": false, "code": "invalid", "message": "Abschnitt world.climate: organisms ungültig."}
		_setup_bio(d["organisms"])
	# Gezeiten vor dem Wasserkreislauf (Alpha 1.4, AP6): das Gezeitengebiet wird hier auf dem GELADENEN Gelände
	# bestimmt, und der Wasserkreislauf braucht es für seinen Aufbau
	if d.has("tide"):
		if typeof(d["tide"]) != TYPE_DICTIONARY or typeof(d["tide"].get("values", {})) != TYPE_DICTIONARY:
			return {"ok": false, "code": "invalid", "message": "Abschnitt world.climate: tide muss ein Objekt mit values sein."}
		var terr := TideSystem.check(d["tide"]["values"])
		if not terr.is_empty():
			return {"ok": false, "code": "invalid", "message": "Abschnitt world.climate: " + "; ".join(terr)}
		tide.setup(d["tide"]["values"])     # Werte dieser Welt; die Meeresspalten hängen von Amplitude und Mindesttiefe ab
		_build_tide()
		tide.restore_state(d["tide"])
		if life.world != null:
			life.world.sea_level_m = tide.level_m
	if d.has("hydro"):
		if typeof(d["hydro"]) != TYPE_DICTIONARY:
			return {"ok": false, "code": "invalid", "message": "Abschnitt world.climate: hydro muss ein Objekt sein."}
		var herr := hydro.from_dict(d["hydro"], tide.domain if tide.enabled else PackedByteArray())
		if not herr.is_empty():
			return {"ok": false, "code": "invalid", "message": "Abschnitt world.climate: " + "; ".join(herr)}
		_apply_rest()
	_take_hydro()
	_refresh()
	return {"ok": true}


func after_load() -> Array:
	_apply_rest()          # Spielstände ohne Klimaabschnitt (bis Alpha 1.2) laufen im Profil „gleichmaessig“ weiter
	_refresh()
	return []


func metrics() -> Dictionary:
	if not enabled:
		return {"aktiv": false}
	return {"aktiv": true, "luft_c": _base_c, "wasser_c": _water_c, "boden_c": _ground_c, "bewoelkung": cloud, "raster": _gw * _gh,
		"wetter": weather.title(), "regen_mm_h": weather.rain_mm_h, "wind_m_s": weather.wind_m_s, "wind_aus": WeatherSystem.compass(weather.wind_dir_deg),
		"wetterlagen": weather.spells, "blitze": weather.flashes, "regen_mm": float(weather.totals["rain_mm"]), "schnee_mm": float(weather.totals["snow_mm"]),
		"bodenfeuchte_mm": hydro.soil_mean_mm(), "schneedecke_mm": hydro.snow_mm, "niederschlag_m3": float(hydro.totals["precip_m3"]),
		"verdunstung_m3": float(hydro.totals["evap_m3"]) + float(hydro.totals["et_m3"]), "grundwasser_netto_m3": float(hydro.totals["ground_in_m3"]) - float(hydro.totals["ground_out_m3"]),
		"gewaesser_netto_m3": float(hydro.totals["water_net_m3"]), "bilanzfehler_m3": hydro.balance_error_m3(),
		"meer": tide.enabled, "gezeitengebiet_spalten": tide.domain_count, "uferband_spalten": tide.cols.size(), "pegel_m": tide_offset_m(), "meer_netto_m3": tide.net_m3()}


func audit() -> Array:
	var problems: Array = []
	if enabled and (is_nan(_base_c) or absf(_base_c) > 120.0):
		problems.append("Klima: Lufttemperatur ungültig (%s °C)" % str(_base_c))
	if enabled and (weather.cloud < 0.0 or weather.cloud > 1.0 or weather.rain_mm_h < 0.0 or is_nan(weather.rain_mm_h) or weather.wind_m_s < 0.0):
		problems.append("Klima: Wetterwerte ungültig (Bewölkung %s, Regen %s, Wind %s)" % [str(weather.cloud), str(weather.rain_mm_h), str(weather.wind_m_s)])
	if enabled and hydro.gw > 0:
		var be := hydro.balance_error_m3()
		var scale := maxf(1.0, float(hydro.totals["precip_m3"]) + float(hydro.totals["evap_m3"]) + float(hydro.totals["et_m3"]) + hydro.start_store_m3)
		if absf(be) > 1e-7 * scale:
			problems.append("Klima: Wasserkreislauf – Buchungsfehler %s m³" % str(be))
		if hydro.snow_mm < 0.0:
			problems.append("Klima: negative Schneedecke")
	if enabled and tide.enabled and (is_nan(tide.level_m) or absf(tide.level_m - tide.mean_level_m) > tide.max_amplitude_m() + 1e-9):
		problems.append("Klima: Gezeiten – Pegel %s m außerhalb der Amplitude" % str(tide.level_m - tide.mean_level_m))
	return problems
