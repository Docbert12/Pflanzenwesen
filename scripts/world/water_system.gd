class_name WaterSystem
extends RefCounted
## EINFACHES MENGENBASIERTES WASSER-HÖHENMODELL – keine Flüssigkeitsphysik.
## Je Terrainspalte (x, z) wird eine Wassermenge in m³ geführt. Sie liegt auf der höchsten
## festen Zelle der Spalte. Wasserspiegel = Bodenhöhe + Menge / Spaltenfläche.
## Pro Schritt fließt zwischen 4-Nachbarn Wasser vom höheren zum niedrigeren Spiegel.
## Erhaltung: jede Übertragung wird paarweise gebucht (−q / +q); Mengen werden nie negativ,
## weil jede Spalte pro Schritt höchstens ¼ ihres Wassers je Nachbar abgibt.
## Feste Barrieren: liegt der Boden des Nachbarn über dem eigenen Spiegel, fließt nichts hinüber.
## Grenzen: nur EINE Wasserschicht je Spalte; Höhlen und Überhänge (Luft unter festen Zellen)
## werden nicht gefüllt; kein Druck, keine Strömungsgeschwindigkeit, keine Verdunstung.
##
## Alpha 1.2 (AP7): AKTIVE SPALTEN. step() rechnet nur Paare, an denen eine aktive Spalte beteiligt ist.
## Aktiv sind Spalten, die im letzten Schritt Wasser getauscht haben, deren Boden sich geändert hat
## (update_column) oder die beim Aufsetzen Wasser hatten. Ein Paar aus zwei inaktiven Spalten hat
## unveränderte Spiegel und beim letzten Rechnen keinen Fluss gehabt → es fließt auch jetzt nichts.
## Die Flüsse werden in derselben Reihenfolge (aufsteigender Index, erst Ost, dann Süd) gebucht wie
## bei der Rechnung über alle Spalten (step_all) – das Ergebnis ist bitgleich (Test TestWorldLarge._t15).

var w: int
var d: int
var cell: float
var area: float
var flow_rate: float = 2.0   # Anteil der Spiegeldifferenz pro Sekunde (Spielparameter)
var amount := PackedFloat64Array()
var ground := PackedInt32Array()  # Bodenhöhe in Zellen
var initial_total: float = 0.0
var steps: int = 0
var setup_count: int = 0               # zählt setup() (neues Spiel, Laden): WaterModule ordnet sich danach neu ein
var active := {}                       # Spaltenindex → true: wird im nächsten Schritt gerechnet
var last_active: int = 0               # aktive Spalten im letzten Schritt (Messwert)
var last_pairs: int = 0                # gerechnete Paare im letzten Schritt (Messwert)
## Alpha 1.3 (AP9): festgehaltene Spalten (Gezeitengebiet, TideSystem). Ihr Wasserstand kommt vom Pegel des Meeres,
## nicht vom Fließmodell: Paare aus ZWEI festgehaltenen Spalten werden nie gerechnet. Paare mit einer freien Spalte
## laufen wie immer (ein Bach fließt ins Meer). Leer = alles wie bisher (bitgleich).
var frozen := PackedByteArray()
## Alpha 1.3: Ruheschwelle [m]. Ist der Spiegelunterschied zweier Nachbarn kleiner, fließt nichts – ein See kommt zur
## Ruhe, statt endlos Bruchteile von Mikrometern auszugleichen (die Spalten bleiben sonst dauernd aktiv).
## 1e-9 = Verhalten bis Alpha 1.2 (bitgleich); Welten mit Wasserkreislauf setzen den Wert aus `hydrology.rest_mm`.
var rest_m: float = 1e-9
## Alpha 1.9 (Leistung): Merkfeld der Spalten, die der Wasserkreislauf führt (1 = Gewässer oder Meer; leer = Welt ohne
## Wasserkreislauf), und ein Verzeichnis aller Spalten AUSSERHALB davon, auf denen Wasser steht (überspültes Ufer,
## dünne Filme). Das Verzeichnis folgt jedem Schritt; HydrologySystem lässt daraus Filme versickern – auch solche, die
## schon ruhen –, ohne die Karte abzusuchen. Es ist aus dem Zustand abgeleitet und steht nicht im Spielstand.
var body_mask := PackedByteArray()
var outside := {}
var _act := PackedByteArray()       # Merkfeld des Schritts: 1 = aktive Spalte
var _seen := PackedByteArray()      # Merkfeld des Schritts: 1 = schon als Ursprung aufgenommen
var depth_marks := PackedFloat64Array()   # Tiefengrenzen [m]; Kreuzungen landen in last_crossed (Navigation)
var last_crossed := PackedInt32Array()    # Spalten, deren Tiefe im letzten Schritt eine Grenze gekreuzt hat


func setup(data: VoxelData, palette: VoxelPalette, initial: PackedFloat64Array, rate: float) -> void:
	w = data.size.x
	d = data.size.z
	cell = data.cell_size
	area = cell * cell
	flow_rate = rate
	amount = initial.duplicate()
	if frozen.size() != w * d:
		frozen = PackedByteArray()      # andere Welt; gleiche Welt (Laden): die Meldung des Gezeitengebiets bleibt
	body_mask = PackedByteArray()       # der Wasserkreislauf meldet seine Spalten vor seinem nächsten Schritt neu (setup_count)
	outside = {}
	ground.resize(w * d)
	for z in d:
		for x in w:
			ground[x + w * z] = data.column_top(x, z, palette.solid)
	initial_total = total()
	steps = 0
	setup_count += 1
	mark_all_active()


## Alle Spalten mit Wasser aktiv setzen (nach dem Aufsetzen oder wenn Mengen direkt gesetzt wurden).
func mark_all_active() -> void:
	active.clear()
	var fz := not frozen.is_empty()
	for i in amount.size():
		if amount[i] > 0.0 and not (fz and frozen[i] == 1):
			active[i] = true


## Festgehaltene Spalten setzen (TideSystem; leer = keine) und sie aus den aktiven Spalten nehmen: untereinander
## rechnen sie nie, und ein freier Nachbar mit Wasser ist selbst aktiv.
func set_frozen(mask: PackedByteArray) -> void:
	frozen = mask if mask.size() == amount.size() else PackedByteArray()
	if frozen.is_empty():
		return
	for i in active.keys():
		if frozen[int(i)] == 1:
			active.erase(i)


## Spalten des Wasserkreislaufs übernehmen (HydrologySystem; leer = keiner) und das Verzeichnis `outside` neu aufbauen.
func set_bodies(mask: PackedByteArray) -> void:
	outside = {}
	body_mask = mask if mask.size() == amount.size() else PackedByteArray()
	if body_mask.is_empty():
		return
	for i in amount.size():
		if body_mask[i] == 0 and amount[i] > 0.0:
			outside[i] = true


## Eine Spalte (Index x + w·z) aktiv setzen, z. B. nachdem ihre Menge von außen geändert wurde.
func activate(i: int) -> void:
	if i >= 0 and i < amount.size():
		active[i] = true


func update_column(data: VoxelData, palette: VoxelPalette, x: int, z: int) -> void:
	if x < 0 or z < 0 or x >= w or z >= d:
		return
	var i := x + w * z
	var g := data.column_top(x, z, palette.solid)
	if g != ground[i]:
		ground[i] = g
		active[i] = true


func level_m(i: int) -> float:
	return ground[i] * cell + amount[i] / area


func depth_m(i: int) -> float:
	return amount[i] / area


func total() -> float:
	var s := 0.0
	for a in amount:
		s += a
	return s


## Ein Schritt nur über die aktiven Spalten (AP7). Gibt die insgesamt bewegte Menge [m³] zurück.
## Alpha 1.3: gleiche Rechnung in gleicher Reihenfolge wie bisher (bitgleich, Test TestWorldLarge._t15), aber mit
## Merkfeldern statt Wörterbuch-Abfragen und ohne Funktionsaufruf je Paar – das Wasser ist der teuerste Dauerposten.
func step(dt: float) -> float:
	steps += 1
	last_crossed = PackedInt32Array()
	last_active = active.size()
	if active.is_empty():
		last_pairs = 0
		return 0.0
	var k := minf(flow_rate * dt, 0.25)
	var total_n := w * d
	if _act.size() != total_n:
		_act = PackedByteArray()
		_act.resize(total_n)
		_seen = PackedByteArray()
		_seen.resize(total_n)
	# Ursprünge der Paare: jede aktive Spalte (Ost- und Südpaar) und ihr West- bzw. Nordnachbar
	var ord := PackedInt32Array()
	for a in active:
		var ai: int = a
		_act[ai] = 1
		if _seen[ai] == 0:
			_seen[ai] = 1
			ord.append(ai)
		if ai % w > 0 and _seen[ai - 1] == 0:
			_seen[ai - 1] = 1
			ord.append(ai - 1)
		if ai >= w and _seen[ai - w] == 0:
			_seen[ai - w] = 1
			ord.append(ai - w)
	ord.sort()
	var n := ord.size()
	var fe := PackedFloat64Array()
	var fs := PackedFloat64Array()
	fe.resize(n)
	fs.resize(n)
	var pairs := 0
	var fz := not frozen.is_empty()
	var rest := rest_m
	for t in n:
		var i := ord[t]
		var x := i % w
		var ia := _act[i] == 1
		var fi := fz and frozen[i] == 1
		var ai_amt := amount[i]
		var li := ground[i] * cell + ai_amt / area
		if x + 1 < w and (ia or _act[i + 1] == 1) and not (fi and frozen[i + 1] == 1):
			var je := i + 1
			var dle := li - (ground[je] * cell + amount[je] / area)
			if dle > rest:
				fe[t] = minf(k * dle * area, ai_amt * 0.25)
			elif dle < -rest:
				fe[t] = -minf(k * -dle * area, amount[je] * 0.25)
			pairs += 1
		if i + w < total_n and (ia or _act[i + w] == 1) and not (fi and frozen[i + w] == 1):
			var js := i + w
			var dls := li - (ground[js] * cell + amount[js] / area)
			if dls > rest:
				fs[t] = minf(k * dls * area, ai_amt * 0.25)
			elif dls < -rest:
				fs[t] = -minf(k * -dls * area, amount[js] * 0.25)
			pairs += 1
	last_pairs = pairs
	# Merkfelder zurücksetzen
	for a in active:
		_act[int(a)] = 0
	for t in n:
		_seen[ord[t]] = 0
	# Flüsse buchen. Geänderte Spalten in der Reihenfolge ihres ersten Auftretens merken (= Reihenfolge der neuen
	# aktiven Spalten wie bisher); mit Tiefengrenzen zusätzlich ihre Menge vor dem Schritt.
	var marks := not depth_marks.is_empty()
	var touched := PackedInt32Array()
	var before := PackedFloat64Array()
	var moved := 0.0
	for t in n:
		var i := ord[t]
		var qe := fe[t]
		if qe != 0.0:
			var je := i + 1
			if _seen[i] == 0:
				_seen[i] = 1
				touched.append(i)
				if marks: before.append(amount[i])
			if _seen[je] == 0:
				_seen[je] = 1
				touched.append(je)
				if marks: before.append(amount[je])
			amount[i] -= qe
			amount[je] += qe
			moved += absf(qe)
		var qs := fs[t]
		if qs != 0.0:
			var js := i + w
			if _seen[i] == 0:
				_seen[i] = 1
				touched.append(i)
				if marks: before.append(amount[i])
			if _seen[js] == 0:
				_seen[js] = 1
				touched.append(js)
				if marks: before.append(amount[js])
			amount[i] -= qs
			amount[js] += qs
			moved += absf(qs)
	var next := {}
	for c in touched:
		next[c] = true
		_seen[c] = 0
	active = next
	if not body_mask.is_empty():
		for c in touched:
			if body_mask[c] == 0:
				if amount[c] > 0.0:
					outside[c] = true
				else:
					outside.erase(c)
	if marks:
		var cr: Array = []
		for u in touched.size():
			var c := touched[u]
			var d0: float = before[u] / area
			var d1: float = amount[c] / area
			for m in depth_marks:
				if (d0 > m) != (d1 > m):
					cr.append(c)
					break
		cr.sort()
		last_crossed = PackedInt32Array(cr)
	return moved


## Ein Schritt über ALLE Spalten (Rechnung bis Alpha 1.1). Bleibt als Vergleich für step() erhalten.
func step_all(dt: float) -> float:
	steps += 1
	var n := w * d
	var flow_e := PackedFloat64Array()
	var flow_s := PackedFloat64Array()
	flow_e.resize(n)
	flow_s.resize(n)
	var k := minf(flow_rate * dt, 0.25)
	for z in d:
		for x in w:
			var i := x + w * z
			var li := ground[i] * cell + amount[i] / area
			var fi := not frozen.is_empty() and frozen[i] == 1
			if x + 1 < w and not (fi and frozen[i + 1] == 1):
				flow_e[i] = _pair_flow(i, i + 1, li, k)
			if z + 1 < d and not (fi and frozen[i + w] == 1):
				flow_s[i] = _pair_flow(i, i + w, li, k)
	var moved := 0.0
	var next := {}
	for z in d:
		for x in w:
			var i := x + w * z
			var qe := flow_e[i]
			if qe != 0.0:
				amount[i] -= qe
				amount[i + 1] += qe
				moved += absf(qe)
				next[i] = true
				next[i + 1] = true
			var qs := flow_s[i]
			if qs != 0.0:
				amount[i] -= qs
				amount[i + w] += qs
				moved += absf(qs)
				next[i] = true
				next[i + w] = true
	active = next
	return moved


func _pair_flow(i: int, j: int, li: float, k: float) -> float:
	var lj := ground[j] * cell + amount[j] / area
	var dl := li - lj
	if dl > rest_m:
		return minf(k * dl * area, amount[i] * 0.25)
	elif dl < -rest_m:
		return -minf(k * -dl * area, amount[j] * 0.25)
	return 0.0
