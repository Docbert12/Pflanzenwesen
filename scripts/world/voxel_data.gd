class_name VoxelData
extends RefCounted
## Simulationsdaten des Terrains: Byte-Typen je Zelle. Reine Daten – keine Darstellung, keine Kollision.
##
## Alpha 1.2 (AP1): Die Zellen liegen in **Speicher-Chunks** (Kantenlänge 2^n, Standard 16³ –
## Messung in docs/world_expansion.md). Ein Chunk ist entweder **homogen** (ein Typ für alle Zellen,
## kein Zellfeld) oder **dicht** (ein Abschnitt im gemeinsamen Zellpool). Für ungeladene Chunks und
## den Spielstand gibt es eine kompakte Form (`pack_chunk`: homogen oder Lauflängen).
## Die Schnittstelle ist unverändert: get_cell/set_cell/column_top/hash_sha256/count_by_type …
## Die Prüfsumme läuft wie bisher über alle Zellen in der Reihenfolge x schnell, dann y, dann z,
## d. h. sie ist bitgleich zu Alpha 1.1 (dichtes Feld).
##
## `cells` gibt es nur noch als **Verträglichkeitszugang**: Lesen liefert eine dichte Kopie
## (teuer, nie in Schleifen je Zelle benutzen), Schreiben ersetzt den ganzen Inhalt.
##
## Alpha 1.2 (AP3a, Streaming): Chunk-Spalten (alle Speicher-Chunks einer x/z-Position) können
## **entladen** sein (Kennung UNLOADED). Entladen ist **nie Luft** (M1d): Lesezugriffe liefern dann das
## **Säulenprofil** der Spalte (Höhe, Oberflächentyp, Bodentiefe; darunter Stein, ganz unten Grundgestein).
## Für unveränderte Spalten eines Chunk-Generators (landschaft_v1) ist das Profil zellgenau, d. h.
## get_cell, column_top, row, hash_sha256 liefern dasselbe wie geladen. Geänderte Chunks (`_modified`)
## werden beim Entladen kompakt zurückgelegt (`_stash`) und beim Laden über die Generatorausgabe gelegt;
## solange sie entladen sind, zeigt das Profil ihre tatsächliche Höhe und Oberfläche.

const DEFAULT_SHIFT := Vector3i(4, 4, 4)   # 16 × 16 × 16 Zellen je Speicher-Chunk
const DENSE := -1                          # Kennung im Feld _uniform: Chunk ist dicht
const UNLOADED := -2                       # Kennung im Feld _uniform: Chunk ist entladen (Säulenprofil)

var size: Vector3i
var cell_size: float = 0.5

var chunk_shift: Vector3i                  # Kantenlänge = 1 << shift
var chunk_dims: Vector3i
var chunk_count: Vector3i                  # Anzahl Speicher-Chunks je Achse (aufgerundet)
var chunk_volume: int = 0

var _mask: Vector3i
var _cdxy: int = 0
var _uniform := PackedInt32Array()         # je Chunk: Typ (0…255) oder DENSE
var _offset := PackedInt32Array()          # je Chunk: Beginn im Pool (nur bei DENSE gültig)
var _pool := PackedByteArray()             # Zellen aller dichten Chunks, je chunk_volume Bytes
var _free := PackedInt32Array()            # freie Pool-Abschnitte (Beginn)
var _modified := PackedByteArray()         # je Chunk: 1 = seit Erzeugung/Laden geändert
var _stash := {}                           # Chunk-Index -> kompakte Form geänderter, entladener Chunks
var _prof_h := PackedInt32Array()          # je Spalte: erste Luftzelle (nur mit Profil)
var _prof_top := PackedByteArray()         # je Spalte: Typ der obersten Zelle
var _prof_soil := PackedByteArray()        # je Spalte: Bodentiefe in Zellen (Oberfläche eingeschlossen)
var _prof_ids := Vector3i(0, 0, 0)         # Grundgestein, Stein, Erde
var geo := PackedInt32Array()              # Alpha 1.4: Geologiewort je Spalte (leer = ohne Geologie)
var geo_ids := PackedInt32Array()          # Blocktypen zu den Geologiewörtern (GeologyModel.GID_KEYS)
var _unloaded_cols: int = 0
var rev: int = 0                           # Alpha 1.5.1: zählt jede Änderung am Zellinhalt (für gemerkte Sichtstrahlen)

## Verträglichkeitszugang (dichte Kopie). Nicht für Zugriffe je Zelle.
var cells: PackedByteArray:
	get:
		return to_dense()
	set(value):
		from_dense(value)


func _init(p_size: Vector3i = Vector3i(1, 1, 1), p_cell: float = 0.5, p_shift: Vector3i = DEFAULT_SHIFT) -> void:
	size = p_size
	cell_size = p_cell
	chunk_shift = p_shift
	chunk_dims = Vector3i(1 << p_shift.x, 1 << p_shift.y, 1 << p_shift.z)
	_mask = chunk_dims - Vector3i(1, 1, 1)
	_cdxy = chunk_dims.x * chunk_dims.y
	chunk_volume = _cdxy * chunk_dims.z
	chunk_count = Vector3i((size.x + _mask.x) >> p_shift.x, (size.y + _mask.y) >> p_shift.y, (size.z + _mask.z) >> p_shift.z)
	var n := chunk_count.x * chunk_count.y * chunk_count.z
	_uniform.resize(n)
	_uniform.fill(0)
	_offset.resize(n)
	_offset.fill(-1)
	_modified.resize(n)
	_modified.fill(0)


func idx(x: int, y: int, z: int) -> int:
	return x + size.x * (y + size.y * z)


func in_bounds(x: int, y: int, z: int) -> bool:
	return x >= 0 and y >= 0 and z >= 0 and x < size.x and y < size.y and z < size.z


func get_cell(x: int, y: int, z: int) -> int:
	if x < 0 or y < 0 or z < 0 or x >= size.x or y >= size.y or z >= size.z:
		return 0
	var ci := (x >> chunk_shift.x) + chunk_count.x * ((y >> chunk_shift.y) + chunk_count.y * (z >> chunk_shift.z))
	var u := _uniform[ci]
	if u >= 0:
		return u
	if u == DENSE:
		return _pool[_offset[ci] + (x & _mask.x) + chunk_dims.x * (y & _mask.y) + _cdxy * (z & _mask.z)]
	return _profile_cell(x + size.x * z, y)


func set_cell(x: int, y: int, z: int, t: int) -> void:
	if x < 0 or y < 0 or z < 0 or x >= size.x or y >= size.y or z >= size.z:
		push_error("VoxelData.set_cell außerhalb der Welt: %d,%d,%d" % [x, y, z])
		return
	var ci := (x >> chunk_shift.x) + chunk_count.x * ((y >> chunk_shift.y) + chunk_count.y * (z >> chunk_shift.z))
	var u := _uniform[ci]
	if u == UNLOADED:
		push_error("VoxelData.set_cell in entladenem Chunk: %d,%d,%d (erst laden)" % [x, y, z])
		return
	if u != DENSE:
		if u == t:
			return
		_make_dense(ci)
	var p := _offset[ci] + (x & _mask.x) + chunk_dims.x * (y & _mask.y) + _cdxy * (z & _mask.z)
	if _pool[p] != t:
		_pool[p] = t
		_modified[ci] = 1
		rev += 1


## Setzt die Zellen y0 ≤ y < y1 einer Spalte auf t – Ergebnis wie set_cell je Zelle, aber ein Aufruf je
## Abschnitt (Erzeugung mit Geologie, Alpha 1.4).
func fill_column_run(x: int, z: int, y0: int, y1: int, t: int) -> void:
	if x < 0 or z < 0 or x >= size.x or z >= size.z:
		push_error("VoxelData.fill_column_run außerhalb der Welt: %d,%d" % [x, z])
		return
	var y := maxi(y0, 0)
	var y_top := mini(y1, size.y)
	var cxz_x := x >> chunk_shift.x
	var cxz_z := z >> chunk_shift.z
	var lbase := (x & _mask.x) + _cdxy * (z & _mask.z)
	while y < y_top:
		var cy := y >> chunk_shift.y
		var y_end := mini(y_top, (cy + 1) << chunk_shift.y)
		var ci := cxz_x + chunk_count.x * (cy + chunk_count.y * cxz_z)
		var u := _uniform[ci]
		if u == UNLOADED:
			push_error("VoxelData.fill_column_run in entladenem Chunk: %d,%d,%d (erst laden)" % [x, y, z])
			return
		if u != DENSE:
			if u == t:
				y = y_end
				continue
			_make_dense(ci)
		var p := _offset[ci] + lbase + chunk_dims.x * (y & _mask.y)
		var changed := false
		for yy in range(y, y_end):
			if _pool[p] != t:
				_pool[p] = t
				changed = true
			p += chunk_dims.x
		if changed:
			_modified[ci] = 1
			rev += 1
		y = y_end


## Höchste feste Zelle + 1 in der Spalte (0 = keine).
func column_top(x: int, z: int, solid: PackedByteArray) -> int:
	if x < 0 or z < 0 or x >= size.x or z >= size.z:
		return 0
	var cx := x >> chunk_shift.x
	var cz := z >> chunk_shift.z
	var lx := x & _mask.x
	var lz := z & _mask.z
	if _uniform[cx + chunk_count.x * chunk_count.y * cz] == UNLOADED:
		return _prof_h[x + size.x * z]
	for cy in range(chunk_count.y - 1, -1, -1):
		var ci := cx + chunk_count.x * (cy + chunk_count.y * cz)
		var y0 := cy << chunk_shift.y
		var y1 := mini(size.y, y0 + chunk_dims.y)       # exklusiv
		var u := _uniform[ci]
		if u != DENSE:
			if solid[u] == 1:
				return y1
			continue
		var base := _offset[ci] + lx + _cdxy * lz
		for y in range(y1 - 1, y0 - 1, -1):
			if solid[_pool[base + chunk_dims.x * (y - y0)]] == 1:
				return y + 1
	return 0


## Dichte Kopie aller Zellen in der Reihenfolge von Alpha 1.1 (Index x + size.x·(y + size.y·z)).
func to_dense() -> PackedByteArray:
	var out := PackedByteArray()
	for z in size.z:
		for y in size.y:
			out.append_array(row(y, z, 0, size.x))
	return out


## Ersetzt den ganzen Inhalt durch ein dichtes Feld derselben Größe (Reihenfolge wie to_dense).
func from_dense(src: PackedByteArray) -> void:
	rev += 1
	if src.size() != size.x * size.y * size.z:
		push_error("VoxelData.from_dense: falsche Größe %d (erwartet %d)" % [src.size(), size.x * size.y * size.z])
		return
	_pool = PackedByteArray()
	_free = PackedInt32Array()
	_stash.clear()
	_unloaded_cols = 0
	_modified.fill(1)   # Inhalt von außen ersetzt: als geändert gegenüber dem Generator behandeln (sicher)
	for ci in _uniform.size():
		var cc := chunk_coord_of(ci)
		var x0 := cc.x << chunk_shift.x
		var y0 := cc.y << chunk_shift.y
		var z0 := cc.z << chunk_shift.z
		var ex := mini(size.x, x0 + chunk_dims.x) - x0
		var ey := mini(size.y, y0 + chunk_dims.y) - y0
		var ez := mini(size.z, z0 + chunk_dims.z) - z0
		var buf := PackedByteArray()
		for lz in chunk_dims.z:
			for ly in chunk_dims.y:
				if lz < ez and ly < ey:
					var s := x0 + size.x * ((y0 + ly) + size.y * (z0 + lz))
					buf.append_array(src.slice(s, s + ex))
					_append_fill(buf, 0, chunk_dims.x - ex)
				else:
					_append_fill(buf, 0, chunk_dims.x)
		var first := buf[0]
		var same := true
		for i in range(1, chunk_volume):
			if buf[i] != first:
				same = false
				break
		if same:
			_uniform[ci] = first
			_offset[ci] = -1
		else:
			_uniform[ci] = DENSE
			_offset[ci] = _pool.size()
			_pool.append_array(buf)


## Eine Zellreihe in x-Richtung (x0 … x0+n-1) bei (y, z); außerhalb der Welt 0.
func row(y: int, z: int, x0: int, n: int) -> PackedByteArray:
	var out := PackedByteArray()
	if y < 0 or z < 0 or y >= size.y or z >= size.z:
		out.resize(n)
		out.fill(0)
		return out
	var x := x0
	var x_end := x0 + n
	while x < x_end:
		if x < 0 or x >= size.x:
			var stop := x_end if x >= size.x else mini(0, x_end)
			_append_fill(out, 0, stop - x)
			x = stop
			continue
		var cx := x >> chunk_shift.x
		var seg_end := mini(mini(x_end, size.x), (cx + 1) << chunk_shift.x)
		var ci := cx + chunk_count.x * ((y >> chunk_shift.y) + chunk_count.y * (z >> chunk_shift.z))
		var u := _uniform[ci]
		if u >= 0:
			_append_fill(out, u, seg_end - x)
		elif u == UNLOADED:
			for xx in range(x, seg_end):
				out.append(_profile_cell(xx + size.x * z, y))
		else:
			var s := _offset[ci] + (x & _mask.x) + chunk_dims.x * (y & _mask.y) + _cdxy * (z & _mask.z)
			out.append_array(_pool.slice(s, s + seg_end - x))
		x = seg_end
	return out


## Quader ab `origin` mit Maß `dims` als dichtes Feld (Index x + dims.x·(y + dims.y·z)); außerhalb 0.
func copy_box(origin: Vector3i, dims: Vector3i) -> PackedByteArray:
	var out := PackedByteArray()
	for z in dims.z:
		for y in dims.y:
			out.append_array(row(origin.y + y, origin.z + z, origin.x, dims.x))
	return out


## Alpha 1.2 (AP3b): true, wenn der Quader (innerhalb der Welt) sicher nur Luft enthält – ohne Zellen zu kopieren:
## Speicher-Chunks homogen Luft, entladene über das Säulenprofil (Höhe ≤ Unterkante). Dichte Chunks zählen als
## „nicht sicher leer“ (false). Für das Überspringen leerer Darstellungs-Chunks.
func box_is_air(origin: Vector3i, dims: Vector3i) -> bool:
	var lo := Vector3i(maxi(origin.x, 0), maxi(origin.y, 0), maxi(origin.z, 0))
	var hi := Vector3i(mini(origin.x + dims.x, size.x), mini(origin.y + dims.y, size.y), mini(origin.z + dims.z, size.z))
	if lo.x >= hi.x or lo.y >= hi.y or lo.z >= hi.z:
		return true
	for cz in range(lo.z >> chunk_shift.z, ((hi.z - 1) >> chunk_shift.z) + 1):
		for cy in range(lo.y >> chunk_shift.y, ((hi.y - 1) >> chunk_shift.y) + 1):
			for cx in range(lo.x >> chunk_shift.x, ((hi.x - 1) >> chunk_shift.x) + 1):
				var u := _uniform[cx + chunk_count.x * (cy + chunk_count.y * cz)]
				if u == 0:
					continue
				if u != UNLOADED:
					return false
				for z in range(maxi(lo.z, cz << chunk_shift.z), mini(hi.z, (cz + 1) << chunk_shift.z)):
					for x in range(maxi(lo.x, cx << chunk_shift.x), mini(hi.x, (cx + 1) << chunk_shift.x)):
						if _prof_h[x + size.x * z] > lo.y:
							return false
	return true


func hash_sha256() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for z in size.z:
		for y in size.y:
			ctx.update(row(y, z, 0, size.x))
	return ctx.finish().hex_encode()


## Anzahl Zellen je Typ. Schlüsselreihenfolge wie Alpha 1.1 (erstes Vorkommen in der Zellreihenfolge),
## damit Summen über die Typen (mass_by_material) bitgleich bleiben.
func count_by_type() -> Dictionary:
	var c := {}
	for z in size.z:
		for y in size.y:
			for t in row(y, z, 0, size.x):
				c[t] = c.get(t, 0) + 1
	return c


## Masse je Physikmaterial [kg] = Zellanzahl · Zellvolumen · Dichte.
func mass_by_material(palette: VoxelPalette, materials: MaterialRegistry) -> Dictionary:
	var vol := cell_size * cell_size * cell_size
	var res := {}
	var counts := count_by_type()
	for t in counts:
		if palette.solid[t] != 1:
			continue
		var mid := palette.material_of(t)
		res[mid] = res.get(mid, 0.0) + counts[t] * vol * materials.get_material(mid).density
	return res


func world_to_cell(p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x / cell_size), floori(p.y / cell_size), floori(p.z / cell_size))


func cell_center(c: Vector3i) -> Vector3:
	return (Vector3(c) + Vector3(0.5, 0.5, 0.5)) * cell_size


# --- Speicher-Chunks ------------------------------------------------------------------------------

func chunk_total() -> int:
	return _uniform.size()


func chunk_index(cc: Vector3i) -> int:
	return cc.x + chunk_count.x * (cc.y + chunk_count.y * cc.z)


func chunk_coord_of(ci: int) -> Vector3i:
	var cx := ci % chunk_count.x
	var r := ci / chunk_count.x
	return Vector3i(cx, r % chunk_count.y, r / chunk_count.y)


func is_chunk_uniform(ci: int) -> bool:
	return _uniform[ci] >= 0


## Typ eines homogenen Chunks, sonst DENSE (-1) bzw. UNLOADED (-2).
func chunk_uniform_type(ci: int) -> int:
	return _uniform[ci]


## Fasst dichte Chunks, deren Zellen alle gleich sind, wieder zu homogenen zusammen und packt den Pool
## neu (ohne Lücken). Ändert keine Zelle. Rückgabe: Anzahl zusammengefasster Chunks.
func compact() -> int:
	var merged := 0
	var new_pool := PackedByteArray()
	for ci in _uniform.size():
		if _uniform[ci] != DENSE:
			continue
		var off := _offset[ci]
		var first := _pool[off]
		var same := true
		for i in range(1, chunk_volume):
			if _pool[off + i] != first:
				same = false
				break
		if same:
			_uniform[ci] = first
			_offset[ci] = -1
			merged += 1
		else:
			_offset[ci] = new_pool.size()
			new_pool.append_array(_pool.slice(off, off + chunk_volume))
	_pool = new_pool
	_free = PackedInt32Array()
	return merged


## Kompakte Form eines Chunks: {"u": Typ} (homogen) oder {"rle": PackedByteArray (Paare Länge 1…255, Typ)}.
func pack_chunk(ci: int) -> Dictionary:
	var u := _uniform[ci]
	if u == UNLOADED:
		return _stash.get(ci, {}).duplicate()   # entladen: nur geänderte Chunks haben eine kompakte Form
	if u != DENSE:
		return {"u": u}
	var off := _offset[ci]
	var out := PackedByteArray()
	var cur := _pool[off]
	var run := 1
	for i in range(1, chunk_volume):
		var t := _pool[off + i]
		if t == cur and run < 255:
			run += 1
		else:
			out.append(run)
			out.append(cur)
			cur = t
			run = 1
	out.append(run)
	out.append(cur)
	return {"rle": out}


## Setzt einen Chunk aus seiner kompakten Form. false bei ungültigen Daten (Chunk bleibt dann unverändert).
func unpack_chunk(ci: int, packed: Dictionary) -> bool:
	if ci < 0 or ci >= _uniform.size() or _uniform[ci] == UNLOADED:
		return false
	rev += 1
	if packed.has("u"):
		var t := int(packed["u"])
		if t < 0 or t > 255:
			return false
		_release(ci)
		_uniform[ci] = t
		return true
	if not packed.has("rle"):
		return false
	var rle: PackedByteArray = packed["rle"]
	var n := 0
	for i in range(0, rle.size(), 2):
		n += rle[i]
	if n != chunk_volume or rle.size() % 2 != 0:
		return false
	_make_dense(ci)
	var p := _offset[ci]
	for i in range(0, rle.size(), 2):
		var t: int = rle[i + 1]
		for k in rle[i]:
			_pool[p] = t
			p += 1
	return true


## Speicherbedarf der Zellen in Bytes: {"dense_equiv", "pool", "index", "chunks", "uniform", "dense", "packed"}.
## "packed" = Summe der kompakten Form aller Chunks (homogen 1 Byte, sonst Lauflängenpaare).
func memory_stats(with_packed: bool = false) -> Dictionary:
	var uni := 0
	var unl := 0
	for u in _uniform:
		if u >= 0:
			uni += 1
		elif u == UNLOADED:
			unl += 1
	var stash_b := 0
	for k in _stash:
		var sp: Dictionary = _stash[k]
		stash_b += 1 if sp.has("u") else (sp["rle"] as PackedByteArray).size()
	var st := {"dense_equiv": size.x * size.y * size.z, "pool": _pool.size(), "index": _uniform.size() * 8,
		"chunks": _uniform.size(), "uniform": uni, "dense": _uniform.size() - uni - unl, "unloaded": unl,
		"unloaded_columns": _unloaded_cols, "stash": _stash.size(), "stash_bytes": stash_b, "profile": _prof_h.size() * 6,
		"chunk_dims": [chunk_dims.x, chunk_dims.y, chunk_dims.z]}
	if with_packed:
		var packed := 0
		for ci in _uniform.size():
			if _uniform[ci] == UNLOADED:
				continue
			var p := pack_chunk(ci)
			packed += 1 if p.has("u") else (p["rle"] as PackedByteArray).size()
		st["packed"] = packed
	return st


## Unabhängige Kopie (gleiche Zellen, gleiche Chunkaufteilung).
func duplicate_data() -> VoxelData:
	var d := VoxelData.new(size, cell_size, chunk_shift)
	d._uniform = _uniform.duplicate()
	d._offset = _offset.duplicate()
	d._pool = _pool.duplicate()
	d._free = _free.duplicate()
	d._modified = _modified.duplicate()
	d._stash = _stash.duplicate(true)
	d._prof_h = _prof_h.duplicate()
	d._prof_top = _prof_top.duplicate()
	d._prof_soil = _prof_soil.duplicate()
	d._prof_ids = _prof_ids
	d._unloaded_cols = _unloaded_cols
	return d


func _make_dense(ci: int) -> void:
	if _uniform[ci] == DENSE:
		return
	var t := _uniform[ci]
	var off: int
	if not _free.is_empty():
		off = _free[_free.size() - 1]
		_free.resize(_free.size() - 1)
		for i in chunk_volume:
			_pool[off + i] = t
	else:
		off = _pool.size()
		_append_fill(_pool, t, chunk_volume)
	_offset[ci] = off
	_uniform[ci] = DENSE


func _release(ci: int) -> void:
	if _uniform[ci] == DENSE:
		_free.append(_offset[ci])
		_offset[ci] = -1


# --- Streaming: Säulenprofil, Laden, Entladen (AP3a) -----------------------------------------------

## Legt das Säulenprofil an (alle Spalten Höhe 0). ids: Grundgestein, Stein, Erde (Palettentypen).
func init_profile(ids: Vector3i) -> void:
	_prof_ids = ids
	_prof_h.resize(size.x * size.z)
	_prof_h.fill(0)
	_prof_top.resize(size.x * size.z)
	_prof_top.fill(0)
	_prof_soil.resize(size.x * size.z)
	_prof_soil.fill(1)


## Alpha 1.4: Geologiewort je Spalte (GeologyModel) und die Blocktypen dazu. Leer = Welt ohne Geologie.
## Das Feld gehört zum Grundgelände: es beschreibt den Untergrund der erzeugten Welt und ändert sich nie.
func init_geology(gids: PackedInt32Array) -> void:
	geo_ids = gids
	geo.resize(size.x * size.z)
	geo.fill(0)


func has_geology() -> bool:
	return geo.size() == size.x * size.z and size.x * size.z > 0


## Geologiewort einer Spalte (0 ohne Geologie).
func geo_word(x: int, z: int) -> int:
	return geo[x + size.x * z] if has_geology() and x >= 0 and z >= 0 and x < size.x and z < size.z else 0


func has_profile() -> bool:
	return _prof_h.size() == size.x * size.z and size.x * size.z > 0


## Profil einer Spalte: h = erste Luftzelle, top = Typ der Zelle h-1, soil = Bodentiefe (≥ 1, mit Oberfläche).
func set_column_profile(x: int, z: int, h: int, top: int, soil: int) -> void:
	rev += 1
	var k := x + size.x * z
	_prof_h[k] = h
	_prof_top[k] = top
	_prof_soil[k] = clampi(soil, 0, 255)


func column_profile(x: int, z: int) -> Vector3i:
	var k := x + size.x * z
	return Vector3i(_prof_h[k], _prof_top[k], _prof_soil[k])


## Zelle aus dem Profil – gleicher Schichtaufbau wie landschaft_v1: unten Grundgestein, darüber Stein,
## dann Erde, oberste Zelle = Oberflächentyp; über der Höhe Luft.
func _profile_cell(k: int, y: int) -> int:
	var h := _prof_h[k]
	if y >= h:
		return 0
	if geo.size() > k and geo[k] != 0:
		return GeologyModel.cell_type(geo[k], y, h, _prof_top[k], _prof_soil[k], geo_ids)
	if y == 0:
		return _prof_ids.x
	if y < h - _prof_soil[k]:
		return _prof_ids.y
	if y == h - 1:
		return _prof_top[k]
	return _prof_ids.z


## Erzeugter Blocktyp einer Zelle laut Säulenprofil (nur gestreamte Welten; ohne Profil −1).
func profile_type(x: int, y: int, z: int) -> int:
	if not has_profile() or x < 0 or y < 0 or z < 0 or x >= size.x or y >= size.y or z >= size.z:
		return -1
	return _profile_cell(x + size.x * z, y)


func column_chunk_count() -> Vector2i:
	return Vector2i(chunk_count.x, chunk_count.z)


func is_column_loaded(cx: int, cz: int) -> bool:
	return _uniform[cx + chunk_count.x * chunk_count.y * cz] != UNLOADED


## Ist die Zelle geladen? Außerhalb der Welt false.
func is_cell_loaded(x: int, y: int, z: int) -> bool:
	if not in_bounds(x, y, z):
		return false
	return is_column_loaded(x >> chunk_shift.x, z >> chunk_shift.z)


func unloaded_column_count() -> int:
	return _unloaded_cols


func is_chunk_modified(ci: int) -> bool:
	return _modified[ci] == 1


## Alle Änderungsmarken löschen (nach der Erzeugung: der Inhalt gilt als Generatorausgabe).
func clear_modified() -> void:
	_modified.fill(0)


## Geänderte Chunks (Index), geladen oder zurückgelegt.
func modified_chunks() -> PackedInt32Array:
	var out := PackedInt32Array()
	for ci in _modified.size():
		if _modified[ci] == 1:
			out.append(ci)
	return out


func stashed_count() -> int:
	return _stash.size()


## AP5 (Spielstand): Speicher-Chunks, die seit der Erzeugung geändert sein können – geladen und geändert
## oder zurückgelegt (entladen mit Änderungen). Aufsteigend nach Index. Ein Chunk, der geändert und wieder
## zurückgesetzt wurde, steht auch darin; den echten Unterschied zeigt erst der Vergleich mit dem Generator.
func changed_chunk_indices() -> PackedInt32Array:
	var out := PackedInt32Array()
	for ci in _modified.size():
		if _modified[ci] == 1 or _stash.has(ci):
			out.append(ci)
	return out


## AP5: Zellen eines Speicher-Chunks (chunk_volume Bytes, Reihenfolge des Pools x + dx·y + dx·dy·z),
## ohne ihn zu laden. Entladen: die zurückgelegte Form; ein entladener Chunk ohne Änderungen liefert ein
## leeres Feld (sein Inhalt ist die Generatorausgabe).
func chunk_bytes(ci: int) -> PackedByteArray:
	var u := _uniform[ci]
	if u == DENSE:
		return _pool.slice(_offset[ci], _offset[ci] + chunk_volume)
	var out := PackedByteArray()
	if u >= 0:
		out.resize(chunk_volume)
		out.fill(u)
		return out
	if _stash.has(ci):
		return unpack_bytes(_stash[ci], chunk_volume)
	return out


## Kompakte Form (pack_chunk) → Zellen. Leeres Feld bei ungültigen Daten.
static func unpack_bytes(packed: Dictionary, volume: int) -> PackedByteArray:
	var out := PackedByteArray()
	if packed.has("u"):
		out.resize(volume)
		out.fill(clampi(int(packed["u"]), 0, 255))
		return out
	var rle: PackedByteArray = packed.get("rle", PackedByteArray())
	if rle.size() % 2 != 0:
		return PackedByteArray()
	for i in range(0, rle.size(), 2):
		_append_fill(out, rle[i + 1], rle[i])
	return out if out.size() == volume else PackedByteArray()


## AP5: Prüfsumme des Säulenprofils (Größe, Schichttypen, Höhe, Oberfläche, Bodentiefe je Spalte).
## Direkt nach der Erzeugung einer gestreamten Welt beschreibt das Profil das Grundgelände zellgenau
## (E7) – die Prüfsumme ersetzt dort die teure Prüfsumme über alle Zellen (Grundgelände im Spielstand).
func profile_hash() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(PackedInt32Array([size.x, size.y, size.z, _prof_ids.x, _prof_ids.y, _prof_ids.z]).to_byte_array())
	ctx.update(_prof_h.to_byte_array())
	ctx.update(_prof_top)
	ctx.update(_prof_soil)
	if has_geology():   # Alpha 1.4: mit Geologie gehört das Feld der Geologiewörter zum Grundgelände
		ctx.update(geo_ids.to_byte_array())
		ctx.update(geo.to_byte_array())
	return ctx.finish().hex_encode()


## Hat die Spalte zurückgelegte (geänderte) Chunks?
func column_has_stash(cx: int, cz: int) -> bool:
	for cy in chunk_count.y:
		if _stash.has(cx + chunk_count.x * (cy + chunk_count.y * cz)):
			return true
	return false


## Markiert alle Chunks als entladen (Start einer gestreamten Welt; Profil muss danach gesetzt werden).
func unload_all_initial() -> void:
	_pool = PackedByteArray()
	_free = PackedInt32Array()
	_offset.fill(-1)
	_uniform.fill(UNLOADED)
	_modified.fill(0)
	_stash.clear()
	_unloaded_cols = chunk_count.x * chunk_count.z


## Entlädt eine Chunk-Spalte. Geänderte Chunks werden kompakt zurückgelegt; das Profil der Spalte wird bei
## Änderungen aus den tatsächlichen Zellen neu bestimmt (Höhe, Oberfläche), sonst bleibt das Generatorprofil.
## Rückgabe: Anzahl zurückgelegter Chunks (-1 = schon entladen oder kein Profil).
func unload_column(cx: int, cz: int) -> int:
	if not has_profile() or not is_column_loaded(cx, cz):
		return -1
	var changed := false
	var stashed := 0
	for cy in chunk_count.y:
		var ci := cx + chunk_count.x * (cy + chunk_count.y * cz)
		if _modified[ci] == 1:
			changed = true
	if changed:
		var x0 := cx << chunk_shift.x
		var z0 := cz << chunk_shift.z
		var solid_all := PackedByteArray()
		solid_all.resize(256)
		solid_all.fill(1)
		solid_all[0] = 0
		for z in range(z0, mini(z0 + chunk_dims.z, size.z)):
			for x in range(x0, mini(x0 + chunk_dims.x, size.x)):
				var h := column_top(x, z, solid_all)
				var k := x + size.x * z
				_prof_h[k] = h
				_prof_top[k] = get_cell(x, h - 1, z) if h > 0 else 0
	for cy in chunk_count.y:
		var ci := cx + chunk_count.x * (cy + chunk_count.y * cz)
		if _modified[ci] == 1:
			_stash[ci] = pack_chunk(ci)
			stashed += 1
		_release(ci)
		_uniform[ci] = UNLOADED
		_offset[ci] = -1
		_modified[ci] = 0
	_unloaded_cols += 1
	rev += 1
	return stashed


## Beginnt das Laden einer Spalte: Chunks werden leer (Luft), damit der Generator schreiben kann.
func begin_load_column(cx: int, cz: int) -> bool:
	if is_column_loaded(cx, cz):
		return false
	for cy in chunk_count.y:
		var ci := cx + chunk_count.x * (cy + chunk_count.y * cz)
		_uniform[ci] = 0
		_offset[ci] = -1
	_unloaded_cols -= 1
	rev += 1
	return true


## Schließt das Laden ab: zurückgelegte Chunks über die Generatorausgabe legen, Änderungsmarken setzen
## (nur die zurückgelegten bleiben „geändert“), homogene Chunks zusammenfassen. Rückgabe: zurückgelegte Chunks.
func finish_load_column(cx: int, cz: int) -> int:
	rev += 1
	var restored := 0
	for cy in chunk_count.y:
		var ci := cx + chunk_count.x * (cy + chunk_count.y * cz)
		_modified[ci] = 0
		if _stash.has(ci):
			if unpack_chunk(ci, _stash[ci]):
				restored += 1
			_stash.erase(ci)
			_modified[ci] = 1
		_compact_chunk(ci)
	return restored


## AP3c: Lädt eine entladene Spalte aus fertigen Chunks (LandscapeGenerator.column_cells, im Hintergrund
## erzeugt): je cy ein Typ (homogen) oder chunk_volume Bytes. Danach wie finish_load_column (zurückgelegte
## Änderungen darüber). Dichte Chunks werden als Ganzes an den Pool gehängt (kein Kopieren Zelle für Zelle);
## sind mehr als die Hälfte des Pools freie Abschnitte, wird er neu gepackt (compact, ändert keine Zelle).
## Rückgabe: wiederhergestellte geänderte Chunks; -1 = schon geladen; -2 = ungültige Daten (Spalte bleibt entladen).
func install_column(cx: int, cz: int, chunks: Array) -> int:
	if is_column_loaded(cx, cz):
		return -1
	if chunks.size() != chunk_count.y:
		return -2
	for c in chunks:
		if typeof(c) == TYPE_INT:
			if int(c) < 0 or int(c) > 255:
				return -2
		elif typeof(c) != TYPE_PACKED_BYTE_ARRAY or (c as PackedByteArray).size() != chunk_volume:
			return -2
	begin_load_column(cx, cz)
	for cy in chunk_count.y:
		var ci := cx + chunk_count.x * (cy + chunk_count.y * cz)
		var c = chunks[cy]
		if typeof(c) == TYPE_INT:
			_uniform[ci] = int(c)
		else:
			_offset[ci] = _pool.size()
			_pool.append_array(c)
			_uniform[ci] = DENSE
	var r := finish_load_column(cx, cz)
	if _free.size() > 16 and _free.size() * chunk_volume * 2 > _pool.size():
		compact()
	return r


func _compact_chunk(ci: int) -> void:
	if _uniform[ci] != DENSE:
		return
	var off := _offset[ci]
	var first := _pool[off]
	for i in range(1, chunk_volume):
		if _pool[off + i] != first:
			return
	_release(ci)
	_uniform[ci] = first


static var _fill_cache := {}

static func _append_fill(out: PackedByteArray, t: int, n: int) -> void:
	if n <= 0:
		return
	var key := Vector2i(t, n)
	if not _fill_cache.has(key):
		var a := PackedByteArray()
		a.resize(n)
		a.fill(t)
		_fill_cache[key] = a
	out.append_array(_fill_cache[key])
