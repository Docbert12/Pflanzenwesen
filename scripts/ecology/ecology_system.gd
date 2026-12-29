class_name EcologySystem
extends RefCounted
## Ökosystem I (Alpha 1.5, docs/ecology.md): Pflanzen wachsen aus gebuchten Ressourcen, tote Biomasse zerfällt.
##
## RESSOURCENMODELL (Plan E2): Licht ist ein Energieeintrag (DayNightSystem.light × nutzbare Strahlung). Kohlenstoff
## für neue Biomasse kommt als gebuchter Austausch aus der Luft („gebunden“), Atmung und Zersetzung geben ihn zurück
## („veratmet“, „zersetzt“). Wasser begrenzt das Wachstum über die Bodenfeuchte des Wasserkreislaufs (dessen
## Verdunstung über bewachsenem Land gilt als Transpiration – keine zweite Wasserbuchung). Neu sind zwei Raster von
## 2 × 2 m: pflanzenverfügbarer Stickstoff „N“ (Stellvertreter aller Nährstoffe) und Streu (tote Biomasse, mit ihrem
## Stickstoff). Jede Mengenänderung ist gebucht; audit() prüft beide Bilanzen:
##   Trockenmasse: Bestand jetzt = Bestand am Anfang + gebunden − veratmet − zersetzt − Pilzatmung − geerntet + von außen
##   Stickstoff:   Bestand jetzt = Bestand am Anfang + Eintrag + Bindung (Klee) − Auswaschung − geerntet + von außen − Ausfuhr
## Bestand Trockenmasse = lebende Pflanzen + Früchte + Streu + Samen; Stickstoff = Boden + Pflanzen + Früchte + Streu + Samen.
## (Trockenmasse ebenso − Ausfuhr: Samen und Sporen, die über den Kartenrand getragen werden.)
##
## FRUCHT = NAHRUNGSQUELLE (Plan E4): Die Fruchtmasse einer Pflanze ist die Menge ihrer FoodSource (Frischmasse) –
## dieselbe Zahl, keine Kopie. Was die Wesen davon nehmen, merkt der nächste Schritt als Ernte (Abnahme seit dem
## eigenen letzten Schritt), Wachstum und Abfallen buchen zusätzlich in die Nahrungsbilanz („gewachsen“, „zu Streu“).
##
## ZEIT: Schritte im festen Raster der Simulationszeit – unabhängig von der Bildrate, gleich nach Speichern und Laden.
## Raten gelten je Biotag (ecology.json): ein Spieltag = bio_per_day Biotage. Seit AP9 ist jede Spielstunde in
## `slots_per_hour` Abschnitte geteilt: im Abschnitt k rechnen die Pflanzen mit ID mod slots_per_hour = k ihren
## Stundenschritt, und ein Streifen von Bodenzeilen seinen Bodenschritt – die Arbeit verteilt sich über die Stunde.
## FERNSIMULATION (Plan E10, Muss 9): Pflanzen, in deren Nähe (`near_radius_m`) kein Wesen ist, sammeln Stunden und rechnen
## alle `far_step_h` Stunden einen Schritt über die ganze Zeit – gleiche Formeln, gleiche Bilanz, Licht als Mittel der Stunden.
##
## VERMEHRUNG (Plan E7, AP5): Samen und Sporen sind reale Masse in einer Samenbank je Rasterzelle (Art → kg). Sie
## stammen aus abfallender Frucht (Anteil `seed.frac_of_fruit` der Fruchtmasse, mit dem Stickstoffgehalt der Frucht),
## fallen unter die Mutterpflanze und in die Nachbarzellen oder fliegen mit dem Wind (Sporen). In der Samenbank verlieren
## sie Keimfähigkeit (→ Streu); sie keimen nach Jahreszeit, Wärme, Feuchte und Platz zu Keimlingen. Ausläufer setzen aus
## der Reserve einer reifen Pflanze eine Tochterpflanze in eine Nachbarzelle. Was den Kartenrand verlässt, ist als
## Ausfuhr gebucht. Nahrungsquellen neuer Pflanzen legt das Modul an, sobald sie zum ersten Mal Frucht bilden (food_factory).
##
## Das Modell kennt die Welt nicht: Licht, Temperatur, Feuchte und Jahreszeit kommen über Callables (env_*), die das
## Modul ecology.plants setzt; Tests setzen eigene.

const STATIC := "statisch"
const CYCLE := "kreislauf"
const PROFILES := [STATIC, CYCLE]
const SEASONS := ["Frühling", "Sommer", "Herbst", "Winter"]
const PARTS := ["leaf", "wood", "root", "reserve"]
const PART_LABEL := {"leaf": "Blätter", "wood": "Holz", "root": "Wurzel", "reserve": "Reserve", "fruit": "Frucht"}
const BOOK_KEYS := ["fixed", "respired", "decomposed", "harvested_dm", "added_dm", "to_litter_dm", "fruit_grown_dm",
	"n_dep", "n_leach", "n_harvested", "n_added", "n_uptake", "n_mineral", "respired_fungi", "fungal_uptake",
	"seed_dm", "seed_lost_dm", "exported_dm", "n_exported", "germinated", "runners", "died", "n_fix", "n_to_tree", "n_from_tree", "n_returned", "fiber_dm",
	"grazed_dm", "dung_dm", "carcass_dm"]
const PHASES := {"austrieb": "Austrieb", "bluete": "Blüte", "frucht": "Frucht", "laubfall": "Laubfall", "ruhe": "Winterruhe", "trockenruhe": "Trockenruhe", "wachstum": "Wachstum",
	"myzel": "nur Myzel", "fruchtkoerper": "Fruchtkörper"}
const KIND_PLANT := "pflanze"
const KIND_FUNGUS := "pilz"

var p: Dictionary = {}
var profile: String = STATIC
var grid_m: float = 2.0
var gw: int = 0
var gh: int = 0
var cell_area: float = 4.0
var map_w_m: float = 0.0
var map_d_m: float = 0.0
var soil_n := PackedFloat64Array()       # kg N je Rasterzelle
var litter := PackedFloat64Array()       # kg Trockenmasse je Rasterzelle
var litter_n := PackedFloat64Array()     # kg N in der Streu je Rasterzelle
var plants: Dictionary = {}              # id -> Plant
var next_id: int = 1
var hour_s: float = 25.0                 # Spielstunde in Sekunden Simulationszeit
var bio_per_day: float = 1.0             # Biotage je Spieltag
var done_slot: int = -1                  # letzter gerechneter Abschnitt (Index aus der Simulationszeit)
var slots_per_h: int = 12                # Abschnitte je Spielstunde (ecology.json → slots_per_hour)
var steps: int = 0                       # gerechnete Spielstunden
var near := PackedByteArray()            # Nahbereich je Block (near_block_m): 1 = ein Wesen in der Nähe; leer = alles nah
var nbw: int = 0
var nbh: int = 0
var env_near_points: Callable            # () → Array[Vector3]: Orte, um die voll gerechnet wird (lebende Wesen); ohne = alles nah
var far_steps: int = 0                   # gesparte Einzelschritte (Messwert)
var _cell_ids: Dictionary = {}           # Rasterzelle → Pflanzen-IDs (Lichtkonkurrenz); neu aufgebaut, wenn _idx_dirty
var _idx_dirty: bool = true
var _buckets: Array = []                 # Abschnitt → Pflanzen-IDs (aufsteigend); mit dem Zellindex neu aufgebaut
var _occ_cache: Dictionary = {}          # Belegung je Rasterzelle (siehe _occupancy); gilt, bis eine Pflanze dazukommt oder stirbt
var _occ_dirty: bool = true
var book: Dictionary = {}
var start_dm: float = 0.0
var start_n: float = 0.0
var errors: Array = []
var seeds: Dictionary = {}               # Rasterzelle → {Art: kg Samen bzw. Sporen}
var germ_boost: Dictionary = {}          # Alpha 1.11: Rasterzelle → Keimfaktor eines vorbereiteten Feldes (FarmSystem; nicht gespeichert)
var land := PackedFloat32Array()         # Landanteil je Rasterzelle (aus der Ausgangslage der Karte; nicht gespeichert)
var rng := RandomNumberGenerator.new()   # eigener Zufallsstrom (Verbreitung durch Wind, Keimung, Ausläufer)
var died_by: Dictionary = {}             # Todesursache → Anzahl
## AP11 (M11, E8): Sandbox-Modus – nur ausdrücklich eingeschaltet; jede Ergänzung sichtbar, gebucht und protokolliert.
## Im Spielstand nur, wenn er je eingeschaltet war (Spielstände ohne Sandbox bleiben unverändert).
var sandbox: bool = false
var sandbox_log: Array = []              # [{t, kind, species, kg, dm, n, cell, pos, plant, text}] – wird nie gekürzt
## Legt die Nahrungsquelle einer Pflanze an, die zum ersten Mal Frucht bildet: food_factory(pl) → FoodSource (oder null)
var food_factory: Callable
var env_wind: Callable                   # () → Vector2: Windbewegung in x/z [m/s] (wohin der Wind weht)
var env_shade: Callable                  # (pos) → 0…1: Lichtanteil unter Kronen fremder Objekte (Lebensbaum); ohne = 1

# Umwelt (vom Modul gesetzt). light(t) → 0…1, season(t) → 0…3, season_frac(t) → 0…1 innerhalb der Jahreszeit,
# air_c(pos) → °C, soil_c() → °C, moist(pos) → 0…1 (Bodenfeuchte / Speicher)
var env_light: Callable
var env_season: Callable
var env_season_frac: Callable
var env_air_c: Callable
var env_soil_c: Callable
var env_moist: Callable

var _species_cache: Dictionary = {}
var _food_water: Dictionary = {}         # Excel-Nahrung → Wassergehalt (Frisch ↔ Trockenmasse)


static func load_config() -> Dictionary:
	var f := FileAccess.open("res://data/config/ecology.json", FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if typeof(d) == TYPE_DICTIONARY else {}


## Prüft die Konfiguration (Pflichtwerte, Formen, Arten). Rückgabe: Fehlertexte.
## Alpha 1.5.1 (Plan F2): eine Art ohne Excel-Eintrag ist nur als eigene Art erlaubt („own“: true, mit Namen); ihre Nahrung
## muss es in der Excel (excel_foods) oder unter „foods“ der Konfiguration geben.
static func check(cfg: Dictionary, excel_plants: Dictionary = {}, excel_foods: Dictionary = {}) -> Array:
	var errs: Array = []
	for k in ["grid_m", "step_h", "decomp_step_h", "par_max_w_m2"]:
		if float(cfg.get(k, 0.0)) <= 0.0:
			errs.append("ecology.json: %s muss positiv sein." % k)
	var sbl: Dictionary = cfg.get("sandbox", {}).get("limits_kg", {})
	for k in sbl:
		var lim = sbl[k]
		if not SANDBOX_KINDS.has(k) or typeof(lim) != TYPE_ARRAY or lim.size() != 2 or float(lim[0]) <= 0.0 or float(lim[1]) < float(lim[0]):
			errs.append("ecology.json: Sandbox-Grenze '%s' braucht eine bekannte Ergänzung und [min > 0, max ≥ min]." % k)
	var forms: Dictionary = cfg.get("forms", {})
	for fid in forms:
		var f: Dictionary = forms[fid]
		if str(f.get("kind", KIND_PLANT)) == KIND_FUNGUS:
			for k in ["vmax_per_bioday", "k_litter_kg_m2", "q10", "mycel_max_kg", "fruit_max_kg_dm", "min_living_kg"]:
				if float(f.get(k, -1.0)) < 0.0:
					errs.append("ecology.json: Pilzform '%s' braucht %s ≥ 0." % [fid, k])
			if float(f.get("cue", 0.0)) <= 0.0 or float(f.get("cue", 0.0)) > 1.0:
				errs.append("ecology.json: Pilzform '%s': cue muss in (0, 1] liegen." % fid)
			if float(f.get("mature", {}).get("root", 0.0)) <= 0.0:
				errs.append("ecology.json: Pilzform '%s' braucht ein Startmyzel mature.root > 0." % fid)
			continue
		for k in ["crown_m2", "sla_m2_per_kg", "k_ext", "lue_kg_per_mj", "q10", "fruit_max_kg_dm", "min_living_kg"]:
			if float(f.get(k, -1.0)) < 0.0:
				errs.append("ecology.json: Form '%s' braucht %s ≥ 0." % [fid, k])
		if not (float(f.get("t_min_c", 0.0)) < float(f.get("t_opt_c", 0.0)) and float(f.get("t_opt_c", 0.0)) < float(f.get("t_max_c", 0.0))):
			errs.append("ecology.json: Form '%s' braucht t_min_c < t_opt_c < t_max_c." % fid)
		for s in SEASONS:
			var a: Dictionary = f.get("alloc", {}).get(s, {})
			var sum := 0.0
			for part in PARTS + ["fruit", "seed"]:
				sum += float(a.get(part, 0.0))
			if absf(sum - 1.0) > 1e-6:
				errs.append("ecology.json: Form '%s', Verteilung im %s ergibt %.3f statt 1." % [fid, s, sum])
	for sid in cfg.get("species", {}):
		var sp: Dictionary = cfg["species"][sid]
		if not forms.has(str(sp.get("form", ""))):
			errs.append("ecology.json: Art '%s' hat die unbekannte Form '%s'." % [sid, str(sp.get("form", ""))])
		var own := bool(sp.get("own", false))
		if not excel_plants.is_empty() and not excel_plants.has(str(sid)) and not own:
			errs.append("ecology.json: Art '%s' gibt es in den Excel-Pflanzen nicht." % sid)
		if own and (str(sp.get("name", "")) == "" or excel_plants.has(str(sid))):
			errs.append("ecology.json: eigene Art '%s' braucht einen Namen und darf keine Excel-Nummer tragen." % sid)
		var fid := str(sp.get("food_id", ""))
		if fid != "" and not excel_foods.is_empty() and not excel_foods.has(fid) and not (cfg.get("foods", {}) as Dictionary).has(fid):
			errs.append("ecology.json: Art '%s' nennt die unbekannte Nahrung '%s'." % [sid, fid])
	for fid in cfg.get("foods", {}):
		if str(fid).begins_with("_"):
			continue
		var fd: Dictionary = cfg["foods"][fid]
		if excel_foods.has(str(fid)):
			errs.append("ecology.json: eigene Nahrung '%s' trägt eine Excel-Nummer." % fid)
		if str(fd.get("name", "")) == "" or float(fd.get("nutrition", -1.0)) < 0.0 or float(fd.get("water_content", -1.0)) < 0.0 or float(fd.get("water_content", 1.0)) >= 1.0:
			errs.append("ecology.json: eigene Nahrung '%s' braucht Namen, Nährwert ≥ 0 und Wassergehalt in [0, 1)." % fid)
	return errs


## Übersicht „importiert / darstellbar / spielbar“ (Roadmap 1.5 Muss 2) für alle Excel-Pflanzen:
## [{id, name, typ, importiert, darstellbar ("eigenes Modell X" / "Modell X (ersatzweise)" / ""), spielbar, form, grund}]
## Darstellbar: ein Modell des Pflanzengenerators gehört der Art (PlantGenerator.KINDS) oder ein Generator-Standort wird
## über spot_species zu dieser Art. Spielbar: die Art steht in der Artentabelle.
static func overview(cfg: Dictionary, excel_plants: Dictionary) -> Array:
	var own := {}
	for kind in PlantGenerator.KINDS:
		own[str(PlantGenerator.KINDS[kind]["excel_id"])] = str(kind)
	var subst := {}
	var ss: Dictionary = cfg.get("spot_species", {})
	for kind in ss:
		if str(kind).begins_with("_"):
			continue
		var m: Dictionary = ss[kind]
		var names: Array = [str(m.get("default", ""))]
		for b in m.get("by_biome", {}):
			names.append(str(m["by_biome"][b]))
		for b in m.get("mix", {}):
			names.append_array((m["mix"][b] as Dictionary).keys())
		for n in names:
			if n != "" and not own.has(n) and not subst.has(n):
				subst[n] = str(kind)
	var ids := excel_plants.keys()
	ids.sort()
	var out: Array = []
	var spc: Dictionary = cfg.get("species", {})
	var np: Dictionary = cfg.get("not_playable", {})
	for sid in ids:
		var e: Dictionary = excel_plants[sid]
		var shown := ""
		if own.has(sid):
			shown = "eigenes Modell „%s“" % own[sid]
		elif subst.has(sid):
			shown = "Modell „%s“ (ersatzweise)" % subst[sid]
		var playable := spc.has(sid)
		out.append({"id": sid, "name": str(e.get("name", sid)), "typ": str(e.get("type", "")), "importiert": true, "darstellbar": shown,
			"spielbar": playable, "form": str(spc[sid].get("form", "")) if playable else "",
			"grund": str(spc[sid].get("_note", "")) if playable else str(np.get(sid, "nicht in der Artentabelle"))})
	return out


## Alpha 1.5.1 (Plan F2): Übersicht der eigenen Arten ohne Excel-Eintrag (Wildgetreide, Wildkohl, Frühkraut) – gleiche Spalten
## wie overview(), „importiert“ = nein (eigene Art), Modell aus der Artentabelle („model“).
static func own_overview(cfg: Dictionary, excel_plants: Dictionary) -> Array:
	var out: Array = []
	var spc: Dictionary = cfg.get("species", {})
	var own_ids: Array = []
	for sid in spc:
		if bool((spc[sid] as Dictionary).get("own", false)) and not excel_plants.has(sid):
			own_ids.append(sid)
	own_ids.sort()
	for sid in own_ids:
		var sp: Dictionary = spc[sid]
		out.append({"id": sid, "name": str(sp.get("name", sid)), "typ": "eigene Art", "importiert": false,
			"darstellbar": "Modell „%s“ (ersatzweise)" % str(sp.get("model", "")) if str(sp.get("model", "")) != "" else "",
			"spielbar": true, "form": str(sp.get("form", "")), "grund": str(sp.get("_note", ""))})
	return out


func setup(cfg: Dictionary, p_profile: String, size_x_m: float, size_z_m: float, p_hour_s: float, p_bio_per_day: float) -> void:
	p = cfg
	profile = p_profile if p_profile in PROFILES else STATIC
	grid_m = float(p.get("grid_m", 2.0))
	cell_area = grid_m * grid_m
	map_w_m = size_x_m
	map_d_m = size_z_m
	gw = maxi(1, int(ceil(size_x_m / grid_m)))
	gh = maxi(1, int(ceil(size_z_m / grid_m)))
	hour_s = p_hour_s
	bio_per_day = p_bio_per_day
	soil_n = PackedFloat64Array()
	litter = PackedFloat64Array()
	litter_n = PackedFloat64Array()
	plants.clear()
	next_id = 1
	done_slot = -1
	slots_per_h = maxi(1, int(p.get("slots_per_hour", 12)))
	steps = 0
	far_steps = 0
	var nb := float(p.get("near_block_m", 8.0))
	nbw = maxi(1, int(ceil(size_x_m / nb)))
	nbh = maxi(1, int(ceil(size_z_m / nb)))
	near = PackedByteArray()
	_cell_ids.clear()
	_idx_dirty = true
	_occ_dirty = true
	book.clear()
	for k in BOOK_KEYS:
		book[k] = 0.0
	_species_cache.clear()
	errors.clear()
	seeds.clear()
	died_by.clear()
	land = PackedFloat32Array()


func enabled() -> bool:
	return profile == CYCLE


## Landanteil je Rasterzelle: land_at(gx, gz) → 0…1 (Anteil der Spalten ohne Wasser in der Ausgangslage).
## Ohne Angabe ist alles Land. Wird beim neuen Spiel und beim Laden gleich berechnet (nicht gespeichert).
func set_land(land_at: Callable) -> void:
	land.resize(gw * gh)
	for gz in gh:
		for gx in gw:
			land[gx + gz * gw] = clampf(float(land_at.call(gx, gz)), 0.0, 1.0) if land_at.is_valid() else 1.0


func land_of(i: int) -> float:
	return land[i] if i < land.size() else 1.0


## Startzustand des Bodens: Nährstoff und Streu je Rasterzelle nach Biom, anteilig der Landfläche.
## biome_at(x_m, z_m) → Biomname ("" = keins). set_land vorher (sonst alles Land).
func init_soil(biome_at: Callable) -> void:
	var sc: Dictionary = p.get("soil", {})
	var n_def := float(sc.get("n_start_kg_m2", 0.008))
	var l_def := float(sc.get("litter_start_kg_m2", 0.25))
	var nb: Dictionary = sc.get("n_start_by_biome", {})
	var lb: Dictionary = sc.get("litter_start_by_biome", {})
	var lnf := float(sc.get("litter_n_frac", 0.012))
	var n := gw * gh
	soil_n.resize(n)
	litter.resize(n)
	litter_n.resize(n)
	for gz in gh:
		for gx in gw:
			var i := gx + gz * gw
			var b := str(biome_at.call((float(gx) + 0.5) * grid_m, (float(gz) + 0.5) * grid_m)) if biome_at.is_valid() else ""
			var area := _cell_area_at(gx, gz) * land_of(i)
			soil_n[i] = float(nb.get(b, n_def)) * area
			litter[i] = float(lb.get(b, l_def)) * area
			litter_n[i] = litter[i] * lnf


## Fläche einer Rasterzelle innerhalb der Karte (Randzellen können kleiner sein).
func _cell_area_at(gx: int, gz: int) -> float:
	var w := minf(grid_m, map_w_m - float(gx) * grid_m)
	var d := minf(grid_m, map_d_m - float(gz) * grid_m)
	return maxf(0.0, w) * maxf(0.0, d)


func cell_of(pos: Vector3) -> int:
	var gx := clampi(int(floor(pos.x / grid_m)), 0, gw - 1)
	var gz := clampi(int(floor(pos.z / grid_m)), 0, gh - 1)
	return gx + gz * gw


# ── Arten ───────────────────────────────────────

## Vollständige Werte einer Art: Form + aus Excel abgeleitete Werte + eigene Überschreibungen.
func species(sid: String, excel: Dictionary = {}) -> Dictionary:
	if _species_cache.has(sid):
		return _species_cache[sid]
	var spc: Dictionary = p.get("species", {}).get(sid, {})
	if spc.is_empty():
		return {}
	var out: Dictionary = (p.get("forms", {}).get(str(spc.get("form", "")), {}) as Dictionary).duplicate(true)
	var mod: Dictionary = p.get("excel_modifiers", {})
	if not excel.is_empty():
		if str(out.get("kind", KIND_PLANT)) == KIND_FUNGUS:
			out["vmax_per_bioday"] = float(out.get("vmax_per_bioday", 0.05)) * float(excel.get("growth_rate", 1.0))
		else:
			out["lue_kg_per_mj"] = float(out.get("lue_kg_per_mj", 0.002)) * float(excel.get("growth_rate", 1.0))
		var wilt := float(mod.get("wilt_base", 0.1)) + float(mod.get("wilt_per_water_need", 0.2)) * float(excel.get("water_need", 0.5))
		out["water_wilt"] = wilt
		out["water_crit"] = wilt + float(mod.get("water_span", 0.3))
		out["light_need"] = float(excel.get("light_need", 0.7))
		out["name"] = str(excel.get("name", sid))
	for k in spc:
		if not str(k).begins_with("_") and k != "form":
			out[k] = spc[k]
	out["id"] = sid
	out["form"] = str(spc.get("form", ""))
	out.get_or_add("kind", KIND_PLANT)
	out.get_or_add("water_wilt", 0.2)
	out.get_or_add("water_crit", 0.5)
	out.get_or_add("name", sid)
	_species_cache[sid] = out
	return out


func set_food_water(food_id: String, water: float) -> void:
	_food_water[food_id] = clampf(water, 0.0, 0.95)


func fresh_per_dm(sp: Dictionary) -> float:
	return 1.0 / (1.0 - float(_food_water.get(str(sp.get("food_id", "")), 0.0)))


# ── Pflanzen anlegen ────────────────────────────

## Neue Pflanze (reif, ausgewachsen mit Streuung; Blätter nach der Jahreszeit `season`). Biomasse und Stickstoff kommen in den Anfangsbestand
## (wird mit begin_balance festgehalten). Die Frucht steht in der gebundenen Nahrungsquelle.
func add_plant(sid: String, pos: Vector3, col: Vector2i, rng: RandomNumberGenerator, food: FoodSource = null, stage: String = "reif", season: int = 1) -> Plant:
	var sp := species(sid)
	if sp.is_empty():
		return null
	var pl := Plant.new()
	pl.id = next_id
	next_id += 1
	pl.species = sid
	pl.position = pos
	pl.col = col
	pl.cell = cell_of(pos)
	pl.stage = stage
	var spread := float(sp.get("start_spread", 0.25))
	var mat: Dictionary = sp.get("mature", {})
	var nf: Dictionary = sp.get("n_frac", {})
	var leaf_f := float(sp.get("start_leaf_by_season", {}).get(SEASONS[clampi(season, 0, 3)], 1.0))
	for part in PARTS:
		var v := float(mat.get(part, 0.0)) * (1.0 + rng.randf_range(-spread, spread))
		if part == "leaf":
			v *= leaf_f
		pl.set(part, v)
		pl.n += v * float(nf.get(part, 0.0))
	pl.age_d = 365.0 * rng.randf_range(2.0, 8.0)
	if food != null:
		pl.food_id = food.id
		pl.fruit_seen_kg = food.amount_kg
	plants[pl.id] = pl
	_idx_dirty = true
	_occ_dirty = true
	return pl


# ── Bilanz ──────────────────────────────────────

func fruit_dm(pl: Plant, foods: Dictionary) -> float:
	if pl.food_id == 0 or not foods.has(pl.food_id):
		return 0.0
	return (foods[pl.food_id] as FoodSource).amount_kg / fresh_per_dm(species(pl.species))


func totals(foods: Dictionary) -> Dictionary:
	var live := 0.0
	var fruit := 0.0
	var pn := 0.0
	var fn := 0.0
	for id in plants:
		var pl: Plant = plants[id]
		live += pl.living_dm()
		pn += pl.n
		var fd := fruit_dm(pl, foods)
		fruit += fd
		fn += fd * float(species(pl.species).get("n_frac", {}).get("fruit", 0.0))
	var lit := 0.0
	var ln := 0.0
	var sn := 0.0
	for i in litter.size():
		lit += litter[i]
		ln += litter_n[i]
		sn += soil_n[i]
	var sd := 0.0
	var sdn := 0.0
	for c in seeds:
		var bank: Dictionary = seeds[c]
		for sid in bank:
			sd += float(bank[sid])
			sdn += float(bank[sid]) * float(species(str(sid)).get("n_frac", {}).get("fruit", 0.0))
	return {"plants_dm": live, "fruit_dm": fruit, "litter_dm": lit, "seeds_dm": sd, "dm": live + fruit + lit + sd,
		"soil_n": sn, "plant_n": pn, "fruit_n": fn, "litter_n": ln, "seeds_n": sdn, "n": sn + pn + fn + ln + sdn}


## Hält den Anfangsbestand fest (nach dem Anlegen von Boden und Pflanzen).
func begin_balance(foods: Dictionary) -> void:
	var t := totals(foods)
	start_dm = float(t["dm"])
	start_n = float(t["n"])


## Abweichungen beider Bilanzen [kg]; noch nicht gebuchte Ernte (seit dem letzten Schritt) zählt mit.
func balance(foods: Dictionary) -> Dictionary:
	var t := totals(foods)
	var pend := _pending_harvest(foods)
	var exp_dm := start_dm + float(book["fixed"]) - float(book["respired"]) - float(book["decomposed"]) - float(book["respired_fungi"]) - float(book["harvested_dm"]) + float(book["added_dm"]) - float(book["exported_dm"]) + float(pend["dm"])
	var exp_n := start_n + float(book["n_dep"]) + float(book["n_fix"]) - float(book["n_leach"]) - float(book["n_harvested"]) + float(book["n_added"]) - float(book["n_exported"]) + float(pend["n"]) - float(book["n_to_tree"]) + float(book["n_from_tree"]) + float(book["n_returned"])
	return {"dm_err": float(t["dm"]) - exp_dm, "n_err": float(t["n"]) - exp_n, "dm": t["dm"], "n": t["n"], "totals": t}


func _pending_harvest(foods: Dictionary) -> Dictionary:
	var dm := 0.0
	var n := 0.0
	for id in plants:
		var pl: Plant = plants[id]
		if pl.food_id == 0:
			continue
		var sp := species(pl.species)
		var amount := (foods[pl.food_id] as FoodSource).amount_kg if foods.has(pl.food_id) else 0.0
		var d := (amount - pl.fruit_seen_kg) / fresh_per_dm(sp)
		dm += d
		n += d * float(sp.get("n_frac", {}).get("fruit", 0.0))
	return {"dm": dm, "n": n}


## Bucht Änderungen der Fruchtmenge seit dem letzten eigenen Schritt: Abnahme = Ernte durch die Wesen,
## Zunahme = Zufuhr von außen (Testoption „Nachfüllen“, Göttermenü).
func sync_fruit(foods: Dictionary) -> void:
	for id in plants:
		_sync_one(plants[id], foods)


func _sync_one(pl: Plant, foods: Dictionary) -> void:
	if true:
		if pl.food_id == 0:
			return
		var amount := (foods[pl.food_id] as FoodSource).amount_kg if foods.has(pl.food_id) else 0.0
		var dfresh := amount - pl.fruit_seen_kg
		if absf(dfresh) <= 0.0:
			return
		var sp := species(pl.species)
		var ddm := dfresh / fresh_per_dm(sp)
		var dn := ddm * float(sp.get("n_frac", {}).get("fruit", 0.0))
		if ddm < 0.0:
			book["harvested_dm"] += -ddm
			book["n_harvested"] += -dn
		else:
			book["added_dm"] += ddm
			book["n_added"] += dn
		pl.fruit_seen_kg = amount
		if not foods.has(pl.food_id):
			pl.food_id = 0          # Nahrungsquelle entfernt (Göttermenü): ihre Frucht ist als entnommen gebucht


# ── Takt ────────────────────────────────────────

## Rechnet alle bis `now` fälligen Abschnitte. Rückgabe: Anzahl der dabei abgeschlossenen Spielstunden.
func run_due(now: float, foods: Dictionary, ledger: ResourceLedger) -> int:
	if not enabled() or hour_s <= 0.0:
		return 0
	var slot_s := slot_seconds()
	var cur := int(floor(now / slot_s))
	if done_slot < 0:
		done_slot = cur
		_update_near()
		return 0
	var n := 0
	while done_slot < cur:
		done_slot += 1
		n += _slot(done_slot, slot_s, foods, ledger)
	return n


func slot_seconds() -> float:
	return hour_s * float(p.get("step_h", 1.0)) / float(slots_per_h)


## Ein Abschnitt s: Nahbereich zu Beginn jeder Stunde, Pflanzen des Abschnitts, Bodenstreifen alle decomp_step_h Stunden,
## Aufräumen einmal je Bodenzyklus. Rückgabe 1, wenn damit eine Spielstunde abgeschlossen ist.
func _slot(s: int, slot_s: float, foods: Dictionary, ledger: ResourceLedger) -> int:
	var k := s % slots_per_h
	if k == 0:
		_update_near()
	_step_bucket(k, float(s + 1) * slot_s, foods, ledger)
	var dh := maxi(1, int(round(float(p.get("decomp_step_h", 6.0)))))
	var off := s % (dh * slots_per_h)
	if off % dh == 0:
		var band := off / dh
		step_soil(float(dh), band, slots_per_h)
		step_seeds(float(s + 1) * slot_s, float(dh), band, slots_per_h)
	if off == 0:
		_cleanup(foods)
	if k == slots_per_h - 1:
		steps += 1
		return 1
	return 0


## Nahbereich aus den Orten der Wesen (je Block near_block_m, Umkreis near_radius_m). Ohne Quelle: alles nah.
func _update_near() -> void:
	if not env_near_points.is_valid():
		near = PackedByteArray()
		return
	near.resize(nbw * nbh)
	near.fill(0)
	var nb := float(p.get("near_block_m", 8.0))
	var r := int(ceil(float(p.get("near_radius_m", 40.0)) / nb))
	for q in env_near_points.call():
		var pos: Vector3 = q
		var bx := int(floor(pos.x / nb))
		var bz := int(floor(pos.z / nb))
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var x := bx + dx
				var z := bz + dz
				if x >= 0 and z >= 0 and x < nbw and z < nbh and dx * dx + dz * dz <= r * r + r:
					near[x + z * nbw] = 1


func is_near(pos: Vector3) -> bool:
	if near.is_empty():
		return true
	var nb := float(p.get("near_block_m", 8.0))
	var x := clampi(int(floor(pos.x / nb)), 0, nbw - 1)
	var z := clampi(int(floor(pos.z / nb)), 0, nbh - 1)
	return near[x + z * nbw] == 1


## Pflanzen eines Abschnitts (ID mod slots_per_h = k): Stundenschritt, fern nur alle far_step_h Stunden über die
## gesammelte Zeit. Reihenfolge je Rasterzelle nach Wurzelmasse (Konkurrenz um Bodenstickstoff, AP6).
func _step_bucket(k: int, t_end: float, foods: Dictionary, ledger: ResourceLedger) -> void:
	if _idx_dirty:
		_rebuild_index()
	var ids: Array = []
	for id in (_buckets[k] if k < _buckets.size() else []):
		if plants.has(id) and (plants[id] as Plant).alive():
			ids.append(id)
	if ids.is_empty():
		return
	ids.sort_custom(func(a, b):
		var pa: Plant = plants[a]
		var pb: Plant = plants[b]
		if pa.cell != pb.cell:
			return pa.cell < pb.cell
		if pa.root != pb.root:
			return pa.root > pb.root
		return a < b)
	var far_h := maxi(1, int(p.get("far_step_h", 6)))
	var env := {}
	for id in ids:
		var pl: Plant = plants[id]
		if not pl.alive():
			continue
		var h := 1 + pl.pend_h
		if not is_near(pl.position):
			if h < far_h:
				pl.pend_h = h
				far_steps += 1
				continue
		pl.pend_h = 0
		if not env.has(h):
			env[h] = _env_for(t_end, h)
		var e: Dictionary = env[h]
		_sync_one(pl, foods)
		if str(species(pl.species).get("kind", KIND_PLANT)) == KIND_FUNGUS:
			_grow_fungus(pl, float(e["bio"]), str(e["sname"]), foods, ledger)
		else:
			var tree: float = env_shade.call(pl.position) if env_shade.is_valid() else 1.0
			_grow(pl, float(e["bio"]), float(e["par_mj"]) * shade_of(pl) * tree, str(e["sname"]), float(e["sfrac"]), foods, ledger)


## Umwelt eines Schritts über h Spielstunden, der zur Zeit t_end endet: Licht als Mittel der Stundenmitten.
func _env_for(t_end: float, h: int) -> Dictionary:
	var bio := float(h) / 24.0 * bio_per_day
	var light := 0.0
	for i in h:
		var tm := t_end - (float(i) + 0.5) * hour_s
		light += env_light.call(tm) if env_light.is_valid() else 0.5
	light /= float(h)
	var season: int = env_season.call(t_end) if env_season.is_valid() else 1
	var sfrac: float = env_season_frac.call(t_end) if env_season_frac.is_valid() else 0.5
	var secs := float(h) * 3600.0 * bio_per_day
	return {"bio": bio, "par_mj": float(p.get("par_max_w_m2", 450.0)) * light * secs / 1.0e6, "sname": SEASONS[clampi(season, 0, 3)], "sfrac": sfrac}


## Kompatibilität für Werkzeuge und Prüfungen: alle Pflanzen sofort einen Schritt über step_h Stunden (ohne Abschnitte).
func step_plants(t: float, step_h: float, foods: Dictionary, ledger: ResourceLedger) -> void:
	var e := _env_for(t, maxi(1, int(round(step_h))))
	var ids := plants.keys()
	ids.sort()
	for id in ids:
		var pl: Plant = plants[id]
		if not pl.alive():
			continue
		_sync_one(pl, foods)
		if str(species(pl.species).get("kind", KIND_PLANT)) == KIND_FUNGUS:
			_grow_fungus(pl, float(e["bio"]), str(e["sname"]), foods, ledger)
		else:
			_grow(pl, float(e["bio"]), float(e["par_mj"]) * shade_of(pl), str(e["sname"]), float(e["sfrac"]), foods, ledger)


## Lichtkonkurrenz (AP6): in jeder Rasterzelle beschatten höhere Pflanzen niedrigere. Lichtanteil einer Pflanze =
## e^(−k · Blattflächenindex aller höheren Pflanzen der Zelle) (Beer-Lambert über der Zellfläche). Höhe ~ (Holz + Blätter)^(1/3)
## relativ zur ausgewachsenen Größe der Art × `height_m`.
func shade_of(pl: Plant) -> float:
	if _idx_dirty:
		_rebuild_index()
	var lst: Array = _cell_ids.get(pl.cell, [])
	if lst.size() < 2:
		return 1.0
	var h0 := plant_height(pl)
	var area := maxf(0.25, _cell_area_at(pl.cell % gw, pl.cell / gw) * land_of(pl.cell))
	var lai := 0.0
	for id in lst:
		if int(id) == pl.id:
			continue
		var q: Plant = plants.get(id, null)
		if q == null or not q.alive() or q.leaf <= 0.0:
			continue
		var hq := plant_height(q)
		if hq > h0 or (hq == h0 and int(id) < pl.id):
			lai += q.leaf * float(species(q.species).get("sla_m2_per_kg", 12.0)) / area
	if lai <= 0.0:
		return 1.0
	return exp(-float(species(pl.species).get("k_ext", 0.6)) * lai)


func _rebuild_index() -> void:
	_cell_ids.clear()
	_buckets.clear()
	for k in slots_per_h:
		_buckets.append([])
	var ids := plants.keys()
	ids.sort()
	for id in ids:
		var pl: Plant = plants[id]
		(_buckets[int(id) % slots_per_h] as Array).append(id)
		if str(species(pl.species).get("kind", KIND_PLANT)) == KIND_FUNGUS:
			continue
		if not _cell_ids.has(pl.cell):
			_cell_ids[pl.cell] = []
		(_cell_ids[pl.cell] as Array).append(id)
	_idx_dirty = false


## Für Prüfungen: Lichtanteile aller Pflanzen unter 1 (ID → Faktor).
func _canopy_shade() -> Dictionary:
	var out := {}
	for id in plants:
		var pl: Plant = plants[id]
		if pl.alive() and str(species(pl.species).get("kind", KIND_PLANT)) != KIND_FUNGUS:
			var f := shade_of(pl)
			if f < 1.0:
				out[id] = f
	return out


## Für Prüfungen: Reihenfolge der Pflanzen einer Zelle nach Wurzelmasse (wie in _step_bucket).
func _step_order() -> Array:
	var ids := plants.keys()
	ids.sort_custom(func(a, b):
		var pa: Plant = plants[a]
		var pb: Plant = plants[b]
		if pa.cell != pb.cell:
			return pa.cell < pb.cell
		if pa.root != pb.root:
			return pa.root > pb.root
		return a < b)
	return ids


## Höhe einer Pflanze [m]: `height_m` der Art × ((Holz + Blätter) / ausgewachsen)^(1/3).
func plant_height(pl: Plant) -> float:
	var sp := species(pl.species)
	var mat: Dictionary = sp.get("mature", {})
	var full := maxf(1e-6, float(mat.get("wood", 0.0)) + float(mat.get("leaf", 0.0)))
	return float(sp.get("height_m", 1.0)) * pow(clampf((pl.wood + pl.leaf) / full, 0.0, 8.0), 1.0 / 3.0)


## Platzbedarf einer Pflanze [m²]: `space_m2` der Art × Größe (^(2/3)), Keimlinge mindestens 2 % davon.
func plant_space(pl: Plant) -> float:
	var sp := species(pl.species)
	var mat: Dictionary = sp.get("mature", {})
	var full := maxf(1e-6, float(mat.get("wood", 0.0)) + float(mat.get("leaf", 0.0)) + float(mat.get("root", 0.0)))
	var f := clampf((pl.wood + pl.leaf + pl.root) / full, 0.0, 1.0)
	return float(sp.get("space_m2", 1.5)) * maxf(0.02, pow(f, 2.0 / 3.0))


func _grow(pl: Plant, bio: float, par_mj: float, sname: String, sfrac: float, foods: Dictionary, ledger: ResourceLedger) -> void:
	var sp := species(pl.species)
	var t_c: float = env_air_c.call(pl.position) if env_air_c.is_valid() else 15.0
	var moist: float = env_moist.call(pl.position) if env_moist.is_valid() else 1.0
	var nf: Dictionary = sp.get("n_frac", {})
	pl.age_d += bio
	var winter := sname == "Winter"
	# Faktoren
	var f_t := temp_factor(t_c, sp)
	var f_w := clampf((moist - float(sp["water_wilt"])) / maxf(1e-6, float(sp["water_crit"]) - float(sp["water_wilt"])), 0.0, 1.0)
	# Alpha 1.11 (Plan T35): Sträucher werfen in der Dürre ihr Laub ab und ruhen, wie im Winter; ohne Blätter verdunsten sie kaum
	var dry_fall := float(sp.get("drought_leaf_fall_per_bioday", 0.0))
	pl.dormant = bool(sp.get("deciduous", false)) and pl.leaf <= 1e-9 and (winter or (dry_fall > 0.0 and f_w < 0.2 and pl.wood > 0.0))
	var lai := pl.leaf * float(sp.get("sla_m2_per_kg", 12.0)) / maxf(1e-6, float(sp.get("crown_m2", 1.0)))
	var absorbed := 1.0 - exp(-float(sp.get("k_ext", 0.6)) * lai)
	var gross := float(sp.get("lue_kg_per_mj", 0.002)) * par_mj * absorbed * float(sp.get("crown_m2", 1.0)) * f_t * f_w
	# Erhaltungsatmung (Q10, Winterruhe gedämpft)
	var rm: Dictionary = sp.get("rm_per_bioday", {})
	var qf := pow(float(sp.get("q10", 2.0)), (t_c - 20.0) / 10.0)
	if pl.dormant:
		qf *= float(sp.get("winter_rm_factor", 0.5))
	elif sp.has("drought_rm_factor"):          # Alpha 1.11 (T35): im Trockenen fährt die Pflanze ihre Atmung herunter
		qf *= lerpf(float(sp["drought_rm_factor"]), 1.0, f_w)
	var maint := 0.0
	for part in PARTS:
		maint += float(rm.get(part, 0.0)) * float(pl.get(part)) * qf * bio
	# Frühjahrsaustrieb aus der Reserve
	var mat: Dictionary = sp.get("mature", {})
	var leaf_target := leaf_cap(pl, sp, false)
	var sprout := sname == "Frühling" and (dry_fall <= 0.0 or f_w >= 0.2)
	if dry_fall > 0.0 and sname == "Sommer" and f_w > 0.5 and pl.leaf < leaf_target * 0.5:
		sprout = true          # Alpha 1.11 (T35): neuer Austrieb nach dem Regen
	if sprout and pl.leaf < leaf_target and pl.reserve > 0.0 and t_c > float(sp.get("t_min_c", 3.0)):
		var gr0 := float(sp.get("growth_resp", 0.25))
		var mv := minf(pl.reserve * float(sp.get("remob_per_bioday", 0.05)) * bio, (leaf_target - pl.leaf) / (1.0 - gr0))
		pl.reserve -= mv
		pl.leaf += mv * (1.0 - gr0)
		book["respired"] += mv * gr0
	var ws := float(sp.get("wood_sprout_per_bioday", 0.0))
	if ws > 0.0 and sprout and pl.leaf < 0.25 * leaf_target and pl.reserve < 0.02 * pl.wood and t_c > float(sp.get("t_min_c", 3.0)):
		var gr2 := float(sp.get("growth_resp", 0.25))          # Alpha 1.11 (T35): Reserve leer – Austrieb aus der Stärke in Holz und Wurzel
		for part in ["wood", "root"]:
			var mw: float = float(pl.get(part)) * minf(1.0, ws * bio)
			pl.set(part, float(pl.get(part)) - mw)
			pl.leaf += mw * (1.0 - gr2)
			book["respired"] += mw * gr2
	# Alpha 1.5.1 (Plan F3): Geophyten (Frühkraut) bilden im Frühling essbare junge Blätter aus der Reserve
	var hfr := float(sp.get("harvest_from_reserve", {}).get(sname, 0.0))
	if hfr > 0.0 and pl.stage == "reif" and pl.reserve > 0.0 and t_c > float(sp.get("t_min_c", 3.0)) and str(sp.get("food_id", "")) != "":
		var fh: FoodSource = foods.get(pl.food_id, null) if pl.food_id != 0 else null
		if fh == null:
			fh = _make_food(pl, foods)
		if fh != null:
			var gr1 := float(sp.get("growth_resp", 0.25))
			var room_h := maxf(0.0, float(sp.get("fruit_max_kg_dm", 0.0)) - fh.amount_kg / fresh_per_dm(sp))
			var keep := float(mat.get("reserve", 0.0)) * 0.25
			var mv1 := minf(minf(maxf(0.0, pl.reserve - keep) * minf(1.0, hfr * bio), room_h / (1.0 - gr1)), pl.n / maxf(1e-9, (1.0 - gr1) * float(nf.get("fruit", 0.0))) if float(nf.get("fruit", 0.0)) > 0.0 else INF)
			if mv1 > 0.0:
				var dmh := mv1 * (1.0 - gr1)
				pl.reserve -= mv1
				pl.n -= dmh * float(nf.get("fruit", 0.0))
				var fresh_h := dmh * fresh_per_dm(sp)
				fh.amount_kg += fresh_h
				pl.fruit_seen_kg = fh.amount_kg
				ledger.grown_kg += fresh_h
				book["fruit_grown_dm"] += dmh
				book["respired"] += mv1 * gr1
	var net := gross - maint
	if net >= 0.0:
		_allocate(pl, sp, net, gross, maint, bio, sname, foods, ledger)
	else:
		book["fixed"] += gross
		book["respired"] += maint
		var deficit := -net
		if ws > 0.0 and pl.reserve + pl.leaf < deficit:          # Alpha 1.11 (T35): der Strauch zehrt von der Stärke in Holz und Wurzel zugleich, nicht erst die Wurzel auf
			var body := pl.wood + pl.root
			var part_w := minf(deficit - pl.reserve - pl.leaf, body) * pl.wood / maxf(1e-12, body)
			pl.wood -= part_w
			deficit -= part_w
		for part in ["reserve", "leaf", "root", "wood"]:
			var have := float(pl.get(part))
			var take := minf(have, deficit)
			pl.set(part, have - take)
			deficit -= take
			if deficit <= 0.0:
				break
		if deficit > 1e-15:
			book["respired"] -= deficit     # nichts mehr zu veratmen: die Pflanze ist leer
	# Abwurf und Umsatz → Streu
	var lf := float(sp.get("leaf_fall_per_bioday", {}).get(sname, 0.0)) if bool(sp.get("deciduous", false)) else 0.0
	var dry := dry_fall > 0.0 and f_w < 0.2 and not winter
	if dry:
		lf = maxf(lf, dry_fall * (1.0 - f_w / 0.2))
	if lf > 0.0 and pl.leaf > 0.0:
		var fall := pl.leaf * minf(1.0, lf * bio)
		if pl.leaf - fall < (maxf(1e-6, 0.05 * leaf_cap(pl, sp, false)) if dry else 1e-6):
			fall = pl.leaf
		_to_litter(pl, "leaf", fall, float(nf.get("leaf", 0.0)) * (1.0 - float(sp.get("n_resorb", 0.5))))
	var to: Dictionary = sp.get("turnover_per_bioday", {})
	var tq := qf if bool(sp.get("turnover_q10", false)) else 1.0          # Alpha 1.11 (T35): Wurzeln und Holz erneuern sich bei Kälte kaum
	for part in to:
		var amt := float(pl.get(part)) * minf(1.0, float(to[part]) * tq * bio)
		if amt > 0.0:
			_to_litter(pl, part, amt, float(nf.get(part, 0.0)))
	var fdrop := float(sp.get("fruit_drop_per_bioday", {}).get(sname, 0.0))
	if fdrop > 0.0 and pl.food_id != 0 and foods.has(pl.food_id):
		var f: FoodSource = foods[pl.food_id]
		var avail := f.available_kg()
		var drop := minf(avail, f.amount_kg * minf(1.0, fdrop * bio))
		if drop > 0.0:
			_drop_fruit(pl, sp, f, drop, ledger)
	# Schaden: Dürre und Frost (beides nicht in der Winterruhe – ohne Blätter verdunstet der Strauch kaum), Erholung
	if f_w <= 0.0 and (not pl.dormant or (dry_fall > 0.0 and not winter)):
		pl.damage += float(sp.get("drought_damage_per_bioday", 0.02)) * bio * (float(sp.get("drought_rest_factor", 0.35)) if pl.dormant else 1.0)          # Alpha 1.11 (T35): kahl trocknet der Strauch langsamer aus
	if t_c < float(sp.get("frost_c", -18.0)) and not pl.dormant:
		pl.damage += float(sp.get("frost_damage_per_bioday", 0.05)) * bio
	if f_w > 0.5 and (net > 0.0 or dry_fall > 0.0):
		pl.damage = maxf(0.0, pl.damage - float(sp.get("recover_per_bioday", 0.02)) * bio * (1.0 if net > 0.0 else 0.5))          # Alpha 1.11 (T35): auch in der Ruhe, sobald wieder Wasser da ist
	# Lebensstufe und Phase
	var size := size_fraction(pl, sp)
	if pl.stage == "keimling" and size >= 0.1:
		pl.stage = "jung"
	elif pl.stage == "jung" and size >= 0.5:
		pl.stage = "reif"
	pl.phase = _phase(pl, sp, sname, sfrac, foods)
	if sp.has("runner"):
		_runner(pl, sp, bio, sname)
	if pl.damage >= 1.0:
		kill(pl, "Schaden (Dürre oder Frost)", foods, ledger)
	elif pl.living_dm() < min_living(pl, sp):
		kill(pl, "Kohlenstoffmangel (Reserve erschöpft)", foods, ledger)


## Pilz (Plan E6, AP3): das Myzel lebt von der Streu seiner Rasterzelle – keine Photosynthese. Aus der aufgenommenen
## Streu wird der Anteil `cue` Myzel bzw. Fruchtkörper, der Rest veratmet (Pilzatmung). Der Stickstoff der Streu geht
## ins Myzel; was über dem Bedarf des Myzels liegt, wird mineralisiert (Boden), Mangel wird aus dem Boden gedeckt.
## Fruchtkörper sind die Menge der gebundenen Nahrungsquelle; sie bilden sich ab genug Myzel bei Feuchte, je Jahreszeit.
func _grow_fungus(pl: Plant, bio: float, sname: String, foods: Dictionary, ledger: ResourceLedger) -> void:
	var sp := species(pl.species)
	var nf: Dictionary = sp.get("n_frac", {})
	var t_c: float = env_air_c.call(pl.position) if env_air_c.is_valid() else 15.0
	var moist: float = env_moist.call(pl.position) if env_moist.is_valid() else 1.0
	pl.age_d += bio
	var f_t := temp_factor(t_c, sp)
	var f_w := clampf((moist - float(sp["water_wilt"])) / maxf(1e-6, float(sp["water_crit"]) - float(sp["water_wilt"])), 0.0, 1.0)
	pl.dormant = f_t <= 0.0
	var i := pl.cell
	# Das Myzel durchzieht seine Rasterzelle und die Nachbarn im Umkreis forage_cells (Vorgabe 1 → 3 × 3 Zellen)
	var cells := _forage_cells(i, int(sp.get("forage_cells", 1)))
	var area := 0.0
	var lit := 0.0
	for c in cells:
		area += _cell_area_at(c % gw, c / gw)
		lit += litter[c]
	var mm := pl.root
	var uptake := 0.0
	if lit > 0.0 and mm > 0.0:
		uptake = mm * float(sp.get("vmax_per_bioday", 0.05)) * bio * f_t * f_w * lit / (lit + float(sp.get("k_litter_kg_m2", 0.2)) * maxf(area, 1e-6))
		uptake = minf(uptake, 0.5 * lit)
	var n_in := 0.0
	if uptake > 0.0:
		var frac := uptake / lit
		for c in cells:
			var dl := litter[c] * frac
			var dn := litter_n[c] * frac
			litter[c] -= dl
			litter_n[c] -= dn
			n_in += dn
	pl.n += n_in
	book["fungal_uptake"] += uptake
	var cue := float(sp.get("cue", 0.4))
	var assim := uptake * cue
	book["respired_fungi"] += uptake - assim
	var maint := float(sp.get("rm_per_bioday", {}).get("root", 0.0)) * mm * pow(float(sp.get("q10", 2.0)), (t_c - 20.0) / 10.0) * bio
	var net := assim - maint
	var f: FoodSource = foods.get(pl.food_id, null) if pl.food_id != 0 else null
	if net >= 0.0:
		book["respired_fungi"] += maint
		if f == null and mm >= float(sp.get("fruit_threshold_kg", 0.15)) and float(sp.get("fruit_seasons", {}).get(sname, 0.0)) > 0.0:
			f = _make_food(pl, foods)
		var fs := float(sp.get("fruit_seasons", {}).get(sname, 0.0))
		var to_fruit := 0.0
		if f != null and mm >= float(sp.get("fruit_threshold_kg", 0.15)) and moist >= float(sp.get("fruit_min_moist", 0.45)) and fs > 0.0:
			var room_f := maxf(0.0, float(sp.get("fruit_max_kg_dm", 0.4)) - f.amount_kg / fresh_per_dm(sp))
			to_fruit = minf(net * float(sp.get("fruit_alloc", 0.5)) * fs, room_f)
		var to_mycel := minf(net - to_fruit, maxf(0.0, float(sp.get("mycel_max_kg", 1.0)) - mm))
		# Stickstoff für den Zuwachs: freier N des Myzels, sonst aus dem Boden (Immobilisierung), sonst weniger Zuwachs
		var need := to_mycel * float(nf.get("root", 0.03)) + to_fruit * float(nf.get("fruit", 0.035))
		var free_n := pl.n - mm * float(nf.get("root", 0.03))
		if need > free_n:
			var take := minf(need - free_n, maxf(0.0, soil_n[i]) * minf(1.0, 0.05 * bio))
			soil_n[i] -= take
			pl.n += take
			book["n_uptake"] += take
			free_n += take
			if need > free_n and need > 0.0:
				var sc := maxf(0.0, free_n) / need
				to_mycel *= sc
				to_fruit *= sc
		pl.root += to_mycel
		if to_fruit > 0.0:
			var fresh := to_fruit * fresh_per_dm(sp)
			pl.n -= to_fruit * float(nf.get("fruit", 0.035))
			f.amount_kg += fresh
			pl.fruit_seen_kg = f.amount_kg
			ledger.grown_kg += fresh
			book["fruit_grown_dm"] += to_fruit
		book["respired_fungi"] += net - to_mycel - to_fruit      # Überschuss, den das Myzel nicht verbauen kann
		# Stickstoff über dem Bedarf des Myzels geht in den Boden
		var excess := pl.n - pl.root * float(nf.get("root", 0.03))
		if excess > 0.0:
			pl.n -= excess
			soil_n[i] += excess
			book["n_mineral"] += excess
	else:
		book["respired_fungi"] += maint
		pl.root = maxf(0.0, mm + net)
		if mm + net < 0.0:
			book["respired_fungi"] += mm + net     # nichts mehr zu veratmen
	# Umsatz des Myzels, Zerfall der Fruchtkörper
	var to: Dictionary = sp.get("turnover_per_bioday", {})
	var amt := pl.root * minf(1.0, float(to.get("root", 0.0)) * bio)
	if amt > 0.0:
		_to_litter(pl, "root", amt, float(nf.get("root", 0.03)))
	var fdrop := float(sp.get("fruit_drop_per_bioday", {}).get(sname, 0.0))
	if fdrop > 0.0 and f != null:
		var drop := minf(f.available_kg(), f.amount_kg * minf(1.0, fdrop * bio))
		if drop > 0.0:
			_drop_fruit(pl, sp, f, drop, ledger)
	if f_w <= 0.0:
		pl.damage += float(sp.get("drought_damage_per_bioday", 0.006)) * bio
	elif f_w > 0.5 and net > 0.0:
		pl.damage = maxf(0.0, pl.damage - float(sp.get("recover_per_bioday", 0.02)) * bio)
	pl.phase = "ruhe" if pl.dormant else ("fruchtkoerper" if f != null and f.amount_kg > 1e-6 else "myzel")
	if pl.damage >= 1.0:
		kill(pl, "Schaden (Trockenheit)", foods, ledger)
	elif pl.root < float(sp.get("min_living_kg", 0.01)):
		kill(pl, "Myzel verhungert (keine Streu)", foods, ledger)


## Größte Blattmasse einer Pflanze: Holzpflanzen nach dem Holz (`leaf_per_wood`, beim Zuwachs mindestens wie bei 50 g
## Holz), Kräuter und Gräser (`herb`) nach der Wurzel. Nie mehr als ausgewachsen.
func leaf_cap(pl: Plant, sp: Dictionary, growing: bool) -> float:
	var mat: Dictionary = sp.get("mature", {})
	if bool(sp.get("herb", false)):
		var f := clampf(pl.root / maxf(1e-6, float(mat.get("root", 0.03))), 0.05 if growing else 0.0, 1.0)
		return float(mat.get("leaf", 0.02)) * f
	var w := maxf(pl.wood, 0.05) if growing else pl.wood
	return minf(float(mat.get("leaf", 0.1)), float(sp.get("leaf_per_wood", 0.14)) * w)


## Größe 0…1 gegenüber der ausgewachsenen Pflanze (Blätter + Holz + Wurzel) – Stufen Keimling → jung (0,1) → reif (0,5).
func size_fraction(pl: Plant, sp: Dictionary) -> float:
	var mat: Dictionary = sp.get("mature", {})
	var full := maxf(1e-9, float(mat.get("leaf", 0.0)) + float(mat.get("wood", 0.0)) + float(mat.get("root", 0.0)))
	return (pl.leaf + pl.wood + pl.root) / full


## Untergrenze der lebenden Masse: reife Pflanzen `min_living_kg`; Keimlinge und junge Pflanzen ein Fünftel der
## Samenmasse (sie beginnen mit wenigen Gramm).
func min_living(pl: Plant, sp: Dictionary) -> float:
	if pl.stage == "reif":
		return float(sp.get("min_living_kg", 0.05))
	return minf(float(sp.get("min_living_kg", 0.05)), 0.2 * float(sp.get("seed", {}).get("kg", 0.002)))


## Verteilt den Zuwachs (net = gross − maint ≥ 0) nach der Verteilung der Jahreszeit; Senken, die voll sind, geben
## an die Reserve ab; ist auch die voll, wird entsprechend weniger gebunden. Stickstoffmangel bremst ebenso.
func _allocate(pl: Plant, sp: Dictionary, net: float, gross: float, maint: float, bio: float, sname: String, foods: Dictionary, ledger: ResourceLedger) -> void:
	var gr := float(sp.get("growth_resp", 0.25))
	var g := net * (1.0 - gr)
	var a: Dictionary = sp.get("alloc", {}).get(sname, {})
	var mat: Dictionary = sp.get("mature", {})
	var fb := float(sp.get("root_feedback", 0.0))
	if fb > 0.0:          # Alpha 1.11 (T35): funktionelles Gleichgewicht – fehlt Wurzel im Verhältnis zum Holz, geht mehr Zuwachs in die Wurzel
		var goal := float(mat.get("root", 0.3)) * clampf(pl.wood / maxf(1e-6, float(mat.get("wood", 1.0))), 0.05, 1.0)
		a = _shift(a, "root", fb * clampf(1.0 - pl.root / maxf(1e-9, goal), 0.0, 1.0))
	var lb := float(sp.get("leaf_feedback", 0.0))
	if lb > 0.0 and (sname == "Frühling" or sname == "Sommer"):          # ebenso das Laub: nach Dürre oder Fraß wachsen zuerst wieder Blätter
		a = _shift(a, "leaf", lb * clampf(1.0 - pl.leaf / maxf(1e-9, leaf_cap(pl, sp, true)), 0.0, 1.0))
	var rb := float(sp.get("reserve_before_fruit", 0.0))
	if rb > 0.0 and float(a.get("fruit", 0.0)) > 0.0:          # wenig Reserve: weniger Früchte, erst die Reserve für Winter und Austrieb
		var low := rb * clampf(1.0 - pl.reserve / maxf(1e-9, float(mat.get("reserve", 0.2)) * clampf(pl.wood / maxf(1e-6, float(mat.get("wood", 1.0))), 0.05, 1.0)), 0.0, 1.0)
		a = a.duplicate()
		a["reserve"] = float(a.get("reserve", 0.0)) + float(a["fruit"]) * low
		a["fruit"] = float(a["fruit"]) * (1.0 - low)
	var nf: Dictionary = sp.get("n_frac", {})
	var room := {}
	room["leaf"] = maxf(0.0, leaf_cap(pl, sp, true) - pl.leaf)
	room["wood"] = maxf(0.0, float(mat.get("wood", 1.0)) - pl.wood)
	room["root"] = maxf(0.0, float(mat.get("root", 0.3)) - pl.root)
	room["reserve"] = maxf(0.0, float(mat.get("reserve", 0.2)) * float(sp.get("reserve_max_factor", 1.5)) - pl.reserve)
	var f: FoodSource = foods.get(pl.food_id, null) if pl.food_id != 0 else null
	if f == null and pl.stage == "reif" and float(a.get("fruit", 0.0)) > 0.0 and str(sp.get("food_id", "")) != "":
		f = _make_food(pl, foods)
	var fruit_now := f.amount_kg / fresh_per_dm(sp) if f != null else 0.0
	room["fruit"] = maxf(0.0, float(sp.get("fruit_max_kg_dm", 0.0)) - fruit_now) if (f != null and pl.stage == "reif") else 0.0
	var put := {}
	var spill := 0.0
	# Samen direkt aus dem Zuwachs (Gräser, Kräuter, Farn: `seed.from` = "alloc"), nur reife Pflanzen
	room["seed"] = INF if (pl.stage == "reif" and str(sp.get("seed", {}).get("from", "fruit")) == "alloc") else 0.0
	for part in ["leaf", "wood", "root", "fruit", "seed"]:
		var want := g * float(a.get(part, 0.0))
		var take := minf(want, float(room[part]))
		put[part] = take
		spill += want - take
	var want_r := g * float(a.get("reserve", 0.0)) + spill
	put["reserve"] = minf(want_r, float(room["reserve"]))
	# Stickstoff: Bedarf des Zuwachses gegen Angebot der Rasterzelle (anteilig der Wurzel)
	var demand := 0.0
	for part in put:
		demand += float(put[part]) * float(nf.get(part, 0.0))
	var scale := 1.0
	var _fix_before := float(book["n_fix"])
	if demand > 0.0 and float(sp.get("n_fix_frac", 0.0)) > 0.0:
		# Klee: Knöllchenbakterien binden einen Teil des Bedarfs aus der Luft (gebuchte Zufuhr „Bindung“)
		var fix := demand * clampf(float(sp.get("n_fix_frac", 0.0)), 0.0, 1.0)
		pl.n += fix
		book["n_fix"] += fix
		demand -= fix
		if demand <= 0.0:
			demand = 0.0
	if demand > 0.0:
		var cap := maxf(0.0, soil_n[pl.cell]) * minf(1.0, float(sp.get("uptake_per_bioday", 0.02)) * bio) * minf(1.0, pl.root / maxf(1e-6, float(mat.get("root", 0.3))))
		var uptake := minf(demand, cap)
		var fixed_part := float(book["n_fix"]) - _fix_before
		scale = (uptake + fixed_part) / (demand + fixed_part)
		soil_n[pl.cell] -= uptake
		pl.n += uptake
		book["n_uptake"] += uptake
	var used := 0.0
	for part in put:
		var v := float(put[part]) * scale
		used += v
		if part == "seed":
			if v > 0.0:
				pl.n -= v * float(nf.get("fruit", 0.0))     # Samen tragen den Stickstoffgehalt der Frucht
				_disperse(pl, sp, v)
		elif part == "fruit":
			if v > 0.0:
				var fresh := v * fresh_per_dm(sp)
				var nfr := v * float(nf.get("fruit", 0.0))
				pl.n -= nfr           # der Stickstoff der Frucht kam mit der Aufnahme in die Pflanze und geht in die Frucht
				f.amount_kg += fresh
				pl.fruit_seen_kg = f.amount_kg
				ledger.grown_kg += fresh
				book["fruit_grown_dm"] += v
		else:
			pl.set(part, float(pl.get(part)) + v)
	# gebunden wird nur, was verbaut wurde (Senken- und Nährstoffgrenze), plus Erhaltung und Wachstumsatmung
	var fixed := maint + used / (1.0 - gr)
	book["fixed"] += minf(gross, fixed)
	book["respired"] += maint + used / (1.0 - gr) * gr


## Verschiebt den Anteil lack (0…1) der Verteilung a zum Teil part (Alpha 1.11, T35).
static func _shift(a: Dictionary, part: String, lack: float) -> Dictionary:
	if lack <= 0.0:
		return a
	var out := {}
	for k in a:
		out[k] = float(a[k]) * (1.0 - lack)
	out[part] = float(out.get(part, 0.0)) + lack
	return out


## Ein Teil der lebenden Pflanze wird Streu; n_frac_out = Stickstoffanteil, der mitgeht (Rest bleibt in der Pflanze).
func _to_litter(pl: Plant, part: String, dm: float, n_frac_out: float) -> void:
	pl.set(part, float(pl.get(part)) - dm)
	var n_out := minf(pl.n, dm * n_frac_out)
	pl.n -= n_out
	litter[pl.cell] += dm
	litter_n[pl.cell] += n_out
	book["to_litter_dm"] += dm


# ── Alpha 1.9: Tiere (Abweiden, Kot, Kadaverreste) – alles gebucht ──

## Pflanzen (keine Pilze) in Rasterzellen im Umkreis r um pos.
func plants_near(pos: Vector3, r: float) -> Array:
	if _idx_dirty:
		_rebuild_index()
	var out: Array = []
	var g0x := clampi(int(floor((pos.x - r) / grid_m)), 0, gw - 1)
	var g1x := clampi(int(floor((pos.x + r) / grid_m)), 0, gw - 1)
	var g0z := clampi(int(floor((pos.z - r) / grid_m)), 0, gh - 1)
	var g1z := clampi(int(floor((pos.z + r) / grid_m)), 0, gh - 1)
	for gz in range(g0z, g1z + 1):
		for gx in range(g0x, g1x + 1):
			for id in _cell_ids.get(gx + gz * gw, []):
				var pl: Plant = plants.get(id, null)
				if pl != null and pl.alive() and Vector2(pl.position.x - pos.x, pl.position.z - pos.z).length() <= r:
					out.append(id)
	return out


## Blätter abweiden: höchstens max_frac der Blattmasse; Abfuhr aus dem Ökosystem (exported_dm, n_exported; Anzeige grazed_dm).
## Rückgabe {dm, n} tatsächlich genommen.
func graze(pl: Plant, want_dm: float, max_frac: float) -> Dictionary:
	if pl == null or not pl.alive():
		return {"dm": 0.0, "n": 0.0}
	var dm := minf(want_dm, maxf(0.0, pl.leaf) * max_frac)
	if dm <= 0.0:
		return {"dm": 0.0, "n": 0.0}
	var nfrac := float(species(pl.species).get("n_frac", {}).get("leaf", 0.0))
	var n := minf(pl.n, dm * nfrac)
	pl.leaf -= dm
	pl.n -= n
	book["exported_dm"] += dm
	book["n_exported"] += n
	book["grazed_dm"] = float(book.get("grazed_dm", 0.0)) + dm
	return {"dm": dm, "n": n}


## Alpha 1.9 (Plan T31): dürres Gras und Laub der Bodenzelle fressen (Winterfutter). Bis auf min_kg_m2 wird genommen; Stickstoff im
## Verhältnis der Streu. Abfuhr wie beim Weiden gebucht (exported_dm, n_exported; Anzeige grazed_litter_dm).
func graze_litter(pos: Vector3, want_dm: float, min_kg_m2: float) -> Dictionary:
	var c := cell_of(pos)
	var dm := minf(want_dm, litter_free(c, min_kg_m2))
	if dm <= 0.0:
		return {"dm": 0.0, "n": 0.0}
	var n := litter_n[c] * dm / litter[c]
	litter[c] -= dm
	litter_n[c] -= n
	book["exported_dm"] += dm
	book["n_exported"] += n
	book["grazed_litter_dm"] = float(book.get("grazed_litter_dm", 0.0)) + dm
	return {"dm": dm, "n": n}


## Streu einer Bodenzelle über einem Rest von min_kg_m2 [kg Trockenmasse].
func litter_free(c: int, min_kg_m2: float) -> float:
	return maxf(0.0, litter[c] - min_kg_m2 * _cell_area_at(c % gw, c / gw))


## Kot oder Kadaverreste in die Streu der Zelle (Zufuhr: added_dm, n_added; Anzeige dung_dm bzw. carcass_dm).
func add_organic(pos: Vector3, dm: float, n: float, kind: String) -> void:
	if dm <= 0.0 and n <= 0.0:
		return
	var c := cell_of(pos)
	litter[c] += dm
	litter_n[c] += n
	book["added_dm"] += dm
	book["n_added"] += n
	var k := "dung_dm" if kind == "dung" else "carcass_dm"
	book[k] = float(book.get(k, 0.0)) + dm


func _drop_fruit(pl: Plant, sp: Dictionary, f: FoodSource, fresh: float, ledger: ResourceLedger) -> void:
	var dm := fresh / fresh_per_dm(sp)
	f.amount_kg -= fresh
	if f.amount_kg < 1e-12:
		f.amount_kg = 0.0
	pl.fruit_seen_kg = f.amount_kg
	ledger.to_litter_kg += fresh
	var nff := float(sp.get("n_frac", {}).get("fruit", 0.0))
	# Samen bzw. Sporen: ein Anteil der abfallenden Frucht (nur reife Pflanzen); der Rest wird Streu
	var sd: Dictionary = sp.get("seed", {})
	var s := dm * float(sd.get("frac_of_fruit", 0.0)) if pl.stage == "reif" else 0.0
	if s > 0.0:
		_disperse(pl, sp, s)
	litter[pl.cell] += dm - s
	litter_n[pl.cell] += (dm - s) * nff
	book["to_litter_dm"] += dm - s


## Tod: alle lebende Biomasse mit ihrem Stickstoff wird Streu, die Frucht fällt ab (soweit nicht reserviert).
func kill(pl: Plant, cause: String, foods: Dictionary, ledger: ResourceLedger) -> void:
	for part in PARTS:
		var v := float(pl.get(part))
		if v > 0.0:
			pl.set(part, 0.0)
			litter[pl.cell] += v
			book["to_litter_dm"] += v
	litter_n[pl.cell] += pl.n
	pl.n = 0.0
	if pl.food_id != 0 and foods.has(pl.food_id):
		var f: FoodSource = foods[pl.food_id]
		var drop := f.available_kg()
		if drop > 0.0:
			_drop_fruit(pl, species(pl.species), f, drop, ledger)
	pl.stage = "tot"
	pl.dormant = false
	pl.cause = cause
	pl.phase = ""
	book["died"] += 1.0
	died_by[cause] = int(died_by.get(cause, 0)) + 1
	_occ_dirty = true


## Nahrungsquelle für eine Pflanze, die zum ersten Mal Frucht bildet (über das Modul; ohne Fabrik keine).
func _make_food(pl: Plant, foods: Dictionary) -> FoodSource:
	if not food_factory.is_valid():
		return null
	var f = food_factory.call(pl)
	if f == null:
		return null
	pl.food_id = (f as FoodSource).id
	pl.fruit_seen_kg = (f as FoodSource).amount_kg
	foods[pl.food_id] = f
	return f


## Tote Pflanzen ohne Frucht verlassen die Liste (die Nahrungsquelle bleibt mit Menge 0 bestehen: Verweise der Wesen
## auf sie bleiben gültig). Solange noch reservierte Frucht daran hängt, bleibt der Datensatz.
func _cleanup(foods: Dictionary) -> void:
	var gone: Array = []
	for id in plants:
		var pl: Plant = plants[id]
		if pl.alive():
			continue
		_sync_one(pl, foods)
		if pl.food_id != 0 and foods.has(pl.food_id) and ((foods[pl.food_id] as FoodSource).amount_kg > 0.0 or pl.fruit_seen_kg != (foods[pl.food_id] as FoodSource).amount_kg):
			continue
		gone.append(id)
	for id in gone:
		plants.erase(id)
	if not gone.is_empty():
		_idx_dirty = true


## Verteilt Samen bzw. Sporen (kg Trockenmasse) einer Pflanze: „fallen“ – Anteil `stay` in die eigene Zelle, der Rest
## gleichmäßig auf die Nachbarzellen im Umkreis `radius_cells` (ohne Zufall); „wind“ – auf `targets` Zellen, Entfernung
## exponentiell (Mittel `mean_m`) in Windrichtung mit Streuung `spread_deg`; außerhalb der Karte = Ausfuhr.
func _disperse(pl: Plant, sp: Dictionary, kg: float) -> void:
	var sd: Dictionary = sp.get("seed", {})
	var dp: Dictionary = sd.get("disperse", {})
	var nff := float(sp.get("n_frac", {}).get("fruit", 0.0))
	book["seed_dm"] += kg
	if str(dp.get("mode", "fallen")) == "wind":
		var n := maxi(1, int(dp.get("targets", 4)))
		var w: Vector2 = env_wind.call() if env_wind.is_valid() else Vector2(1.0, 0.0)
		var base := atan2(w.y, w.x) if w.length() > 1e-6 else rng.randf() * TAU
		var share := kg / float(n)
		for k in n:
			var ang := base + deg_to_rad(rng.randf_range(-1.0, 1.0) * float(dp.get("spread_deg", 60.0)))
			var dist := -float(dp.get("mean_m", 20.0)) * log(maxf(1e-9, 1.0 - rng.randf()))
			var x := pl.position.x + cos(ang) * dist
			var z := pl.position.z + sin(ang) * dist
			if x < 0.0 or z < 0.0 or x >= map_w_m or z >= map_d_m:
				book["exported_dm"] += share
				book["n_exported"] += share * nff
				continue
			_bank_add(cell_of(Vector3(x, 0.0, z)), pl.species, share)
		return
	var cells := _forage_cells(pl.cell, int(dp.get("radius_cells", 1)))
	var stay := float(dp.get("stay", 0.6)) if cells.size() > 1 else 1.0
	_bank_add(pl.cell, pl.species, kg * stay)
	var rest := kg * (1.0 - stay)
	if rest > 0.0:
		var each := rest / float(cells.size() - 1)
		for c in cells:
			if c != pl.cell:
				_bank_add(c, pl.species, each)


func _bank_add(cell: int, sid: String, kg: float) -> void:
	if not seeds.has(cell):
		seeds[cell] = {}
	var bank: Dictionary = seeds[cell]
	bank[sid] = float(bank.get(sid, 0.0)) + kg


## Samenbank je Bodenschritt: Keimfähigkeit geht verloren (→ Streu), danach keimen Samen bzw. Sporen, wo Jahreszeit,
## Wärme, Feuchte und Platz passen. Zellen und Arten in fester Reihenfolge (aufsteigend) – gleich nach dem Laden.
func step_seeds(t: float, step_h: float, band: int = 0, nbands: int = 1) -> void:
	if seeds.is_empty():
		return
	var bio := step_h / 24.0 * bio_per_day
	var yrs := bio / 365.0
	var season: int = env_season.call(t) if env_season.is_valid() else 1
	var sname: String = SEASONS[clampi(season, 0, 3)]
	var cells: Array = []
	for c in seeds:
		if (int(c) / gw) % maxi(1, nbands) == band:
			cells.append(c)
	if cells.is_empty():
		return
	cells.sort()
	var occupied := _occupancy()
	for c in cells:
		var bank: Dictionary = seeds[c]
		var sids := bank.keys()
		sids.sort()
		for sid in sids:
			var sp := species(str(sid))
			var sd: Dictionary = sp.get("seed", {})
			var kg := float(bank[sid])
			var nff := float(sp.get("n_frac", {}).get("fruit", 0.0))
			var lost := kg * (1.0 - exp(-float(sd.get("loss_per_y", 0.3)) * yrs))
			if lost > 0.0:
				kg -= lost
				litter[c] += lost
				litter_n[c] += lost * nff
				book["seed_lost_dm"] += lost
			kg = _germinate(int(c), str(sid), sp, kg, bio, sname, occupied)
			if kg <= 1e-15:
				litter[c] += maxf(0.0, kg)
				litter_n[c] += maxf(0.0, kg) * nff
				bank.erase(sid)
			else:
				bank[sid] = kg
		if bank.is_empty():
			seeds.erase(c)


## Belegung je Rasterzelle: „Zelle:pilz“ → Anzahl Pilze, „Zelle:pflanze“ → belegte Fläche der Pflanzen [m²]
## (ausgewachsener Platzbedarf; ein Keimling belegt schon den Platz, den er einmal braucht).
func _occupancy() -> Dictionary:
	if not _occ_dirty:
		return _occ_cache
	var occ := {}
	for id in plants:
		var pl: Plant = plants[id]
		if not pl.alive():
			continue
		var sp := species(pl.species)
		var kind := str(sp.get("kind", KIND_PLANT))
		var key := "%d:%s" % [pl.cell, kind]
		if kind == KIND_FUNGUS:
			occ[key] = int(occ.get(key, 0)) + 1
		else:
			occ[key] = float(occ.get(key, 0.0)) + float(sp.get("space_m2", 1.5))
	_occ_cache = occ
	_occ_dirty = false
	return occ


## Freie Fläche einer Rasterzelle für Pflanzen [m²] (Landfläche − ausgewachsener Platzbedarf der vorhandenen).
func _free_area(c: int, occ: Dictionary) -> float:
	return _cell_area_at(c % gw, c / gw) * land_of(c) - float(occ.get("%d:%s" % [c, KIND_PLANT], 0.0))


## Keimung in einer Zelle; Rückgabe: verbleibende Samenmasse.
func _germinate(c: int, sid: String, sp: Dictionary, kg: float, bio: float, sname: String, occ: Dictionary) -> float:
	var sd: Dictionary = sp.get("seed", {})
	var kind := str(sp.get("kind", KIND_PLANT))
	var unit := float(sd.get("establish_kg", sd.get("kg", 0.002)))
	if kg < unit or land_of(c) < 0.5:
		return kg
	var gs := float(sd.get("germ_seasons", {}).get(sname, 0.0))
	if gs <= 0.0:
		return kg
	var pos := Vector3((float(c % gw) + 0.5) * grid_m, 0.0, (float(c / gw) + 0.5) * grid_m)
	var t_c: float = env_air_c.call(pos) if env_air_c.is_valid() else 15.0
	var moist: float = env_moist.call(pos) if env_moist.is_valid() else 1.0
	if t_c < float(sd.get("germ_t_min_c", 8.0)) or moist < float(sd.get("germ_moist", 0.4)):
		return kg
	if kind == KIND_FUNGUS:
		if litter[c] < float(sd.get("litter_min_kg_m2", 0.15)) * _cell_area_at(c % gw, c / gw):
			return kg
		for nc in _forage_cells(c, int(sd.get("exclusion_cells", 1))):
			if int(occ.get("%d:%s" % [nc, KIND_FUNGUS], 0)) > 0:
				return kg
	var key := "%d:%s" % [c, kind]
	var room := 1
	if kind != KIND_FUNGUS:
		room = int(floor(_free_area(c, occ) / maxf(0.01, float(sp.get("space_m2", 1.5)))))
	if room <= 0:
		return kg
	var expect := (kg / unit) * float(sd.get("germ_per_bioday", 0.01)) * gs * bio
	if not germ_boost.is_empty() and germ_boost.has(c):
		expect *= float(germ_boost[c])          # Alpha 1.11: vorbereiteter Boden (gelockert, ohne Konkurrenz)
	var n := int(floor(expect))
	if rng.randf() < expect - float(n):
		n += 1
	n = mini(mini(n, room), int(floor(kg / unit)))
	for k in n:
		var pl := _new_plant(sid, sp, pos + Vector3(rng.randf_range(-0.45, 0.45) * grid_m, 0.0, rng.randf_range(-0.45, 0.45) * grid_m), c, unit, "keimling")
		kg -= unit
		book["germinated"] += 1.0
		if kind == KIND_FUNGUS:
			occ[key] = int(occ.get(key, 0)) + 1
		else:
			occ[key] = float(occ.get(key, 0.0)) + float(sp.get("space_m2", 1.5))
		pl.age_d = 0.0
	return kg


## Neue Pflanze aus Samen-, Sporen- oder Ausläufermasse `kg` (Trockenmasse, Stickstoff mit dem Gehalt der Frucht).
## Pflanzen: Aufteilung nach `seedling_split`; Pilze: alles Myzel. Ohne Nahrungsquelle (folgt mit der ersten Frucht).
func _new_plant(sid: String, sp: Dictionary, pos: Vector3, c: int, kg: float, stage: String, n_kg: float = -1.0) -> Plant:
	var pl := Plant.new()
	pl.id = next_id
	next_id += 1
	pl.species = sid
	pl.position = Vector3(clampf(pos.x, 0.0, map_w_m - 0.01), pos.y, clampf(pos.z, 0.0, map_d_m - 0.01))
	pl.cell = c
	pl.col = Vector2i(-1, -1)
	pl.stage = stage
	if str(sp.get("kind", KIND_PLANT)) == KIND_FUNGUS:
		pl.root = kg
	else:
		var split: Dictionary = sp.get("seedling_split", {"leaf": 0.4, "root": 0.4, "wood": 0.2})
		pl.leaf = kg * float(split.get("leaf", 0.4))
		pl.root = kg * float(split.get("root", 0.4))
		pl.wood = kg - pl.leaf - pl.root
	pl.n = n_kg if n_kg >= 0.0 else kg * float(sp.get("n_frac", {}).get("fruit", 0.0))
	plants[pl.id] = pl
	_idx_dirty = true
	_occ_dirty = true
	return pl


## Ausläufer: eine reife Pflanze setzt aus ihrer Reserve eine Tochterpflanze in eine freie Nachbarzelle.
func _runner(pl: Plant, sp: Dictionary, bio: float, sname: String) -> void:
	var rc: Dictionary = sp.get("runner", {})
	var p_r := float(rc.get("per_bioday", 0.0)) * float(rc.get("seasons", {}).get(sname, 0.0)) * bio
	var kg := float(rc.get("kg", 0.05))
	if p_r <= 0.0 or pl.stage != "reif" or pl.reserve < 2.0 * kg or rng.randf() >= p_r:
		return
	var cand: Array = []
	var occ := _occupancy()
	for c in _forage_cells(pl.cell, 1):
		if c != pl.cell and land_of(c) >= 0.5 and _free_area(c, occ) >= float(sp.get("space_m2", 1.5)):
			cand.append(c)
	if cand.is_empty():
		return
	var c: int = cand[rng.randi() % cand.size()]
	var n_kg := minf(pl.n * kg / maxf(1e-9, pl.living_dm()), pl.n)
	pl.reserve -= kg
	pl.n -= n_kg
	var child := _new_plant(pl.species, sp, Vector3((float(c % gw) + 0.5) * grid_m, pl.position.y, (float(c / gw) + 0.5) * grid_m), c, kg, "jung", n_kg)
	child.age_d = 0.0
	book["runners"] += 1.0


## Rasterzellen im Umkreis r um die Zelle i (innerhalb der Karte), aufsteigend.
func _forage_cells(i: int, r: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var cx := i % gw
	var cz := i / gw
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var x := cx + dx
			var z := cz + dz
			if x >= 0 and z >= 0 and x < gw and z < gh:
				out.append(x + z * gw)
	return out


func temp_factor(t_c: float, sp: Dictionary) -> float:
	var t0 := float(sp.get("t_min_c", 3.0))
	var to := float(sp.get("t_opt_c", 22.0))
	var t1 := float(sp.get("t_max_c", 36.0))
	if t_c <= t0 or t_c >= t1:
		return 0.0
	if t_c <= to:
		return (t_c - t0) / (to - t0)
	return (t1 - t_c) / (t1 - to)


func _phase(pl: Plant, sp: Dictionary, sname: String, sfrac: float, foods: Dictionary) -> String:
	if pl.dormant:
		return "ruhe" if sname == "Winter" else "trockenruhe"          # Alpha 1.11 (T35)
	match sname:
		"Frühling":
			return "austrieb" if sfrac < 0.5 else ("bluete" if pl.stage == "reif" else "wachstum")
		"Sommer":
			return "frucht" if pl.stage == "reif" and fruit_dm(pl, foods) > 0.0 else "wachstum"
		"Herbst":
			return "laubfall" if bool(sp.get("deciduous", false)) else "wachstum"
		_:
			return "ruhe" if bool(sp.get("deciduous", false)) else "wachstum"


## Ein Bodenschritt über step_h Spielstunden: Streu zerfällt (CO2 → Luft, N → Boden), Eintrag aus der Luft,
## Auswaschung. Eine Temperatur und die Feuchte je Rasterzelle.
func step_soil(step_h: float, band: int = 0, nbands: int = 1) -> void:
	var bio := step_h / 24.0 * bio_per_day
	var yrs := bio / 365.0
	var dc: Dictionary = p.get("decomposition", {})
	var sc: Dictionary = p.get("soil", {})
	var t_c: float = env_soil_c.call() if env_soil_c.is_valid() else 10.0
	var f_t := 0.0
	if t_c > float(dc.get("t_stop_c", -2.0)):
		f_t = pow(float(dc.get("q10", 2.0)), (t_c - float(dc.get("t_ref_c", 15.0))) / 10.0)
	var k := float(dc.get("k_per_y", 0.8))
	var mmin := float(dc.get("moist_min", 0.15))
	var dep_per_m2 := float(sc.get("n_deposition_kg_m2_y", 0.0005)) * yrs
	var leach := 1.0 - exp(-float(sc.get("n_leach_per_y", 0.03)) * yrs)
	var dec_sum := 0.0
	var min_sum := 0.0
	var dep_sum := 0.0
	var lea_sum := 0.0
	for gz in range(band, gh, maxi(1, nbands)):
		for gx in gw:
			var i := gx + gz * gw
			if litter[i] > 0.0 and f_t > 0.0:
				var m: float = env_moist.call(Vector3((float(gx) + 0.5) * grid_m, 0.0, (float(gz) + 0.5) * grid_m)) if env_moist.is_valid() else 1.0
				var f_m := clampf(maxf(m, mmin), 0.0, 1.0)
				var frac := 1.0 - exp(-k * f_t * f_m * yrs)
				var d := litter[i] * frac
				var dn := litter_n[i] * frac
				litter[i] -= d
				litter_n[i] -= dn
				soil_n[i] += dn
				dec_sum += d
				min_sum += dn
			var dep := dep_per_m2 * _cell_area_at(gx, gz)
			var lo := soil_n[i] * leach
			soil_n[i] += dep - lo
			dep_sum += dep
			lea_sum += lo
	book["decomposed"] += dec_sum
	book["n_mineral"] += min_sum
	book["n_dep"] += dep_sum
	book["n_leach"] += lea_sum


# ── Speichern ───────────────────────────────────

func to_dict() -> Dictionary:
	var pls: Array = []
	var ids := plants.keys()
	ids.sort()
	for id in ids:
		pls.append((plants[id] as Plant).to_dict())
	return {"eco_profile": profile, "eco_grid": [gw, gh, grid_m], "eco_soil_n_b64": Marshalls.raw_to_base64(soil_n.to_byte_array()),
		"eco_litter_b64": Marshalls.raw_to_base64(litter.to_byte_array()), "eco_litter_n_b64": Marshalls.raw_to_base64(litter_n.to_byte_array()),
		"eco_plants": pls, "eco_next_id": next_id, "eco_done_slot": done_slot, "eco_steps": steps, "eco_far_steps": far_steps,
		"eco_near_b64": Marshalls.raw_to_base64(near) if not near.is_empty() else "",   # Alpha 1.5.1 (Plan 1.5 O8): leer → "" (keine Konsolenmeldung)
		"eco_book": book.duplicate(), "eco_start": {"dm": start_dm, "n": start_n}, "eco_seeds": _seeds_list(),
		"eco_rng": SaveManager.rng_to_dict(rng), "eco_died_by": died_by.duplicate()}.merged(_sandbox_dict())


func _sandbox_dict() -> Dictionary:
	if not sandbox and sandbox_log.is_empty():
		return {}
	return {"eco_sandbox": sandbox, "eco_sandbox_log": sandbox_log.duplicate(true)}


func _seeds_list() -> Array:
	var out: Array = []
	var cells := seeds.keys()
	cells.sort()
	for c in cells:
		var sids: Array = (seeds[c] as Dictionary).keys()
		sids.sort()
		for sid in sids:
			out.append([int(c), str(sid), float(seeds[c][sid])])
	return out


## Übernimmt einen gespeicherten Zustand. setup() muss vorher mit derselben Karte gelaufen sein.
func from_dict(d: Dictionary) -> Array:
	var errs: Array = []
	profile = str(d.get("eco_profile", STATIC))
	if not profile in PROFILES:
		return ["Ökosystem: unbekanntes Profil '%s'." % profile]
	if profile == STATIC:
		return errs
	var g: Array = d.get("eco_grid", [])
	if g.size() != 3 or int(g[0]) != gw or int(g[1]) != gh or absf(float(g[2]) - grid_m) > 1e-9:
		return ["Ökosystem: Raster %s passt nicht zur Karte (%d × %d zu %s m)." % [str(g), gw, gh, str(grid_m)]]
	soil_n = Marshalls.base64_to_raw(str(d.get("eco_soil_n_b64", ""))).to_float64_array()
	litter = Marshalls.base64_to_raw(str(d.get("eco_litter_b64", ""))).to_float64_array()
	litter_n = Marshalls.base64_to_raw(str(d.get("eco_litter_n_b64", ""))).to_float64_array()
	if soil_n.size() != gw * gh or litter.size() != gw * gh or litter_n.size() != gw * gh:
		return ["Ökosystem: Bodenraster hat die falsche Größe."]
	plants.clear()
	for pd in d.get("eco_plants", []):
		if typeof(pd) != TYPE_DICTIONARY:
			return ["Ökosystem: ungültiger Pflanzeneintrag."]
		var pl := Plant.from_dict(pd)
		if species(pl.species).is_empty():
			return ["Ökosystem: Pflanze #%d hat die unbekannte Art '%s'." % [pl.id, pl.species]]
		if pl.leaf < 0.0 or pl.wood < 0.0 or pl.root < 0.0 or pl.reserve < 0.0 or pl.n < 0.0:
			return ["Ökosystem: Pflanze #%d hat eine negative Masse." % pl.id]
		plants[pl.id] = pl
	next_id = int(d.get("eco_next_id", 1))
	done_slot = int(d.get("eco_done_slot", -1))
	steps = int(d.get("eco_steps", 0))
	far_steps = int(d.get("eco_far_steps", 0))
	var nb64 := str(d.get("eco_near_b64", ""))
	near = Marshalls.base64_to_raw(nb64) if nb64 != "" else PackedByteArray()
	if not near.is_empty() and near.size() != nbw * nbh:
		return ["Ökosystem: Nahbereich hat die falsche Größe."]
	_idx_dirty = true
	_occ_dirty = true
	var bk: Dictionary = d.get("eco_book", {})
	for k in BOOK_KEYS:
		book[k] = float(bk.get(k, 0.0))
	for k in ["wood_dm", "driftwood_kg"]:      # Alpha 1.10 (B15): nur wenn belegt
		if bk.has(k):
			book[k] = float(bk[k])
	var st: Dictionary = d.get("eco_start", {})
	start_dm = float(st.get("dm", 0.0))
	start_n = float(st.get("n", 0.0))
	seeds.clear()
	for e in d.get("eco_seeds", []):
		if typeof(e) != TYPE_ARRAY or e.size() != 3 or int(e[0]) < 0 or int(e[0]) >= gw * gh or float(e[2]) < 0.0 or species(str(e[1])).is_empty():
			return ["Ökosystem: ungültiger Eintrag der Samenbank %s." % str(e)]
		_bank_add(int(e[0]), str(e[1]), float(e[2]))
	SaveManager.rng_from_dict(rng, d.get("eco_rng", {}))
	died_by = (d.get("eco_died_by", {}) as Dictionary).duplicate()
	sandbox = bool(d.get("eco_sandbox", false))
	sandbox_log.clear()
	for e in d.get("eco_sandbox_log", []):
		if typeof(e) != TYPE_DICTIONARY or not (e as Dictionary).has("kind"):
			return ["Ökosystem: ungültiger Eintrag im Sandbox-Protokoll %s." % str(e)]
		sandbox_log.append((e as Dictionary).duplicate(true))
	return errs


# ── Sandbox (AP11, Muss 11, E8) ─────────────────

const SANDBOX_KINDS := {"eco_seed": "Samen ausbringen", "eco_plant": "Pflanze setzen", "eco_soil": "Bodenstickstoff ergänzen", "eco_litter": "Streu ergänzen"}


## Schaltet den Sandbox-Modus ein oder aus (nur ausdrücklich, z. B. im Göttermenü). Das Umschalten steht im Protokoll.
func set_sandbox(on: bool, t: float) -> Dictionary:
	if not enabled():
		return {"ok": false, "message": "Sandbox-Modus nur im Profil „Kreislauf“: auf dieser Karte wächst nichts nach."}
	if on == sandbox:
		return {"ok": true, "message": "Sandbox-Modus ist bereits %s." % ("ein" if on else "aus")}
	sandbox = on
	sandbox_log.append({"t": snappedf(t, 0.001), "kind": "ein" if on else "aus", "text": "Sandbox-Modus %s" % ("eingeschaltet" if on else "ausgeschaltet")})
	return {"ok": true, "message": "Sandbox-Modus %s. %s" % ["eingeschaltet" if on else "ausgeschaltet",
		"Ergänzungen von Arten und Ressourcen sind jetzt möglich; jede steht im Protokoll und in der Übersicht." if on else "Bisherige Ergänzungen bleiben im Protokoll."]}


## Grenzen und Vorgaben der Sandbox aus ecology.json.
func sandbox_cfg() -> Dictionary:
	return p.get("sandbox", {})


## Prüft eine Ergänzung (ohne sie auszuführen). Rückgabe: Liste der Fehler (leer = ausführbar).
func sandbox_check(kind: String, sid: String, kg: float, pos: Vector3) -> Array:
	var errs: Array = []
	if not enabled():
		return ["Sandbox-Modus nur im Profil „Kreislauf“: auf dieser Karte wächst nichts nach."]
	if not sandbox:
		return ["Sandbox-Modus ist aus. Arten und Ressourcen werden nur ergänzt, wenn er ausdrücklich eingeschaltet ist (keine versteckte Wiederherstellung)."]
	if not SANDBOX_KINDS.has(kind):
		return ["Unbekannte Sandbox-Ergänzung '%s'." % kind]
	if pos.x < 0.0 or pos.z < 0.0 or pos.x >= map_w_m or pos.z >= map_d_m:
		errs.append("Position außerhalb der Karte.")
		return errs
	var c := cell_of(pos)
	if land_of(c) < 0.5:
		errs.append("Rasterzelle liegt überwiegend im Wasser.")
	var lim: Array = sandbox_cfg().get("limits_kg", {}).get(kind, [0.0, INF])
	if kind in ["eco_seed", "eco_plant"]:
		var sp := species(sid)
		if sp.is_empty():
			errs.append("Art '%s' ist nicht spielbar." % sid)
			return errs
		if kind == "eco_plant":
			var unit := float(sp.get("seed", {}).get("establish_kg", sp.get("seed", {}).get("kg", 0.002)))
			var room := _free_area(c, _occupancy())
			if str(sp.get("kind", KIND_PLANT)) != KIND_FUNGUS and room < float(sp.get("space_m2", 1.5)):
				errs.append("kein Platz in der Rasterzelle (frei %.1f m², die Art braucht ausgewachsen %.1f m²)." % [maxf(0.0, room), float(sp.get("space_m2", 1.5))])
			if unit <= 0.0:
				errs.append("Art ohne Keimlingsmasse.")
			return errs
	if kg < float(lim[0]) or kg > float(lim[1]):
		errs.append("Menge %s kg außerhalb %s–%s kg." % [str(snappedf(kg, 0.0001)), str(lim[0]), str(lim[1])])
	return errs


## Führt eine Ergänzung aus: bucht sie als Zufuhr (added_dm / n_added; beide Bilanzen bleiben geschlossen) und
## schreibt sie ins Protokoll. Rückgabe {ok, message, entry}.
func sandbox_apply(kind: String, sid: String, kg: float, pos: Vector3, t: float) -> Dictionary:
	var errs := sandbox_check(kind, sid, kg, pos)
	if not errs.is_empty():
		return {"ok": false, "message": "; ".join(errs), "entry": {}}
	var c := cell_of(pos)
	var dm := 0.0
	var n := 0.0
	var pid := 0
	var text := ""
	match kind:
		"eco_seed":
			var sp := species(sid)
			dm = kg
			n = kg * float(sp.get("n_frac", {}).get("fruit", 0.0))
			_bank_add(c, sid, kg)
			text = "%s g %s von %s in die Samenbank" % [str(snappedf(1000.0 * kg, 0.1)), "Sporen" if str(sp.get("kind", KIND_PLANT)) == KIND_FUNGUS else "Samen", str(sp.get("name", sid))]
		"eco_plant":
			var sp2 := species(sid)
			var unit := float(sp2.get("seed", {}).get("establish_kg", sp2.get("seed", {}).get("kg", 0.002)))
			var pl := _new_plant(sid, sp2, pos, c, unit, "keimling")
			dm = unit
			n = pl.n
			pid = pl.id
			text = "%s gesetzt (Keimling, %s g)" % [str(sp2.get("name", sid)), str(snappedf(1000.0 * unit, 0.1))]
		"eco_soil":
			n = kg
			soil_n[c] += kg
			text = "%s g Stickstoff in den Boden" % str(snappedf(1000.0 * kg, 0.1))
		"eco_litter":
			dm = kg
			n = kg * float(p.get("soil", {}).get("litter_n_frac", 0.012))
			litter[c] += dm
			litter_n[c] += n
			text = "%s kg Streu auf den Boden" % str(snappedf(kg, 0.01))
	book["added_dm"] += dm
	book["n_added"] += n
	var e := {"t": snappedf(t, 0.001), "kind": kind, "species": sid if kind in ["eco_seed", "eco_plant"] else "", "kg": kg, "dm": dm, "n": n,
		"cell": c, "pos": [snappedf(pos.x, 0.01), snappedf(pos.y, 0.01), snappedf(pos.z, 0.01)], "plant": pid, "text": text}
	sandbox_log.append(e)
	return {"ok": true, "message": "Sandbox: " + text, "entry": e}


## Summen aller Ergänzungen (für Übersicht und Tests).
func sandbox_totals() -> Dictionary:
	var cnt := 0
	var dm := 0.0
	var n := 0.0
	var last := ""
	for e in sandbox_log:
		if SANDBOX_KINDS.has(str(e.get("kind", ""))):
			cnt += 1
			dm += float(e.get("dm", 0.0))
			n += float(e.get("n", 0.0))
			last = str(e.get("text", ""))
	return {"on": sandbox, "count": cnt, "dm": dm, "n": n, "last": last, "entries": sandbox_log.size()}


func living_count() -> int:
	var n := 0
	for id in plants:
		if (plants[id] as Plant).alive():
			n += 1
	return n
