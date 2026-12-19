class_name TideSystem
extends RefCounted
## Gezeiten (Alpha 1.3, AP9): Der Meeresspiegel hebt und senkt sich mit Mond und Sonne. Nur auf Karten mit Meer
## (Kartenvorlage `sea: true`), sonst tut die Klasse nichts.
##
## MODELL (vereinfacht, dokumentiert in docs/climate.md):
##   Pegel über Mittelwasser = a_Mond · cos(2 · H_Mond) + a_Sonne · cos(2 · H_Sonne)
## H = Stundenwinkel (0 = Gestirn steht im Süden am höchsten). Jedes Gestirn hebt das Wasser auf der ihm zugewandten
## und auf der abgewandten Seite – deshalb der doppelte Winkel: zwei Hochwasser je Mondtag (8/7 Spieltag bei einem
## Mondumlauf von 8 Tagen). Stehen Sonne und Mond in einer Linie (Neumond, Vollmond), addieren sich beide Anteile
## (Springtide); bei Halbmond heben sie sich teilweise auf (Nipptide). `lag_h` verschiebt das Hochwasser hinter den
## Höchststand des Mondes. Keine Wellen, keine Strömung im Meer, keine Küstenform.
##
## UMSETZUNG („Badewanne mit Schwellen“): Zum Gezeitengebiet gehören alle Spalten, die das Meer beim höchsten
## Hochwasser erreichen kann. Für jede steht fest, ab welchem Pegel sie Verbindung zum Meer hat (Schwelle = höchste
## Bodenstelle auf dem günstigsten Weg vom Meeresrand der Karte, einmal beim Weltaufbau bestimmt). Je Schritt
## (`step_s`) gilt: liegt der Pegel über der Schwelle, steht das Wasser dort auf Pegelhöhe; sonst ist die Spalte
## trocken – oder, in einer Mulde hinter einer Schwelle, bis zur Schwelle gefüllt (Gezeitentümpel). Das Meer ist ein
## unerschöpflicher Vorrat: was zu- oder abfließt, wird gebucht (totals). Der Strand folgt dem Pegel damit ohne
## Verzögerung. Das gewöhnliche Wassermodell (WaterSystem) rechnet im Gezeitengebiet nichts (`WaterSystem.frozen`);
## Bäche, die ins Meer münden, fließen bis zur Hochwasserlinie und verschwinden dort im Meer.
## Kosten: Nur der Uferstreifen („Band“: alles, was trockenfallen oder seicht werden kann) wird gesetzt – reihum, in
## jedem Simulationsschritt ein Stück, ein Durchgang dauert `cycle_s` (kein Ruck: nie alle Spalten auf einmal).
## Das tiefe Meer davor behält seine Wassermenge aus der Kartenerzeugung (Mittelwasser) – es ist immer tiefer als
## jede Grenze der Navigation, und gezeichnet wird das Meer als eine Fläche auf Pegelhöhe. Deshalb kostet ein großes
## Meer nichts.
## Grenzen: keine Strömung, keine Wellen, keine Verzögerung in Buchten; Tümpel sind von Anfang an gefüllt; ändert
## sich das Gelände im Gezeitengebiet (ab Alpha 1.4), muss build() neu laufen.

const DEFAULTS := {"moon_amplitude_m": 0.5, "sun_amplitude_m": 0.23, "lag_h": 0.0, "cycle_s": 1.0}

var p: Dictionary = DEFAULTS.duplicate()
var enabled: bool = false
var cols := PackedInt32Array()        # Spalten des Bands (Index im Wassermodell), nach Schwelle aufsteigend
var mask := PackedByteArray()         # 1 = Spalte des Gezeitengebiets ohne Tümpel (Darstellung: Meeresfläche)
var domain := PackedByteArray()       # 1 = Spalte des Gezeitengebiets: tiefes Meer + Band (Abfragen, WaterSystem.frozen)
var domain_count: int = 0             # Spalten im Gezeitengebiet
var deep_count: int = 0               # davon tiefes Meer (wird nie gesetzt)
var pools: int = 0                    # Spalten in Gezeitentümpeln (Schwelle über dem eigenen Boden)
var _ground_m := PackedFloat64Array() # Bodenhöhe je Spalte des Bands [m]
var _thr_m := PackedFloat64Array()    # Schwelle je Spalte des Bands [m]: ab diesem Pegel mit dem Meer verbunden
var depth_marks := PackedFloat64Array()   # Tiefengrenzen der Navigation [m] (vom Klimamodul gesetzt)
var last_crossed := PackedInt32Array()    # Spalten, deren Tiefe im letzten Schritt eine Grenze gekreuzt hat
var mean_level_m: float = 0.0
var level_m: float = 0.0              # Pegel [m] im letzten Simulationsschritt
var pos: int = 0                      # nächste Stelle im Band (reihum)
var primed: bool = false              # erster Durchgang (ganzes Band auf einmal, beim ersten Schritt einer neuen Welt) gelaufen
var steps: int = 0                    # gerechnete Simulationsschritte
var totals := {"in_m3": 0.0, "out_m3": 0.0}   # Austausch mit dem offenen Meer (in = ins Kartengebiet)
var side: String = "sued"


static func check(d: Dictionary) -> Array:
	var errs: Array = []
	for k in d:
		if str(k).begins_with("_"):
			continue
		if not DEFAULTS.has(k):
			errs.append("Gezeiten: unbekannter Wert '%s'." % str(k))
		elif typeof(d[k]) != TYPE_FLOAT and typeof(d[k]) != TYPE_INT:
			errs.append("Gezeiten: '%s' muss eine Zahl sein." % str(k))
	if errs.is_empty():
		var m := DEFAULTS.duplicate()
		for k in d:
			if not str(k).begins_with("_"):
				m[k] = float(d[k])
		if float(m["moon_amplitude_m"]) < 0.0 or float(m["sun_amplitude_m"]) < 0.0:
			errs.append("Gezeiten: Amplituden dürfen nicht negativ sein.")
		if float(m["cycle_s"]) <= 0.0:
			errs.append("Gezeiten: cycle_s muss positiv sein.")
	return errs


func setup(d: Dictionary) -> void:
	p = DEFAULTS.duplicate()
	for k in d:
		if not str(k).begins_with("_") and DEFAULTS.has(k):
			p[k] = float(d[k])


func max_amplitude_m() -> float:
	return float(p["moon_amplitude_m"]) + float(p["sun_amplitude_m"])


## Pegel über Mittelwasser [m] – reine Funktion von Tageszeit (0…1, 0,5 = Mittag) und Mondphase (0…1, 0 = Neumond).
func offset_m(time_of_day: float, moon_phase: float) -> float:
	var lag := float(p["lag_h"]) / 24.0
	var h_sun := TAU * (time_of_day - 0.5)
	var h_moon := TAU * (time_of_day - 0.5 - moon_phase - lag)
	return float(p["moon_amplitude_m"]) * cos(2.0 * h_moon) + float(p["sun_amplitude_m"]) * cos(2.0 * h_sun)


## Tidenhub des Tages [m] bei dieser Mondphase (Hochwasser minus Niedrigwasser, Näherung über die Amplitude).
func range_m(moon_phase: float) -> float:
	var am := float(p["moon_amplitude_m"])
	var a_s := float(p["sun_amplitude_m"])
	# Summe zweier Schwingungen gleicher Frequenz mit Phasenunterschied 2 · 2π · Phase
	return 2.0 * sqrt(am * am + a_s * a_s + 2.0 * am * a_s * cos(2.0 * TAU * moon_phase))


## Gezeitengebiet bestimmen (Schwellen je Spalte). Ohne Meer (enabled_map = false) leer.
## Verfahren: Fluten nach Höhenstufen vom Meeresrand der Karte aus – die Bodenhöhen sind ganze Zellen, deshalb reicht
## je Höhenstufe eine Liste (kein Sortieren). Jede Spalte bekommt die kleinste Schwelle, über die das Meer sie erreicht.
func build(wa: WaterSystem, cell: float, p_mean_level_m: float, enabled_map: bool, p_side: String) -> void:
	cols = PackedInt32Array()
	mask = PackedByteArray()
	domain = PackedByteArray()
	_ground_m = PackedFloat64Array()
	_thr_m = PackedFloat64Array()
	domain_count = 0
	deep_count = 0
	last_crossed = PackedInt32Array()
	pools = 0
	enabled = false
	pos = 0
	primed = false
	steps = 0
	totals = {"in_m3": 0.0, "out_m3": 0.0}
	mean_level_m = p_mean_level_m
	level_m = p_mean_level_m
	side = p_side
	if not enabled_map or wa == null or wa.amount.is_empty():
		return
	var w := wa.w
	var d := wa.d
	var top_m := mean_level_m + max_amplitude_m()            # höchstes Hochwasser
	var h_max := int(ceil(top_m / cell - 1e-9)) - 1            # höchste Bodenstufe, die noch überflutet werden kann
	if h_max < 0:
		return
	var thr := PackedInt32Array()
	thr.resize(w * d)
	thr.fill(-1)
	var buckets: Array = []                 # je Höhenstufe eine Liste (Array, nicht Packed*: wird über die Referenz ergänzt)
	for h in h_max + 1:
		buckets.append([])
	var seeds := PackedInt32Array()
	match side:
		"nord":
			for x in w:
				seeds.append(x)
		"ost":
			for z in d:
				seeds.append(z * w)
		"west":
			for z in d:
				seeds.append(w - 1 + z * w)
		_:
			for x in w:
				seeds.append(x + (d - 1) * w)
	for i in seeds:
		var g := wa.ground[i]
		if g <= h_max:
			thr[i] = g
			(buckets[g] as Array).append(i)
	for h in h_max + 1:
		var bh: Array = buckets[h]
		var k := 0
		while k < bh.size():
			var i: int = bh[k]
			k += 1
			if thr[i] != h:
				continue                      # über eine niedrigere Schwelle schon erreicht
			var x := i % w
			for n in [i - 1 if x > 0 else -1, i + 1 if x + 1 < w else -1, i - w, i + w]:
				var j: int = n
				if j < 0 or j >= w * d:
					continue
				var gj := wa.ground[j]
				if gj > h_max:
					continue
				var tj := maxi(h, gj)
				if thr[j] == -1 or tj < thr[j]:
					thr[j] = tj
					(buckets[tj] as Array).append(j)
	mask.resize(w * d)
	domain.resize(w * d)
	var mark_max := 0.0
	for m in depth_marks:
		mark_max = maxf(mark_max, m)
	var low_m := mean_level_m - max_amplitude_m()             # tiefstes Niedrigwasser
	var deep_below_m := low_m - mark_max - 0.05                # Boden tiefer als das: immer tiefer als jede Grenze
	var band: Array = []                                       # [Schwelle (Zellen), Index]
	for i in w * d:
		if thr[i] < 0:
			continue
		domain[i] = 1
		domain_count += 1
		if thr[i] > wa.ground[i]:
			pools += 1                        # Tümpel: zeichnet das gewöhnliche Wassernetz
		else:
			mask[i] = 1
	for i in w * d:
		if domain[i] == 0:
			continue
		var x := i % w
		# Rand zum Land (Nachbar außerhalb des Gezeitengebiets): dort kann ein Bach münden → gehört zum Band
		var edge := (x > 0 and domain[i - 1] == 0) or (x + 1 < w and domain[i + 1] == 0) or (i >= w and domain[i - w] == 0) or (i + w < w * d and domain[i + w] == 0)
		if float(wa.ground[i]) * cell < deep_below_m and thr[i] == wa.ground[i] and not edge:
			deep_count += 1
			continue
		band.append([thr[i], i])
	band.sort()                               # nach Schwelle, bei Gleichstand nach Index (fest)
	for e in band:
		var i: int = e[1]
		cols.append(i)
		_ground_m.append(float(wa.ground[i]) * cell)
		_thr_m.append(float(int(e[0])) * cell)
	enabled = domain_count > 0


## Ein Simulationsschritt: Pegel bestimmen und das nächste Stück des Bands auf den Pegel setzen (reihum; der
## allererste Schritt einer neuen Welt setzt das ganze Band). Bucht den Austausch mit dem offenen Meer.
## last_crossed: Spalten, deren Tiefe dabei eine Grenze der Navigation gekreuzt hat.
func tick(dt: float, time_of_day: float, moon_phase: float, wa: WaterSystem) -> void:
	if not enabled:
		return
	steps += 1
	level_m = mean_level_m + offset_m(time_of_day, moon_phase)
	last_crossed = PackedInt32Array()
	var n := cols.size()
	if n == 0:
		return
	var count := n
	if primed:
		count = mini(n, int(ceil(float(n) * dt / float(p["cycle_s"]))))
	primed = true
	var area := wa.area
	var lv := level_m
	var marks := depth_marks
	var lim := 0.0                                  # Menge, unter der eine Grenze gekreuzt werden kann
	for m in marks:
		lim = maxf(lim, m)
	lim = lim * area + 1e-9
	var crossed: Array = []
	var net := 0.0
	var k := pos
	for c in count:
		var i := cols[k]
		var t := _thr_m[k]
		var a := ((lv if lv > t else t) - _ground_m[k]) * area
		var a0 := wa.amount[i]
		if a != a0:
			net += a - a0
			wa.amount[i] = a
			if a < lim or a0 < lim:
				var d0 := a0 / area
				var d1 := a / area
				for m in marks:
					if (d0 > m) != (d1 > m):
						crossed.append(i)
						break
		k += 1
		if k >= n:
			k = 0
	pos = k
	if net >= 0.0:
		totals["in_m3"] += net
	else:
		totals["out_m3"] += -net
	if not crossed.is_empty():
		crossed.sort()
		last_crossed = PackedInt32Array(crossed)


## Wasser, das seit Beginn netto aus dem offenen Meer ins Kartengebiet kam [m³].
func net_m3() -> float:
	return float(totals["in_m3"]) - float(totals["out_m3"])


## Gehört die Spalte zum Gezeitengebiet (Meer, Strand, Watt, Gezeitentümpel)?
func is_sea(i: int) -> bool:
	return enabled and i >= 0 and i < domain.size() and domain[i] == 1


## Anzahl der Spalten des Bands, die beim Pegel l_m unter Wasser mit dem Meer verbunden sind (Anzeige, Tests).
func flooded_count(l_m: float) -> int:
	var n := 0
	for k in cols.size():
		if l_m > _thr_m[k] + 1e-9:
			n += 1
	return n


## Schwelle [m] einer Spalte des Bands (Tests); NAN, wenn die Spalte nicht zum Band gehört.
func threshold_m(i: int) -> float:
	var k := cols.find(i)
	return _thr_m[k] if k >= 0 else NAN


## Änderung des Pegels [m je Spieltag] – Vorzeichen: steigt (> 0) oder fällt (< 0). phase_per_day = 1 / Mondumlauf in Tagen.
func rate_m_per_day(time_of_day: float, moon_phase: float, phase_per_day: float) -> float:
	var lag := float(p["lag_h"]) / 24.0
	var h_sun := TAU * (time_of_day - 0.5)
	var h_moon := TAU * (time_of_day - 0.5 - moon_phase - lag)
	return -2.0 * TAU * (float(p["moon_amplitude_m"]) * sin(2.0 * h_moon) * (1.0 - phase_per_day) + float(p["sun_amplitude_m"]) * sin(2.0 * h_sun))


func to_dict() -> Dictionary:
	return {"values": p.duplicate(), "pos": pos, "primed": primed, "steps": steps, "level_m": level_m, "totals": totals.duplicate()}


## Zustand aus einem Spielstand (nach setup mit den gespeicherten Werten und nach build).
func restore_state(d: Dictionary) -> void:
	pos = clampi(int(d.get("pos", 0)), 0, maxi(cols.size() - 1, 0))
	primed = bool(d.get("primed", false))
	steps = int(d.get("steps", 0))
	level_m = float(d.get("level_m", mean_level_m))
	var t: Dictionary = d.get("totals", {}) if typeof(d.get("totals", {})) == TYPE_DICTIONARY else {}
	for k in totals:
		totals[k] = float(t.get(k, 0.0))
