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

const DEFAULT_SHIFT := Vector3i(4, 4, 4)   # 16 × 16 × 16 Zellen je Speicher-Chunk
const DENSE := -1                          # Kennung im Feld _uniform: Chunk ist dicht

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


func idx(x: int, y: int, z: int) -> int:
	return x + size.x * (y + size.y * z)


func in_bounds(x: int, y: int, z: int) -> bool:
	return x >= 0 and y >= 0 and z >= 0 and x < size.x and y < size.y and z < size.z


func get_cell(x: int, y: int, z: int) -> int:
	if x < 0 or y < 0 or z < 0 or x >= size.x or y >= size.y or z >= size.z:
		return 0
	var ci := (x >> chunk_shift.x) + chunk_count.x * ((y >> chunk_shift.y) + chunk_count.y * (z >> chunk_shift.z))
	var u := _uniform[ci]
	if u != DENSE:
		return u
	return _pool[_offset[ci] + (x & _mask.x) + chunk_dims.x * (y & _mask.y) + _cdxy * (z & _mask.z)]


func set_cell(x: int, y: int, z: int, t: int) -> void:
	if x < 0 or y < 0 or z < 0 or x >= size.x or y >= size.y or z >= size.z:
		push_error("VoxelData.set_cell außerhalb der Welt: %d,%d,%d" % [x, y, z])
		return
	var ci := (x >> chunk_shift.x) + chunk_count.x * ((y >> chunk_shift.y) + chunk_count.y * (z >> chunk_shift.z))
	var u := _uniform[ci]
	if u != DENSE:
		if u == t:
			return
		_make_dense(ci)
	_pool[_offset[ci] + (x & _mask.x) + chunk_dims.x * (y & _mask.y) + _cdxy * (z & _mask.z)] = t


## Höchste feste Zelle + 1 in der Spalte (0 = keine).
func column_top(x: int, z: int, solid: PackedByteArray) -> int:
	if x < 0 or z < 0 or x >= size.x or z >= size.z:
		return 0
	var cx := x >> chunk_shift.x
	var cz := z >> chunk_shift.z
	var lx := x & _mask.x
	var lz := z & _mask.z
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
	if src.size() != size.x * size.y * size.z:
		push_error("VoxelData.from_dense: falsche Größe %d (erwartet %d)" % [src.size(), size.x * size.y * size.z])
		return
	_pool = PackedByteArray()
	_free = PackedInt32Array()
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
		if u != DENSE:
			_append_fill(out, u, seg_end - x)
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
	return _uniform[ci] != DENSE


## Typ eines homogenen Chunks, sonst DENSE (-1).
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
	if ci < 0 or ci >= _uniform.size():
		return false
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
	for u in _uniform:
		if u != DENSE:
			uni += 1
	var st := {"dense_equiv": size.x * size.y * size.z, "pool": _pool.size(), "index": _uniform.size() * 8,
		"chunks": _uniform.size(), "uniform": uni, "dense": _uniform.size() - uni, "chunk_dims": [chunk_dims.x, chunk_dims.y, chunk_dims.z]}
	if with_packed:
		var packed := 0
		for ci in _uniform.size():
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
