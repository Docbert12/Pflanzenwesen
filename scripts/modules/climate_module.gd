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
	var oc: Dictionary = (life.db.config("climate").get("organisms", {}) as Dictionary).duplicate(true)
	if t != null and typeof(t.climate.get("organisms", {})) == TYPE_DICTIONARY:
		for k in (t.climate.get("organisms", {}) as Dictionary):
			oc[k] = t.climate["organisms"][k]
	_setup_bio(oc)
	_scan_wet()
	hydro.reset()
	_compute_near()
	_refresh()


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
	hydro.build(w.water, size.x, size.z, cs, GRID_M, WET_DEPTH_M, _level_m)
	_gw = hydro.gw
	_gh = hydro.gh
	_wet = hydro.wet_frac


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
		else:
			ctx.log_event("weather_changed", [], {"from": ev["from"], "to": ev["to"], "t": float(ev["t"])})
	# Wasserkreislauf: Niederschlag vormerken, fällige Schritte rechnen (vor dem Wassermodul dieses Takts)
	var hour_s := dn.day_length_s / 24.0
	hydro.add_precip(weather.rain_mm_h * dt / hour_s, weather.snowing)
	var w: VoxelWorld = life.world
	if w != null and w.data != null and not w.water.amount.is_empty():
		hydro.run_due(now, dt, w.water, hour_s, dry_c - weather.rain_cooling_c(), weather.wind_m_s, weather.cloud)
		if not hydro.changed_cols.is_empty() and w.is_inside_tree():
			w.water_changed_cols(Array(hydro.changed_cols))
	_refresh()


## Letzter Blitz {"t", "pos"} (leer = noch keiner). Ereignis mit Licht und Schall; zündet erst ab Alpha 1.10.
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


## Temperatur der Gewässer [°C].
func water_c() -> float:
	return _water_c if enabled else float(model.p["legacy_c"])


## Lufttemperatur auf Höhe des Wasserspiegels, fern von Gewässern [°C] (Anzeige).
func base_air_c() -> float:
	return _base_c if enabled else float(model.p["legacy_c"])


## Wetter in Worten für den Spieler, z. B. „Regen · Wind 6 m/s aus W“ ("" ohne Wetter).
func weather_text() -> String:
	if not enabled:
		return ""
	return "%s · Wind %.0f m/s aus %s" % [weather.title(), weather.wind_m_s, WeatherSystem.compass(weather.wind_dir_deg)]


func save_section() -> Dictionary:
	return {"temperature": model.to_dict(), "weather": weather.to_dict(), "hydro": hydro.to_dict(), "organisms": bio.duplicate()}


func load_section(d: Dictionary) -> Dictionary:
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
	if d.has("hydro"):
		if typeof(d["hydro"]) != TYPE_DICTIONARY:
			return {"ok": false, "code": "invalid", "message": "Abschnitt world.climate: hydro muss ein Objekt sein."}
		var herr := hydro.from_dict(d["hydro"])
		if not herr.is_empty():
			return {"ok": false, "code": "invalid", "message": "Abschnitt world.climate: " + "; ".join(herr)}
	_compute_near()
	_refresh()
	return {"ok": true}


func after_load() -> Array:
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
		"gewaesser_netto_m3": float(hydro.totals["water_net_m3"]), "bilanzfehler_m3": hydro.balance_error_m3()}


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
	return problems
