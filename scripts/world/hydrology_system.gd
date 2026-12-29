class_name HydrologySystem
extends RefCounted
## Wasserkreislauf einer Karte (Alpha 1.3, AP6; docs/climate.md Abschnitt 8): Regen und Schnee füllen
## Bodenfeuchte und Gewässer, Wasser verdunstet, Bodenfeuchte speist als Quellwasser die Gewässer, Seen tauschen
## mit dem Grundwasser aus. Jede Menge wird genau einmal gebucht; Atmosphäre und Grundwasser sind
## dokumentierte äußere Flüsse (Prompt 8 §5). Nichts entsteht oder verschwindet still (Weltarchitektur §11).
##
## Raster: Zellen von 4 m (wie die Gewässernähe des Klimas). Je Rasterzelle Bodenfeuchte in mm (Liter je m²
## Landfläche). Gewässer = die Spalten, die in der AUSGANGSLAGE der Karte nass waren (Seen, Bäche): nur sie
## bekommen Regen direkt, verdunsten und nehmen Quellwasser auf. Wasser, das später woanders steht, fließt
## über das Wassermodell (WaterSystem) weiter, verdunstet aber nicht (dokumentierte Grenze).
##
## GELÄNDEÄNDERUNGEN (Alpha 1.4, AP6): Wer am Wasser gräbt oder baut, ändert die Gewässer. Solche Spalten werden
## gemeldet (mark_survey) und zu Beginn der nächsten Schritte NACHGEMESSEN: von jeder gemeldeten Spalte aus kommen
## zusammenhängende Spalten, die jetzt nass sind, zu den Gewässern (eine vollgelaufene Grube, ein gefluteter Graben);
## eine gemeldete Gewässerspalte, die jetzt trocken ist, fällt heraus (zugeschüttet). Der Rest der Karte bleibt bei
## der Ausgangslage – auch ein abgelassener See bleibt als Gewässer geführt (er bekommt Regen, der dann abfließt). Gemessen wird, bis `survey_quiet_steps` Schritte lang nichts mehr dazukam.
## Ändert sich die Landfläche einer Rasterzelle, bleibt ihre Bodenfeuchte als MENGE erhalten (mm werden umgerechnet);
## fällt die Landfläche ganz weg, wird die Menge als Versickern gebucht. Der geänderte Bestand steht im Spielstand.
## Schritt: alle step_s Sekunden Simulationszeit (Vorgabe 25 s = eine Spielstunde; aus der Simulationszeit
## abgeleitet, wie das Wassermodell). Regen, Quellwasser, Verdunstung und Grundwasser ändern die Spalten eines
## Beckens gleichmäßig: Zwischen zwei Nachbarn DESSELBEN Beckens ändert sich die Spiegeldifferenz nicht (Grundwasser
## verkleinert sie), dort fließt durch die Buchung nichts Neues. Alpha 1.9 (Leistung): Aktiviert werden deshalb nur
## Spalten am RAND eines Beckens (`edge`: Ufer, Bachbett, Nachbar mit anderer Buchung) und Spalten, die eine Buchung
## nicht voll tragen konnten (fast trocken), dazu der Rand der überspülten Fläche am Ufer. Regel (geprüft in Test _t14b):
## Kein Paar von Nachbarspalten schläft mit einem Gefälle über der Ruheschwelle – deshalb rechnet ein laufendes Spiel wie
## ein geladenes, in dem jede nasse Spalte wach ist. Bis 1.8 weckte jede Spielstunde das ganze Gewässer.
## Zeitmaß: Das Spieljahr hat 32 Tage, die Jahresmengen (Regen ≈ 800 mm, Verdunstung ≈ 700 mm von offenen
## Flächen) sind die eines Erdjahres – je Spielstunde fällt und verdunstet deshalb rund elfmal so viel wie in der Natur.

const DEFAULTS := {"step_s": 25.0, "soil_capacity_mm": 60.0, "soil_start_fraction": 0.5, "baseflow_per_h": 0.01,
	"evap_mm_h_at_20c": 1.8, "evap_wind_factor": 0.08, "evap_cloud_loss": 0.5, "et_factor": 0.6,
	"groundwater_per_h": 0.1, "melt_mm_h_per_c": 0.5, "rest_mm": 1.0, "film_mm": 1.0}
const SURVEY_QUIET_STEPS := 48           # so viele Schritte ohne Änderung, dann endet das Nachmessen (2 Spieltage)

var p: Dictionary = DEFAULTS.duplicate()
# Aufbau der Karte (nicht im Spielstand; für Neu und Laden gleich aus der Ausgangslage)
var gw: int = 0
var gh: int = 0
var per: int = 8
var col_area: float = 0.25
var ref_level_m: float = 0.0
var wet_frac := PackedFloat32Array()     # Anteil nasser Spalten je Rasterzelle (Ausgangslage)
var land_m2 := PackedFloat64Array()      # Landfläche je Rasterzelle
var land_total_m2: float = 0.0
var wet_cols: Dictionary = {}            # Rasterzelle → PackedInt32Array der nassen Spalten
var drain := PackedInt32Array()          # Rasterzelle → nächste nasse Rasterzelle (−1: die Karte hat kein Gewässer)
var all_wet := PackedInt32Array()        # alle Gewässerspalten
## Zusammenhängende Gewässer (Alpha 1.3, AP9-Nacharbeit): Quellwasser hebt ein ganzes Gewässer gleichmäßig – so
## entstehen im Gewässer keine Spiegelunterschiede, die das Wassermodell stundenlang ausgleichen müsste.
var col_body := PackedInt32Array()       # Spalte → Nummer ihres Gewässers (−1 = keine Gewässerspalte)
var body_size := PackedInt32Array()      # Spalten je Gewässer
var cell_body: Dictionary = {}           # nasse Rasterzelle → Gewässer ihrer ersten Spalte
# Zustand (Spielstand)
var soil_mm := PackedFloat64Array()
var snow_mm: float = 0.0                 # Schneedecke auf dem Land, mm Wasser
var pending_rain_mm: float = 0.0
var pending_snow_mm: float = 0.0
var steps: int = 0
var totals := {"precip_m3": 0.0, "evap_m3": 0.0, "et_m3": 0.0, "ground_in_m3": 0.0, "ground_out_m3": 0.0, "water_net_m3": 0.0}
var start_store_m3: float = 0.0          # Bodenfeuchte + Schnee zu Beginn
var done: int = -1                       # letzter gerechneter Schritt (aus der Simulationszeit)
var changed_cols := PackedInt32Array()   # in diesem Takt mit Quellwasser gespeiste Spalten (für die Darstellung)
# Alpha 1.9 (Leistung): aus Aufbau und Gelände abgeleitet, nicht im Spielstand
var edge := PackedByteArray()            # 1 = Gewässerspalte mit einem Nachbarn, der anders gebucht wird (Ufer, Bachbett)
var crossed := PackedInt32Array()        # Spalten, deren Tiefe dieser Takt über eine Grenze der Navigation gebracht hat
var shore_of := PackedInt32Array()       # Spalte → Gewässer, zu dessen Ufer auf Seehöhe sie gehört (−1 = keine solche Spalte)
var _synced := Vector2i(-1, -1)          # (Aufbau, WaterSystem.setup_count), für die edge, shore_of und das Verzeichnis gelten
var _shore_dirty: bool = false           # Gelände am Wasser hat sich geändert: Ufer vor dem nächsten Schritt neu zuordnen
# Alpha 1.4 (AP6): Gewässer folgen dem Gelände
var size_x: int = 0
var size_z: int = 0
var wet_depth_m: float = 0.05
var initial_wet := PackedInt32Array()    # Gewässerspalten der Ausgangslage
var sea_used := PackedByteArray()        # Gezeitengebiet, mit dem der Aufbau gerechnet ist (leer = kein Meer)
var surveyed: bool = false               # Bestand weicht von der Ausgangslage ab → steht im Spielstand
var survey_cols: Dictionary = {}         # gemeldete Spalten (Geländeänderung am Wasser)
var survey_left: int = 0                 # verbleibende Schritte des Nachmessens
var sea_pending: Dictionary = {}         # Spalten, deren Zugehörigkeit zum Gezeitengebiet sich seit dem Aufbau geändert hat
var structure_count: int = 0             # zählt Neuaufbauten (ClimateModule holt danach die Gewässernähe neu)
var surveys: int = 0                     # Nachmessungen (Messwert)


static func check(d: Dictionary) -> Array:
	var errs: Array = []
	for k in d:
		if str(k).begins_with("_"):
			continue
		if not DEFAULTS.has(k):
			errs.append("Wasserkreislauf: unbekannter Wert '%s'." % str(k))
		elif typeof(d[k]) != TYPE_FLOAT and typeof(d[k]) != TYPE_INT:
			errs.append("Wasserkreislauf: '%s' muss eine Zahl sein." % str(k))
		elif float(d[k]) < 0.0:
			errs.append("Wasserkreislauf: '%s' darf nicht negativ sein." % str(k))
	if d.has("step_s") and (typeof(d["step_s"]) == TYPE_FLOAT or typeof(d["step_s"]) == TYPE_INT) and float(d["step_s"]) <= 0.0:
		errs.append("Wasserkreislauf: step_s muss positiv sein.")
	return errs


func setup(d: Dictionary) -> Array:
	var errs := check(d)
	if not errs.is_empty():
		return errs
	p = DEFAULTS.duplicate()
	for k in d:
		if not str(k).begins_with("_"):
			p[k] = float(d[k])
	return errs


## Karte einlesen: nasse Spalten der Ausgangslage, Landflächen, Abflussziele. size = Spalten (x, z).
## sea (Alpha 1.3, AP9): Spalten des Gezeitengebiets (TideSystem.domain, 1 = Meer/Strand). Sie zählen als Gewässer für
## Gewässernähe und als Abflussziel, bekommen aber keine eigenen Buchungen (ihr Wasserstand kommt vom Pegel): was vom
## Land ins Meer abfließt, wird wie Versickern als Abgang gebucht (`ground_out_m3`). Leer = Karte ohne Meer.
func build(wa: WaterSystem, p_size_x: int, p_size_z: int, cell_m: float, grid_m: float, p_wet_depth_m: float, level_m: float, sea: PackedByteArray = PackedByteArray()) -> void:
	size_x = p_size_x
	size_z = p_size_z
	wet_depth_m = p_wet_depth_m
	per = maxi(1, int(round(grid_m / cell_m)))
	gw = int(ceil(float(size_x) / float(per)))
	gh = int(ceil(float(size_z) / float(per)))
	col_area = cell_m * cell_m
	ref_level_m = level_m
	surveyed = false
	survey_cols = {}
	survey_left = 0
	sea_pending = {}
	var with_sea := sea.size() == size_x * size_z
	var wet_list := PackedInt32Array()
	for i in size_x * size_z:
		if with_sea and sea[i] == 1:
			continue
		if wa.amount[i] / wa.area > wet_depth_m:
			wet_list.append(i)
	initial_wet = wet_list
	_structure(wet_list, sea)


## Aufbau aus einer Liste von Gewässerspalten (aufsteigend) und dem Gezeitengebiet: Anteile, Landflächen,
## zusammenhängende Gewässer, Abflussziele. Ändert keinen Zustand (Bodenfeuchte, Summen).
func _structure(wet_list: PackedInt32Array, sea: PackedByteArray) -> void:
	structure_count += 1
	var with_sea := sea.size() == size_x * size_z
	sea_used = sea.duplicate() if with_sea else PackedByteArray()
	wet_frac = PackedFloat32Array()
	wet_frac.resize(gw * gh)
	land_m2 = PackedFloat64Array()
	land_m2.resize(gw * gh)
	wet_cols = {}
	var lists := {}
	var counts := PackedInt32Array()
	counts.resize(gw * gh)
	var wet_n := PackedInt32Array()
	wet_n.resize(gw * gh)
	var sea_n := PackedInt32Array()
	sea_n.resize(gw * gh)
	for z in size_z:
		var gz := z / per
		for x in size_x:
			var g := x / per + gz * gw
			counts[g] += 1
			if with_sea and sea[x + z * size_x] == 1:
				sea_n[g] += 1
	for i in wet_list:
		var g := (i % size_x) / per + ((i / size_x) / per) * gw
		wet_n[g] += 1
		if not lists.has(g):
			lists[g] = []
		(lists[g] as Array).append(i)
	all_wet = wet_list.duplicate()
	# Gewässer: zusammenhängende nasse Spalten (4 Nachbarn), in fester Reihenfolge nummeriert
	col_body = PackedInt32Array()
	col_body.resize(size_x * size_z)
	col_body.fill(-1)
	var is_wet := PackedByteArray()
	is_wet.resize(size_x * size_z)
	for i in wet_list:
		is_wet[int(i)] = 1
	var sizes: Array = []
	for i0 in wet_list:
		var start: int = i0
		if col_body[start] != -1:
			continue
		var bid := sizes.size()
		var stack: Array = [start]
		col_body[start] = bid
		var cnt := 0
		while not stack.is_empty():
			var c: int = stack.pop_back()
			cnt += 1
			var cx := c % size_x
			for nb in [c - 1 if cx > 0 else -1, c + 1 if cx + 1 < size_x else -1, c - size_x, c + size_x]:
				var j: int = nb
				if j >= 0 and j < size_x * size_z and is_wet[j] == 1 and col_body[j] == -1:
					col_body[j] = bid
					stack.append(j)
		sizes.append(cnt)
	body_size = PackedInt32Array(sizes)
	cell_body = {}
	for g in lists:
		cell_body[g] = col_body[int((lists[g] as Array)[0])]
	land_total_m2 = 0.0
	for g in gw * gh:
		wet_frac[g] = float(wet_n[g] + sea_n[g]) / float(maxi(counts[g], 1))
		land_m2[g] = float(counts[g] - wet_n[g] - sea_n[g]) * col_area
		land_total_m2 += land_m2[g]
	for g in lists:
		wet_cols[g] = PackedInt32Array(lists[g])
	# Abflussziel: nächste nasse Rasterzelle (Breitensuche von allen nassen Zellen aus, feste Reihenfolge)
	drain = PackedInt32Array()
	drain.resize(gw * gh)
	drain.fill(-1)
	var queue: Array = []
	var keys: Array = wet_cols.keys()
	if with_sea:
		for g in gw * gh:
			if sea_n[g] > 0 and not wet_cols.has(g):
				keys.append(g)          # Meereszelle: Abflussziel ohne eigene Spaltenliste
	keys.sort()
	for g in keys:
		drain[g] = g
		queue.append(g)
	var head := 0
	while head < queue.size():
		var g: int = queue[head]
		head += 1
		var gx := g % gw
		var gz := g / gw
		for o in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
			var nx: int = gx + o[0]
			var nz: int = gz + o[1]
			if nx < 0 or nz < 0 or nx >= gw or nz >= gh:
				continue
			var n := nx + nz * gw
			if drain[n] == -1:
				drain[n] = drain[g]
				queue.append(n)


## Eine Spalte melden, an der sich das Gelände geändert hat und an der Wasser steht oder stehen kann (AP6).
func mark_survey(col: int) -> void:
	if gw == 0 or col < 0 or col >= size_x * size_z:
		return
	survey_cols[col] = true
	survey_left = SURVEY_QUIET_STEPS
	_shore_dirty = true


## Spalten melden, die ins Gezeitengebiet gekommen sind oder es verlassen haben (AP6). Zweimal gemeldet = wie vorher.
func note_sea_changed(cols: PackedInt32Array) -> void:
	if gw == 0:
		return
	for c in cols:
		if sea_pending.has(c):
			sea_pending.erase(c)
		else:
			sea_pending[c] = true
		mark_survey(c)


## Nachmessen (zu Beginn eines Schritts): Gezeitengebiet übernehmen, von den gemeldeten Spalten aus neue nasse
## Spalten aufnehmen und trockene Gewässerspalten streichen. Gibt true zurück, wenn sich der Bestand geändert hat.
func survey(wa: WaterSystem) -> bool:
	if gw == 0 or (survey_left <= 0 and sea_pending.is_empty()):
		return false
	surveys += 1
	var n := size_x * size_z
	var sea := sea_used
	var sea_changed := not sea_pending.is_empty()
	if sea_changed:
		if sea.size() != n:
			sea = PackedByteArray()
			sea.resize(n)
		else:
			sea = sea.duplicate()
		for c in sea_pending:
			sea[int(c)] = 0 if sea[int(c)] == 1 else 1
		sea_pending = {}
	var with_sea := sea.size() == n
	var add := {}
	var rem := {}
	var starts: Array = survey_cols.keys()
	starts.sort()
	var seen_add := {}
	for s0 in starts:
		var start: int = s0
		# neu nasse Spalten: von der gemeldeten Spalte aus durch nasse Spalten, die noch kein Gewässer sind
		var stack := PackedInt32Array([start])
		while not stack.is_empty():
			var i := stack[stack.size() - 1]
			stack.remove_at(stack.size() - 1)
			if seen_add.has(i):
				continue
			seen_add[i] = true
			var new_wet := col_body[i] == -1 and not (with_sea and sea[i] == 1) and wa.amount[i] / wa.area > wet_depth_m
			if new_wet:
				add[i] = true
			if new_wet or i == start:
				var ix := i % size_x
				for nb in [i - 1 if ix > 0 else -1, i + 1 if ix + 1 < size_x else -1, i - size_x, i + size_x]:
					var j: int = nb
					if j >= 0 and j < n and not seen_add.has(j):
						stack.append(j)
		# die gemeldete Spalte selbst: war sie Gewässer und ist jetzt trocken (zugeschüttet), fällt sie heraus.
		# Trockene Nachbarn bleiben Gewässer – ein Bach, der im Sommer wenig Wasser führt, verliert sein Bett nicht.
		if col_body[start] != -1 and wa.amount[start] / wa.area <= wet_depth_m:
			rem[start] = true
	# Gewässerspalten, die jetzt zum Gezeitengebiet gehören, zählen als Meer
	if sea_changed and with_sea:
		for i in all_wet:
			if sea[i] == 1:
				rem[i] = true
	if add.is_empty() and rem.is_empty():
		if sea_changed:
			_restructure(all_wet, sea)
		if survey_left > 0:
			survey_left -= 1
			if survey_left == 0:
				survey_cols = {}
		return sea_changed
	var keep := {}
	for i in all_wet:
		if not rem.has(i):
			keep[i] = true
	for i in add:
		keep[i] = true
	var list: Array = keep.keys()
	list.sort()
	_restructure(PackedInt32Array(list), sea)
	surveyed = true
	survey_left = SURVEY_QUIET_STEPS
	return true


## Neuer Aufbau mit erhaltener Wassermenge im Boden: Bodenfeuchte und Schnee werden auf die neue Landfläche
## umgerechnet; fällt die Landfläche einer Rasterzelle weg, wird ihre Bodenfeuchte als Versickern gebucht.
func _restructure(wet_list: PackedInt32Array, sea: PackedByteArray) -> void:
	var land_old := land_m2.duplicate()
	var total_old := land_total_m2
	_structure(wet_list, sea)
	if soil_mm.size() != gw * gh:
		return
	for g in soil_mm.size():
		var a0 := land_old[g]
		var a1 := land_m2[g]
		if a0 == a1:
			continue
		if a1 <= 0.0:
			totals["ground_out_m3"] += soil_mm[g] * a0 * 0.001
			soil_mm[g] = 0.0
		else:
			soil_mm[g] = soil_mm[g] * a0 / a1
	if total_old != land_total_m2:
		if land_total_m2 > 0.0:
			snow_mm = snow_mm * total_old / land_total_m2
		else:
			totals["ground_out_m3"] += snow_mm * total_old * 0.001
			snow_mm = 0.0


## Ausgangszustand einer neuen Welt.
func reset() -> void:
	soil_mm = PackedFloat64Array()
	soil_mm.resize(gw * gh)
	soil_mm.fill(float(p["soil_capacity_mm"]) * float(p["soil_start_fraction"]))
	snow_mm = 0.0
	pending_rain_mm = 0.0
	pending_snow_mm = 0.0
	steps = 0
	done = -1
	totals = {"precip_m3": 0.0, "evap_m3": 0.0, "et_m3": 0.0, "ground_in_m3": 0.0, "ground_out_m3": 0.0, "water_net_m3": 0.0}
	start_store_m3 = soil_m3() + snow_m3()
	changed_cols = PackedInt32Array()


func soil_m3() -> float:
	var s := 0.0
	for g in soil_mm.size():
		s += soil_mm[g] * land_m2[g]
	return s * 0.001


func snow_m3() -> float:
	return snow_mm * land_total_m2 * 0.001


## Alpha 1.5: Bodenfeuchte als Anteil des Speichers (0…1) an einer Geländespalte (für das Pflanzenwachstum).
func soil_fraction_at(col_x: int, col_z: int) -> float:
	if gw <= 0 or soil_mm.is_empty():
		return -1.0
	var i := clampi(col_x / per, 0, gw - 1) + clampi(col_z / per, 0, gh - 1) * gw
	return clampf(soil_mm[i] / maxf(1e-9, float(p["soil_capacity_mm"])), 0.0, 1.0)


func soil_mean_mm() -> float:
	return soil_m3() * 1000.0 / land_total_m2 if land_total_m2 > 0.0 else 0.0


## Gefallener Niederschlag dieses Takts (mm im Kartenmittel) vormerken.
func add_precip(mm: float, as_snow: bool) -> void:
	if as_snow:
		pending_snow_mm += mm
	else:
		pending_rain_mm += mm


func due(t: float) -> int:
	return floori(t / float(p["step_s"]) + 1e-6)


## Randspalten, Ufer auf Seehöhe und Verzeichnis des Wassers außerhalb der Gewässer zum jetzigen Stand (Alpha 1.9): nach
## jedem Neuaufbau, nach dem Laden und nach Geländeänderungen am Wasser. Alles nur aus Gelände und Aufbau abgeleitet.
func _sync(wa: WaterSystem) -> void:
	var key := Vector2i(structure_count, wa.setup_count)
	if key == _synced and edge.size() == wa.amount.size() and not _shore_dirty:
		return
	_shore_dirty = false
	var n := size_x * size_z
	edge = PackedByteArray()
	edge.resize(n)
	var mask := PackedByteArray()
	mask.resize(n)
	var with_sea := sea_used.size() == n
	for i in all_wet:
		mask[i] = 1
		edge[i] = 1 if _is_edge(wa, i) else 0
	if with_sea:
		for i in n:
			if sea_used[i] == 1:
				mask[i] = 1
	# Ufer auf Seehöhe: vom Rand der Gewässer aus über zusammenhängende Spalten, deren Boden genau auf dem Bezugsspiegel
	# liegt (Breitensuche in fester Reihenfolge; jede Spalte gehört zum ersten Gewässer, das sie erreicht)
	shore_of = PackedInt32Array()
	shore_of.resize(n)
	shore_of.fill(-1)
	var queue := PackedInt32Array()
	for i in all_wet:
		if edge[i] == 1:
			queue.append(i)
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		var b := col_body[i] if col_body[i] != -1 else shore_of[i]
		var x := i % size_x
		for nb in [i - 1 if x > 0 else -1, i + 1 if x + 1 < size_x else -1, i - size_x, i + size_x]:
			var j: int = nb
			if j < 0 or j >= n or mask[j] == 1 or shore_of[j] != -1:
				continue
			if absf(float(wa.ground[j]) * wa.cell - ref_level_m) < 1e-6:
				shore_of[j] = b
				queue.append(j)
	if key != _synced:
		wa.set_bodies(mask)
	_synced = key


## Hat die Gewässerspalte einen Nachbarn, der anders gebucht wird? Anders gebucht: gehört nicht zum selben Gewässer,
## oder nur eine der beiden Spalten liegt unter dem Bezugsspiegel (nur dort gleicht sich der See dem Grundwasser an).
func _is_edge(wa: WaterSystem, i: int) -> bool:
	var b := col_body[i]
	if b == -1:
		return false
	var low := float(wa.ground[i]) * wa.cell < ref_level_m - 1e-9
	var x := i % size_x
	for nb in [i - 1 if x > 0 else -1, i + 1 if x + 1 < size_x else -1, i - size_x, i + size_x]:
		var j: int = nb
		if j < 0 or j >= size_x * size_z:
			continue
		if col_body[j] != b or (float(wa.ground[j]) * wa.cell < ref_level_m - 1e-9) != low:
			return true
	return false


## Liegt die überspülte Uferspalte am Rand der überspülten Fläche ihres Gewässers – neben einer Spalte, die der Schritt
## anders bucht (trocken, anderes Gewässer, höheres oder tieferes Land)?
func _is_rim(wa: WaterSystem, i: int, body: int) -> bool:
	var x := i % size_x
	for nb in [i - 1 if x > 0 else -1, i + 1 if x + 1 < size_x else -1, i - size_x, i + size_x]:
		var j: int = nb
		if j < 0 or j >= size_x * size_z or col_body[j] == body:
			continue
		if shore_of[j] != body or wa.amount[j] <= 0.0:
			return true
	return false


## Das Gelände einer Spalte hat sich geändert: Lag sie auf Seehöhe oder liegt sie jetzt dort, gehört sie zum Ufer oder nicht
## mehr – vor dem nächsten Schritt neu zuordnen (so rechnet ein laufendes Spiel wie ein geladenes).
func note_ground(wa: WaterSystem, col: int) -> void:
	if gw == 0 or shore_of.size() != wa.ground.size() or col < 0 or col >= shore_of.size():
		return
	if shore_of[col] != -1 or absf(float(wa.ground[col]) * wa.cell - ref_level_m) < 1e-6:
		_shore_dirty = true


## Fällige Schritte bis zur Zeit `now` rechnen. hour_s = Sekunden je Spielstunde.
func run_due(now: float, dt: float, wa: WaterSystem, hour_s: float, air_c: float, wind_m_s: float, cloud: float) -> int:
	changed_cols = PackedInt32Array()
	crossed = PackedInt32Array()
	if gw == 0:
		return 0
	if done < 0:
		done = due(maxf(now - dt, 0.0))
	var target := due(now)
	var n := 0
	while done < target:
		done += 1
		n += 1
		_step(wa, float(p["step_s"]) / hour_s, air_c, wind_m_s, cloud)
	return n


func _step(wa: WaterSystem, hours: float, air_c: float, wind_m_s: float, cloud: float) -> void:
	steps += 1
	survey(wa)
	_sync(wa)
	# Überspültes Ufer (Alpha 1.9): Spalten auf Seehöhe, auf denen Wasser steht, zählen in diesem Schritt als Wasser –
	# Regen fällt hinein statt in den Boden, sie verdunsten, bekommen ihren Teil des Quellwassers und folgen dem Grundwasser
	# wie der See. Bis 1.8 blieb jede Stunde ein Unterschied, den der ganze See durch Fließen ausgleichen musste.
	var outs: Array = wa.outside.keys()
	outs.sort()
	var fz := not wa.frozen.is_empty()
	var flooded := PackedInt32Array()      # überspülte Spalten je Rasterzelle
	flooded.resize(gw * gh)
	var flooded_body := PackedInt32Array()
	flooded_body.resize(body_size.size())
	for key in outs:
		var i: int = key
		if shore_of[i] != -1 and not (fz and wa.frozen[i] == 1):
			flooded[(i % size_x) / per + ((i / size_x) / per) * gw] += 1
			flooded_body[shore_of[i]] += 1
	var rain := pending_rain_mm
	var snow := pending_snow_mm
	pending_rain_mm = 0.0
	pending_snow_mm = 0.0
	var cap := float(p["soil_capacity_mm"])
	# offene Verdunstung dieses Schritts in mm
	var e_open := float(p["evap_mm_h_at_20c"]) * maxf(0.0, air_c) / 20.0 * (1.0 + float(p["evap_wind_factor"]) * wind_m_s) * (1.0 - float(p["evap_cloud_loss"]) * clampf(cloud, 0.0, 1.0)) * hours
	# Schnee: fällt auf das Land als Decke, schmilzt über 0 °C
	snow_mm += snow
	var melt := 0.0
	if air_c > 0.0 and snow_mm > 0.0:
		melt = minf(snow_mm, float(p["melt_mm_h_per_c"]) * air_c * hours)
		snow_mm -= melt
	totals["precip_m3"] += (rain + snow) * 0.001 * (land_total_m2 + float(all_wet.size()) * col_area)
	# Land: Bodenfeuchte je Rasterzelle – Regen und Schmelze hinein, Verdunstung und Quellwasser hinaus
	var base_k := minf(1.0, float(p["baseflow_per_h"]) * hours)
	var et_k := float(p["et_factor"]) * e_open
	var inflow := {}      # nasse Rasterzelle → m³ in diesem Schritt
	for g in soil_mm.size():
		var area := land_m2[g]
		if area <= 0.0:
			continue
		var dry := 1.0 - float(flooded[g]) * col_area / area      # Anteil ohne überspültes Ufer
		var s := soil_mm[g] + rain * dry + melt
		var et := minf(s, et_k * dry * minf(1.0, s / cap) if cap > 0.0 else 0.0)
		s -= et
		totals["et_m3"] += et * 0.001 * area
		var out := s * base_k
		s -= out
		if s > cap:
			out += s - cap
			s = cap
		if out > 0.0:
			var tgt := drain[g]
			if tgt >= 0:
				inflow[tgt] = float(inflow.get(tgt, 0.0)) + out * 0.001 * area
			else:
				totals["ground_out_m3"] += out * 0.001 * area      # Karte ohne Gewässer: versickert
		soil_mm[g] = s
	# Abfluss in Meereszellen (Abflussziel ohne Spaltenliste, nur Karten mit Meer): verlässt die Karte
	for tgt in inflow:
		if not wet_cols.has(tgt):
			totals["ground_out_m3"] += float(inflow[tgt])
	# Gewässer: Regen und Schnee direkt, Quellwasser, Verdunstung, Austausch mit dem Grundwasser
	var direct := (rain + snow) * 0.001 * col_area
	var e_col := e_open * 0.001 * col_area
	var gk := minf(1.0, float(p["groundwater_per_h"]) * hours)
	var net := 0.0
	# Quellwasser je Gewässer sammeln und gleichmäßig auf alle seine Spalten verteilen
	var body_share := PackedFloat64Array()
	body_share.resize(body_size.size())
	var in_keys: Array = inflow.keys()
	in_keys.sort()
	for tgt in in_keys:
		if cell_body.has(tgt):
			body_share[int(cell_body[tgt])] += float(inflow[tgt])
	for b in body_share.size():
		body_share[b] = body_share[b] / float(maxi(body_size[b] + flooded_body[b], 1))
	var keys: Array = wet_cols.keys()
	keys.sort()
	var evap := 0.0
	var g_in := 0.0
	var g_out := 0.0
	# Tiefengrenzen der Navigation: Regen, Verdunstung und Grundwasser heben und senken den Spiegel außerhalb des
	# Wassermodells – Spalten, die dabei eine Grenze kreuzen, meldet dieser Schritt selbst (Alpha 1.9).
	var marks := wa.depth_marks
	var mark_max := marks[marks.size() - 1] if not marks.is_empty() else -1.0
	# örtliche Namen für die Felder des Wassermodells (derselbe Speicher): die Schleife läuft über jede Gewässerspalte
	var am := wa.amount
	var gr := wa.ground
	var wc := wa.cell
	var ar := wa.area
	var low_m := ref_level_m - 1e-9
	for g in keys:
		var cols: PackedInt32Array = wet_cols[g]
		var fed := false
		for i in cols:
			var share := body_share[col_body[i]]
			if share > 0.0:
				fed = true
			var a0 := am[i]
			var a := a0 + direct + share
			var wake := edge[i] == 1
			if a < e_col:
				wake = true                # fast trocken: trägt die Verdunstung nicht voll
				evap += a
				a = 0.0
			else:
				evap += e_col
				a -= e_col
			var ground_m := gr[i] * wc
			if ground_m < low_m:
				# Seebecken: Spiegel gleicht sich dem Grundwasserspiegel an (äußerer Fluss „Grundwasser“)
				var dv := (ref_level_m - (ground_m + a / ar)) * gk * ar
				if dv >= 0.0:
					g_in += dv
				else:
					if a < -dv:
						wake = true
						dv = -a
					g_out += -dv
				a += dv
			net += a - a0
			am[i] = a
			if wake:
				wa.active[i] = true        # am Rand kann Wasser übertreten – das Wassermodell rechnet dort nach
			var d1 := a / ar
			var d0 := a0 / ar
			if d1 <= mark_max or d0 <= mark_max:
				for m in marks:
					if (d0 > m) != (d1 > m):
						crossed.append(i)
						break
		if fed:
			changed_cols.append_array(cols)
	# Wasser außerhalb der Gewässer (Verzeichnis WaterSystem.outside, aufsteigend):
	# 1. Überspültes Ufer: dieselbe Buchung wie im See (siehe oben).
	# 2. Dünne Filme versickern (nur mit Grundwasseraustausch): Wasser, das sich als Film von weniger als film_mm über
	#    trockenes Land verteilt hat, geht in den Boden (Abgang „Grundwasser“). Ohne das bleiben tausende fast trockene
	#    Spalten dauernd aktiv. Am Ufer auf Seehöhe gilt ein Zehntel davon, sonst zöge jede Stunde neues Wasser aus dem See
	#    nach. Alpha 1.9: gilt für JEDEN Film, auch wenn er schon ruht – ein geladenes Spiel rechnet so wie ein laufendes.
	var film_m3 := float(p.get("film_mm", 0.0)) * 0.001 * col_area if gk > 0.0 else 0.0
	var rain_col := rain * 0.001 * col_area
	for key in outs:
		var i: int = key
		if fz and wa.frozen[i] == 1:
			continue
		var a0 := am[i]
		var a := a0
		var limit := film_m3
		var sb := shore_of[i]
		var wake := false
		if sb != -1:
			limit = film_m3 * 0.1
			a += rain_col + body_share[sb]
			var ev := minf(a, e_col)
			evap += ev
			a -= ev
			var want := (ref_level_m - (gr[i] * wc + a / ar)) * gk * ar
			var dv := maxf(-a, want)
			if dv >= 0.0:
				g_in += dv
			else:
				g_out += -dv
			a += dv
			# Am Rand der überspülten Fläche ändert sich die Spiegeldifferenz zum Nachbarn: dort rechnet das Wassermodell nach.
			wake = ev < e_col or dv != want or _is_rim(wa, i, sb)
		if a < limit:
			g_out += a
			a = 0.0
			wa.outside.erase(i)
			wake = true                    # versickert: tiefer als seine Nachbarn, die noch Wasser tragen
		if a == a0:
			continue
		net += a - a0
		am[i] = a
		if wake:
			wa.active[i] = true
		var d1 := a / ar
		var d0 := a0 / ar
		if d1 <= mark_max or d0 <= mark_max:
			for m in marks:
				if (d0 > m) != (d1 > m):
					crossed.append(i)
					break
	totals["evap_m3"] += evap
	totals["ground_in_m3"] += g_in
	totals["ground_out_m3"] += g_out
	totals["water_net_m3"] += net


## Buchungsfehler in m³ (0 = jede Menge genau einmal gebucht):
## Niederschlag + Grundwasser hinein − Verdunstung − Grundwasser hinaus = Zuwachs von Bodenfeuchte + Schnee + Gewässern.
func balance_error_m3() -> float:
	var flux: float = totals["precip_m3"] + totals["ground_in_m3"] - totals["evap_m3"] - totals["et_m3"] - totals["ground_out_m3"]
	# Alpha 1.11: Wasser, das Wesen aus Gewässern schöpfen (geschöpft) und auf den Boden gießen (gegossen) – nur wenn es vorkam
	if totals.has("taken_m3"):
		flux -= float(totals["taken_m3"])
	if totals.has("poured_m3"):
		flux += float(totals["poured_m3"])
	return (soil_m3() + snow_m3() - start_store_m3) + float(totals["water_net_m3"]) - flux


func to_dict() -> Dictionary:
	var d := {"soil_b64": Marshalls.raw_to_base64(soil_mm.to_byte_array()), "cells": soil_mm.size(), "snow_mm": snow_mm,
		"pending_rain_mm": pending_rain_mm, "pending_snow_mm": pending_snow_mm, "steps": steps, "totals": totals.duplicate(),
		"start_store_m3": start_store_m3, "params": p.duplicate()}
	# Alpha 1.4 (AP6): nur wenn Gelände am Wasser geändert wurde – alle anderen Spielstände bleiben unverändert
	if surveyed:
		d["bodies_b64"] = Marshalls.raw_to_base64(all_wet.to_byte_array())
	if survey_left > 0:
		var sc: Array = survey_cols.keys()
		sc.sort()
		d["survey_cols"] = sc
		d["survey_left"] = survey_left
	if not sea_pending.is_empty():
		var sp: Array = sea_pending.keys()
		sp.sort()
		d["sea_pending"] = sp
	return d


## sea: Gezeitengebiet des geladenen Geländes (leer = kein Meer). Der Aufbau ist vorher aus der Ausgangslage gerechnet
## (build); hier kommen der gespeicherte Bestand der Gewässer und das jetzige Gezeitengebiet dazu.
func from_dict(d: Dictionary, sea: PackedByteArray = PackedByteArray()) -> Array:
	var pd = d.get("params", {})
	if typeof(pd) != TYPE_DICTIONARY:
		return ["Wasserkreislauf: params muss ein Objekt sein."]
	var rest_now := float(p.get("rest_mm", DEFAULTS["rest_mm"]))
	var errs := setup(pd)
	if not errs.is_empty():
		return errs
	p["rest_mm"] = rest_now      # Alpha 1.9: die Ruheschwelle gehört zur Rechnung, nicht zur Welt – auch ältere Spielstände rechnen mit der jetzigen
	var bytes := Marshalls.base64_to_raw(str(d.get("soil_b64", "")))
	var arr := bytes.to_float64_array()
	if arr.size() != gw * gh or int(d.get("cells", -1)) != gw * gh:
		return ["Wasserkreislauf: Bodenfeuchte passt nicht zur Karte (%d statt %d Rasterzellen)." % [arr.size(), gw * gh]]
	soil_mm = arr
	snow_mm = maxf(0.0, float(d.get("snow_mm", 0.0)))
	pending_rain_mm = float(d.get("pending_rain_mm", 0.0))
	pending_snow_mm = float(d.get("pending_snow_mm", 0.0))
	steps = int(d.get("steps", 0))
	start_store_m3 = float(d.get("start_store_m3", 0.0))
	var t: Dictionary = d.get("totals", {})
	for k in totals:
		totals[k] = float(t.get(k, 0.0))
	for k in ["taken_m3", "poured_m3"]:        # Alpha 1.11 (nur wenn vorhanden)
		if t.has(k):
			totals[k] = float(t[k])
	done = -1
	# Alpha 1.4 (AP6): Bestand der Gewässer und Gezeitengebiet, mit denen zuletzt gerechnet wurde
	var n := size_x * size_z
	survey_cols = {}
	survey_left = 0
	sea_pending = {}
	surveyed = false
	var sea_then := sea.duplicate() if sea.size() == n else PackedByteArray()
	if typeof(d.get("sea_pending", [])) == TYPE_ARRAY:
		for c in d.get("sea_pending", []):
			var ci := int(c)
			if ci < 0 or ci >= n:
				return ["Wasserkreislauf: sea_pending nennt eine Spalte außerhalb der Karte."]
			if sea_then.size() != n:
				sea_then = PackedByteArray()
				sea_then.resize(n)
			sea_then[ci] = 0 if sea_then[ci] == 1 else 1      # Stand vor der noch nicht übernommenen Änderung
			sea_pending[ci] = true
	var wet := initial_wet
	if d.has("bodies_b64"):
		var bb := Marshalls.base64_to_raw(str(d["bodies_b64"])).to_int32_array()
		var last := -1
		for c in bb:
			if c <= last or c >= n:
				return ["Wasserkreislauf: Gewässerspalten im Spielstand sind ungültig."]
			last = c
		wet = bb
		surveyed = true
	if surveyed or sea_then != sea_used:
		_structure(wet, sea_then)
	if typeof(d.get("survey_cols", [])) == TYPE_ARRAY and int(d.get("survey_left", 0)) > 0:
		for c in d.get("survey_cols", []):
			if int(c) >= 0 and int(c) < n:
				survey_cols[int(c)] = true
		survey_left = int(d.get("survey_left", 0))
	return errs
