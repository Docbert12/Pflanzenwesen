class_name FarTerrain
extends Node3D
## Alpha 1.2 (AP10, M6c): Fern-Darstellung gestreamter Welten als vereinfachtes Höhenfeld.
##
## Die Fernsicht ist ein Netz aus Kacheln (je Kachel ein Höhenfeld auf einem groben Raster, Ecken auf den
## Oberkanten der Spalten, Farbe = Oberflächentyp). Sie liest nur `VoxelData.column_top` und die Oberflächenzelle –
## für ungeladene Spalten aus dem Säulenprofil, also ohne Laden (M1d). Sie hat **keine Kollision**: Kollision gibt
## es nur in den Darstellungs-Chunks im Sichtbereich (M6c, W13 „Darstellung und Physik getrennt“).
##
## Eine Kachel ist ausgeblendet, sobald alle Darstellungs-Spalten (16 × 16 Zellen) unter ihr fertig gebaut sind –
## dort zeigt die genaue Darstellung das Gelände. Kacheln weiter als `far_view_m` von der Kamera sind ebenfalls
## ausgeblendet (Sichtweite). Die Fernsicht liegt `far_drop_m` tiefer als das Gelände, damit sie an den Rändern
## des Sichtbereichs nicht durch die genaue Darstellung sticht. Geländeänderungen markieren die Kachel neu
## (`mark_cell`), gebaut wird mit Budget je Bild (`tick`).

const DEFAULTS := {
	"far_view_m": 192.0,         # Sichtweite der Fernsicht (Kamera, waagerecht)
	"far_step_cells": 2,         # Rasterweite der Höhenfelder in Zellen (mind.; große Karten gröber)
	"far_max_samples": 192,      # höchstens so viele Rasterpunkte je Kartenseite
	"far_tile_render_cols": 1,   # Kachelgröße in Darstellungs-Spalten (mind.; große Karten größer)
	"far_max_tiles_side": 32,    # höchstens so viele Kacheln je Kartenseite
	"far_drop_m": 0.3,           # Fernsicht liegt so viel tiefer als das Gelände
	"far_rebuilds_per_frame": 4, # Budget: neu gebaute Kacheln je Bild
}

var world: VoxelWorld
var p: Dictionary = DEFAULTS.duplicate(true)
var step: int = 2                 # Zellen je Rasterschritt
var tile_cells: int = 16          # Zellen je Kachelseite
var tiles_n: Vector2i = Vector2i.ZERO
var tiles: Dictionary = {}        # Vector2i -> MeshInstance3D
var dirty: Dictionary = {}        # Vector2i -> true
var stats := {"built": 0, "rebuilt": 0, "build_ms": 0.0, "max_build_ms": 0.0, "visible": 0, "hidden_detail": 0, "hidden_range": 0}
var _mat: StandardMaterial3D


static func params(cfg: Dictionary) -> Dictionary:
	var out: Dictionary = DEFAULTS.duplicate(true)
	var over: Dictionary = cfg.get("streaming", {})
	for k in DEFAULTS:
		if over.has(k):
			out[k] = over[k]
	return out


## Legt alle Kacheln an und baut sie (Hauptthread). Rückgabe: Bauzeit in ms.
func setup(p_world: VoxelWorld) -> float:
	world = p_world
	name = "Fernsicht"
	p = params(world.cfg)
	var data := world.data
	var side := maxi(data.size.x, data.size.z)
	step = maxi(int(p["far_step_cells"]), ceili(float(side) / float(p["far_max_samples"])))
	var rc := world.chunk_dims.x
	var k := maxi(int(p["far_tile_render_cols"]), ceili(float(side) / float(rc * int(p["far_max_tiles_side"]))))
	tile_cells = rc * k
	tiles_n = Vector2i(ceili(float(data.size.x) / tile_cells), ceili(float(data.size.z) / tile_cells))
	_mat = MaterialVisuals.vertex_color_material()
	for t in tiles.values():
		t.queue_free()
	tiles.clear()
	dirty.clear()
	var t0 := Time.get_ticks_usec()
	for tz in tiles_n.y:
		for tx in tiles_n.x:
			var mi := MeshInstance3D.new()
			mi.name = "Kachel_%d_%d" % [tx, tz]
			mi.material_override = _mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			var key := Vector2i(tx, tz)
			tiles[key] = mi
			_build(key)
	stats["built"] = tiles.size()
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	stats["build_ms"] = ms
	return ms


## Zellbereich einer Kachel: [x0, x1) × [z0, z1).
func tile_rect(key: Vector2i) -> Rect2i:
	var x0 := key.x * tile_cells
	var z0 := key.y * tile_cells
	return Rect2i(x0, z0, mini(world.data.size.x, x0 + tile_cells) - x0, mini(world.data.size.z, z0 + tile_cells) - z0)


func tile_of_cell(x: int, z: int) -> Vector2i:
	return Vector2i(clampi(x / tile_cells, 0, tiles_n.x - 1), clampi(z / tile_cells, 0, tiles_n.y - 1))


## Geländeänderung an einer Zelle: Kachel (und Nachbarkachel an der Grenze, gemeinsame Eckpunkte) neu bauen.
func mark_cell(c: Vector3i) -> void:
	if tiles.is_empty():
		return
	for dz in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var key := tile_of_cell(clampi(c.x + dx * step, 0, world.data.size.x - 1), clampi(c.z + dz * step, 0, world.data.size.z - 1))
			dirty[key] = true


## Rasterpunkte einer Kachel (Zellkoordinaten, letzte Linie auf dem Kachelrand bzw. Kartenrand).
func _axis(a0: int, a1: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var a := a0
	while a < a1:
		out.append(a)
		a += step
	out.append(a1)
	return out


## Höhe (m, ohne Absenkung) und Farbe eines Rasterpunkts (Zellecke x/z → Spalte min(x, size-1)).
func sample(x: int, z: int) -> Array:
	var data := world.data
	var sx := clampi(x, 0, data.size.x - 1)
	var sz := clampi(z, 0, data.size.z - 1)
	var top := data.column_top(sx, sz, world.palette.solid)
	var c := Color(0.3, 0.3, 0.3)
	if top > 0:
		c = world.palette.colors[data.get_cell(sx, top - 1, sz)]
	return [float(top) * data.cell_size, c]


func _build(key: Vector2i) -> void:
	var r := tile_rect(key)
	var xs := _axis(r.position.x, r.end.x)
	var zs := _axis(r.position.y, r.end.y)
	var nx := xs.size()
	var nz := zs.size()
	var cs := world.data.cell_size
	var drop := float(p["far_drop_m"])
	var hs := PackedFloat32Array()
	var cols := PackedColorArray()
	hs.resize(nx * nz)
	cols.resize(nx * nz)
	for iz in nz:
		for ix in nx:
			var s := sample(xs[ix], zs[iz])
			hs[ix + nx * iz] = float(s[0]) - drop
			cols[ix + nx * iz] = s[1]
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var vcols := PackedColorArray()
	verts.resize(nx * nz)
	norms.resize(nx * nz)
	vcols.resize(nx * nz)
	for iz in nz:
		for ix in nx:
			var i := ix + nx * iz
			verts[i] = Vector3(xs[ix] * cs, hs[i], zs[iz] * cs)
			var hl := hs[maxi(0, ix - 1) + nx * iz]
			var hr := hs[mini(nx - 1, ix + 1) + nx * iz]
			var hd := hs[ix + nx * maxi(0, iz - 1)]
			var hu := hs[ix + nx * mini(nz - 1, iz + 1)]
			var dxm := float(xs[mini(nx - 1, ix + 1)] - xs[maxi(0, ix - 1)]) * cs
			var dzm := float(zs[mini(nz - 1, iz + 1)] - zs[maxi(0, iz - 1)]) * cs
			norms[i] = Vector3(-(hr - hl) / maxf(dxm, 1e-6), 1.0, -(hu - hd) / maxf(dzm, 1e-6)).normalized()
			vcols[i] = cols[i]
	var idx := PackedInt32Array()
	for iz in nz - 1:
		for ix in nx - 1:
			var a := ix + nx * iz
			var b := a + 1
			var c := a + nx
			var d := c + 1
			idx.append_array([a, b, d, a, d, c])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = vcols
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	(tiles[key] as MeshInstance3D).mesh = m


## Höhe eines Eckpunkts im gebauten Netz (Tests): Rasterpunkt x/z muss auf dem Raster der Kachel liegen.
func mesh_height_at(key: Vector2i, x: int, z: int) -> float:
	var r := tile_rect(key)
	var xs := _axis(r.position.x, r.end.x)
	var zs := _axis(r.position.y, r.end.y)
	var ix := xs.find(x)
	var iz := zs.find(z)
	var mi: MeshInstance3D = tiles[key]
	if ix < 0 or iz < 0 or mi.mesh == null:
		return NAN
	var arr: Array = (mi.mesh as ArrayMesh).surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	return v[ix + xs.size() * iz].y


## Sind alle Darstellungs-Spalten unter der Kachel fertig gebaut (angelegt, nicht neu zu bauen, kein Auftrag)?
func detail_covers(key: Vector2i) -> bool:
	var r := tile_rect(key)
	var cd := world.chunk_dims
	var ny := ceili(float(world.data.size.y) / cd.y)
	for cz in range(r.position.y / cd.z, ceili(float(r.end.y) / cd.z)):
		for cx in range(r.position.x / cd.x, ceili(float(r.end.x) / cd.x)):
			for cy in ny:
				if not world.chunk_built(Vector3i(cx, cy, cz)):
					return false
	return true


## Abstand (waagerecht, m) eines Punkts zum Rechteck der Kachel.
func tile_distance_m(key: Vector2i, pos: Vector2) -> float:
	var r := tile_rect(key)
	var cs := world.data.cell_size
	var dx := maxf(0.0, maxf(r.position.x * cs - pos.x, pos.x - r.end.x * cs))
	var dz := maxf(0.0, maxf(r.position.y * cs - pos.y, pos.y - r.end.y * cs))
	return sqrt(dx * dx + dz * dz)


## Ein Schritt (Spiel: je Bild): geänderte Kacheln mit Budget neu bauen (nah zuerst), Sichtbarkeit setzen.
## points: Darstellungspunkte (Kamera); leer = alle Kacheln in Sichtweite. Rückgabe {"rebuilt", "visible"}.
func tick(points: Array, budget: int = -1) -> Dictionary:
	if tiles.is_empty():
		return {"rebuilt": 0, "visible": 0}
	if budget < 0:
		budget = int(p["far_rebuilds_per_frame"])
	var rebuilt := 0
	if not dirty.is_empty():
		var order: Array = []
		for k in dirty:
			order.append([_near(k, points), k])
		order.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and (a[1].y < b[1].y or (a[1].y == b[1].y and a[1].x < b[1].x))))
		for o in order:
			if rebuilt >= budget:
				break
			var t0 := Time.get_ticks_usec()
			_build(o[1])
			dirty.erase(o[1])
			stats["max_build_ms"] = maxf(float(stats["max_build_ms"]), float(Time.get_ticks_usec() - t0) / 1000.0)
			rebuilt += 1
		stats["rebuilt"] += rebuilt
	var vis := 0
	var hd := 0
	var hr := 0
	var view := float(p["far_view_m"])
	for k in tiles:
		var mi: MeshInstance3D = tiles[k]
		var show := true
		if not points.is_empty() and _near(k, points) > view:
			show = false
			hr += 1
		elif detail_covers(k):
			show = false
			hd += 1
		mi.visible = show
		if show:
			vis += 1
	stats["visible"] = vis
	stats["hidden_detail"] = hd
	stats["hidden_range"] = hr
	return {"rebuilt": rebuilt, "visible": vis}


func _near(k: Vector2i, points: Array) -> float:
	var best := INF
	for pt in points:
		var pos3: Vector3 = pt["pos"]
		best = minf(best, tile_distance_m(k, Vector2(pos3.x, pos3.z)))
	return best if not points.is_empty() else 0.0


func summary() -> Dictionary:
	var st := stats.duplicate()
	st["tiles"] = tiles.size()
	st["dirty"] = dirty.size()
	st["step_cells"] = step
	st["tile_cells"] = tile_cells
	return st
