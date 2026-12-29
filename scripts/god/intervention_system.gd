class_name InterventionSystem
extends RefCounted
## Führt Göttereingriffe aus und führt Buch darüber (Weltseite, nicht Wissen der Wesen).
## Trennung (Prompt 4, Abschnitt 12):
##   1. Absicht des Spielers   → record["player"]: gewählte Art und optional zugeordnetes Ereignis.
##                              Nur Diagnose/Auswertung. Gelangt NIE in den Geist eines Wesens.
##   2. Sichtbarer Eingriff    → Weltänderung + Ereignis (food_appeared / material_appeared / healed),
##                              das Perception.broadcast nur an Wesen in Sichtweite verteilt.
##   3. Deutung je Beobachter  → RewardAssociation (im Geist jedes Wesens, das es wahrgenommen hat).
## Bilanz: Nahrung über ResourceLedger.god_kg; Material und Heilung in totals.

var ctx: LifeContext
var history: Array = []          # Eingriffsprotokoll (begrenzt)
var next_id: int = 1
var totals := {"food_kg": 0.0, "material_kg": {}, "healed_damage": 0.0, "count": 0}
# Alpha 1.4 (AP9): Blockeingriffe – im Spielstand nur, wenn es welche gab (ältere Spielstände unverändert)
var terrain_totals := {"removed": 0, "placed": 0, "kg_removed": {}, "kg_placed": {}}
# Alpha 1.5 (AP11): Sandbox-Ergänzungen je Art – im Spielstand nur, wenn es welche gab
var eco_totals: Dictionary = {}
var effects: Array = []          # sichtbare Leuchtmarken {pos, kind, until_t} (nur Darstellung)
const HISTORY_MAX := 200
const SELECTABLE := ["raise_arms", "food_given", "food_requested", "request_declined", "food_offered", "offer_not_accepted",
	"food_eaten", "food_taken", "death", "injury_visible", "food_appeared", "material_appeared", "healed", "regard_shown"]


func _init(p_ctx: LifeContext) -> void:
	ctx = p_ctx


## Kürzlich geschehene, für den Spieler auswählbare Ereignisse (Spielerwissen aus dem Ereignisprotokoll).
func recent_events(window_s: float = 120.0, n: int = 30, actor_filter: int = 0) -> Array:
	var out: Array = []
	var now := ctx.now()
	var entries := ctx.sim.event_log.recent(1000)
	for i in range(entries.size() - 1, -1, -1):
		var e: Dictionary = entries[i]
		if now - float(e.get("t", 0.0)) > window_s:
			break
		if not e["type"] in SELECTABLE:
			continue
		var ids: Array = e.get("ids", [])
		var actor := int(ids[0]) if ids.size() > 0 else 0
		if actor_filter != 0 and not actor_filter in ids:
			continue
		out.append({"seq": int(e["seq"]), "type": e["type"], "actor": actor, "ids": ids.duplicate(), "t": float(e["t"])})
		if out.size() >= n:
			break
	return out


func execute(cmd_in: Dictionary) -> Dictionary:
	var prep := GodCommands.prepare(ctx, cmd_in)
	if not prep["ok"]:
		return {"ok": false, "message": "; ".join(prep["errors"]), "id": 0}
	var cmd: Dictionary = prep["cmd"]
	var id := next_id
	next_id += 1
	var now := ctx.now()
	var gc: Dictionary = ctx.m("god")
	var vis := float(ctx.m("observation").get("intervention_visibility_m", 14.0))
	var rec := {"id": id, "t": snappedf(now, 0.001), "kind": cmd["kind"], "target": int(cmd.get("target_id", 0)), "result": {},
		"player": {"linked_event": cmd.get("linked_event", {}).duplicate(), "note": "Spielerabsicht – nur Diagnose, nicht im Geist der Wesen"},
		"observers": []}
	var ev := {}
	match str(cmd["kind"]):
		"gift_food":
			var pos: Vector3 = cmd["position"]
			var food := ctx.db.get_def("food", str(cmd["food_id"]))
			var fc: Dictionary = ctx.c("food")
			var props := {"food_id": str(cmd["food_id"]), "kind": "gabe",
				"energy_j_per_kg": float(food.get("nutrition", 10.0)) * float(fc.get("energy_j_per_kg_per_nutrition_point", 3000.0)),
				"nutrients_g_per_kg": (1.0 - float(food.get("water_content", 0.5))) * float(fc.get("nutrient_g_per_kg_dry_matter", 100.0))}
			var kg := float(cmd["amount_kg"])
			var it := ctx.create_item(props, kg, 0, pos, 0)
			ctx.ledger.god_kg += kg
			totals["food_kg"] = float(totals["food_kg"]) + kg
			rec["result"] = {"item": it.id, "kg": kg, "food_id": cmd["food_id"], "pos": [pos.x, pos.y, pos.z]}
			ev = {"type": "food_appeared", "actor": 0, "target": int(cmd.get("target_id", 0)), "position": pos,
				"consequences": {"kg": kg, "item": it.id, "intervention": id}, "visibility_m": vis}
		"place_material":
			var pos2: Vector3 = cmd["position"]
			var npr := ConstructionSystem.new_piece(ctx, str(cmd["material_id"]), GodCommands.piece_shape(cmd), GodCommands.piece_dims(cmd),
				ctx.sim.thermal.ambient_temperature_k, pos2, "eingriff:%d" % id, "", false, 0.0,
				pow(float(cmd["size_m"]), 3) if str(cmd.get("shape", "block")) == "block" else -1.0)
			if not npr["ok"]:
				return {"ok": false, "message": "Materialstück nicht möglich: %s" % npr["message"], "record": {}}
			var mp: MaterialPiece = npr["piece"]
			var mk: Dictionary = totals["material_kg"]
			mk[mp.material_id] = float(mk.get(mp.material_id, 0.0)) + mp.mass_kg
			rec["result"] = {"piece": mp.id, "material": mp.material_id, "kg": mp.mass_kg, "pos": [pos2.x, pos2.y, pos2.z]}
			ev = {"type": "material_appeared", "actor": 0, "target": int(cmd.get("target_id", 0)), "position": pos2,
				"consequences": {"material": mp.material_id, "kg": mp.mass_kg, "piece": mp.id, "intervention": id}, "visibility_m": vis}
		"gift_foundry", "gift_forge":
			# Alpha 1.15 (V27): Ofen, Blasebalg, Tiegel, Form, Erz und Holzkohle an einem Platz; Alpha 1.19 (I20): Schmiede
			var fpos: Vector3 = cmd["position"]
			var forge := str(cmd["kind"]) == "gift_forge"
			var fr := ForgeKit.place(ctx, fpos, "eingriff:%d" % id) if forge else FoundryKit.place(ctx, fpos, "eingriff:%d" % id)
			if not fr["ok"]:
				return {"ok": false, "message": "%s nicht möglich: %s" % ["Schmiede" if forge else "Gießerei", str(fr["message"])], "record": {}}
			var fmk: Dictionary = totals["material_kg"]
			var fsum := 0.0
			for m in fr["kg"]:
				fmk[m] = float(fmk.get(m, 0.0)) + float(fr["kg"][m])
				fsum += float(fr["kg"][m])
			rec["result"] = {"kiln": fr["kiln"], "kg": snappedf(fsum, 0.001), "pieces": (fr["pieces"] as Array).size(), "pos": [fpos.x, fpos.y, fpos.z]}
			ev = {"type": "material_appeared", "actor": 0, "target": int(cmd.get("target_id", 0)), "position": fpos,
				"consequences": {"material": "iron_ore" if forge else "malachite", "kg": snappedf(fsum, 0.01), "intervention": id}, "visibility_m": vis}
		"gift_writing":
			# Alpha 1.16: Tafeln, Stichel, Tinte, Papier und ein Lagerplatz
			var wpos: Vector3 = cmd["position"]
			var wr := WritingKit.place(ctx, wpos, "eingriff:%d" % id)
			if not wr["ok"]:
				return {"ok": false, "message": "Schreibplatz nicht möglich: %s" % str(wr["message"]), "record": {}}
			var wmk: Dictionary = totals["material_kg"]
			var wsum := 0.0
			for m in wr["kg"]:
				wmk[m] = float(wmk.get(m, 0.0)) + float(wr["kg"][m])
				wsum += float(wr["kg"][m])
			rec["result"] = {"storage": wr["storage"], "kg": snappedf(wsum, 0.001), "pieces": (wr["pieces"] as Array).size(), "pos": [wpos.x, wpos.y, wpos.z]}
			ev = {"type": "material_appeared", "actor": 0, "target": int(cmd.get("target_id", 0)), "position": wpos,
				"consequences": {"material": "wood", "kg": snappedf(wsum, 0.01), "intervention": id}, "visibility_m": vis}
		"gift_boat":
			# Alpha 1.17: Floß mit Segel im nächsten Wasser, Paddel am Ufer
			var bpos: Vector3 = cmd["position"]
			var br := BoatKit.place(ctx, bpos, "eingriff:%d" % id)
			if not br["ok"]:
				return {"ok": false, "message": "Boot nicht möglich: %s" % str(br["message"]), "record": {}}
			var bmk: Dictionary = totals["material_kg"]
			var bsum := 0.0
			for m in br["kg"]:
				bmk[m] = float(bmk.get(m, 0.0)) + float(br["kg"][m])
				bsum += float(br["kg"][m])
			rec["result"] = {"boat": br["boat"], "kg": snappedf(bsum, 0.001), "pieces": (br["pieces"] as Array).size(), "pos": [bpos.x, bpos.y, bpos.z]}
			ev = {"type": "material_appeared", "actor": 0, "target": int(cmd.get("target_id", 0)), "position": bpos,
				"consequences": {"material": "wood", "kg": snappedf(bsum, 0.01), "intervention": id}, "visibility_m": vis}
		"gift_cart", "gift_lift":
			# Alpha 1.18: fertiger Karren oder Seilaufzug aus den wirklichen Bauteilen
			var mpos: Vector3 = cmd["position"]
			var mr: Dictionary = MechanicsKit.place_cart(ctx, mpos, "eingriff:%d" % id) if str(cmd["kind"]) == "gift_cart" else MechanicsKit.place_lift(ctx, mpos, "eingriff:%d" % id)
			if not mr["ok"]:
				return {"ok": false, "message": "%s nicht möglich: %s" % ["Karren" if str(cmd["kind"]) == "gift_cart" else "Fahrstuhl", str(mr["message"])], "record": {}}
			var mmk: Dictionary = totals["material_kg"]
			var msum := 0.0
			for m in mr["kg"]:
				mmk[m] = float(mmk.get(m, 0.0)) + float(mr["kg"][m])
				msum += float(mr["kg"][m])
			mpos = mr.get("pos", mpos)
			rec["result"] = {"cart": int(mr.get("cart", 0)), "structure": int(mr.get("structure", 0)), "kg": snappedf(msum, 0.001), "pieces": (mr["pieces"] as Array).size(), "pos": [mpos.x, mpos.y, mpos.z]}
			ev = {"type": "material_appeared", "actor": 0, "target": int(cmd.get("target_id", 0)), "position": mpos,
				"consequences": {"material": "wood", "kg": snappedf(msum, 0.01), "intervention": id}, "visibility_m": vis}
		"remove_block", "place_block":
			# AP9: göttlicher Eingriff ins Gelände (nicht über das Erdbuch der Wesen – das zählt nur, was Wesen graben)
			var cell: Vector3i = cmd["cell"]
			var removing: bool = cmd["kind"] == "remove_block"
			var t := ctx.terrain.type_at(cell) if removing else ctx.world.palette.id_of(str(cmd["block_type"]))
			var mid: String = ctx.earthworks.mats.material_id(t) if ctx.earthworks != null and ctx.earthworks.mats.has(t) else str(ctx.world.palette.types.get(t, {}).get("key", str(t)))
			var kg: float = ctx.earthworks.mats.cell_mass_kg(t, ctx.terrain.cell_size()) if ctx.earthworks != null and ctx.earthworks.mats.has(t) else 0.0
			var r := ctx.terrain.set_material(cell, 0 if removing else t, "eingriff:%d" % id)
			if not r.get("ok", false):
				return {"ok": false, "message": "Block nicht möglich: %s" % str(r.get("message", "")), "record": {}}
			if ctx.earthworks != null:
				if removing:
					ctx.earthworks.settle_objects(cell.x, cell.z)
				else:
					ctx.earthworks._lift_objects(cell)
			var key := "removed" if removing else "placed"
			terrain_totals[key] = int(terrain_totals[key]) + 1
			var kgd: Dictionary = terrain_totals["kg_" + key]
			kgd[mid] = float(kgd.get(mid, 0.0)) + kg
			var cpos := ctx.terrain.cell_center(cell)
			rec["result"] = {"cell": [cell.x, cell.y, cell.z], "type": str(ctx.world.palette.types.get(t, {}).get("key", str(t))), "material": mid, "kg": kg, "change": key, "detached": int(r.get("detached", 0))}
			ev = {"type": "ground_changed", "actor": 0, "target": 0, "position": cpos,
				"consequences": {"change": "verschwunden" if removing else "erschienen", "material": mid, "intervention": id}, "visibility_m": vis}
		"eco_seed", "eco_plant", "eco_soil", "eco_litter":
			# AP11: Sandbox des Ökosystems – Zufuhr gebucht, im Protokoll des Ökosystems; sichtbar als „Pflanzen/Boden erscheinen“
			var epos: Vector3 = cmd["position"]
			var sr: Dictionary = ctx.ecology.sandbox_apply(str(cmd["kind"]), str(cmd.get("species", "")), float(cmd.get("amount_kg", 0.0)), epos, now)
			if not sr["ok"]:
				return {"ok": false, "message": "Sandbox nicht möglich: %s" % str(sr["message"]), "record": {}}
			var se: Dictionary = sr["entry"]
			eco_totals[str(cmd["kind"])] = int(eco_totals.get(str(cmd["kind"]), 0)) + 1
			rec["result"] = {"sandbox": true, "text": se["text"], "species": se["species"], "dm": se["dm"], "n": se["n"], "cell": se["cell"], "plant": se["plant"]}
			var gy := epos.y
			if ctx.terrain != null:
				var cs := ctx.terrain.cell_size()
				gy = float(ctx.terrain.surface_height(int(epos.x / cs), int(epos.z / cs))) * cs
			ev = {"type": "plants_appeared", "actor": 0, "target": 0, "position": Vector3(epos.x, gy, epos.z),
				"consequences": {"sandbox": str(cmd["kind"]), "text": se["text"], "intervention": id}, "visibility_m": vis}
		"build_in", "take_out":
			# Alpha 1.7 (D22): Fremdteil in ein Wesen einbauen (Masse als göttliche Zufuhr gebucht wie „Material platzieren“) bzw. ausbauen
			var bc := ctx.creature(int(cmd["target_id"]))
			var building: bool = cmd["kind"] == "build_in"
			var slot := str(cmd["slot"])
			var br: Dictionary = BodyInlay.attach(ctx, bc, slot, str(cmd["material_id"])) if building else BodyInlay.detach(ctx, bc, slot)
			if not br["ok"]:
				return {"ok": false, "message": str(br["message"]), "record": {}}
			var bmat := str(cmd["material_id"]) if building else str(br["material"])
			if building:
				var bk: Dictionary = totals["material_kg"]
				bk[bmat] = float(bk.get(bmat, 0.0)) + float(br["kg"])
			bc.refresh_body(ctx)
			rec["result"] = {"part": str(br["id"]), "slot": slot, "material": bmat, "kg": float(br["kg"]), "piece": int(br.get("piece", 0))}
			ev = {"type": "body_built_in" if building else "body_taken_out", "actor": 0, "target": bc.id, "position": bc.position,
				"consequences": {"material": bmat, "stelle": slot, "kg": snappedf(float(br["kg"]), 0.001), "intervention": id}, "visibility_m": vis}
		"tree_material":
			# Alpha 1.9 (D23 a): Metall oder Stein in den Vorrat des Lebensbaums (Masse als göttliche Zufuhr gebucht)
			var lt: LifeTree = ctx.life_trees.tree_by_id(int(cmd["tree_id"]))
			var tmat := str(cmd["material_id"])
			var tkg := float(cmd["amount_kg"])
			TreeMinerals.add(lt, tmat, tkg)
			var tb: Dictionary = totals["material_kg"]
			tb[tmat] = float(tb.get(tmat, 0.0)) + tkg
			rec["result"] = {"tree": lt.id, "material": tmat, "kg": tkg}
			ev = {"type": "tree_fed_material", "actor": 0, "target": 0, "position": lt.position,
				"consequences": {"material": tmat, "kg": snappedf(tkg, 0.001), "intervention": id}, "visibility_m": vis}
		"heal":
			var cr := ctx.creature(int(cmd["target_id"]))
			var plan := GodCommands.heal_plan(cr, float(cmd["heal_amount"]))
			for p in plan["parts"]:
				cr.health.part_damage[p["id"]] = float(p["to"])
				if float(p["to"]) <= 1e-9:
					cr.health.part_damage.erase(p["id"])
				cr.health.causes.append({"t": now, "part": p["id"], "amount": -(float(p["from"]) - float(p["to"])), "cause": "Heilung (Eingriff %d)" % id})
			while cr.health.causes.size() > 50:
				cr.health.causes.pop_front()
			var was_walk: bool = cr.caps.get("can_walk", false)
			cr.refresh_body(ctx)
			totals["healed_damage"] = float(totals["healed_damage"]) + float(plan["total"])
			rec["result"] = {"healed": plan["total"], "parts": plan["parts"], "can_walk_before": was_walk, "can_walk_after": cr.caps.get("can_walk", false)}
			ev = {"type": "healed", "actor": 0, "target": cr.id, "position": cr.position,
				"consequences": {"healed": snappedf(float(plan["total"]), 0.001), "intervention": id, "sichtbar": "Leuchten am Körper"}, "visibility_m": vis}
	totals["count"] = int(totals["count"]) + 1
	ctx.sim.event_log.add("god_intervention", [rec["target"]] if int(rec["target"]) != 0 else [], {"id": id, "kind": rec["kind"], "result": rec["result"],
		"linked_event": rec["player"]["linked_event"]}, "warning")
	var before := int(ctx.observation_stats.get("observations", 0))
	ctx.last_observers.clear()
	ctx.publish(ev, "warning")
	rec["observers"] = ctx.last_observers.duplicate()
	rec["observed_by"] = int(ctx.observation_stats.get("observations", 0)) - before
	history.append(rec)
	while history.size() > HISTORY_MAX:
		history.pop_front()
	effects.append({"pos": ev["position"], "kind": rec["kind"], "until_t": now + float(gc.get("effect_visible_s", 4.0)), "id": id})
	return {"ok": true, "id": id, "message": "Eingriff #%d ausgeführt: %s. Wahrgenommen von %d Wesen." % [id, GodCommands.label(rec["kind"]), rec["observed_by"]], "record": rec}


func tick() -> void:
	var now := ctx.now()
	effects = effects.filter(func(e): return float(e["until_t"]) > now)


func find(id: int) -> Dictionary:
	for r in history:
		if int(r["id"]) == id:
			return r
	return {}


func to_dict() -> Dictionary:
	var eff: Array = []
	for e in effects:
		var p: Vector3 = e["pos"]
		eff.append({"pos": [p.x, p.y, p.z], "kind": e["kind"], "until_t": e["until_t"], "id": e["id"]})
	var out := {"history": history.duplicate(true), "next_id": next_id, "totals": totals.duplicate(true), "effects": eff}
	if int(terrain_totals["removed"]) + int(terrain_totals["placed"]) > 0:
		out["terrain"] = terrain_totals.duplicate(true)
	if not eco_totals.is_empty():
		out["sandbox"] = eco_totals.duplicate()
	return out


func load_dict(d: Dictionary) -> void:
	history = d.get("history", []).duplicate(true)
	for r in history:
		r["id"] = int(r["id"])
		r["target"] = int(r.get("target", 0))
	next_id = int(d.get("next_id", 1))
	var t: Dictionary = d.get("totals", {})
	totals = {"food_kg": float(t.get("food_kg", 0.0)), "material_kg": t.get("material_kg", {}).duplicate(), "healed_damage": float(t.get("healed_damage", 0.0)), "count": int(t.get("count", 0))}
	var tt: Dictionary = d.get("terrain", {})
	terrain_totals = {"removed": int(tt.get("removed", 0)), "placed": int(tt.get("placed", 0)), "kg_removed": (tt.get("kg_removed", {}) as Dictionary).duplicate(),
		"kg_placed": (tt.get("kg_placed", {}) as Dictionary).duplicate()}
	eco_totals.clear()
	var sbt: Dictionary = d.get("sandbox", {})
	for k in sbt:
		eco_totals[str(k)] = int(sbt[k])
	effects.clear()
	for e in d.get("effects", []):
		effects.append({"pos": Vector3(e["pos"][0], e["pos"][1], e["pos"][2]), "kind": e["kind"], "until_t": float(e["until_t"]), "id": int(e["id"])})
