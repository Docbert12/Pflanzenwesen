class_name ProjectBehavior
extends RefCounted
## Alpha 1.12 (Prompt 9 §9–10, Plan S10–S12): Projekte im Entscheider der Wesen – Optionen, kein Verteiler.
##   propose_project – satt, nahe dem Lebensbaum gibt es noch keinen Lagerplatz, das Wesen kennt genug Steine in der Nähe
##                     → einen markierten Lagerplatz vorschlagen (Abklingzeit)
##   join_project    – ein bekanntes, laufendes Projekt mit freier Aufgabe; abhängig von Bedarf, Vertrauen zum Initiator,
##                     Entfernung und laufenden Verpflichtungen
##   project_work    – die eigene angenommene Aufgabe fortsetzen (Teil suchen und reservieren, holen, tragen, setzen;
##                     Schnur holen und binden; fehlt Material, wird es gemeldet)

static func pc(ctx: LifeContext) -> Dictionary:
	return BuildingSystem.scfg(ctx).get("project", {})


static func options(cr: Creature, ctx: LifeContext, free: float, hungry: bool, critical: bool) -> Array:
	var out: Array = []
	var ps: ProjectSystem = ctx.projects
	if ps == null or critical:
		return out
	var tk := ps.task_of(cr)
	if not tk.is_empty():
		var pw := {"projekt": float(pc(ctx).get("join_weight", 0.45)) * 1.1 * free}
		out.append({"id": "project_work", "goal": "work", "u": float(pw["projekt"]), "parts": pw})
		return out
	if hungry:
		return out
	for pid in SaveManager.sorted_keys(ps.projects):
		var p: Dictionary = ps.projects[pid]
		if str(p["status"]) != "aktiv" or not ps.knows(cr, p) or cr.id in p["declined"]:
			continue
		var free_tasks := 0
		for t in ps.open_tasks(p):
			if not (p["tasks"] as Dictionary).has(str(t["key"])):
				free_tasks += 1
		if free_tasks == 0:
			continue
		var d := ctx.distance_xz(cr.position, ps._ppos(p))
		if d > 40.0:
			continue
		var trust := cr.relations.trust(int(p["initiator"])) if int(p["initiator"]) != cr.id else 1.0
		if trust < float(pc(ctx).get("min_trust", -0.2)):
			continue
		var pj := {"mithelfen": float(pc(ctx).get("join_weight", 0.45)) * free * (0.5 + 0.5 * trust + 0.3 * cr.personality.v("hilfsbereitschaft")), "weg": -minf(0.2, 0.005 * d)}
		out.append({"id": "join_project", "goal": "social", "u": float(pj["mithelfen"]) + float(pj["weg"]), "parts": pj, "project": int(pid)})
		break
	var prop := _proposal(cr, ctx)
	if not prop.is_empty():
		var pp := {"vorschlagen": float(pc(ctx).get("propose_weight", 0.25)) * free}
		out.append({"id": "propose_project", "goal": "work", "u": float(pp["vorschlagen"]), "parts": pp, "blueprint": prop["blueprint"], "pos": prop["pos"]})
	return out


## Eigener Anlass für einen Vorschlag: kein Lagerplatz in 15 m um den Lebensbaum, mindestens 4 passende Steine in Sicht.
static func _proposal(cr: Creature, ctx: LifeContext) -> Dictionary:
	if ctx.now() - float(cr.tech.get("last_proposal_t", -1.0e9)) < 1800.0:
		return {}
	var home := ctx.tree_center()
	if ctx.distance_xz(cr.position, home) > 20.0:
		return {}
	for sid in ctx.storages:
		if ctx.distance_xz((ctx.storages[sid] as StoragePlace).position, home) <= 15.0:
			return {}
	for pid in ctx.projects.projects:
		if str(ctx.projects.projects[pid]["goal"]) == "lagerplatz" and str(ctx.projects.projects[pid]["status"]) in ["aktiv", "pausiert"]:
			return {}
	var rc: Dictionary = BuildingSystem.scfg(ctx).get("roles", {}).get("marker", {})
	var n := 0
	for mid in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[mid]
		if mp.material_id == "stone" and mp.carrier_id == 0 and mp.structure_id == 0 and mp.assembly_id == 0 and mp.mass_kg >= float(rc.get("min_kg", 0.12)) \
				and mp.mass_kg <= float(rc.get("max_kg", 2.5)) and ctx.distance_xz(mp.position, cr.position) <= 12.0:
			n += 1
			if n >= 4:
				break
	if n < 4:
		return {}
	for k in 12:
		var a := float(k) * TAU / 12.0
		var p := home + Vector3(cos(a), 0, sin(a)) * 6.0
		var ok := true
		for c in [Vector3.ZERO, Vector3(2, 0, 0), Vector3(2, 0, 2), Vector3(0, 0, 2)]:
			var col := ctx.nav.world_to_col(p + c)
			if not ctx.nav.in_bounds(col) or not ctx.nav.is_walkable(col) or ctx.terrain.water_depth_m(col.x, col.y) > 0.0:
				ok = false
		if ok:
			return {"blueprint": "lagerplatz", "pos": p}
	return {}


static func execute(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	var ps: ProjectSystem = ctx.projects
	match str(o["id"]):
		"propose_project":
			var pos: Vector3 = o["pos"]
			if ctx.distance_xz(cr.position, pos) > 1.5:
				var r0 := ctx.executor.request(cr.id, "move_to", 0, pos, {"arrive_radius_m": 1.0})
				return {"ok": (r0["result"] as ActionResult).ok, "state": "geht_zum_bauplatz", "reason": "will hier einen Lagerplatz vorschlagen"}
			var r := ctx.executor.request(cr.id, "propose_project", 0, pos, {"blueprint": str(o["blueprint"])})
			if (r["result"] as ActionResult).ok:
				cr.tech["last_proposal_t"] = snappedf(ctx.now(), 0.1)
			return {"ok": (r["result"] as ActionResult).ok, "state": "schlägt_vor", "reason": "schlägt einen Lagerplatz vor (kein Lager nahe dem Baum)"}
		"join_project":
			var r2 := ctx.executor.request(cr.id, "accept_project_task", 0, null, {"project": int(o["project"])})
			return {"ok": (r2["result"] as ActionResult).ok, "state": "hilft_mit", "reason": "übernimmt eine Aufgabe im Projekt #%d" % int(o["project"])}
		"project_work":
			return work(cr, ctx)
	return {"ok": false, "state": "", "reason": "unbekannt"}


## Die eigene Aufgabe einen Schritt weiterbringen (zustandsbasiert: was schon erledigt ist, wird erkannt).
static func work(cr: Creature, ctx: LifeContext) -> Dictionary:
	var ps: ProjectSystem = ctx.projects
	var tk := ps.task_of(cr)
	if tk.is_empty():
		return {"ok": false, "state": "", "reason": "keine Aufgabe"}
	var p: Dictionary = ps.projects[int(tk["project"])]
	var t: Dictionary = tk["task"]
	var s := ps.structure_of(p)
	if s == null:
		ps.release(cr.id, "Baustelle fehlt")
		return {"ok": false, "state": "", "reason": "Baustelle fehlt"}
	match str(t["kind"]):
		"setzen":
			var i := int(t["slot"])
			if int(s.slots[i].get("part_id", 0)) != 0:
				ps.done(cr)
				return {"ok": true, "state": "aufgabe_erledigt", "reason": "Platz %d ist besetzt – Aufgabe erledigt" % (i + 1)}
			var held := cr.held_object_id
			if held != 0 and StructureSystem.check_part(ctx, s, held, i).ok:
				var w := StructureSystem.slot_world(s, i)
				if ctx.distance_xz(cr.position, w) > TechActionUtil.reach_m(ctx):
					var r1 := ctx.executor.request(cr.id, "move_to", 0, w, {"arrive_radius_m": TechActionUtil.reach_m(ctx) * 0.8})
					ps.progress(cr, "trägt Teil")
					return {"ok": (r1["result"] as ActionResult).ok, "state": "trägt_bauteil", "reason": "trägt #%d zur Baustelle" % held}
				var r2 := ctx.executor.request(cr.id, "place_building_part", s.id, null, {"slot": i})
				if (r2["result"] as ActionResult).ok:
					ps.progress(cr, "setzt Teil")
				return {"ok": (r2["result"] as ActionResult).ok, "state": "verbaut", "reason": "setzt #%d als %s (Platz %d)" % [held, str(t["role"]), i + 1]}
			return _fetch(cr, ctx, p, t, func(mp: MaterialPiece) -> bool: return StructureSystem.check_part(ctx, s, mp.id, i).ok and mp.structure_id == 0, str(t["role"]))
		"binden", "reparieren":
			var k := int(t["joint"])
			if str(t["kind"]) == "binden" and BuildingSystem.joint_done(s, k):
				ps.done(cr)
				return {"ok": true, "state": "aufgabe_erledigt", "reason": "Verbindung %d ist gebunden" % (k + 1)}
			var min_n := float(BuildingSystem.scfg(ctx).get("joint", {}).get("min_n", 80.0))
			var cp: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
			if cp != null and str(cp.lithic.get("kind", "")) in ["cord", "yarn"] and float(cp.lithic.get("break_n", 0.0)) * (1.0 - cp.wear) >= min_n:
				var jw := BuildingSystem.joint_world(ctx, s, k)
				if ctx.distance_xz(cr.position, jw) > 1.4:
					var r3 := ctx.executor.request(cr.id, "move_to", 0, jw, {"arrive_radius_m": 1.0})
					ps.progress(cr, "trägt Schnur")
					return {"ok": (r3["result"] as ActionResult).ok, "state": "trägt_schnur", "reason": "bringt Schnur zur Verbindung %d" % (k + 1)}
				var typ := "connect_building_parts" if str(t["kind"]) == "binden" else "repair_connection"
				var r4 := ctx.executor.request(cr.id, typ, s.id, null, {"joint": k})
				var ok4 := (r4["result"] as ActionResult).ok
				return {"ok": ok4, "state": "bindet", "reason": "bindet Verbindung %d" % (k + 1) if ok4 else (r4["result"] as ActionResult).message}
			var fits := func(mp: MaterialPiece) -> bool: return str(mp.lithic.get("kind", "")) in ["cord", "yarn"] and mp.structure_id == 0 and float(mp.lithic.get("break_n", 0.0)) * (1.0 - mp.wear) >= min_n
			if not _any_near(cr, ctx, t, fits):
				var mk := make_cord(cr, ctx, min_n)
				if not mk.is_empty():
					if mk["ok"]:
						ps.progress(cr, "macht Schnur")
					return mk
			return _fetch(cr, ctx, p, t, fits, "schnur")
	return {"ok": false, "state": "", "reason": "unbekannte Aufgabe"}


## Liegt etwas Passendes in 20 m (gleiche Regel wie _fetch)?
static func _any_near(cr: Creature, ctx: LifeContext, t: Dictionary, fits: Callable) -> bool:
	for mid in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[mid]
		if (mp.carrier_id == 0 or mp.id == cr.held_object_id) and mp.assembly_id == 0 and mp.structure_id == 0 and ctx.distance_xz(cr.position, mp.position) <= 20.0 \
				and ctx.projects.reserved_by_task(mp.id, cr.id) == 0 and not mp.id in t.get("avoid", []) and fits.call(mp) and (ctx.claims == null or ctx.claims.known_foreign(cr, mp.id).is_empty()):
			return true
	return false


## Fehlt die Schnur, dreht das Wesen sie selbst: aus einem Faserbündel, das es hält oder kennt, sonst holt es Fasern von einer Pflanze in der Nähe.
## So dick, dass sie auch schlecht gedreht min_n hält. {} = auch das geht gerade nicht (dann wird der Bedarf gemeldet).
static func make_cord(cr: Creature, ctx: LifeContext, min_n: float) -> Dictionary:
	if cr.tech.is_empty() or float(cr.caps.get("grasp", 0.0)) <= 0.0:
		return {}
	var fc := ctx.tc("fiber")
	var best: MaterialPiece = null
	var bk := INF
	for id in (cr.tech["objects"] as Dictionary).keys() + [cr.held_object_id]:
		var mp: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if mp == null or mp.material_id != "plant_fiber" or mp.shape != "bundle" or str(mp.lithic.get("kind", "fiber")) != "fiber" or mp.mass_kg < float(fc.get("min_kg", 0.005)) * 0.99 or mp.structure_id != 0 or not (mp.id == cr.held_object_id or mp.is_free()):
			continue
		if ctx.projects.reserved_by_task(mp.id, cr.id) != 0 or ctx.claims != null and not ctx.claims.known_foreign(cr, mp.id).is_empty():
			continue
		var k := ctx.distance_xz(cr.position, mp.position) + 40.0 * mp.mass_kg          # lieber ein kleines Bündel als alle Fasern auf einmal
		if k < bk and ctx.distance_xz(cr.position, mp.position) <= 12.0:
			bk = k
			best = mp
	if best == null:
		return _fetch_fibers(cr, ctx)
	if cr.held_object_id != best.id:
		if ctx.distance_xz(cr.position, best.position) > TechActionUtil.reach_m(ctx) * 0.9:
			var r1 := ctx.executor.request(cr.id, "move_to", 0, best.position, {"arrive_radius_m": TechActionUtil.reach_m(ctx) * 0.75})
			return {"ok": (r1["result"] as ActionResult).ok, "state": "holt_fasern", "reason": "geht zu Fasern, um eine Schnur zu drehen"}
		if cr.held_object_id != 0:
			ToolUseSystem.release(ctx, cr, "Hand frei für die Fasern")
		var r2 := ctx.executor.request(cr.id, "equip_tool", best.id, null, {"carry": true})
		return {"ok": (r2["result"] as ActionResult).ok, "state": "nimmt_fasern", "reason": "nimmt Fasern für eine Schnur"}
	var te: Array = fc.get("twist_eff", [0.4, 0.8])
	var pack := float(fc.get("packing", 0.5))
	var q := maxf(0.05, float(best.lithic.get("quality", fc.get("default_quality", 0.5))))
	var area := 1.1 * min_n / (float(fc.get("sigma_pa", 1.0e8)) * pack * float(te[0]) * q)          # Umkehrung von FiberSystem.break_force_n
	var d := clampf(sqrt(4.0 * area / (PI * pack)), float(fc.get("cord_d_min_m", 0.002)), float(fc.get("cord_d_max_m", 0.015)))
	var r3 := ctx.executor.request(cr.id, "fiber_work", 0, null, {"op": "twist", "diameter_m": snappedf(d, 0.0001)})
	return {"ok": (r3["result"] as ActionResult).ok, "state": "dreht_schnur", "reason": "dreht eine Schnur für den Bau"}


static func _fetch_fibers(cr: Creature, ctx: LifeContext) -> Dictionary:
	if ctx.ecology == null:
		return {}
	var pl := FiberSystem.nearest_plant(ctx, cr.position, 12.0, float(ctx.tc("fiber").get("min_kg", 0.005)), cr.unreachable)
	if pl == null:
		return {}
	if ctx.distance_xz(cr.position, pl.position) > 1.0:
		var r := ctx.executor.request(cr.id, "move_to", 0, pl.position, {"arrive_radius_m": 0.8})
		return {"ok": (r["result"] as ActionResult).ok, "state": "holt_fasern", "reason": "geht zu einer Pflanze, um Fasern für eine Schnur zu holen"}
	var r2 := ctx.executor.request(cr.id, "fiber_work", 0, null, {"op": "gather", "plant": pl.id, "kg": 0.04})
	return {"ok": (r2["result"] as ActionResult).ok, "state": "sammelt_fasern", "reason": "nimmt Fasern von einer Pflanze"}


## Passendes Teil in Sicht suchen (nicht verbaut, nicht getragen, für keine andere Aufgabe reserviert, kein bekannter fremder
## Anspruch), reservieren, hingehen, aufnehmen. Fehlt es, wird der Bedarf gemeldet.
static func _fetch(cr: Creature, ctx: LifeContext, p: Dictionary, t: Dictionary, fits: Callable, role: String) -> Dictionary:
	var ps: ProjectSystem = ctx.projects
	var best: MaterialPiece = null
	var bd := 1e9
	var reserved := int(t.get("piece", 0))
	# ein Teil, das zweimal nicht aufgenommen werden konnte (kein Stand daneben, blockiert), wird für diese Aufgabe gemieden
	if reserved != 0 and not ctx.executor.history.is_empty():
		var lh: Dictionary = ctx.executor.history[ctx.executor.history.size() - 1]
		for hi in range(ctx.executor.history.size() - 1, maxi(-1, ctx.executor.history.size() - 40), -1):
			if int(ctx.executor.history[hi]["actor"]) == cr.id:
				lh = ctx.executor.history[hi]
				break
		if int(lh["actor"]) == cr.id and str(lh["type"]) == "collect_for_project" and int(lh["target"]) == reserved and str(lh["status"]) == "failed" \
				and float(lh["t"]) > float(t.get("fail_t", -1.0)):
			t["fail_t"] = float(lh["t"])
			t["fails"] = int(t.get("fails", 0)) + 1
			if int(t["fails"]) >= 2:
				var av: Array = t.get("avoid", [])
				av.append(reserved)
				t["avoid"] = av
				t["fails"] = 0
				t["piece"] = 0
				reserved = 0
	var avoid: Array = t.get("avoid", [])
	if reserved != 0 and ctx.material_pieces.has(reserved):
		var rp: MaterialPiece = ctx.material_pieces[reserved]
		if rp.carrier_id == 0 and rp.assembly_id == 0 and fits.call(rp):
			best = rp
	if best == null:
		for mid in ctx.material_pieces:
			var mp: MaterialPiece = ctx.material_pieces[mid]
			if mp.carrier_id != 0 or mp.assembly_id != 0 or mp.structure_id != 0:
				continue
			var d := ctx.distance_xz(cr.position, mp.position)
			if d > 20.0 or d >= bd:
				continue
			if ps.reserved_by_task(mp.id, cr.id) != 0 or mp.id in avoid:
				continue
			if ctx.claims != null and not ctx.claims.known_foreign(cr, mp.id).is_empty():
				continue
			if not fits.call(mp):
				continue
			best = mp
			bd = d
	if best == null and role in MechanicsBehavior.MADE_ROLES:          # Alpha 1.18: Rolle, Seil und Plattform eines Aufzugs macht das Wesen selbst
		var mk := MechanicsBehavior.make_step(cr, ctx, ps.structure_of(p), role, MetalBehavior.near_pieces(cr, ctx, float(MechanicsBehavior.dcfg(ctx).get("radius_m", 9.0))))
		if not mk.is_empty():
			var mr := MechanicsBehavior.make_part(cr, mk, ctx)
			if mr["ok"]:
				ps.progress(cr, "macht %s" % role)
				return mr
	if best == null and ctx.distance_xz(cr.position, ps._ppos(p)) > 8.0:          # aus der Ferne sieht es keine Teile: erst zur Baustelle, dann umsehen
		var rg := ctx.executor.request(cr.id, "move_to", 0, ps._ppos(p), {"arrive_radius_m": 3.0})
		if (rg["result"] as ActionResult).ok:
			ps.progress(cr, "geht zur Baustelle")
			return {"ok": true, "state": "geht_zur_baustelle", "reason": "geht zur Baustelle und sieht sich nach %s um" % role}
	if best == null:
		ps.report_missing(p, role)
		ps.progress(cr, "sucht %s" % role, false)
		t["expires"] = minf(float(t["expires"]), ctx.now() + 60.0)    # ohne Material bald wieder frei
		return {"ok": false, "state": "sucht_material", "reason": "findet kein Teil für %s (Bedarf gemeldet)" % role}
	ps.reserve_piece(cr, best.id)
	if ctx.distance_xz(cr.position, best.position) > TechActionUtil.reach_m(ctx):
		var r := ctx.executor.request(cr.id, "move_to", 0, best.position, {"arrive_radius_m": TechActionUtil.reach_m(ctx) * 0.8})
		ps.progress(cr, "holt %s" % role)
		return {"ok": (r["result"] as ActionResult).ok, "state": "holt_bauteil", "reason": "geht zu #%d (%s)" % [best.id, role]}
	if cr.held_object_id != 0:
		ToolUseSystem.release(ctx, cr, "Hand frei für das Bauteil")
	# carry: ein Teil, das für eine Hand zu schwer ist, nimmt es mit beiden Händen
	var r2 := ctx.executor.request(cr.id, "collect_for_project", best.id, null, {"carry": true})
	if (r2["result"] as ActionResult).ok:
		ps.progress(cr, "nimmt %s" % role)
	else:          # abgelehnt (zu schwer, zu heiß, …): nach dem zweiten Mal ein anderes Teil
		t["fails"] = int(t.get("fails", 0)) + 1
		if int(t["fails"]) >= 2:
			t["avoid"] = (t.get("avoid", []) as Array) + [best.id]
			t["fails"] = 0
			t["piece"] = 0
	return {"ok": (r2["result"] as ActionResult).ok, "state": "nimmt_bauteil", "reason": "nimmt #%d für das Projekt" % best.id}
