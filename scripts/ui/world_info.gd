class_name WorldInfo
extends RefCounted
## Alpha 1.2 (AP10, W16): Anzeigen zur Welt.
## player_text – Spielmodus: Weltgröße in m, Grundfläche, Höhe, Blockgröße (aus der tatsächlich erzeugten Welt).
## chunk_text  – Entwickler-/Leistungsanzeige: geladene Speicher-Chunk-Spalten, Darstellungs-Chunks, Fernsicht,
##               Simulationszonen (aktive Bereiche).


## „144 × 144 m = 20.736 m² (20,25-fache Fläche der Lichtung) · 48 m hoch · Blockgröße 0,50 m“
static func player_text(life: LifeSimulation) -> String:
	var data := life.world.data
	var cs := data.cell_size
	var sx := data.size.x * cs
	var sz := data.size.z * cs
	var area := sx * sz
	return "%s × %s m = %s m² (%s-fache Fläche der Lichtung) · %s m hoch · Blockgröße %s m" % [
		MapPreview._num(sx, 0), MapPreview._num(sz, 0), MapPreview._num(area, 0),
		MapPreview._trim(MapPreview._num(area / MapPreview.LICHTUNG_AREA_M2, 2)), MapPreview._num(data.size.y * cs, 0), MapPreview._num(cs, 2)]


## Kennzahlen für Anzeige und Tests.
static func chunk_stats(life: LifeSimulation) -> Dictionary:
	var w := life.world
	var out := {"streamed": w.streamer != null, "render_chunks": w.chunks.size(), "render_jobs": 0, "far_tiles": 0, "far_visible": 0,
		"columns": 0, "loaded_columns": 0, "zones_active": false, "zone_a": 0, "zone_b": 0, "zone_c": 0}
	if w.streamer != null:
		var st := w.streamer.summary()
		out["columns"] = int(st["columns"])
		out["loaded_columns"] = int(st["loaded_columns"])
		var rs := w.render_summary()
		out["render_jobs"] = int(rs["in_flight"]) + int(rs["dirty"]) + int(rs["ready"])
	else:
		var cc := w.data.column_chunk_count()
		out["columns"] = cc.x * cc.y
		out["loaded_columns"] = cc.x * cc.y
	if w.far != null:
		var fs := w.far.summary()
		out["far_tiles"] = int(fs["tiles"])
		out["far_visible"] = int(fs["visible"])
	var zm := life.ctx.zones as ZonesModule
	if zm != null:
		var m := zm.metrics()
		out["zones_active"] = bool(m["aktiv"])
		out["zone_a"] = int(m["zone_a"])
		out["zone_b"] = int(m["zone_b"])
		out["zone_c"] = int(m["zone_c"])
	return out


## „Chunk-Spalten geladen 112/324 · Darstellungs-Chunks 96 (offen 2) · Fernsicht 180/324 Kacheln · Zonen A 50 · B 0 · C 0“
static func chunk_text(life: LifeSimulation) -> String:
	var s := chunk_stats(life)
	var zones := "Zonen A %d · B %d · C %d" % [s["zone_a"], s["zone_b"], s["zone_c"]] if s["zones_active"] else "Zonen aus (alle A)"
	if not s["streamed"]:
		return "Welt vollständig geladen: %d Chunk-Spalten · %d Darstellungs-Chunks · %s" % [s["columns"], s["render_chunks"], zones]
	return "Chunk-Spalten geladen %d/%d · Darstellungs-Chunks %d (offen %d) · Fernsicht %d/%d Kacheln · %s" % [
		s["loaded_columns"], s["columns"], s["render_chunks"], s["render_jobs"], s["far_visible"], s["far_tiles"], zones]
