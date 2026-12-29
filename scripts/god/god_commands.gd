class_name GodCommands
extends RefCounted
## Definition, Prüfung und Vorschau der Göttereingriffe (Spielerseite).
## Ein Befehl ist ein Dictionary:
##   {"kind": "gift_food" | "place_material" | "heal" | "remove_block" | "place_block",
##    "target_id": int (Wesen, optional bei gift_food/place_material; Pflicht bei heal),
##    "position": Vector3 (optional; sonst vor dem Ziel-Wesen),
##    "amount_kg": float (gift_food), "food_id": "N001"|"N002",
##    "material_id": String, "size_m": float (place_material),
##    "heal_amount": float 0…1 (heal),
##    "slot": Stelle am Körper, "material_id" (build_in, take_out – Alpha 1.7, D22; creature_defaults.json → inlays),
##    "material_id", "amount_kg" (tree_material – Alpha 1.9, D23 a; life_tree.json → minerals; nächster Baum zu Position/Ziel),
##    "block_type": String (place_block: Bodenart aus god.block_types),
##    "linked_event": {seq, type, actor, t} (optional – privates Spielerwissen, nur Diagnose)}
## Der Spieler kann nicht sprechen und keine Befehle an Wesen geben; ein Eingriff verändert nur
## die Welt sichtbar. Wie ein Wesen ihn deutet, entscheidet allein dessen Geist.
## Alpha 1.4 (AP9, M9): **Blockbearbeitung im Spiel ist ein göttlicher Eingriff** – „Block entfernen“ nimmt die
## oberste Zelle der Spalte an der gewählten Position weg, „Block setzen“ setzt eine Zelle obenauf. Beides steht in
## der Liste der Eingriffe, Wesen in Sichtweite sehen den Boden verschwinden bzw. erscheinen. Die freie
## Blockbearbeitung der Weltvorschau ist als Entwicklermodus gekennzeichnet und gehört nicht zum Spiel.
## Alpha 1.5 (AP11, M11): **Sandbox des Ökosystems** – „Samen ausbringen“, „Pflanze setzen“, „Bodenstickstoff
## ergänzen“, „Streu ergänzen“ (Felder "species", "amount_kg", Position oder Ziel-Wesen). Nur ausführbar, wenn der
## Sandbox-Modus ausdrücklich eingeschaltet ist (EcologySystem.set_sandbox); sonst gibt es keine Wiederherstellung.

## Formen für „Material platzieren“ (Prompt 6). Maße in m; Masse = Dichte · Formvolumen.
## Stab und Bündel haben feste, kleine Maße (greifbar); der Würfel nutzt size_m.
const PIECE_SHAPES := {
	"block": {"label": "Würfel", "materials": ["stone", "wood", "copper"]},
	"small_block": {"label": "kleiner Block (5 cm)", "materials": ["stone", "copper", "tin", "lead", "gold", "silver", "bronze", "brass", "iron", "steel"], "dims": [0.05, 0.05, 0.05]},
	"rod": {"label": "Stab (40 cm)", "materials": ["wood", "copper", "bronze", "brass", "iron", "steel"], "dims": [0.4, 0.025, 0.025]},
	"lump": {"label": "Brocken (8 cm)", "materials": ["malachite", "tin_ore", "galena", "calamine", "iron_ore", "charcoal"], "dims": [0.08, 0.08, 0.08]},
	"bundle": {"label": "Faserbündel", "materials": ["plant_fiber"], "dims": [0.12, 0.04, 0.06]},
}

const KINDS := {"gift_food": "Nahrung schenken", "place_material": "Material platzieren", "heal": "Verletzung heilen",
	"build_in": "Teil in ein Wesen einbauen", "take_out": "Eingebautes Teil ausbauen", "tree_material": "Metall oder Stein in den Lebensbaum geben",
	"gift_foundry": "Gießerei hinstellen (Ofen, Tiegel, Erz)",
	"gift_forge": "Schmiede hinstellen (Rennofen, Amboss, Zange, Eisenerz)",
	"gift_writing": "Schreibplatz hinstellen (Tafeln, Stichel, Tinte, Papier)",
	"gift_boat": "Boot hinstellen (Floß mit Segel, Paddel)",
	"gift_cart": "Karren hinstellen (zwei Scheibenräder, Fett, Rampe)",
	"gift_lift": "Fahrstuhl hinstellen (an der nächsten Kante)",
	"remove_block": "Block entfernen (Gelände)", "place_block": "Block setzen (Gelände)",
	"eco_seed": "Sandbox: Samen ausbringen", "eco_plant": "Sandbox: Pflanze setzen", "eco_soil": "Sandbox: Bodenstickstoff ergänzen",
	"eco_litter": "Sandbox: Streu ergänzen"}
const BLOCK_KINDS := ["remove_block", "place_block"]
const ECO_KINDS := ["eco_seed", "eco_plant", "eco_soil", "eco_litter"]
const FOODS := ["N001", "N002"]
const CREATURE_KINDS := ["heal", "build_in", "take_out"]      # wirken nur auf ein Wesen, nie auf eine Position


static func label(kind: String) -> String:
	return KINDS.get(kind, kind)


static func cfg(ctx: LifeContext) -> Dictionary:
	return ctx.m("god")


## Gültige Ablageposition: im Feld, begehbare Spalte (kein Baum, kein tiefes Wasser, Kopffreiheit),
## nicht im Gelände, mindestens min_creature_clearance_m von jedem Wesenkörper entfernt.
static func valid_drop_position(ctx: LifeContext, pos: Vector3) -> Dictionary:
	var col := ctx.nav.world_to_col(pos)
	if not ctx.nav.in_bounds(col):
		return {"ok": false, "reason": "außerhalb der Welt"}
	if not ctx.nav.is_walkable(col):
		return {"ok": false, "reason": "kein freier Boden (%s)" % ctx.nav.why_not_walkable(col)}
	var p := Vector3(pos.x, ctx.nav.ground_y(col), pos.z)
	if ctx.terrain.is_solid_at(p + Vector3(0, 0.05, 0)):
		return {"ok": false, "reason": "Position liegt in festem Gelände"}
	var clear := float(cfg(ctx).get("min_creature_clearance_m", 0.35))
	for oid in ctx.nearby_creatures(p, clear + 1.0):
		if ctx.distance_xz(ctx.creatures[oid].position, p) < clear:
			return {"ok": false, "reason": "zu nah an Wesen #%d (Körper)" % oid}
	return {"ok": true, "reason": "", "pos": p}


## Position vor einem Wesen (in Blickrichtung), sonst ringsum gesucht.
static func position_near(ctx: LifeContext, cr: Creature) -> Dictionary:
	var d := float(cfg(ctx).get("gift_distance_m", 0.55))
	for k in 12:
		var a := cr.heading + k * TAU / 12.0
		var p := cr.position + Vector3(sin(a), 0, cos(a)) * d
		var v := valid_drop_position(ctx, p)
		if v["ok"]:
			return v
	return {"ok": false, "reason": "kein freier Platz neben #%d" % cr.id}


## Prüft einen Befehl und ergänzt aufgelöste Werte. Rückgabe {"ok", "errors": Array, "cmd": Dictionary, "text": String}
static func prepare(ctx: LifeContext, cmd_in: Dictionary) -> Dictionary:
	var cmd := cmd_in.duplicate(true)
	var gc := cfg(ctx)
	var errs: Array = []
	var kind := str(cmd.get("kind", ""))
	if not KINDS.has(kind):
		return {"ok": false, "errors": ["Unbekannte Eingriffsart '%s'." % kind], "cmd": cmd, "text": ""}
	var target := ctx.creature(int(cmd.get("target_id", 0)))
	if int(cmd.get("target_id", 0)) != 0 and target == null:
		errs.append("Ziel-Wesen #%d existiert nicht." % int(cmd["target_id"]))
	match kind:
		"gift_foundry", "gift_forge", "gift_writing", "gift_boat", "gift_cart", "gift_lift":
			var fp = cmd.get("position", null)
			if not (fp is Vector3) and target != null:
				fp = target.position + Vector3(sin(target.heading), 0.0, cos(target.heading)) * 3.5
			if not (fp is Vector3):
				errs.append("weder Position noch Ziel-Wesen gewählt")
			else:
				var fk: Dictionary = {}
				match kind:
					"gift_foundry": fk = FoundryKit.check(ctx, fp)
					"gift_forge": fk = ForgeKit.check(ctx, fp)
					"gift_writing": fk = WritingKit.check(ctx, fp)
					"gift_boat": fk = BoatKit.spot(ctx, fp)
					"gift_cart": fk = MechanicsKit.cart_spot(ctx, fp)
					"gift_lift": fk = MechanicsKit.lift_spot(ctx, fp)
				if not fk["ok"]:
					errs.append("Ungültige Position: " + str(fk["reason"]))
				cmd["position"] = fp
		"gift_food", "place_material":
			var v: Dictionary
			if cmd.has("position") and cmd["position"] is Vector3:
				v = valid_drop_position(ctx, cmd["position"])
			elif target != null:
				v = position_near(ctx, target)
			else:
				v = {"ok": false, "reason": "weder Position noch Ziel-Wesen gewählt"}
			if v["ok"]:
				cmd["position"] = v["pos"]
			else:
				errs.append("Ungültige Position: " + str(v["reason"]))
			if kind == "gift_food":
				var kg := float(cmd.get("amount_kg", gc.get("food_default_kg", 0.2)))
				var lim: Array = gc.get("food_kg_range", [0.05, 1.0])
				if kg < float(lim[0]) or kg > float(lim[1]):
					errs.append("Menge %.2f kg außerhalb %.2f–%.2f kg." % [kg, float(lim[0]), float(lim[1])])
				cmd["amount_kg"] = kg
				var fid := str(cmd.get("food_id", "N001"))
				if not fid in FOODS or ctx.db.get_def("food", fid).is_empty():
					errs.append("Unbekannte Nahrung '%s'." % fid)
				cmd["food_id"] = fid
			else:
				var mat := str(cmd.get("material_id", "stone"))
				if not mat in gc.get("materials", ["stone", "wood", "copper"]) or not ctx.sim.materials.has_material(mat):
					errs.append("Material '%s' nicht erlaubt." % mat)
				cmd["material_id"] = mat
				var s := float(cmd.get("size_m", gc.get("material_size_m", 0.12)))
				cmd["size_m"] = clampf(s, 0.05, 0.3)
				var sh := str(cmd.get("shape", shapes_of(mat)[0] if not shapes_of(mat).is_empty() else "block"))
				if mat == "plant_fiber":
					sh = "bundle"
				if not PIECE_SHAPES.has(sh):
					errs.append("Unbekannte Form '%s'." % sh)
				elif not mat in PIECE_SHAPES[sh]["materials"]:
					errs.append("Form „%s“ ist für %s nicht vorgesehen." % [PIECE_SHAPES[sh]["label"], mat])
				cmd["shape"] = sh
		"remove_block", "place_block":
			var bp = cmd.get("position", null)
			if not (bp is Vector3) and target != null:
				bp = target.position + Vector3(sin(target.heading), 0.0, cos(target.heading)) * float(gc.get("gift_distance_m", 0.55))
			if not (bp is Vector3):
				errs.append("weder Position noch Ziel-Wesen gewählt")
			else:
				var bc := block_cell(ctx, cmd, bp)
				if not bc["ok"]:
					errs.append(str(bc["reason"]))
				else:
					cmd["cell"] = bc["cell"]
					cmd["position"] = ctx.terrain.cell_center(bc["cell"])
					cmd["block_type"] = bc["type_name"]
		"eco_seed", "eco_plant", "eco_soil", "eco_litter":
			var eco: EcologySystem = ctx.ecology
			var ep = cmd.get("position", null)
			if not (ep is Vector3) and target != null:
				ep = target.position + Vector3(sin(target.heading), 0.0, cos(target.heading)) * float(gc.get("gift_distance_m", 0.55))
			if eco == null:
				errs.append("Kein Ökosystem in diesem Spiel.")
			elif not (ep is Vector3):
				errs.append("weder Position noch Ziel-Wesen gewählt")
			else:
				cmd["position"] = ep
				if kind in ["eco_seed", "eco_plant"]:
					cmd["species"] = str(cmd.get("species", "P007"))
				var dk: Dictionary = eco.sandbox_cfg().get("defaults_kg", {})
				cmd["amount_kg"] = float(cmd.get("amount_kg", dk.get(kind, 0.0)))
				errs.append_array(eco.sandbox_check(kind, str(cmd.get("species", "")), float(cmd["amount_kg"]), ep))
		"tree_material":
			var tcfg := ctx.db.config("life_tree")
			var mc := TreeMinerals.cfg(tcfg)
			if ctx.life_trees == null or not ctx.life_trees.enabled:
				errs.append("Auf dieser Karte gibt es keinen Lebensbaum mit Nachwuchs.")
			else:
				var from: Vector3 = cmd["position"] if cmd.get("position", null) is Vector3 else (target.position if target != null else (ctx.life_trees.trees[0] as LifeTree).position)
				var lt: LifeTree = ctx.life_trees.tree_near(from, INF)
				cmd["tree_id"] = lt.id
				cmd["position"] = lt.position
				cmd["material_id"] = str(cmd.get("material_id", "copper"))
				if not TreeMinerals.accepts(str(cmd["material_id"]), tcfg):
					errs.append("Der Baum nimmt „%s“ nicht an." % str(cmd["material_id"]))
				var tk := float(cmd.get("amount_kg", mc.get("god_default_kg", 6.0)))
				var tl: Array = mc.get("god_kg_range", [0.5, 30.0])
				cmd["amount_kg"] = tk
				if tk < float(tl[0]) or tk > float(tl[1]):
					errs.append("Menge %.1f kg außerhalb %.1f–%.1f kg." % [tk, float(tl[0]), float(tl[1])])
				elif tk > TreeMinerals.room_kg(lt, tcfg):
					errs.append("Der Baum hat nur noch Platz für %.1f kg." % TreeMinerals.room_kg(lt, tcfg))
		"build_in", "take_out":
			var slot := str(cmd.get("slot", "brust"))
			cmd["slot"] = slot
			if target == null:
				errs.append("Dafür braucht es ein Ziel-Wesen.")
			elif not target.alive:
				errs.append("#%d ist tot – Einbauen und Ausbauen nicht möglich." % target.id)
			elif kind == "build_in":
				cmd["material_id"] = str(cmd.get("material_id", "stone"))
				var bp2 := BodyInlay.preview(ctx, target, slot, str(cmd["material_id"]))
				if not bp2["ok"]:
					errs.append(str(bp2["message"]))
				cmd["build_preview"] = bp2
			elif BodyInlay.part_at(ctx, target, slot) == "":
				errs.append("%s: hier ist nichts eingebaut." % BodyInlay.slot_label(BodyInlay.cfg(ctx), slot))
			elif BodyInlay.FOREARM_SLOTS.has(slot) and (target.held_object_id != 0 or target.carried_item_id != 0):
				errs.append("#%d hält gerade etwas – erst danach ausbauen." % target.id)
		"heal":
			if target == null:
				errs.append("Heilen braucht ein Ziel-Wesen.")
			elif not target.alive:
				errs.append("#%d ist tot – Heilen nicht möglich." % target.id)
			else:
				var amt := clampf(float(cmd.get("heal_amount", gc.get("heal_default", 0.5))), 0.0, float(gc.get("heal_max", 1.0)))
				cmd["heal_amount"] = amt
				var plan := heal_plan(target, amt)
				if plan["total"] <= 0.0:
					errs.append("#%d hat kein verletztes vorhandenes Gewebe (fehlende Teile werden nicht nachgebildet)." % target.id)
				cmd["heal_preview"] = plan
	return {"ok": errs.is_empty(), "errors": errs, "cmd": cmd, "text": describe(ctx, cmd)}


## AP9: Zelle eines Blockeingriffs an einer Position: entfernen = oberste feste Zelle der Spalte, setzen = Zelle
## darüber. Geprüft: in der Welt, geladen, nicht verankert (Grundgestein), nicht der Lebensbaum, kein Wesen auf der
## Spalte (es fiele bzw. stünde im Block), beim Setzen eine erlaubte Bodenart. {ok, cell, type_name, reason}
static func block_cell(ctx: LifeContext, cmd: Dictionary, pos: Vector3) -> Dictionary:
	var ta := ctx.terrain
	var col := ta.world_to_cell(pos)
	if not ta.column_in_bounds(col.x, col.z):
		return {"ok": false, "reason": "außerhalb der Welt"}
	if ctx.nav != null and ctx.nav.blocked[col.x + ctx.nav.w * col.z] == 1:
		return {"ok": false, "reason": "hier steht der Lebensbaum"}
	for id in ctx.creatures:
		var cr: Creature = ctx.creatures[id]
		var cc := ta.world_to_cell(cr.position)
		if cc.x == col.x and cc.z == col.z:
			return {"ok": false, "reason": "auf dieser Spalte steht Wesen #%d" % cr.id}
	var h := ta.surface_height(col.x, col.z)
	if str(cmd.get("kind", "")) == "remove_block":
		var cell := Vector3i(col.x, h - 1, col.z)
		var t := ta.type_at(cell)
		if t == 0 or not ta.is_loaded(cell):
			return {"ok": false, "reason": "hier ist kein Block"}
		if not ctx.world.palette.is_editable(t):
			return {"ok": false, "reason": "%s lässt sich nicht entfernen" % ta.type_name(t)}
		return {"ok": true, "cell": cell, "type_name": str(ctx.world.palette.types.get(t, {}).get("key", str(t)))}
	var tn := str(cmd.get("block_type", "soil"))
	if not tn in cfg(ctx).get("block_types", ["soil"]):
		return {"ok": false, "reason": "Bodenart „%s“ nicht erlaubt" % tn}
	var tid := ctx.world.palette.id_of(tn)
	if tid <= 0:
		return {"ok": false, "reason": "unbekannte Bodenart „%s“" % tn}
	var cell2 := Vector3i(col.x, h, col.z)
	if not ta.in_bounds(cell2) or cell2.y >= ta.size_cells().y - 1 or not ta.is_loaded(cell2):
		return {"ok": false, "reason": "kein Platz über dieser Spalte"}
	return {"ok": true, "cell": cell2, "type_name": tn}


## Verteilung einer Heilmenge auf verletzte, VORHANDENE Teile (größter Schaden zuerst).
static func heal_plan(cr: Creature, amount: float) -> Dictionary:
	var parts: Array = []
	for pid in cr.health.part_damage:
		if cr.plan.is_present(pid) and float(cr.health.part_damage[pid]) > 0.0:
			parts.append({"id": pid, "damage": float(cr.health.part_damage[pid])})
	parts.sort_custom(func(a, b): return a["damage"] > b["damage"])
	var left := amount
	var out: Array = []
	var total := 0.0
	for p in parts:
		if left <= 0.0:
			break
		var h := minf(left, float(p["damage"]))
		out.append({"id": p["id"], "from": p["damage"], "to": float(p["damage"]) - h})
		left -= h
		total += h
	return {"parts": out, "total": total}


## Lesbare Vorschau: Art, Ziel/Position, Menge/Umfang, zugeordnetes Ereignis.
static func describe(ctx: LifeContext, cmd: Dictionary) -> String:
	var L: Array = []
	var kind := str(cmd.get("kind", ""))
	L.append("Eingriff: %s" % label(kind))
	var tid := int(cmd.get("target_id", 0))
	var pos = cmd.get("position", null)
	var where := ""
	if tid != 0:
		where = "Wesen #%d" % tid
	if pos is Vector3:
		where += ("%s Position (%.1f, %.1f, %.1f)" % [", " if where != "" else "", pos.x, pos.y, pos.z])
	L.append("Ziel: %s" % (where if where != "" else "—"))
	match kind:
		"gift_food":
			var f := ctx.db.get_def("food", str(cmd.get("food_id", "")))
			L.append("Menge: %.2f kg %s" % [float(cmd.get("amount_kg", 0.0)), str(f.get("name", cmd.get("food_id", "")))])
		"place_material":
			var s := float(cmd.get("size_m", 0.12))
			var dens := 0.0
			if ctx.sim.materials.has_material(str(cmd.get("material_id", ""))):
				dens = ctx.sim.materials.get_material(str(cmd["material_id"])).density
			var sh := str(cmd.get("shape", "block"))
			var pd := piece_dims(cmd)
			L.append("Umfang: %s aus %s (%.2f kg)" % [PIECE_SHAPES.get(sh, {}).get("label", sh) if sh != "block" else "Würfel %.0f cm" % (s * 100), str(cmd.get("material_id", "")),
				dens * MaterialPiece.volume_of(piece_shape(cmd), pd, 0.0)])
		"gift_foundry":
			L.append("Umfang: " + FoundryKit.LIST)
			L.append("Ein Geschenk: Verhütten und Gießen müssen die Wesen selbst.")
		"gift_forge":
			L.append("Umfang: " + ForgeKit.LIST)
			L.append("Ein Geschenk: Eisen gewinnen, schmieden und härten müssen die Wesen selbst.")
		"gift_writing":
			L.append("Umfang: " + WritingKit.LIST)
			L.append("Ein Geschenk: Zeichen erfinden, schreiben und lesen lernen müssen die Wesen selbst.")
		"gift_boat":
			L.append("Umfang: " + BoatKit.LIST)
			L.append("Das Boot steht im nächsten Wasser (bis %.0f m entfernt), die Paddel liegen am Ufer. Fahren müssen die Wesen selbst wollen." % BoatKit.SEARCH_M)
		"gift_cart":
			L.append("Umfang: " + MechanicsKit.CART_LIST)
			L.append("Ein Geschenk: ziehen und beladen müssen die Wesen selbst wollen. Räder steigen keine Stufe – dafür sind die Stäbe da.")
		"gift_lift":
			L.append("Umfang: " + MechanicsKit.LIFT_LIST)
			L.append("Der Aufzug steht an der nächsten Kante von mindestens einem Meter (bis %.0f m entfernt). Wer hinunter oder hinauf will, zieht sich selbst am Seil." % MechanicsKit.SEARCH_M)
		"remove_block", "place_block":
			var cl = cmd.get("cell", null)
			if cl is Vector3i:
				var t := ctx.terrain.type_at(cl) if cmd["kind"] == "remove_block" else ctx.world.palette.id_of(str(cmd.get("block_type", "soil")))
				L.append("Umfang: ein Block %s (0,5 m) %s bei Zelle %s – göttlicher Eingriff, steht in der Liste der Eingriffe" % [ctx.world.palette.display_name(t) if t > 0 else "?",
					"entfernen" if cmd["kind"] == "remove_block" else "setzen", str(cl)])
		"eco_seed", "eco_plant", "eco_soil", "eco_litter":
			var sid := str(cmd.get("species", ""))
			var sname := sid
			if ctx.ecology != null and not ctx.ecology.species(sid).is_empty():
				sname = str(ctx.ecology.species(sid).get("name", sid))
			match kind:
				"eco_seed":
					L.append("Umfang: %s g Samen bzw. Sporen von %s in die Samenbank der Rasterzelle" % [str(snappedf(1000.0 * float(cmd.get("amount_kg", 0.0)), 0.1)), sname])
				"eco_plant":
					L.append("Umfang: ein Keimling %s" % sname)
				"eco_soil":
					L.append("Umfang: %s g Stickstoff in den Boden der Rasterzelle" % str(snappedf(1000.0 * float(cmd.get("amount_kg", 0.0)), 0.1)))
				"eco_litter":
					L.append("Umfang: %s kg Streu auf den Boden der Rasterzelle" % str(snappedf(float(cmd.get("amount_kg", 0.0)), 0.01)))
			L.append("Sandbox: ergänzt sichtbar, wird als Zufuhr gebucht und steht im Protokoll des Ökosystems und in der Liste der Eingriffe")
		"build_in", "take_out":
			var sl := BodyInlay.slot_label(BodyInlay.cfg(ctx), str(cmd.get("slot", "")))
			var bv: Dictionary = cmd.get("build_preview", {})
			if kind == "take_out":
				L.append("Umfang: %s – das Teil liegt danach neben dem Wesen" % sl)
			elif bv.get("ok", false):
				var use := "Haken, kann greifen" if str(bv["function"]) == "haken" else "Stütze, kann nicht greifen"
				if float(bv["shield"]) > 0.0:
					use = "fängt %.0f %% der Stöße an dieser Stelle ab" % (float(bv["shield"]) * 100.0)
				L.append("Umfang: %s, Stelle: %s, %s kg" % [AppearanceSystem.material_name(ctx.sim.materials, str(cmd["material_id"])), sl, ("%.2f" % float(bv["kg"])).replace(".", ",")])
				L.append("Nutzen: %s" % use)
				L.append("Kosten: Tempo × %s, mehr Aufwand beim Gehen. Wird nicht vererbt (Metall im Lebensbaum aber kommt in den Nachwuchs); andere Wesen sehen es." % ("%.2f" % float(bv["speed"])).replace(".", ","))
			else:
				L.append("Umfang: %s" % sl)
		"tree_material":
			L.append("Umfang: %s kg %s in den nächsten Lebensbaum" % [("%.1f" % float(cmd.get("amount_kg", 0.0))).replace(".", ","), AppearanceSystem.material_name(ctx.sim.materials, str(cmd.get("material_id", "")))])
			L.append("Folge: Der Baum baut es in neue Keime ein, solange der Vorrat reicht. Danach kommen wieder Wesen ohne Metall.")
		"heal":
			var hp: Dictionary = cmd.get("heal_preview", {})
			var parts: Array = []
			for p in hp.get("parts", []):
				parts.append("%s %.0f→%.0f %%" % [p["id"], float(p["from"]) * 100, float(p["to"]) * 100])
			L.append("Umfang: bis %.0f %% Schaden heilen%s" % [float(cmd.get("heal_amount", 0.0)) * 100, (" – " + ", ".join(parts)) if not parts.is_empty() else ""])
	var le: Dictionary = cmd.get("linked_event", {})
	if le.is_empty():
		L.append("Zugeordnetes Ereignis: keines")
	else:
		L.append("Zugeordnetes Ereignis: #%d %s von #%d bei t=%.0f s (nur Spielerwissen)" % [int(le.get("seq", 0)), str(le.get("type", "")), int(le.get("actor", 0)), float(le.get("t", 0.0))])
	return "\n".join(L)



## Form und Maße eines zu platzierenden Stücks (Göttermenü).
## Alpha 1.15: Formen, die es für ein Material gibt (Reihenfolge wie in PIECE_SHAPES).
static func shapes_of(mat: String) -> Array:
	return PIECE_SHAPES.keys().filter(func(s): return mat in PIECE_SHAPES[s]["materials"])


static func piece_shape(cmd: Dictionary) -> String:
	var sh := str(cmd.get("shape", "block"))
	return "block" if sh in ["block", "small_block"] else sh


static func piece_dims(cmd: Dictionary) -> Vector3:
	var sh := str(cmd.get("shape", "block"))
	var d: Array = PIECE_SHAPES.get(sh, {}).get("dims", [])
	if d.is_empty():
		var s := float(cmd.get("size_m", 0.12))
		return Vector3(s, s, s)
	return Vector3(d[0], d[1], d[2])
