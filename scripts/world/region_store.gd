class_name RegionStore
extends RefCounted
## Speicherabschnitt einer Region (Alpha 1.1, Speicherformat 6): Kartenvorlage, Startwert, Generator-
## version und NUR die Änderungen gegenüber dem Generator, je Chunk („Chunk-Deltas“), dazu Wasser und
## die Weltobjekte. Das Grundgelände wird beim Laden aus Startwert + Vorlage neu erzeugt und über
## base_hash kontrolliert. Grundlage für die gestreamte Welt (Alpha 1.2): dort werden nur geänderte
## Chunks je Region abgelegt.

const SECTION_VERSION := 1
const MAIN := "main"
const ENCODING := "i32-paare(lokaler Index, Typ)+deflate+base64"
## AP5: Prüfsummen einer gestreamten Welt – base_hash über das Säulenprofil (Grundgelände), current_hash über
## die abweichenden Speicher-Chunks. Fehlt das Feld, gelten beide über alle Zellen (Lichtung, Alpha 1.1).
const HASH_STREAMED := "profil+chunks"


static func chunk_key(k: Vector3i) -> String:
	return "%d,%d,%d" % [k.x, k.y, k.z]


static func parse_key(s: String) -> Vector3i:
	var p := s.split(",")
	return Vector3i(int(p[0]), int(p[1]), int(p[2])) if p.size() == 3 else Vector3i(-1, -1, -1)


static func encode_pairs(pairs: PackedInt32Array) -> Dictionary:
	var raw := pairs.to_byte_array()
	return {"n": pairs.size() / 2, "bytes": raw.size(), "data": Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE))}


static func decode_pairs(d: Dictionary) -> PackedInt32Array:
	var comp := Marshalls.base64_to_raw(str(d.get("data", "")))
	var size := int(d.get("bytes", 0))
	if size <= 0 or comp.is_empty():
		return PackedInt32Array()
	return comp.decompress(size, FileAccess.COMPRESSION_DEFLATE).to_int32_array()


## Chunk-Deltas aus zwei gleich großen Zellfeldern. {"chunks": {key: {n, bytes, data}}, "changed": int}
static func deltas(base: PackedByteArray, cells: PackedByteArray, size: Vector3i, cd: Vector3i) -> Dictionary:
	var per := {}
	var changed := 0
	var sx := size.x
	var sxy := size.x * size.y
	for i in cells.size():
		if cells[i] == base[i]:
			continue
		changed += 1
		var z := i / sxy
		var y := (i - z * sxy) / sx
		var x := i - z * sxy - y * sx
		var k := Vector3i(x / cd.x, y / cd.y, z / cd.z)
		var li := (x - k.x * cd.x) + cd.x * ((y - k.y * cd.y) + cd.y * (z - k.z * cd.z))
		if not per.has(k):
			per[k] = PackedInt32Array()
		var arr: PackedInt32Array = per[k]
		arr.append(li)
		arr.append(cells[i])
		per[k] = arr
	var chunks := {}
	for k in per:
		chunks[chunk_key(k)] = encode_pairs(per[k])
	return {"chunks": chunks, "changed": changed}


## Wendet Chunk-Deltas auf ein Zellfeld an. {"ok", "message", "cells", "changed", "chunks": Array[Vector3i]}
static func apply_deltas(cells: PackedByteArray, chunks: Dictionary, size: Vector3i, cd: Vector3i) -> Dictionary:
	var changed := 0
	var touched: Array = []
	for key in chunks:
		var k := parse_key(str(key))
		if k.x < 0 or k.y < 0 or k.z < 0 or k.x * cd.x >= size.x or k.y * cd.y >= size.y or k.z * cd.z >= size.z:
			return {"ok": false, "message": "Chunk %s liegt außerhalb der Welt." % str(key)}
		var pairs := decode_pairs(chunks[key])
		if pairs.size() != int(chunks[key].get("n", -1)) * 2:
			return {"ok": false, "message": "Chunk %s: Änderungsdaten beschädigt." % str(key)}
		touched.append(k)
		for j in range(0, pairs.size(), 2):
			var li := pairs[j]
			var lz := li / (cd.x * cd.y)
			var ly := (li - lz * cd.x * cd.y) / cd.x
			var lx := li - lz * cd.x * cd.y - ly * cd.x
			var x := k.x * cd.x + lx
			var y := k.y * cd.y + ly
			var z := k.z * cd.z + lz
			if li < 0 or lz >= cd.z or x >= size.x or y >= size.y or z >= size.z or pairs[j + 1] < 0 or pairs[j + 1] > 255:
				return {"ok": false, "message": "Terrainänderung außerhalb der Welt."}
			cells[x + size.x * (y + size.y * z)] = pairs[j + 1]
			changed += 1
	return {"ok": true, "message": "", "cells": cells, "changed": changed, "chunks": touched}


## Format 5 → 6: Liste [[globaler Index, Typ], …] in Chunk-Deltas umrechnen (ohne Welt).
static func deltas_from_global(diff: Array, size: Vector3i, cd: Vector3i) -> Dictionary:
	var per := {}
	var sxy := size.x * size.y
	for e in diff:
		var i := int(e[0])
		if i < 0 or i >= sxy * size.z:
			return {"ok": false, "message": "Terrainänderung außerhalb der Welt."}
		var z := i / sxy
		var y := (i - z * sxy) / size.x
		var x := i - z * sxy - y * size.x
		var k := Vector3i(x / cd.x, y / cd.y, z / cd.z)
		if not per.has(k):
			per[k] = PackedInt32Array()
		var arr: PackedInt32Array = per[k]
		arr.append((x - k.x * cd.x) + cd.x * ((y - k.y * cd.y) + cd.y * (z - k.z * cd.z)))
		arr.append(int(e[1]))
		per[k] = arr
	var chunks := {}
	for k in per:
		chunks[chunk_key(k)] = encode_pairs(per[k])
	return {"ok": true, "chunks": chunks, "changed": diff.size()}


## AP5: Chunk-Deltas einer gestreamten Welt OHNE dichte Kopie und ohne Laden: nur die geänderten
## Speicher-Chunks (geladen oder zurückgelegt) werden mit der Generatorausgabe ihrer Spalte verglichen.
## Ergebnis im selben Aufbau wie deltas() (Schlüssel = Darstellungs-Chunk cd, lokaler Index darin), dazu
## "hash" = Prüfsumme der tatsächlich abweichenden Speicher-Chunks (aufsteigend) und "store_chunks".
static func deltas_streamed(data: VoxelData, plan: Dictionary, cd: Vector3i) -> Dictionary:
	var per := {}
	var changed := 0
	var gen := {}
	var sd := data.chunk_dims
	var sdxy := sd.x * sd.y
	var vol := data.chunk_volume
	var hctx := HashingContext.new()
	hctx.start(HashingContext.HASH_SHA256)
	var n_store := 0
	for ci in data.changed_chunk_indices():
		var cur := data.chunk_bytes(ci)
		if cur.size() != vol:
			continue
		var cc := data.chunk_coord_of(ci)
		var gk := Vector2i(cc.x, cc.z)
		if not gen.has(gk):
			gen[gk] = LandscapeGenerator.column_cells(plan, sd, data.chunk_count.y, cc.x, cc.z)
		var g = gen[gk][cc.y]
		var base := PackedByteArray()
		if typeof(g) == TYPE_INT:
			base.resize(vol)
			base.fill(int(g))
		else:
			base = g
		if cur == base:
			continue
		n_store += 1
		hctx.update(PackedInt32Array([ci]).to_byte_array())
		hctx.update(cur)
		var ox := cc.x * sd.x
		var oy := cc.y * sd.y
		var oz := cc.z * sd.z
		for i in vol:
			if cur[i] == base[i]:
				continue
			var lz := i / sdxy
			var ly := (i - lz * sdxy) / sd.x
			var x := ox + i - lz * sdxy - ly * sd.x
			var y := oy + ly
			var z := oz + lz
			if x >= data.size.x or y >= data.size.y or z >= data.size.z:
				continue
			changed += 1
			var k := Vector3i(x / cd.x, y / cd.y, z / cd.z)
			if not per.has(k):
				per[k] = PackedInt32Array()
			var arr: PackedInt32Array = per[k]
			arr.append((x - k.x * cd.x) + cd.x * ((y - k.y * cd.y) + cd.y * (z - k.z * cd.z)))
			arr.append(cur[i])
			per[k] = arr
	var keys := per.keys()
	keys.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.z < b.z or (a.z == b.z and (a.y < b.y or (a.y == b.y and a.x < b.x))))
	var chunks := {}
	for k in keys:
		chunks[chunk_key(k)] = encode_pairs(per[k])
	return {"chunks": chunks, "changed": changed, "hash": hctx.finish().hex_encode(), "store_chunks": n_store}


## Prüfsumme über die genannten Speicher-Chunks (aufsteigend), wie deltas_streamed()["hash"].
static func store_chunks_hash(data: VoxelData, cis: Array) -> String:
	var hctx := HashingContext.new()
	hctx.start(HashingContext.HASH_SHA256)
	var s := cis.duplicate()
	s.sort()
	for ci in s:
		hctx.update(PackedInt32Array([int(ci)]).to_byte_array())
		hctx.update(data.chunk_bytes(int(ci)))
	return hctx.finish().hex_encode()


## AP5: Chunk-Deltas in eine gestreamte Welt schreiben. Erst alles prüfen (bei Fehlern bleibt die Welt
## unverändert), dann die betroffenen Spalten laden und die Zellen setzen. Die Spalten bleiben geladen,
## ihre Chunks gelten als geändert (beim Entladen werden sie zurückgelegt).
## {"ok", "message", "changed", "store_chunks": Array[int], "cells": Array[Vector3i]}
static func apply_deltas_streamed(w: VoxelWorld, chunks: Dictionary, cd: Vector3i) -> Dictionary:
	var d := w.data
	var size := d.size
	var todo := PackedInt32Array()   # x, y, z, Typ
	for key in chunks:
		var k := parse_key(str(key))
		if k.x < 0 or k.y < 0 or k.z < 0 or k.x * cd.x >= size.x or k.y * cd.y >= size.y or k.z * cd.z >= size.z:
			return {"ok": false, "message": "Chunk %s liegt außerhalb der Welt." % str(key)}
		var pairs := decode_pairs(chunks[key])
		if pairs.size() != int(chunks[key].get("n", -1)) * 2:
			return {"ok": false, "message": "Chunk %s: Änderungsdaten beschädigt." % str(key)}
		for j in range(0, pairs.size(), 2):
			var li := pairs[j]
			var lz := li / (cd.x * cd.y)
			var ly := (li - lz * cd.x * cd.y) / cd.x
			var lx := li - lz * cd.x * cd.y - ly * cd.x
			var x := k.x * cd.x + lx
			var y := k.y * cd.y + ly
			var z := k.z * cd.z + lz
			if li < 0 or lz >= cd.z or x >= size.x or y >= size.y or z >= size.z or pairs[j + 1] < 0 or pairs[j + 1] > 255:
				return {"ok": false, "message": "Terrainänderung außerhalb der Welt."}
			todo.append_array(PackedInt32Array([x, y, z, pairs[j + 1]]))
	var touched := {}
	var cells: Array = []
	for j in range(0, todo.size(), 4):
		var c := Vector3i(todo[j], todo[j + 1], todo[j + 2])
		w.streamer.ensure_loaded_cell(c)
		d.set_cell(c.x, c.y, c.z, todo[j + 3])
		touched[d.chunk_index(Vector3i(c.x >> d.chunk_shift.x, c.y >> d.chunk_shift.y, c.z >> d.chunk_shift.z))] = true
		cells.append(c)
	return {"ok": true, "message": "", "changed": todo.size() / 4, "store_chunks": touched.keys(), "cells": cells}


static func save(life) -> Dictionary:
	var w: VoxelWorld = life.world
	var size_a := [w.data.size.x, w.data.size.y, w.data.size.z]
	var dl: Dictionary
	var cur_hash: String
	if w.streamer != null:
		# AP5: nur geänderte Chunks gegen die Generatorausgabe; zurückgelegte werden nicht geladen
		dl = deltas_streamed(w.data, w.streamer.plan, w.chunk_dims)
		cur_hash = str(dl["hash"])
	else:
		dl = deltas(life.base_cells, w.data.to_dense(), w.data.size, w.chunk_dims)
		cur_hash = w.data.hash_sha256()
	var out := {"v": SECTION_VERSION, "map_id": life.map.id, "map_sha256": life.map.sha256, "seed": w.world_seed,
		"generator": life.map.generator, "generator_version": life.map.generator_version,
		"cell_size_m": w.data.cell_size, "size": size_a,
		"chunk_size": [w.chunk_dims.x, w.chunk_dims.y, w.chunk_dims.z],
		"base_hash": life.base_hash, "current_hash": cur_hash,
		"delta_encoding": ENCODING, "changed_cells": int(dl["changed"]), "chunks": dl["chunks"],
		"water_b64": Marshalls.raw_to_base64(w.water.amount.to_byte_array()), "water_total_m3": w.water.total(),
		"fragments_not_saved": w.fragments.size(),
		"world_objects": {"entity_ids": life.world_object_ids.duplicate(),
			"tree": {"seed": life.tree_info.get("seed", 0), "height_m": life.tree_info.get("height_m", 0.0),
				"position": [life.tree_node.position.x, life.tree_node.position.y, life.tree_node.position.z],
				"root_bed_radius_m": life.tree_info.get("root_bed_radius_m", 0.0), "footprint_cols": life.footprint.size(),
				"state": "statisches Weltobjekt (kein Wachstum, kein Nachwuchs, kein Recycling in diesem Schritt)"}}}
	if w.streamer != null:
		out["hash_mode"] = HASH_STREAMED
		out["changed_store_chunks"] = int(dl["store_chunks"])
	return out


## Baut die Welt aus Vorlage + Startwert und wendet die Änderungen an. {"ok", "code", "message"}
static func load_into(life, r: Dictionary) -> Dictionary:
	if int(r.get("v", 0)) != SECTION_VERSION:
		return {"ok": false, "code": "newer_format" if int(r.get("v", 0)) > SECTION_VERSION else "invalid", "message": "Regionsabschnitt hat Version %d, erwartet %d." % [int(r.get("v", 0)), SECTION_VERSION]}
	var map_id := str(r.get("map_id", MapTemplate.DEFAULT_ID))
	var gen := str(r.get("generator", "lichtung_v0"))
	var gv := int(r.get("generator_version", 1))
	# Alpha 1.4: eine Region aus einer älteren, noch vorhandenen Version desselben Generators wird mit IHRER
	# Version erzeugt (landschaft_v1 Version 1 = ohne Geologie) – so bleibt ihr Grundgelände genau das gespeicherte.
	var tpl := MapTemplate.load_id(map_id)
	if tpl.errors.is_empty() and gen == tpl.generator and gv != tpl.generator_version and gv in MapTemplate.GENERATOR_VERSIONS.get(gen, []):
		tpl.use_generator_version(gv)
	if not life.build_world(int(r["seed"]), map_id, tpl if tpl.errors.is_empty() else null):
		return {"ok": false, "code": "world_mismatch", "message": "Kartenvorlage nicht ladbar: " + "; ".join(life.errors)}
	var w: VoxelWorld = life.world
	# Alpha 1.2: Generator und Version der Region müssen zur Vorlage passen (alte Regionen nie unbemerkt neu)
	if gen != life.map.generator or gv != life.map.generator_version:
		return {"ok": false, "code": "world_mismatch", "message": "Die Region wurde mit Generator %s Version %d erzeugt, die Vorlage benutzt %s Version %d. Sie wird nicht mit einem anderen Generator neu erzeugt." % [gen, gv, life.map.generator, life.map.generator_version]}
	var sz: Array = r.get("size", [])
	if sz.size() != 3 or Vector3i(int(sz[0]), int(sz[1]), int(sz[2])) != w.data.size:
		return {"ok": false, "code": "world_mismatch", "message": "Kartengröße weicht ab (gespeichert %s, Vorlage %s)." % [str(sz), str(w.data.size)]}
	if life.base_hash != str(r["base_hash"]):
		return {"ok": false, "code": "world_mismatch", "message": "Das aus dem Startwert erzeugte Grundgelände weicht vom gespeicherten ab (Weltgenerator geändert)."}
	var saved_ids: Array = r.get("world_objects", {}).get("entity_ids", [])
	var cur_ids: Array = life.world_object_ids
	if saved_ids.size() != cur_ids.size():
		return {"ok": false, "code": "world_mismatch", "message": "Anzahl der Weltobjekte weicht ab (%d gespeichert, %d erzeugt)." % [saved_ids.size(), cur_ids.size()]}
	for i in saved_ids.size():
		if int(saved_ids[i]) != int(cur_ids[i]):
			return {"ok": false, "code": "world_mismatch", "message": "IDs der Weltobjekte weichen ab."}
	var cs: Array = r.get("chunk_size", [])
	var cd := Vector3i(int(cs[0]), int(cs[1]), int(cs[2])) if cs.size() == 3 else w.chunk_dims
	var chunks: Dictionary = r.get("chunks", {})
	var streamed_save := str(r.get("hash_mode", "")) == HASH_STREAMED
	if streamed_save != (w.streamer != null):
		return {"ok": false, "code": "world_mismatch", "message": "Die Prüfsummen der Region passen nicht zur Art der Welt (gestreamt: %s)." % str(w.streamer != null)}
	if streamed_save:
		var sr := apply_deltas_streamed(w, chunks, cd)
		if not sr["ok"]:
			return {"ok": false, "code": "invalid", "message": sr["message"]}
		for c in sr["cells"]:
			w._mark_dirty_around(c)
			# AP6: nur die betroffenen Spalten bzw. Cluster der Navigation neu (statt der ganzen Karte)
			life.ctx.nav.on_terrain_changed(c)
		if not chunks.is_empty():
			w.flush_rebuilds()
		if store_chunks_hash(w.data, sr["store_chunks"]) != str(r.get("current_hash", "")):
			return {"ok": false, "code": "invalid", "message": "Gelände nach Anwendung der Änderungen inkonsistent."}
	elif not chunks.is_empty():
		var ar := apply_deltas(w.data.to_dense(), chunks, w.data.size, cd)
		if not ar["ok"]:
			return {"ok": false, "code": "invalid", "message": ar["message"]}
		w.data.from_dense(ar["cells"])
		w.mark_all_dirty()
		w.flush_rebuilds()
		life.ctx.nav.setup(w, life.ctx.cfg, life.footprint)
		life.ctx.nav.decks.rebuild_chunks(chunks.keys().map(func(k): return parse_key(str(k))), cd)   # Alpha 1.15: Gänge im Spielstand
	if not streamed_save and w.data.hash_sha256() != str(r.get("current_hash", w.data.hash_sha256())):
		return {"ok": false, "code": "invalid", "message": "Gelände nach Anwendung der Änderungen inkonsistent."}
	var water := Marshalls.base64_to_raw(str(r["water_b64"])).to_float64_array()
	if water.size() != w.water.amount.size():
		return {"ok": false, "code": "invalid", "message": "Wasserdaten haben falsche Größe."}
	w.restore_water(water)
	return {"ok": true, "code": "ok", "message": ""}
