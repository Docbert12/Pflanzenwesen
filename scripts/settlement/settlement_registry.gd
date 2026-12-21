class_name SettlementRegistry
extends RefCounted
## Alpha 1.12 (Prompt 9 §4, §17): räumliche Zusammenfassung für den SPIELER – Orte wiederholter Nutzung (Lager, Bauwerke,
## Feuerstellen, Felder) werden im Umkreis cluster_m zu Bereichen gebündelt, mit den Wesen, die dort gebaut, gelagert,
## gesät oder Projekte begonnen haben. Den Wesen gibt das KEIN zusätzliches Wissen und keine Gruppenzugehörigkeit.

static func areas(ctx: LifeContext, cluster_m: float = 12.0) -> Array:
	var pts: Array = []
	for sid in SaveManager.sorted_keys(ctx.storages):
		var s: StoragePlace = ctx.storages[sid]
		pts.append({"pos": s.position, "kind": "Lager", "id": s.id, "by": s.created_by})
	for tid in SaveManager.sorted_keys(ctx.structures):
		var st: Structure = ctx.structures[tid]
		pts.append({"pos": st.position, "kind": "Bauwerk (%s, %s)" % [st.label, st.status], "id": st.id, "by": st.initiator})
	if ctx.fire != null:
		for fid in ctx.fire.burning:
			var mp: MaterialPiece = ctx.material_pieces.get(fid, null)
			if mp != null and mp.carrier_id == 0:
				pts.append({"pos": mp.position, "kind": "Feuer", "id": fid, "by": 0})
	if ctx.farm != null and ctx.farm.eco() != null:
		var e: EcologySystem = ctx.farm.eco()
		for cell in SaveManager.sorted_keys(ctx.farm.fields):
			var fd: Dictionary = ctx.farm.fields[cell]
			var by: Array = fd.get("sown_by", [])
			pts.append({"pos": Vector3((float(int(cell) % e.gw) + 0.5) * e.grid_m, 0, (float(int(cell) / e.gw) + 0.5) * e.grid_m), "kind": "Feld", "id": int(cell), "by": int(by[0]) if not by.is_empty() else 0})
	var out: Array = []
	for p in pts:
		var placed := false
		for a in out:
			if ctx.distance_xz(p["pos"], a["center"]) <= cluster_m:
				(a["items"] as Array).append(p)
				if int(p["by"]) != 0 and not int(p["by"]) in a["beings"]:
					(a["beings"] as Array).append(int(p["by"]))
				placed = true
				break
		if not placed:
			out.append({"center": p["pos"], "items": [p], "beings": [int(p["by"])] if int(p["by"]) != 0 else []})
	return out
