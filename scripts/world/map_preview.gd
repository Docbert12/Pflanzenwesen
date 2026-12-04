class_name MapPreview
extends RefCounted
## Kartenvorschau und Kennzahlen einer Kartenvorlage (Alpha 1.2, AP4): für den Neues-Spiel-Dialog und
## die Messwerkzeuge. Die Vorschau ist Spielerwissen (Weltarchitektur §13), kein Wissen der Wesen.
## landschaft_v1: Spaltenwerte aus LandscapeGenerator.column auf einem groben Raster (ohne Zellen, ohne
## Palette) – dieselben Werte wie die erzeugte Welt. lichtung_v0: kleine Karte, wird ganz erzeugt.

const LICHTUNG_AREA_M2 := 1024.0   # Grundfläche der Karte „Lichtung“ (32 × 32 m) – Bezug für „n-fache Fläche“
const BIOME_COLORS := {"Wald": Color("#2e7d32"), "Wiese": Color("#9ccc65"), "Berg": Color("#9e9e9e"),
	"Seeufer": Color("#d7ccc8"), "Pilzwald": Color("#6d4c41")}
const WATER_COLOR := Color("#1e88e5")
const STREAM_COLOR := Color("#42a5f5")
const START_COLOR := Color("#e53935")
const TEMPLATE_SEED := -9223372036854775807   # render(): Startwert der Vorlage benutzen


## Kennzahlen aus der Vorlage (ohne Erzeugung): Fläche, Vielfaches der Lichtung, Zellen, Speicher-Chunks.
static func info(t: MapTemplate, chunk_cells: int = 16) -> Dictionary:
	var area := t.size_m.x * t.size_m.z
	var chunks := Vector3i(ceili(float(t.size_cells.x) / chunk_cells), ceili(float(t.size_cells.y) / chunk_cells), ceili(float(t.size_cells.z) / chunk_cells))
	return {"area_m2": area, "factor": area / LICHTUNG_AREA_M2, "size_m": t.size_m, "size_cells": t.size_cells,
		"cell_size_m": t.cell_size_m, "cells": t.size_cells.x * t.size_cells.y * t.size_cells.z,
		"chunk_columns": chunks.x * chunks.z, "chunks": chunks.x * chunks.y * chunks.z,
		"chunk_aligned": t.size_cells.x % chunk_cells == 0 and t.size_cells.z % chunk_cells == 0 and t.size_cells.y % chunk_cells == 0}


## Eine Zeile für Oberflächen: „144 × 144 m = 20.736 m² (20,25-fache Fläche der Lichtung) · 48 m hoch · Zellen 0,50 m“.
static func info_text(t: MapTemplate) -> String:
	var i := info(t)
	return "%s × %s m = %s m² (%s-fache Fläche der Lichtung) · %s m hoch · Zellen %s m · %d × %d × %d Zellen" % [
		_num(t.size_m.x, 0), _num(t.size_m.z, 0), _num(float(i["area_m2"]), 0), _trim(_num(float(i["factor"]), 2)),
		_num(t.size_m.y, 0), _num(t.cell_size_m, 2), t.size_cells.x, t.size_cells.y, t.size_cells.z]


## „20,25“ bleibt, „64,00“ → „64“, „1,50“ → „1,5“.
static func _trim(s: String) -> String:
	if s.find(",") < 0:
		return s
	while s.ends_with("0"):
		s = s.left(s.length() - 1)
	return s.trim_suffix(",")


## Deutsche Zahl mit Tausenderpunkt und Dezimalkomma.
static func _num(v: float, decimals: int) -> String:
	var s := ("%." + str(decimals) + "f") % v
	var parts := s.split(".")
	var ip: String = parts[0]
	var neg := ip.begins_with("-")
	if neg:
		ip = ip.substr(1)
	var out := ""
	while ip.length() > 3:
		out = "." + ip.substr(ip.length() - 3) + out
		ip = ip.substr(0, ip.length() - 3)
	out = ("-" if neg else "") + ip + out
	if decimals > 0:
		out += "," + parts[1]
	return out


## Vorschau: {"ok", "image" (Image, höchstens max_px × max_px), "step" (Zellen je Bildpunkt), "shares"
## (Biom → Anteil der Bildpunkte), "water_share", "start" (Zelle x/z), "start_found", "ms", "errors"}.
## base_cfg: data/config/world.json (DefinitionDB.config("world")). seed_value = TEMPLATE_SEED: Startwert der Vorlage.
static func render(t: MapTemplate, base_cfg: Dictionary, max_px: int = 96, seed_value: int = TEMPLATE_SEED) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	if not t.errors.is_empty():
		return {"ok": false, "errors": t.errors.duplicate()}
	var cfg := t.world_cfg(base_cfg)
	var errs := t.check_cfg(cfg)
	if not errs.is_empty():
		return {"ok": false, "errors": errs}
	var seed_v := t.default_seed if seed_value == TEMPLATE_SEED else seed_value
	var size := t.size_cells
	var step := maxi(1, ceili(float(maxi(size.x, size.z)) / float(max_px)))
	var w := ceili(float(size.x) / step)
	var d := ceili(float(size.z) / step)
	var img := Image.create(w, d, false, Image.FORMAT_RGB8)
	var counts := {}
	var wet := 0
	var start := Vector2i(-1, -1)
	var found := false
	if t.generator == LandscapeGenerator.ID:
		var pl := LandscapeGenerator.plan(cfg, null, seed_v)
		var names: Array = []
		for b in pl["biomes"]:
			names.append(str(b["name"]))
		var wl: int = pl["wl"]
		for pz in d:
			for px in w:
				var col := LandscapeGenerator.column(pl, mini(px * step + step / 2, size.x - 1), mini(pz * step + step / 2, size.z - 1))
				var bi: int = col["biome"]
				var bn: String = names[bi] if bi >= 0 and bi < names.size() else ""
				var c: Color = BIOME_COLORS.get(bn, Color.MAGENTA)
				c = _shade(c, int(col["h"]) - wl, size.y)
				if int(col["water"]) > 0:
					wet += 1
					c = STREAM_COLOR if bool(col["stream"]) else WATER_COLOR.darkened(clampf(float(col["water"]) * t.cell_size_m / 8.0, 0.0, 0.45))
				else:
					counts[bn] = int(counts.get(bn, 0)) + 1
				img.set_pixel(px, pz, c)
		var st: Dictionary = pl["start"]
		start = Vector2i(int(st["x"]), int(st["z"]))
		found = bool(st.get("found", false))
	else:
		var pal := _palette()
		var g := WorldGenerator.generate(cfg, pal, seed_v)
		var h: PackedInt32Array = g["heights"]
		var water: PackedFloat64Array = g["water"]
		var wl := int(cfg.get("water_level_cells", 0))
		for pz in d:
			for px in w:
				var k := mini(px * step, size.x - 1) + size.x * mini(pz * step, size.z - 1)
				var c := _shade(BIOME_COLORS["Wiese"], h[k] - wl, size.y)
				if water[k] > 0.0:
					wet += 1
					c = WATER_COLOR
				else:
					counts["Wiese"] = int(counts.get("Wiese", 0)) + 1
				img.set_pixel(px, pz, c)
		var tc: Vector3i = g["tree_cell"]
		start = Vector2i(tc.x, tc.z)
		found = true
	if start.x >= 0:
		var sx := start.x / step
		var sz := start.y / step
		var r := maxi(1, w / 48)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				img.set_pixel(clampi(sx + dx, 0, w - 1), clampi(sz + dz, 0, d - 1), START_COLOR)
	var total := float(w * d)
	var shares := {}
	for n in counts:
		shares[n] = float(counts[n]) / total
	return {"ok": true, "image": img, "step": step, "shares": shares, "water_share": float(wet) / total,
		"start": start, "start_found": found, "seed": seed_v, "ms": (Time.get_ticks_usec() - t0) / 1000.0, "errors": []}


## Biome der Vorschau als Text: „Wiese 34 % · Wald 28 % · … · Wasser 9 %“ (absteigend).
static func shares_text(r: Dictionary) -> String:
	if not r.get("ok", false):
		return ""
	var sh: Dictionary = r["shares"]
	var names: Array = sh.keys()
	names.sort_custom(func(a, b): return float(sh[a]) > float(sh[b]) if float(sh[a]) != float(sh[b]) else str(a) < str(b))
	var parts: Array = []
	for n in names:
		parts.append("%s %d %%" % [n, roundi(float(sh[n]) * 100.0)])
	parts.append("Wasser %d %%" % roundi(float(r["water_share"]) * 100.0))
	return " · ".join(parts)


## Höher = heller, tiefer = dunkler (Relief in der Vorschau).
static func _shade(c: Color, above_water_cells: int, height_cells: int) -> Color:
	var f := clampf(float(above_water_cells) / maxf(1.0, height_cells * 0.4), -1.0, 1.0)
	return c.lightened(f * 0.35) if f > 0.0 else c.darkened(-f * 0.35)


## Grundwerte der Welt (data/config/world.json), wie DefinitionDB.config("world").
static func base_world_cfg() -> Dictionary:
	var r := JsonUtil.load_json("res://data/config/world.json")
	return r["data"] if r["ok"] and typeof(r["data"]) == TYPE_DICTIONARY else {}


static var _pal: VoxelPalette = null


## Palette für lichtung_v0 (einmal geladen; nur für die Vorschau).
static func _palette() -> VoxelPalette:
	if _pal == null:
		var mats := MaterialRegistry.new()
		mats.load_directory(Simulation.DEFAULT_MATERIALS_DIR)
		var db := DefinitionDB.new()
		db.load_all()
		_pal = VoxelPalette.new()
		_pal.load_config(db.config("voxel_palette"), mats)
	return _pal
