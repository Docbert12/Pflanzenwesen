extends SceneTree
## Draufsicht zu Alpha 1.4, AP6 (Gruben, Tunnel und Wasser): ein Strandabschnitt der Insel vor und nach zwei
## Geländeänderungen – ein Graben vom Meer ins Land, knapp unter das höchste Hochwasser, und ein Wall quer durch das
## Uferband. Zeichnet je Spalte Meer, Uferband, Tümpel, Land (nach Höhe schattiert) und stehendes Wasser.
## Misst und zeichnet – stellt nichts ein.
## godot --headless --path . -s res://tools/wasser_karte.gd -- [--scale=10]
## Ausgabe: user://wasser_vorher.png, user://wasser_nachher.png, user://wasser.txt

const DT := 1.0 / 60.0
const COL_DEEP := Color("#2F5F8A")
const COL_BAND := Color("#4F8FC0")
const COL_POOL := Color("#8FD3E0")
const COL_WET := Color("#6FA8D8")


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--%s=" % name):
			return str(a).substr(name.length() + 3)
	return def


func _draw(life: LifeSimulation, tide: TideSystem, x0: int, z0: int, w: int, h: int, sc: int, name: String, marks: Dictionary) -> void:
	var wa: WaterSystem = life.world.water
	var pal := life.world.palette
	var ta := life.ctx.terrain
	var img := Image.create(w * sc, h * sc, false, Image.FORMAT_RGB8)
	for z in h:
		for x in w:
			var i := (x0 + x) + wa.w * (z0 + z)
			var g := wa.ground[i]
			var col: Color
			if tide.domain[i] == 1:
				# Gezeitengebiet nach seiner Art – unabhängig davon, ob gerade Ebbe oder Flut ist
				var cls := tide._cls[i]
				col = COL_DEEP if cls == TideSystem.CLS_DEEP else (COL_POOL if cls == TideSystem.CLS_POOL else COL_BAND)
				if cls == TideSystem.CLS_BAND and float(g) * wa.cell >= tide.mean_level_m:
					col = COL_BAND.lightened(0.25)          # oberer Teil des Uferbands: nur bei Flut unter Wasser
			elif wa.amount[i] / wa.area > 0.02:
				col = COL_WET
			else:
				var t := ta.type_at(Vector3i(x0 + x, g - 1, z0 + z))
				var shade := clampf(float(g - tide._h_max) * 0.06, 0.0, 0.45)
				col = pal.colors[t].darkened(0.15).lightened(shade) if t != 0 else Color.BLACK
			img.fill_rect(Rect2i(x * sc, z * sc, sc, sc), col)
			if marks.has(i):
				var m: Color = marks[i]
				img.fill_rect(Rect2i(x * sc, z * sc, sc, 2), m)
				img.fill_rect(Rect2i(x * sc, z * sc + sc - 2, sc, 2), m)
				img.fill_rect(Rect2i(x * sc, z * sc, 2, sc), m)
				img.fill_rect(Rect2i(x * sc + sc - 2, z * sc, 2, sc), m)
	img.save_png("user://wasser_%s.png" % name)


## Rutscht neben diesem Graben Sand nach? (Regel a der Stabilität: eine lose Spalte, die zwei Spalten weiter um mehr
## als einen Block über dem Graben liegt.) Für das Bild wird ein Graben mit festem Rand gewählt.
func _steady(life: LifeSimulation, tide: TideSystem, path: Array) -> bool:
	var wa: WaterSystem = life.world.water
	var ta := life.ctx.terrain
	for i in path:
		var x: int = i % wa.w
		var z: int = i / wa.w
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				var j := (x + dx) + wa.w * (z + dz)
				if path.has(j) or tide.domain[j] == 1:
					continue
				if wa.ground[j] >= tide._h_max + 2 and life.ctx.earthworks.mats.is_loose(ta.type_at(Vector3i(x + dx, wa.ground[j] - 1, z + dz))):
					return false
	return true


## Bis zum nächsten Hochwasser rechnen (Pegel steigt, bis er wieder fällt); höchstens 60 s.
func _to_high(life: LifeSimulation, tide: TideSystem) -> void:
	var top := tide.mean_level_m + tide.max_amplitude_m()
	var prev := tide.level_m
	var rising := false
	for i in int(60.0 / DT):
		life.step(DT)
		if tide.level_m > prev + 1e-6:
			rising = true
		elif rising and tide.level_m < prev - 1e-6 and prev > tide.mean_level_m + 0.5 * (top - tide.mean_level_m):
			return
		prev = tide.level_m


func _run() -> void:
	var db := DefinitionDB.new()
	db.load_all()
	var sim := Simulation.new()
	var world := VoxelWorld.new()
	var objs := Node3D.new()
	sim.initialize()
	sim.set_physics_process(false)
	world.set_physics_process(false)
	var life := LifeSimulation.new()
	life.setup(sim, db, world, objs, AIService.disabled())
	var tpl := MapTemplate.load_id("insel")
	if not life.build_world(tpl.default_seed, "insel"):
		push_error("Insel nicht ladbar")
		quit(1)
		return
	life._create_food_sources(tpl.default_seed)
	var sp: Dictionary = PopulationSpawner.spawn(life.ctx, 1, tpl.default_seed + 5000, life.tree_node.position)
	life.game_ready = sp["ok"]
	for id in life.ctx.creatures:
		life.ctx.creatures[id].behavior_enabled = false
	var cm: ClimateModule = life.modules.get_module("world.climate")
	var tide: TideSystem = cm.tide
	var wa: WaterSystem = world.water
	var ta := life.ctx.terrain
	var px := int(_arg("scale", "10"))
	for i in 120:
		life.step(DT)
	# Graben: von einer Spalte am Rand des Gezeitengebiets ins Land über Spalten, die genau eine Stufe über dem
	# höchsten Hochwasser liegen (ein Block tiefer = erreichbar). Längster solcher Weg, höchstens 9 Spalten.
	var hm := tide._h_max
	var best: Array = []
	for k in range(0, tide.cols.size(), 3):
		var b := tide.cols[k]
		var bx := b % wa.w
		var bz := b / wa.w
		if bx < 40 or bz < 40 or bx >= wa.w - 40 or bz >= wa.d - 40:
			continue
		for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var path: Array = []
			var c: Vector2i = Vector2i(bx, bz) + dv
			while path.size() < 9:
				var ci: int = c.x + wa.w * c.y
				if tide.domain[ci] == 1 or wa.ground[ci] != hm + 1 or wa.amount[ci] > 0.0:
					break
				path.append(ci)
				c += dv
			if _steady(life, tide, path) and path.size() > best.size():
				best = path
	if best.size() < 4:
		push_error("kein Weg für einen Graben gefunden")
		quit(1)
		return
	var cx: int = best[0] % wa.w
	var cz: int = best[0] / wa.w
	var vw := 64
	var vh := 40
	var x0 := clampi(cx - vw / 2, 0, wa.w - vw)
	var z0 := clampi(cz - vh / 2, 0, wa.d - vh)
	# Wall: fünf Spalten des Uferbands (Meeresfläche, nicht der Graben), möglichst weit vom Graben im Bildausschnitt
	var wall: Array = []
	var far := -1
	for z in range(z0 + 2, z0 + vh - 2):
		for x in range(x0 + 2, x0 + vw - 7):
			var row: Array = []
			for k in 5:
				var i := (x + k) + wa.w * z
				if tide.domain[i] == 1 and tide._cls[i] == TideSystem.CLS_BAND and not best.has(i):
					row.append(i)
			if row.size() == 5:
				var dist := absi(x + 2 - cx) + absi(z - cz)
				if dist > far:
					far = dist
					wall = row
	var marks := {}
	for i in best:
		marks[i] = Color("#E8C547")
	for i in wall:
		marks[i] = Color("#C0392B")
	var dom0 := tide.domain_count
	var pools0 := tide.pools
	var lv0 := tide.level_m
	_draw(life, tide, x0, z0, vw, vh, px, "vorher", marks)
	var soil := world.palette.id_of("soil")
	for i in best:
		ta.set_material(Vector3i(i % wa.w, wa.ground[i] - 1, i / wa.w), 0, "bild")
	for i in wall:
		for y in range(wa.ground[i], hm + 2):
			ta.set_material(Vector3i(i % wa.w, y, i / wa.w), soil, "bild")
	_to_high(life, tide)
	var wet_ch := 0
	for i in best:
		if wa.amount[i] > 0.0:
			wet_ch += 1
	_draw(life, tide, x0, z0, vw, vh, px, "nachher", marks)
	var in_ch := 0
	for i in best:
		if tide.domain[i] == 1:
			in_ch += 1
	var wall_out := 0
	for i in wall:
		if tide.domain[i] == 0:
			wall_out += 1
	var fresh := TideSystem.new()
	fresh.setup(tide.p.duplicate())
	fresh.depth_marks = tide.depth_marks.duplicate()
	fresh.build(wa, tide._cell, tide.mean_level_m, true, tide.side)
	var same := fresh._thr == tide._thr and fresh.cols == tide.cols and fresh.domain == tide.domain and fresh.mask == tide.mask
	var lines: Array = []
	lines.append("graben=%d im_gezeitengebiet=%d wall=%d ausserhalb=%d gebiet=%d->%d tuempel=%d->%d nachgefuehrt=%d gleich_neu=%s gerutscht=%d" % [best.size(), in_ch, wall.size(), wall_out, dom0, tide.domain_count, pools0, tide.pools,
		tide.updates, str(same), int(life.ctx.earthworks.stability.totals["slumped"])])
	lines.append("nass=%d pegel_vorher=%.2f pegel_nachher=%.2f hochwasser_stufe=%d" % [wet_ch, lv0, tide.level_m, hm])
	lines.append("hochwasser_stufe=%d (%.2f m), ausschnitt=%d,%d %dx%d" % [hm, float(hm + 1) * wa.cell, x0, z0, vw, vh])
	var f := FileAccess.open("user://wasser.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	print("\n".join(lines))

	quit(0)
