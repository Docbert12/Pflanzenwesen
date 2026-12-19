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
## Schritt: alle step_s Sekunden Simulationszeit (Vorgabe 25 s = eine Spielstunde; aus der Simulationszeit
## abgeleitet, wie das Wassermodell). Regen, Verdunstung und Grundwasser ändern alle Gewässerspalten gleichmäßig
## und brauchen keine Neuberechnung des Wassermodells; aktiviert werden nur Spalten, die Quellwasser bekommen.
## Zeitmaß: Das Spieljahr hat 32 Tage, die Jahresmengen (Regen ≈ 800 mm, Verdunstung ≈ 700 mm von offenen
## Flächen) sind die eines Erdjahres – je Spielstunde fällt und verdunstet deshalb rund elfmal so viel wie in der Natur.

const DEFAULTS := {"step_s": 25.0, "soil_capacity_mm": 60.0, "soil_start_fraction": 0.5, "baseflow_per_h": 0.01,
	"evap_mm_h_at_20c": 1.8, "evap_wind_factor": 0.08, "evap_cloud_loss": 0.5, "et_factor": 0.6,
	"groundwater_per_h": 0.1, "melt_mm_h_per_c": 0.5, "rest_mm": 0.01, "film_mm": 1.0}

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
var changed_cols := PackedInt32Array()   # in diesem Takt mit Quellwasser gespeiste, aktivierte Spalten (für die Darstellung)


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
func build(wa: WaterSystem, size_x: int, size_z: int, cell_m: float, grid_m: float, wet_depth_m: float, level_m: float, sea: PackedByteArray = PackedByteArray()) -> void:
	per = maxi(1, int(round(grid_m / cell_m)))
	gw = int(ceil(float(size_x) / float(per)))
	gh = int(ceil(float(size_z) / float(per)))
	col_area = cell_m * cell_m
	ref_level_m = level_m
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
	var with_sea := sea.size() == size_x * size_z
	var wet_list: Array = []
	for z in size_z:
		var gz := z / per
		for x in size_x:
			var g := x / per + gz * gw
			counts[g] += 1
			var i := x + z * size_x
			if with_sea and sea[i] == 1:
				sea_n[g] += 1
				continue
			if wa.amount[i] / wa.area > wet_depth_m:
				wet_n[g] += 1
				wet_list.append(i)
				if not lists.has(g):
					lists[g] = []
				(lists[g] as Array).append(i)
	all_wet = PackedInt32Array(wet_list)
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


## Fällige Schritte bis zur Zeit `now` rechnen. hour_s = Sekunden je Spielstunde.
func run_due(now: float, dt: float, wa: WaterSystem, hour_s: float, air_c: float, wind_m_s: float, cloud: float) -> int:
	changed_cols = PackedInt32Array()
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
		var s := soil_mm[g] + rain + melt
		var et := minf(s, et_k * minf(1.0, s / cap) if cap > 0.0 else 0.0)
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
		body_share[b] = body_share[b] / float(maxi(body_size[b], 1))
	var keys: Array = wet_cols.keys()
	keys.sort()
	for g in keys:
		var cols: PackedInt32Array = wet_cols[g]
		var fed := false
		for i in cols:
			if body_share[col_body[i]] > 0.0:
				fed = true
				wa.active[i] = true      # der Spiegel steigt: am Ufer kann Wasser übertreten – das Wassermodell rechnet nach
		if fed:
			changed_cols.append_array(cols)
		for i in cols:
			var a := wa.amount[i] + direct + body_share[col_body[i]]
			var ev := minf(a, e_col)
			a -= ev
			totals["evap_m3"] += ev
			var ground_m := float(wa.ground[i]) * wa.cell
			if ground_m < ref_level_m - 1e-9:
				# Seebecken: Spiegel gleicht sich dem Grundwasserspiegel an (äußerer Fluss „Grundwasser“)
				var dv := (ref_level_m - (ground_m + a / wa.area)) * gk * wa.area
				if dv >= 0.0:
					totals["ground_in_m3"] += dv
				else:
					dv = -minf(a, -dv)
					totals["ground_out_m3"] += -dv
				a += dv
			net += a - wa.amount[i]
			wa.amount[i] = a
	# Dünne Wasserfilme außerhalb der Gewässer versickern (nur mit Grundwasseraustausch): Wasser, das sich als Film
	# von weniger als film_mm über trockenes Land verteilt hat, geht in den Boden (Abgang „Grundwasser“). Ohne das
	# bleiben tausende fast trockene Spalten dauernd im Wassermodell aktiv.
	var film_m3 := float(p.get("film_mm", 0.0)) * 0.001 * col_area
	if film_m3 > 0.0 and gk > 0.0:
		var fz := not wa.frozen.is_empty()
		for key in wa.active:
			var i: int = key
			if col_body[i] != -1 or (fz and wa.frozen[i] == 1):
				continue
			var a := wa.amount[i]
			if a > 0.0 and a < film_m3:
				totals["ground_out_m3"] += a
				net -= a
				wa.amount[i] = 0.0
	totals["water_net_m3"] += net


## Buchungsfehler in m³ (0 = jede Menge genau einmal gebucht):
## Niederschlag + Grundwasser hinein − Verdunstung − Grundwasser hinaus = Zuwachs von Bodenfeuchte + Schnee + Gewässern.
func balance_error_m3() -> float:
	var flux: float = totals["precip_m3"] + totals["ground_in_m3"] - totals["evap_m3"] - totals["et_m3"] - totals["ground_out_m3"]
	return (soil_m3() + snow_m3() - start_store_m3) + float(totals["water_net_m3"]) - flux


func to_dict() -> Dictionary:
	return {"soil_b64": Marshalls.raw_to_base64(soil_mm.to_byte_array()), "cells": soil_mm.size(), "snow_mm": snow_mm,
		"pending_rain_mm": pending_rain_mm, "pending_snow_mm": pending_snow_mm, "steps": steps, "totals": totals.duplicate(),
		"start_store_m3": start_store_m3, "params": p.duplicate()}


func from_dict(d: Dictionary) -> Array:
	var pd = d.get("params", {})
	if typeof(pd) != TYPE_DICTIONARY:
		return ["Wasserkreislauf: params muss ein Objekt sein."]
	var errs := setup(pd)
	if not errs.is_empty():
		return errs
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
	done = -1
	return errs
