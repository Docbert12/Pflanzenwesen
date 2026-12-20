class_name VoxelWorld
extends Node3D
## Verwaltet Terrain (VoxelData + Chunks), Wasser und abgetrennte Bruchstücke.
## Simulationsdaten (VoxelData, WaterSystem, PhysicalObjects der Bruchstücke) sind von
## Darstellung (Chunk-Netze, Wassernetz) und Kollision (Chunk-Körper) getrennt.

signal terrain_changed(cell: Vector3i)

var sim: Simulation
var cfg: Dictionary
var palette := VoxelPalette.new()
var data: VoxelData
var water := WaterSystem.new()
var support := SupportSystem.new()
var world_seed: int = 0
var generated: Dictionary = {}
var chunks: Dictionary = {}        # Vector3i -> VoxelChunk
var chunk_dims: Vector3i
var dirty: Dictionary = {}         # Vector3i -> true
var fragments: Array = []          # {body, object_ids, cells}
var max_fragments: int = 6
var errors: Array = []
var total_rebuilds: int = 0
## Alpha 1.2 (AP3a): Laden/Entladen von Chunk-Spalten (nur Chunk-Generatoren wie landschaft_v1; „Lichtung“
## bleibt vollständig geladen). interest_provider: Callable ohne Argumente → Array von ChunkStreamer.point
## (aktive Akteure); dazu kommt im Spiel die Kamera.
var streamer: ChunkStreamer = null
var interest_provider: Callable
var _stream_accum := 0.0
## Alpha 1.2 (AP3b): Darstellungs-Chunks nur im Sichtbereich (nur gestreamte Welten). Netze entstehen im
## WorkerThreadPool aus einem Schnappschuss der Zellen; Netz und Kollision werden im Hauptthread mit Budget
## übergeben, nah (und vor der Kamera) zuerst. „Lichtung“ baut wie bisher alle Chunks im Hauptthread.
var render_streamed := false
var render_p: Dictionary = {}
var _jobs: Dictionary = {}          # Vector3i -> {"task": int, "out": Dictionary}
var _ready_results: Dictionary = {} # Vector3i -> Felder aus VoxelChunk.run_job (warten auf Übergabe)
var render_stats := {"created": 0, "freed": 0, "submitted": 0, "completed": 0, "committed": 0, "discarded": 0,
	"job_ms": 0.0, "max_job_ms": 0.0, "max_commit_ms": 0.0, "last_tick_ms": 0.0, "max_tick_ms": 0.0, "skipped_air": 0}

## Alpha 1.2 (AP10, M6c): Fernsicht gestreamter Welten (vereinfachtes Höhenfeld ohne Kollision) bis zur Sichtweite.
var far: FarTerrain = null

var _water_mesh: MeshInstance3D
var _water_dirty := true
const WATER_TILE := 32                  # Alpha 1.2 (AP11): Wassernetz in Kacheln zu 32 × 32 Spalten
const WATER_DRAW_TOL_M := 0.005         # sichtbare Spiegeländerung, ab der eine Kachel neu gezeichnet wird
var _water_tiles := {}                  # Vector2i → MeshInstance3D (Kinder von _water_mesh)
var _water_dirty_tiles := {}            # Kacheln mit sichtbar geänderten Spalten
var _water_drawn := PackedFloat32Array()  # gezeichneter Spiegel je Spalte (−1 trocken)
## Alpha 1.3 (AP9): Meer. Meeresspalten zeichnet eine eigene Fläche „Meer“, die nur in der Höhe verschoben wird –
## der Pegel ändert sich ständig, das Kachelnetz müsste sonst jede Sekunde neu gebaut werden. Reine Darstellung.
var sea_mask := PackedByteArray()       # 1 = Meeresspalte (von TideSystem), leer = kein Meer
var sea_level_m: float = 0.0
const SEA_OUTSIDE_M := 800.0            # so weit reicht die gezeichnete Meeresfläche über den Kartenrand hinaus
var _sea_mesh: MeshInstance3D
var _sea_dirty := false
var water_draw_stats := {"redraws": 0, "tiles": 0, "last_ms": 0.0, "max_ms": 0.0}
var _water_accum := 0.0
var _water_tick := 0.1
var _water_redraw_accum := 0.0
## Alpha 1.2 (AP7): true, sobald eine LifeSimulation das Wasser über WaterModule im Simulationspfad
## rechnet. Dann rechnet _physics_process es nicht mehr (sonst doppelt). Die Weltvorschau (ohne
## LifeSimulation) rechnet es weiter selbst.
var water_sim_driven := false
var _fragment_root: Node3D


func setup(p_sim: Simulation, p_cfg: Dictionary, palette_cfg: Dictionary) -> bool:
	sim = p_sim
	cfg = p_cfg
	errors.clear()
	if not palette.load_config(palette_cfg, sim.materials):
		errors.append_array(palette.errors)
		return false
	_read_chunk_dims()
	var sup: Dictionary = cfg.get("support", {})
	support.max_fragment_cells = int(sup.get("max_fragment_cells", 256))
	max_fragments = int(sup.get("max_dynamic_fragments", 6))
	var wc: Dictionary = cfg.get("water", {})
	_water_tick = float(wc.get("tick_s", 0.1))
	process_physics_priority = 10
	_water_mesh = MeshInstance3D.new()
	_water_mesh.name = "Wasser"
	_water_mesh.material_override = MaterialVisuals.vertex_color_material(true)
	add_child(_water_mesh)
	_fragment_root = Node3D.new()
	_fragment_root.name = "Bruchstücke"
	add_child(_fragment_root)
	return true


func _read_chunk_dims() -> void:
	var cd: Array = cfg["chunk_size_cells"]
	chunk_dims = Vector3i(int(cd[0]), int(cd[1]), int(cd[2]))


## Alpha 1.1: Weltkonfiguration einer Kartenvorlage übernehmen (MapTemplate.world_cfg). Wirkt beim
## nächsten generate(); Palette, Wasser- und Abstützungsparameter bleiben wie in setup() gesetzt.
func apply_map_cfg(p_cfg: Dictionary) -> void:
	cfg = p_cfg
	_read_chunk_dims()


func mark_all_dirty() -> void:
	for k in chunks:
		dirty[k] = true


## Wasser hat sich bewegt (WaterModule): Oberfläche beim nächsten Bild neu zeichnen.
func water_changed() -> void:
	_water_dirty = true


## Wasserstand aus einem Spielstand übernehmen (gleiche Spaltenzahl vorausgesetzt).
func restore_water(amount: PackedFloat64Array) -> void:
	water.setup(data, palette, amount, water.flow_rate)
	_water_dirty = true


## Erzeugt die Welt aus dem Startwert (auch zum Zurücksetzen).
func generate(p_seed: int) -> void:
	clear_fragments()
	wait_render_jobs(true)
	if streamer != null:
		streamer.wait_gen_jobs(true)
	world_seed = p_seed
	sea_mask = PackedByteArray()      # neues Gelände: das Meer meldet sich neu (ClimateModule)
	_sea_dirty = true
	streamer = null
	var scfg := ChunkStreamer.params(cfg)
	var streamed := str(cfg.get("generator", "lichtung_v0")) == LandscapeGenerator.ID and bool(scfg["enabled"])
	generated = WorldGenerator.generate(cfg, palette, world_seed, streamed)
	data = generated["data"]
	if streamed:
		streamer = ChunkStreamer.new()
		streamer.setup(data, generated["plan"], cfg)
		streamer.on_column_changed = _on_stream_column
		var tc: Vector3i = generated["tree_cell"]
		streamer.update([ChunkStreamer.point(data.cell_center(tc), float(scfg["load_radius_m"]))], -1, 0)
	water.setup(data, palette, generated["water"], float(cfg.get("water", {}).get("flow_rate_per_s", 2.0)))
	for c in chunks.values():
		c.queue_free()
	chunks.clear()
	dirty.clear()
	render_streamed = streamer != null
	render_p = ChunkStreamer.params(cfg)
	if far != null:
		if far.get_parent() == self:
			remove_child(far)
		far.queue_free()
		far = null
	if render_streamed:
		# nur der Sichtbereich um das Startgebiet; das erste Bild wird vollständig im Hauptthread gebaut
		var tc2: Vector3i = generated["tree_cell"]
		update_render_set([ChunkStreamer.point(data.cell_center(tc2), float(render_p["render_radius_m"]))])
	else:
		var nx := int(ceil(float(data.size.x) / chunk_dims.x))
		var ny := int(ceil(float(data.size.y) / chunk_dims.y))
		var nz := int(ceil(float(data.size.z) / chunk_dims.z))
		for cz in nz:
			for cy in ny:
				for cx in nx:
					var ch := VoxelChunk.new()
					ch.setup(Vector3i(cx, cy, cz), chunk_dims)
					add_child(ch)
					chunks[Vector3i(cx, cy, cz)] = ch
					dirty[Vector3i(cx, cy, cz)] = true
	flush_rebuilds()
	if render_streamed and is_inside_tree():
		ensure_far()   # nur mit Szenenbaum (Spiel, Bildschirmfotos); Simulationspfad und Tests bauen sie bei Bedarf
	_water_dirty = true
	_redraw_water()
	# gestreamte Welten (AP5): Prüfsumme des Säulenprofils statt aller Zellen (beschreibt das Grundgelände zellgenau)
	var gh := data.profile_hash() if streamer != null else data.hash_sha256()
	sim.event_log.add("world_generated", [], {"seed": world_seed, "size": [data.size.x, data.size.y, data.size.z], "cell_m": data.cell_size, "hash": gh.substr(0, 12)})


## Interessenpunkte für das Streaming: Kamera (mit Blickrichtung, nur in der Spielszene) und Akteure.
func stream_points() -> Array:
	var pts: Array = []
	if streamer == null:
		return pts
	if is_inside_tree() and get_viewport() != null and get_viewport().get_camera_3d() != null:
		var cam := get_viewport().get_camera_3d()
		pts.append(ChunkStreamer.point(cam.global_position - global_position, float(streamer.p["load_radius_m"]), -cam.global_transform.basis.z))
	if interest_provider.is_valid():
		pts.append_array(interest_provider.call())
	return pts


## Simulationspfad (auch ohne Szenenbaum): lädt alle `sim_interval_s` Sekunden die Spalten um die Akteure.
## Entladen wird nur in der Spielszene mit Kamera (_process), damit kein Bereich ohne Interessenpunkt
## verloren geht – Entladen verliert ohnehin nichts (zurückgelegte Änderungen, Profil).
func stream_sim_tick(dt: float) -> void:
	if streamer == null or not interest_provider.is_valid():
		return
	_stream_accum += dt
	if _stream_accum < float(streamer.p["sim_interval_s"]):
		return
	_stream_accum = 0.0
	streamer.update(interest_provider.call(), -2, 0)


func _on_stream_column(cx: int, cz: int, _loaded: bool, changed: bool) -> void:
	if not changed:
		return   # unveränderte Spalten sehen geladen und entladen gleich aus (Profil zellgenau)
	var x0 := cx * data.chunk_dims.x
	var z0 := cz * data.chunk_dims.z
	for z in range(z0, mini(z0 + data.chunk_dims.z, data.size.z), chunk_dims.z):
		for x in range(x0, mini(x0 + data.chunk_dims.x, data.size.x), chunk_dims.x):
			for y in range(0, data.size.y, chunk_dims.y):
				var k := chunk_of(Vector3i(x, y, z))
				if chunks.has(k):
					dirty[k] = true


func chunk_of(c: Vector3i) -> Vector3i:
	return Vector3i(floori(float(c.x) / chunk_dims.x), floori(float(c.y) / chunk_dims.y), floori(float(c.z) / chunk_dims.z))


func _mark_dirty_around(c: Vector3i) -> void:
	if far != null:
		far.mark_cell(c)
	var k := chunk_of(c)
	if chunks.has(k):   # gestreamte Welten: nur angelegte Darstellungs-Chunks (Lichtung: immer alle)
		dirty[k] = true
	# Nachbarchunks, wenn die Zelle an einer Chunkgrenze liegt
	var local := c - Vector3i(k.x * chunk_dims.x, k.y * chunk_dims.y, k.z * chunk_dims.z)
	for axis in 3:
		if local[axis] == 0:
			var n := k
			n[axis] -= 1
			if chunks.has(n):
				dirty[n] = true
		if local[axis] == chunk_dims[axis] - 1:
			var n2 := k
			n2[axis] += 1
			if chunks.has(n2):
				dirty[n2] = true


## Baut veränderte Chunks neu. max_count < 0: alle.
func flush_rebuilds(max_count: int = -1) -> int:
	var done := 0
	for k in dirty.keys():
		if max_count >= 0 and done >= max_count:
			break
		if not chunks.has(k) or _jobs.has(k):
			continue
		chunks[k].rebuild(data, palette)
		dirty.erase(k)
		done += 1
		total_rebuilds += 1
	return done


## Setzt eine Zelle (Weltbearbeitung). Gibt {"ok", "message", "detached": int} zurück.
func set_voxel(c: Vector3i, t: int) -> Dictionary:
	if not data.in_bounds(c.x, c.y, c.z):
		return {"ok": false, "message": "Außerhalb der Welt."}
	if streamer != null:
		streamer.ensure_loaded_cell(c)   # nur geladene Chunks werden verändert
	var old := data.get_cell(c.x, c.y, c.z)
	if old == t:
		return {"ok": false, "message": "Keine Änderung."}
	if old != 0 and not palette.is_editable(old):
		return {"ok": false, "message": "%s ist nicht veränderbar (verankert)." % palette.display_name(old)}
	if t != 0 and (palette.solid[t] != 1 or not palette.is_editable(t)):
		return {"ok": false, "message": "Typ %d kann nicht gesetzt werden." % t}
	data.set_cell(c.x, c.y, c.z, t)
	_mark_dirty_around(c)
	water.update_column(data, palette, c.x, c.z)
	_mark_water_column(c.x, c.z)
	sim.event_log.add("voxel_changed", [], {"cell": [c.x, c.y, c.z], "from": palette.display_name(old), "to": palette.display_name(t)})
	var detached := 0
	var large_kept := 0
	var loose_cells: Array = []
	if t == 0:
		for comp in support.check_after_removal(data, palette, c):
			if comp["status"] == "too_large":
				# Suche hat das Limit erreicht, ohne Verankerung zu finden: Verband gilt als gestützt.
				# Das ist meist zusammenhängendes Terrain; echte große Überhänge bleiben im Modell ebenfalls stehen.
				large_kept += 1
				continue
			if fragments.size() >= max_fragments:
				sim.event_log.add("fragment_limit_reached", [], {"cells": comp["cells"].size(), "limit": max_fragments, "reason": "Verband bleibt als Terrain stehen"}, "warning")
				continue
			_detach(comp["cells"])
			detached += 1
			loose_cells.append_array(comp["cells"])
	terrain_changed.emit(c)
	# Alpha 1.4 (AP6): auch die Zellen eines abgelösten Verbands sind eine Geländeänderung (Wege, Wasser, Stabilität)
	for lc in loose_cells:
		terrain_changed.emit(lc)
	return {"ok": true, "message": "", "detached": detached, "large_kept": large_kept}


## Trennt einen Verband ab: Zellen werden aus dem Terrain entfernt und als EIN beweglicher
## Körper erzeugt. Die Masse wird je Material über PhysicalObjects (Dichte · Volumen) geführt.
func _detach(cells: Array) -> void:
	var lo := Vector3i(1048576, 1048576, 1048576)
	var hi := Vector3i(-1048576, -1048576, -1048576)
	for c in cells:
		lo = Vector3i(mini(lo.x, c.x), mini(lo.y, c.y), mini(lo.z, c.z))
		hi = Vector3i(maxi(hi.x, c.x), maxi(hi.y, c.y), maxi(hi.z, c.z))
	var dims := hi - lo + Vector3i.ONE
	var grid := PackedByteArray()
	grid.resize(dims.x * dims.y * dims.z)
	var per_material := {}
	for c in cells:
		var t := data.get_cell(c.x, c.y, c.z)
		var l: Vector3i = c - lo
		grid[l.x + dims.x * (l.y + dims.y * l.z)] = t
		var mid := palette.material_of(t)
		per_material[mid] = per_material.get(mid, 0) + 1
		if streamer != null:
			streamer.ensure_loaded_cell(c)
		data.set_cell(c.x, c.y, c.z, 0)       # Terrainzelle entfernen → keine doppelte Materie
		_mark_dirty_around(c)
		water.update_column(data, palette, c.x, c.z)
		_mark_water_column(c.x, c.z)
	var vol_cell := data.cell_size * data.cell_size * data.cell_size
	var ids: Array = []
	var total_mass := 0.0
	for mid in per_material:
		var o := sim.create_object(mid, per_material[mid] * vol_cell, sim.thermal.ambient_temperature_k, "world", "Bruchstück (%s, %d Zellen)" % [mid, per_material[mid]])
		if o != null:
			ids.append(o.id)
			total_mass += o.mass_kg
	var body := RigidBody3D.new()
	body.name = "Bruchstueck_%d" % (ids[0] if ids.size() > 0 else 0)
	body.mass = total_mass
	body.set_meta("object_ids", ids)
	var r := VoxelMesher.build(dims, grid, palette.colors, data.cell_size, Vector3.ZERO, palette.solid, palette.collide, Callable(), 0.06)
	var mi := MeshInstance3D.new()
	mi.mesh = r["mesh"]
	mi.material_override = MaterialVisuals.vertex_color_material()
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	shape.points = _unique_points(r["collision"])   # konvexe Hülle (Näherung, dokumentiert)
	cs.shape = shape
	body.add_child(cs)
	_fragment_root.add_child(body)
	if body.is_inside_tree():
		body.global_position = Vector3(lo) * data.cell_size
	else:
		body.position = Vector3(lo) * data.cell_size   # Welt ohne Szenenbaum (Tests): Ursprung der Welt = 0
	fragments.append({"body": body, "object_ids": ids, "cells": cells.size(), "mass_kg": total_mass})
	sim.event_log.add("terrain_fragment_detached", ids, {"cells": cells.size(), "mass_kg": total_mass, "materials": per_material.keys()})


static func _unique_points(tris: PackedVector3Array) -> PackedVector3Array:
	var seen := {}
	var out := PackedVector3Array()
	for p in tris:
		if not seen.has(p):
			seen[p] = true
			out.append(p)
	return out


func clear_fragments() -> void:
	for f in fragments:
		for id in f["object_ids"]:
			if sim != null:
				sim.remove_object(id)
		if is_instance_valid(f["body"]):
			f["body"].queue_free()
	fragments.clear()


## Massenbilanz: Terrain (aus Zellen) + Bruchstücke (aus PhysicalObjects).
func mass_summary() -> Dictionary:
	var terrain: Dictionary = data.mass_by_material(palette, sim.materials)
	var t_total := 0.0
	for m in terrain.values():
		t_total += m
	var f_total := 0.0
	for f in fragments:
		for id in f["object_ids"]:
			var o := sim.registry.get_entity(id) as PhysicalObject
			if o != null:
				f_total += o.mass_kg
	var water_mass := water.total() * sim.materials.get_material("water").density
	return {"terrain_kg": t_total, "fragments_kg": f_total, "solid_total_kg": t_total + f_total, "by_material": terrain, "water_m3": water.total(), "water_kg": water_mass}


## Voxel-Strahlverfolgung (Amanatides & Woo) direkt auf den Daten.
## Rückgabe: {"hit": bool, "cell": Vector3i, "normal": Vector3i, "distance": float}
func raycast(origin: Vector3, dir: Vector3, max_dist: float = 200.0) -> Dictionary:
	var cs := data.cell_size
	var p := origin / cs
	var dirn := dir.normalized()
	var cell := Vector3i(floori(p.x), floori(p.y), floori(p.z))
	var step := Vector3i(int(signf(dirn.x)), int(signf(dirn.y)), int(signf(dirn.z)))
	var t_max := Vector3.ZERO
	var t_delta := Vector3.ZERO
	for a in 3:
		if dirn[a] == 0.0:
			t_max[a] = INF
			t_delta[a] = INF
		else:
			var next_b := float(cell[a] + (1 if step[a] > 0 else 0))
			t_max[a] = (next_b - p[a]) / dirn[a]
			t_delta[a] = absf(1.0 / dirn[a])
	var normal := Vector3i.ZERO
	var t := 0.0
	var limit := max_dist / cs
	while t <= limit:
		if data.in_bounds(cell.x, cell.y, cell.z) and palette.solid[data.get_cell(cell.x, cell.y, cell.z)] == 1:
			return {"hit": true, "cell": cell, "normal": normal, "distance": t * cs}
		var a := 0
		if t_max.y < t_max[a]:
			a = 1
		if t_max.z < t_max[a]:
			a = 2
		t = t_max[a]
		t_max[a] += t_delta[a]
		cell[a] += step[a]
		normal = Vector3i.ZERO
		normal[a] = -step[a]
		# Abbruch, wenn der Strahl die Welt endgültig verlassen hat
		if (cell[a] < -1 and step[a] < 0) or (cell[a] > data.size[a] and step[a] > 0):
			break
	return {"hit": false}


func _physics_process(delta: float) -> void:
	if data == null:
		return
	if not water_sim_driven:
		_water_accum += delta
		while _water_accum >= _water_tick:
			_water_accum -= _water_tick
			var pre: Array = water.active.keys()
			if water.step(_water_tick) > 1e-9:
				water_changed_cols(pre)
				water_changed_cols(water.active.keys())
	for f in fragments:
		var b: RigidBody3D = f["body"]
		if is_instance_valid(b) and not b.freeze and b.global_position.y < -20.0:
			b.freeze = true
			sim.event_log.add("fragment_left_world", f["object_ids"], {"note": "eingefroren; Masse bleibt registriert"}, "warning")


func _process(delta: float) -> void:
	if data == null:
		return
	if streamer != null:
		var pts := stream_points()
		if not pts.is_empty():
			streamer.update_async(pts)   # AP3c: Erzeugung im Hintergrund, Übergabe mit Budget je Bild (max_loads_per_update)
	if render_streamed:
		var rp := render_points()
		render_tick(rp)
		if far != null:
			far.tick(rp)
	else:
		flush_rebuilds(4)   # höchstens 4 Chunks pro Bild → keine Ruckler bei vielen Änderungen
	if _sea_dirty:
		_rebuild_sea()
	if _sea_mesh != null:
		_sea_mesh.position.y = sea_level_m - 0.01
	_water_redraw_accum += delta
	if _water_pending() and _water_redraw_accum >= 0.2:
		_water_redraw_accum = 0.0
		_redraw_water()


## Wasseroberfläche: Deckflächen je Spalte + Seitenflächen zu niedrigeren Nachbarn.
## Alpha 1.2 (AP11): in Kacheln zu WATER_TILE × WATER_TILE Spalten (Kindknoten von „Wasser“). Neu gezeichnet werden
## nur Kacheln mit sichtbar geänderten Spalten (Spiegel ≥ WATER_DRAW_TOL_M oder nass/trocken gewechselt), alles nur
## nach Neuerzeugung, Laden oder `water_changed()`. Reine Darstellung – die Wassermengen bleiben unberührt.
func _redraw_water() -> void:
	var n := water.w * water.d
	if _water_drawn.size() != n:
		_water_drawn.resize(n)
		_water_dirty = true
	var tx := int(ceil(float(water.w) / WATER_TILE))
	var tz := int(ceil(float(water.d) / WATER_TILE))
	var keys: Array = []
	if _water_dirty:
		for k in _water_tiles.keys():
			var mi: MeshInstance3D = _water_tiles[k]
			if mi.get_parent() == _water_mesh:
				_water_mesh.remove_child(mi)
			mi.queue_free()
		_water_tiles.clear()
		for z in tz:
			for x in tx:
				keys.append(Vector2i(x, z))
	else:
		keys = _water_dirty_tiles.keys()
	_water_dirty = false
	_water_dirty_tiles.clear()
	var t0 := Time.get_ticks_usec()
	for k in keys:
		_build_water_tile(k)
	water_draw_stats["redraws"] += 1
	water_draw_stats["tiles"] += keys.size()
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	water_draw_stats["last_ms"] = ms
	water_draw_stats["max_ms"] = maxf(float(water_draw_stats["max_ms"]), ms)


## Meeresspalten und Pegel setzen (ClimateModule nach Weltaufbau oder Laden). Leere Maske = kein Meer.
func set_sea(p_mask: PackedByteArray, level_m: float) -> void:
	sea_mask = p_mask
	sea_level_m = level_m
	_sea_dirty = true
	_water_dirty = true     # Kachelnetz ohne die Meeresspalten neu


## Meeresfläche: je Zeile ein Rechteck pro zusammenhängendem Stück Meer, auf Höhe 0 gebaut und im Bild auf den
## Pegel geschoben (_process). Wird nur nach set_sea neu gebaut.
func _rebuild_sea() -> void:
	_sea_dirty = false
	if _sea_mesh != null:
		_sea_mesh.queue_free()
		_sea_mesh = null
	if sea_mask.is_empty() or water == null or sea_mask.size() != water.w * water.d:
		return
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var cs := data.cell_size
	var col := Color(MaterialVisuals.color(sim.materials, "water"), 0.62)
	for z in water.d:
		var x := 0
		while x < water.w:
			if sea_mask[x + water.w * z] == 0:
				x += 1
				continue
			var x1 := x
			while x1 < water.w and sea_mask[x1 + water.w * z] == 1:
				x1 += 1
			var a := Vector3(x * cs, 0, z * cs)
			var b := Vector3(x1 * cs, 0, z * cs)
			var c := Vector3(x1 * cs, 0, (z + 1) * cs)
			var d := Vector3(x * cs, 0, (z + 1) * cs)
			verts.append_array([a, b, c, a, c, d])
			cols.append_array([col, col, col, col, col, col])
			x = x1
	if verts.is_empty():
		return
	# Offenes Meer jenseits des Kartenrands (reine Darstellung, damit die Welt nicht abgeschnitten wirkt): an jedem
	# Rand, der fast ganz im Meer liegt, eine weite Fläche auf Pegelhöhe und darunter ein Meeresgrund.
	var sx := float(water.w) * cs
	var sz := float(water.d) * cs
	var far_m := SEA_OUTSIDE_M
	var bed_verts := PackedVector3Array()
	var bed_cols := PackedColorArray()
	var bed_col := MaterialVisuals.color(sim.materials, "soil").darkened(0.35)
	var edges := [   # [Maskenanteil am Rand, Rechteck x0, z0, x1, z1]
		[_sea_edge_share(0, 0, 1, 0, water.w), Rect2(-far_m, -far_m, sx + 2.0 * far_m, far_m)],              # Norden (z < 0), mit Ecken
		[_sea_edge_share(0, water.d - 1, 1, 0, water.w), Rect2(-far_m, sz, sx + 2.0 * far_m, far_m)],        # Süden
		[_sea_edge_share(0, 0, 0, 1, water.d), Rect2(-far_m, 0.0, far_m, sz)],                               # Osten (x < 0)
		[_sea_edge_share(water.w - 1, 0, 0, 1, water.d), Rect2(sx, 0.0, far_m, sz)]]                          # Westen
	for e in edges:
		if float(e[0]) < 0.9:
			continue
		var r: Rect2 = e[1]
		var a := Vector3(r.position.x, 0, r.position.y)
		var b := Vector3(r.end.x, 0, r.position.y)
		var c := Vector3(r.end.x, 0, r.end.y)
		var d := Vector3(r.position.x, 0, r.end.y)
		verts.append_array([a, b, c, a, c, d])
		cols.append_array([col, col, col, col, col, col])
		bed_verts.append_array([a, b, c, a, c, d])
		bed_cols.append_array([bed_col, bed_col, bed_col, bed_col, bed_col, bed_col])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_sea_mesh = MeshInstance3D.new()
	_sea_mesh.name = "Meer"
	_sea_mesh.mesh = m
	_sea_mesh.material_override = _water_mesh.material_override
	_sea_mesh.position.y = sea_level_m - 0.01
	add_child(_sea_mesh)
	if not bed_verts.is_empty():
		var ba := []
		ba.resize(Mesh.ARRAY_MAX)
		ba[Mesh.ARRAY_VERTEX] = bed_verts
		ba[Mesh.ARRAY_COLOR] = bed_cols
		var bm := ArrayMesh.new()
		bm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ba)
		var bed := MeshInstance3D.new()
		bed.name = "Meeresgrund"
		bed.mesh = bm
		bed.material_override = MaterialVisuals.vertex_color_material()
		bed.top_level = true                     # bleibt auf seiner Höhe, wenn die Meeresfläche steigt und fällt
		bed.position = Vector3(0, _sea_bed_m(), 0)
		_sea_mesh.add_child(bed)


## Anteil der Meeresspalten an einem Kartenrand (Start x/z, Schritt dx/dz, n Spalten).
func _sea_edge_share(x0: int, z0: int, dx: int, dz: int, n: int) -> float:
	var hit := 0
	for k in n:
		if sea_mask[(x0 + dx * k) + water.w * (z0 + dz * k)] == 1:
			hit += 1
	return float(hit) / float(maxi(n, 1))


## Höhe des Meeresgrunds am Kartenrand [m]: Mittel der Bodenhöhe der Meeresspalten an den Rändern.
func _sea_bed_m() -> float:
	var sum := 0.0
	var n := 0
	for x in water.w:
		for z in [0, water.d - 1]:
			var i: int = x + water.w * z
			if sea_mask[i] == 1:
				sum += float(water.ground[i])
				n += 1
	for z in water.d:
		for x in [0, water.w - 1]:
			var i: int = x + water.w * z
			if sea_mask[i] == 1:
				sum += float(water.ground[i])
				n += 1
	return sum / float(maxi(n, 1)) * data.cell_size


## Anzahl der Dreiecke der Meeresfläche (Tests).
func sea_triangles() -> int:
	if _sea_mesh == null or _sea_mesh.mesh == null:
		return 0
	return _sea_mesh.mesh.get_faces().size() / 3


func _is_sea_col(i: int) -> bool:
	return i < sea_mask.size() and sea_mask[i] == 1


## Sichtbarer Spiegel einer Spalte (−1 = trocken) – Grundlage für „sichtbar geändert“.
func _water_vis(i: int) -> float:
	if _is_sea_col(i):
		return -1.0      # Meeresspalten zeichnet die Meeresfläche
	var min_d := float(cfg.get("water", {}).get("min_depth_m", 0.001))
	return water.level_m(i) if water.depth_m(i) >= min_d else -1.0


## Wasser hat sich in diesen Spalten bewegt (WaterModule nach jedem Schritt, Weltvorschau): Kacheln mit sichtbarer
## Änderung vormerken; Seitenflächen hängen am Nachbarn, darum auch die Nachbarkachel an Kachelgrenzen.
## cols: Liste oder Wörterbuch (dann seine Schlüssel) von Spaltenindizes.
## Alpha 1.3: gleiche Entscheidung wie _water_vis, aber ohne Funktionsaufruf und Wörterbuch-Abfragen je Spalte – die
## Meldung läuft nach jedem Wasserschritt über alle aktiven Spalten und war teurer als der Wasserschritt selbst.
func water_changed_cols(cols) -> void:
	var ww := water.w
	var wd := water.d
	if _water_drawn.size() != ww * wd:
		_water_dirty = true
		return
	var min_d := float(cfg.get("water", {}).get("min_depth_m", 0.001))
	var area := water.area
	var cs := water.cell
	var amount := water.amount
	var ground := water.ground
	var sea := sea_mask.size() == ww * wd
	for c in cols:
		var i: int = c
		var v := -1.0
		if not (sea and sea_mask[i] == 1):
			var dep := amount[i] / area
			if dep >= min_d:
				v = ground[i] * cs + dep
		if absf(v - _water_drawn[i]) < WATER_DRAW_TOL_M:
			continue
		var x := i % ww
		var z := i / ww
		var tx := x / WATER_TILE
		var tz := z / WATER_TILE
		_water_dirty_tiles[Vector2i(tx, tz)] = true
		# Seitenflächen hängen am Nachbarn: an Kachelgrenzen auch die Nachbarkachel
		var lx := x % WATER_TILE
		var lz := z % WATER_TILE
		if lx == 0 and x > 0:
			_water_dirty_tiles[Vector2i(tx - 1, tz)] = true
		elif lx == WATER_TILE - 1 and x + 1 < ww:
			_water_dirty_tiles[Vector2i(tx + 1, tz)] = true
		if lz == 0 and z > 0:
			_water_dirty_tiles[Vector2i(tx, tz - 1)] = true
		elif lz == WATER_TILE - 1 and z + 1 < wd:
			_water_dirty_tiles[Vector2i(tx, tz + 1)] = true


func _mark_water_column(x: int, z: int) -> void:
	for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx: int = x + d.x
		var nz: int = z + d.y
		if nx >= 0 and nz >= 0 and nx < water.w and nz < water.d:
			_water_dirty_tiles[Vector2i(nx / WATER_TILE, nz / WATER_TILE)] = true


func _water_pending() -> bool:
	return _water_dirty or not _water_dirty_tiles.is_empty()


func _build_water_tile(k: Vector2i) -> void:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var cs := data.cell_size
	var min_d := float(cfg.get("water", {}).get("min_depth_m", 0.001))
	var col := Color(MaterialVisuals.color(sim.materials, "water"), 0.62)
	for z in range(k.y * WATER_TILE, mini((k.y + 1) * WATER_TILE, water.d)):
		for x in range(k.x * WATER_TILE, mini((k.x + 1) * WATER_TILE, water.w)):
			var i := x + water.w * z
			_water_drawn[i] = _water_vis(i)
			if water.depth_m(i) < min_d or _is_sea_col(i):
				continue
			var top := water.level_m(i)
			var gy := water.ground[i] * cs
			var x0 := x * cs
			var z0 := z * cs
			var a := Vector3(x0, top, z0)
			var b := Vector3(x0 + cs, top, z0)
			var c := Vector3(x0 + cs, top, z0 + cs)
			var dd := Vector3(x0, top, z0 + cs)
			verts.append_array([a, b, c, a, c, dd])
			cols.append_array([col, col, col, col, col, col])
			# Seiten zu Nachbarn mit niedrigerem Spiegel
			for nb in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
				var nx: int = x + nb[0]
				var nz: int = z + nb[1]
				var low := gy
				if nx >= 0 and nz >= 0 and nx < water.w and nz < water.d:
					var j := nx + water.w * nz
					low = maxf(water.ground[j] * cs, water.level_m(j)) if water.depth_m(j) >= min_d else water.ground[j] * cs
				if low >= top - 1e-4:
					continue
				low = maxf(low, gy)
				var p0: Vector3
				var p1: Vector3
				if nb[0] == 1:
					p0 = Vector3(x0 + cs, 0, z0); p1 = Vector3(x0 + cs, 0, z0 + cs)
				elif nb[0] == -1:
					p0 = Vector3(x0, 0, z0 + cs); p1 = Vector3(x0, 0, z0)
				elif nb[1] == 1:
					p0 = Vector3(x0 + cs, 0, z0 + cs); p1 = Vector3(x0, 0, z0 + cs)
				else:
					p0 = Vector3(x0, 0, z0); p1 = Vector3(x0 + cs, 0, z0)
				var q0 := Vector3(p0.x, low, p0.z)
				var q1 := Vector3(p1.x, low, p1.z)
				var q2 := Vector3(p1.x, top, p1.z)
				var q3 := Vector3(p0.x, top, p0.z)
				verts.append_array([q0, q3, q2, q0, q2, q1])
				cols.append_array([col, col, col, col, col, col])
	var mi: MeshInstance3D = _water_tiles.get(k, null)
	if verts.is_empty():
		if mi != null:
			mi.mesh = null
		return
	if mi == null:
		mi = MeshInstance3D.new()
		mi.name = "Wasser_%d_%d" % [k.x, k.y]
		mi.material_override = _water_mesh.material_override   # Kacheln erben das Material des Elternknotens nicht (sonst grau und deckend)
		_water_mesh.add_child(mi)
		_water_tiles[k] = mi
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mi.mesh = m


## Anzahl der Wasserdreiecke (Tests, Messung).
func water_triangles() -> int:
	var tri := 0
	for k in _water_tiles:
		var mi: MeshInstance3D = _water_tiles[k]
		if mi.mesh != null:
			tri += (mi.mesh as ArrayMesh).surface_get_array_len(0) / 3
	return tri


# ── Alpha 1.2 (AP3b): Darstellungs-Chunks im Sichtbereich, Netze im Hintergrund ───────────

## Punkte für die Darstellung: die Kamera mit Sichtweite; ohne Kamera die Akteure (mit ihrem Radius).
func render_points() -> Array:
	var pts: Array = []
	if is_inside_tree() and get_viewport() != null and get_viewport().get_camera_3d() != null:
		var cam := get_viewport().get_camera_3d()
		pts.append(ChunkStreamer.point(cam.global_position - global_position, float(render_p["render_radius_m"]), -cam.global_transform.basis.z))
	elif interest_provider.is_valid():
		pts.append_array(interest_provider.call())
	return pts


## AP10: Fernsicht anlegen (nur gestreamte Welten), falls noch nicht vorhanden. Rückgabe: die Fernsicht oder null.
func ensure_far() -> FarTerrain:
	if not render_streamed or data == null:
		return null
	if far == null:
		far = FarTerrain.new()
		add_child(far)
		far.setup(self)
		far.tick(render_points())
	return far


## AP10: Ist der Darstellungs-Chunk angelegt und fertig gebaut (kein Neubau, kein Auftrag, kein wartendes Ergebnis)?
func chunk_built(k: Vector3i) -> bool:
	if not chunks.has(k) or dirty.has(k) or _jobs.has(k) or _ready_results.has(k):
		return false
	return (chunks[k] as VoxelChunk).rebuild_count > 0


## Kürzester Abstand (x/z, Meter) eines Punkts zum Rechteck eines Darstellungs-Chunks.
func render_chunk_distance_m(k: Vector3i, pos: Vector2) -> float:
	var cs := data.cell_size
	var x0 := float(k.x * chunk_dims.x) * cs
	var z0 := float(k.z * chunk_dims.z) * cs
	var dx := maxf(0.0, maxf(x0 - pos.x, pos.x - (x0 + chunk_dims.x * cs)))
	var dz := maxf(0.0, maxf(z0 - pos.y, pos.y - (z0 + chunk_dims.z * cs)))
	return sqrt(dx * dx + dz * dz)


## Priorität eines Chunks (kleiner = früher): Abstand zum nächsten Punkt, vor der Kamera halbiert.
func render_priority(k: Vector3i, points: Array) -> float:
	var best := INF
	for pt in points:
		var pos3: Vector3 = pt["pos"]
		var pos := Vector2(pos3.x, pos3.z)
		var d := render_chunk_distance_m(k, pos)
		var dir3: Vector3 = pt.get("dir", Vector3.ZERO)
		var dir := Vector2(dir3.x, dir3.z)
		if dir.length() > 1e-6:
			var cs := data.cell_size
			var center := Vector2((k.x + 0.5) * chunk_dims.x * cs, (k.z + 0.5) * chunk_dims.z * cs)
			var to := center - pos
			if to.length() > 1e-6:
				d *= 1.0 - 0.5 * maxf(0.0, dir.normalized().dot(to.normalized()))
		best = minf(best, d)
	return best


## Legt Darstellungs-Chunks im Sichtbereich an (neue sind „dirty“) und gibt ferne frei (Hysterese:
## render_release_m). Rückgabe {"created": n, "freed": n}. Ohne Punkte geschieht nichts.
func update_render_set(points: Array) -> Dictionary:
	var created := 0
	var freed := 0
	if points.is_empty() or data == null:
		return {"created": 0, "freed": 0}
	var nx := int(ceil(float(data.size.x) / chunk_dims.x))
	var ny := int(ceil(float(data.size.y) / chunk_dims.y))
	var nz := int(ceil(float(data.size.z) / chunk_dims.z))
	var cw := chunk_dims.x * data.cell_size
	var cd := chunk_dims.z * data.cell_size
	var want := {}
	for pt in points:
		var pos3: Vector3 = pt["pos"]
		var r: float = float(pt.get("radius_m", render_p["render_radius_m"]))
		var pos := Vector2(pos3.x, pos3.z)
		for cz in range(maxi(0, floori((pos.y - r) / cd)), mini(nz - 1, floori((pos.y + r) / cd)) + 1):
			for cx in range(maxi(0, floori((pos.x - r) / cw)), mini(nx - 1, floori((pos.x + r) / cw)) + 1):
				if render_chunk_distance_m(Vector3i(cx, 0, cz), pos) <= r:
					want[Vector2i(cx, cz)] = true
	for k2 in want:
		var kk: Vector2i = k2
		for cy in ny:
			var k := Vector3i(kk.x, cy, kk.y)
			if not chunks.has(k):
				var ch := VoxelChunk.new()
				ch.setup(k, chunk_dims)
				add_child(ch)
				chunks[k] = ch
				dirty[k] = true
				created += 1
	var margin := float(render_p["render_release_m"]) - float(render_p["render_radius_m"])
	for k in chunks.keys():
		var kc: Vector3i = k
		if want.has(Vector2i(kc.x, kc.z)):
			continue
		var keep := false
		for pt in points:
			var pos3: Vector3 = pt["pos"]
			var r: float = float(pt.get("radius_m", render_p["render_radius_m"])) + margin
			if render_chunk_distance_m(kc, Vector2(pos3.x, pos3.z)) <= r:
				keep = true
				break
		if keep:
			continue
		var ch: VoxelChunk = chunks[kc]
		chunks.erase(kc)
		dirty.erase(kc)
		_ready_results.erase(kc)   # laufende Aufträge werden bei der Abholung verworfen
		if ch.get_parent() == self:
			remove_child(ch)
		ch.queue_free()
		freed += 1
	render_stats["created"] += created
	render_stats["freed"] += freed
	return {"created": created, "freed": freed}


## Ein Schritt der Darstellung (Spiel: je Bild): Sichtbereich nachführen, fertige Aufträge abholen,
## höchstens `max_commits_per_frame` Ergebnisse übergeben (nah zuerst), neue Aufträge bis
## `max_jobs_in_flight` vergeben (nah zuerst). threaded = false: Aufträge laufen sofort im Hauptthread
## (gleiches Ergebnis, Rückfall). Rückgabe {"committed", "submitted", "in_flight", "dirty"}.
func render_tick(points: Array) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	update_render_set(points)
	# 1. fertige Aufträge abholen
	for k in _jobs.keys():
		var j: Dictionary = _jobs[k]
		if not WorkerThreadPool.is_task_completed(int(j["task"])):
			continue
		WorkerThreadPool.wait_for_task_completion(int(j["task"]))
		_jobs.erase(k)
		_collect(k, j["out"])
	# 2. übergeben (Budget)
	var committed := _commit_ready(points, int(render_p["max_commits_per_frame"]))
	# 3. neue Aufträge
	var submitted := 0
	var cand: Array = []
	for k in dirty.keys():
		if chunks.has(k) and not _jobs.has(k) and not _ready_results.has(k):
			cand.append([render_priority(k, points) if not points.is_empty() else 0.0, k])
	cand.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and _key_less(a[1], b[1])))
	var limit := int(render_p["max_jobs_in_flight"])
	for c in cand:
		if _jobs.size() >= limit or (not bool(render_p["threaded"]) and submitted >= limit):
			break
		var k: Vector3i = c[1]
		dirty.erase(k)
		var ch0: VoxelChunk = chunks[k]
		if data.box_is_air(ch0.origin_cell, chunk_dims):
			# sicher leer (Luft über dem Gelände): kein Schnappschuss, kein Auftrag – leeres Netz sofort
			ch0.apply_job_result({"verts": PackedVector3Array(), "norms": PackedVector3Array(), "cols": PackedColorArray(),
				"collision": PackedVector3Array(), "faces": 0, "solid_cells": 0})
			total_rebuilds += 1
			render_stats["skipped_air"] += 1
			continue
		var job: Dictionary = ch0.make_job(data, palette)
		var out := {}
		render_stats["submitted"] += 1
		submitted += 1
		if bool(render_p["threaded"]):
			var task := WorkerThreadPool.add_task(func(): _job_body(job, out), false, "Chunk-Netz")
			_jobs[k] = {"task": task, "out": out}
		else:
			_job_body(job, out)
			_collect(k, out)
	if not bool(render_p["threaded"]):
		committed += _commit_ready(points, maxi(0, int(render_p["max_commits_per_frame"]) - committed))
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	render_stats["last_tick_ms"] = ms
	render_stats["max_tick_ms"] = maxf(float(render_stats["max_tick_ms"]), ms)
	return {"committed": committed, "submitted": submitted, "in_flight": _jobs.size(), "dirty": dirty.size(), "ready": _ready_results.size()}


static func _key_less(a: Vector3i, b: Vector3i) -> bool:
	return a.z < b.z or (a.z == b.z and (a.x < b.x or (a.x == b.x and a.y < b.y)))


## Läuft im WorkerThreadPool: nur Felder, kein Zugriff auf Welt, Palette oder Szenenbaum.
static func _job_body(job: Dictionary, out: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	out["arrays"] = VoxelChunk.run_job(job)
	out["ms"] = float(Time.get_ticks_usec() - t0) / 1000.0


func _collect(k: Vector3i, out: Dictionary) -> void:
	render_stats["completed"] += 1
	var ms := float(out.get("ms", 0.0))
	render_stats["job_ms"] += ms
	render_stats["max_job_ms"] = maxf(float(render_stats["max_job_ms"]), ms)
	if not chunks.has(k) or not out.has("arrays"):
		render_stats["discarded"] += 1   # Chunk inzwischen freigegeben
		return
	_ready_results[k] = out["arrays"]


func _commit_ready(points: Array, budget: int) -> int:
	if _ready_results.is_empty() or budget <= 0:
		return 0
	var order: Array = []
	for k in _ready_results.keys():
		order.append([render_priority(k, points) if not points.is_empty() else 0.0, k])
	order.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and _key_less(a[1], b[1])))
	var n := 0
	for o in order:
		if n >= budget:
			break
		var k: Vector3i = o[1]
		var t0 := Time.get_ticks_usec()
		chunks[k].apply_job_result(_ready_results[k])
		_ready_results.erase(k)
		total_rebuilds += 1
		render_stats["committed"] += 1
		render_stats["max_commit_ms"] = maxf(float(render_stats["max_commit_ms"]), float(Time.get_ticks_usec() - t0) / 1000.0)
		n += 1
	return n


## Wartet auf alle laufenden Aufträge. discard = true: Ergebnisse verwerfen (Neuerzeugung, Ende).
func wait_render_jobs(discard: bool = false) -> void:
	for k in _jobs.keys():
		var j: Dictionary = _jobs[k]
		WorkerThreadPool.wait_for_task_completion(int(j["task"]))
		if discard:
			render_stats["discarded"] += 1
		else:
			_collect(k, j["out"])
	_jobs.clear()
	if discard:
		_ready_results.clear()


## Darstellung vollständig nachziehen (Tests, Bildschirmfotos): alle angelegten Chunks fertig.
func finish_render(points: Array, max_rounds: int = 100000) -> int:
	var rounds := 0
	while rounds < max_rounds and (not dirty.is_empty() or not _jobs.is_empty() or not _ready_results.is_empty()):
		render_tick(points)
		if not _jobs.is_empty():
			OS.delay_usec(200)
		rounds += 1
	return rounds


func render_summary() -> Dictionary:
	var st := render_stats.duplicate()
	st["chunks"] = chunks.size()
	st["in_flight"] = _jobs.size()
	st["dirty"] = dirty.size()
	st["ready"] = _ready_results.size()
	return st


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for k in _jobs.keys():
			WorkerThreadPool.wait_for_task_completion(int(_jobs[k]["task"]))
		_jobs.clear()
		if streamer != null:
			streamer.wait_gen_jobs(true)
