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
var depth_marks := PackedFloat64Array()   # Tiefengrenzen [m]; Kreuzungen landen in last_crossed (Navigation)
var last_crossed := PackedInt32Array()    # Spalten, deren Tiefe im letzten Schritt eine Grenze gekreuzt hat


func setup(data: VoxelData, palette: VoxelPalette, initial: PackedFloat64Array, rate: float) -> void:
	w = data.size.x
	d = data.size.z
	cell = data.cell_size
	area = cell * cell
	flow_rate = rate
	amount = initial.duplicate()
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
	for i in amount.size():
		if amount[i] > 0.0:
			active[i] = true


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
func step(dt: float) -> float:
	steps += 1
	last_crossed = PackedInt32Array()
	last_active = active.size()
	if active.is_empty():
		last_pairs = 0
		return 0.0
	var k := minf(flow_rate * dt, 0.25)
	# Ursprünge der Paare: jede aktive Spalte (Ost- und Südpaar) und ihr West- bzw. Nordnachbar
	var origins := {}
	for a in active:
		var ai: int = a
		origins[ai] = true
		if ai % w > 0:
			origins[ai - 1] = true
		if ai >= w:
			origins[ai - w] = true
	var ord := PackedInt32Array(origins.keys())
	ord.sort()
	var n := ord.size()
	var fe := PackedFloat64Array()
	var fs := PackedFloat64Array()
	fe.resize(n)
	fs.resize(n)
	var pairs := 0
	for t in n:
		var i := ord[t]
		var x := i % w
		var ia := active.has(i)
		var li := ground[i] * cell + amount[i] / area
		if x + 1 < w and (ia or active.has(i + 1)):
			fe[t] = _pair_flow(i, i + 1, li, k)
			pairs += 1
		if i + w < w * d and (ia or active.has(i + w)):
			fs[t] = _pair_flow(i, i + w, li, k)
			pairs += 1
	last_pairs = pairs
	var marks := not depth_marks.is_empty()
	var before := {}
	var next := {}
	var moved := 0.0
	for t in n:
		var i := ord[t]
		var qe := fe[t]
		if qe != 0.0:
			if marks:
				if not before.has(i): before[i] = amount[i]
				if not before.has(i + 1): before[i + 1] = amount[i + 1]
			amount[i] -= qe
			amount[i + 1] += qe
			moved += absf(qe)
			next[i] = true
			next[i + 1] = true
		var qs := fs[t]
		if qs != 0.0:
			if marks:
				if not before.has(i): before[i] = amount[i]
				if not before.has(i + w): before[i + w] = amount[i + w]
			amount[i] -= qs
			amount[i + w] += qs
			moved += absf(qs)
			next[i] = true
			next[i + w] = true
	active = next
	if marks:
		var cr: Array = []
		for c in before:
			var d0: float = float(before[c]) / area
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
			if x + 1 < w:
				flow_e[i] = _pair_flow(i, i + 1, li, k)
			if z + 1 < d:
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
	if dl > 1e-9:
		return minf(k * dl * area, amount[i] * 0.25)
	elif dl < -1e-9:
		return -minf(k * -dl * area, amount[j] * 0.25)
	return 0.0
