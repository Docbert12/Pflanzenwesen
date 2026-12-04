class_name WorldInfo
extends RefCounted
## Alpha 1.2 (AP10, W16): Anzeigen zur Welt.
## player_text – Spielmodus: Weltgröße in m, Grundfläche, Höhe, Blockgröße (aus der tatsächlich erzeugten Welt).
## chunk_text  – Entwickler-/Leistungsanzeige: geladene Speicher-Chunk-Spalten, Darstellungs-Chunks, Fernsicht,
##               Simulationszonen (aktive Bereiche).


## „144 × 144 m = 20.736 m² (20,25-fache Fläche der Lichtung) · 48 m hoch · Blockgröße 0,50 m“
static func player_text(life: LifeSimulation) -> String:
	var ta := life.ctx.terrain
	var cs := ta.cell_size()
	var sm := ta.size_m()
	var area := sm.x * sm.z
	return "%s × %s m = %s m² (%s-fache Fläche der Lichtung) · %s m hoch · Blockgröße %s m" % [
		MapPreview._num(sm.x, 0), MapPreview._num(sm.z, 0), MapPreview._num(area, 0),
		MapPreview._trim(MapPreview._num(area / MapPreview.LICHTUNG_AREA_M2, 2)), MapPreview._num(sm.y, 0), MapPreview._num(cs, 2)]


## Kennzahlen für Anzeige und Tests.
static func chunk_stats(life: LifeSimulation) -> Dictionary:
	var out := life.ctx.terrain.view_stats()
	out["zones_active"] = false
	out["zone_a"] = 0
	out["zone_b"] = 0
	out["zone_c"] = 0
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
