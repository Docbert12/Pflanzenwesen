class_name BodyInlay
extends RefCounted
## Alpha 1.7 (Entscheidung D22): eingebaute Fremdteile eines Wesens in der Welt – Einbau, Ausbau, Bruch. Der Körper selbst steht im
## BodyPlan (attach_inlay, attach_prosthesis); hier entsteht aus einem abgefallenen Teil wieder ein Materialstück mit derselben
## Masse, damit nichts verschwindet. Material und Stellen: data/config/creature_defaults.json → inlays.

const FOREARM_SLOTS := {"unterarm_l": "l", "unterarm_r": "r"}      # fehlender Unterarm → Prothese statt Einlage


static func cfg(ctx: LifeContext) -> Dictionary:
	return ctx.db.config("creature_defaults").get("inlays", {})


static func slot_ids(icfg: Dictionary) -> Array:
	var out: Array = icfg.get("slots", {}).keys()
	out.append_array(FOREARM_SLOTS.keys())
	return out


static func slot_label(icfg: Dictionary, slot: String) -> String:
	if FOREARM_SLOTS.has(slot):
		return "linker Unterarm (nur wenn er fehlt)" if slot == "unterarm_l" else "rechter Unterarm (nur wenn er fehlt)"
	return str(icfg.get("slots", {}).get(slot, {}).get("label", slot))


## Prüft und beschreibt einen Einbau, ohne etwas zu ändern (Probe an einer Kopie des Körperplans).
static func preview(ctx: LifeContext, cr: Creature, slot: String, material_id: String) -> Dictionary:
	var icfg := cfg(ctx)
	if not material_id in icfg.get("materials", []):
		return {"ok": false, "message": "„%s“ lässt sich nicht einbauen." % material_id}
	var cp := BodyPlan.from_dict(cr.plan.to_dict(), null)
	if not cp["ok"]:
		return {"ok": false, "message": "Körperplan ungültig."}
	var plan: BodyPlan = cp["plan"]
	var r := _attach(plan, slot, material_id, ctx.sim.materials, icfg)
	if not r["ok"]:
		return r
	var kg := plan.part_mass(str(r["id"]), ctx.sim.materials)
	var foreign := plan.foreign_mass(ctx.sim.materials)
	var living := plan.total_mass(ctx.sim.materials) - foreign
	if foreign > living * float(icfg.get("max_ratio", 0.6)):
		return {"ok": false, "message": "Zu schwer: %.1f kg Fremdteile auf %.1f kg Körper." % [foreign, living]}
	var p: Dictionary = plan.parts[str(r["id"])]
	return {"ok": true, "message": "", "kg": kg, "shield": float(p.get("shield", 0.0)), "speed": living / (living + foreign), "function": str(p["function"])}


static func _attach(plan: BodyPlan, slot: String, material_id: String, materials: MaterialRegistry, icfg: Dictionary) -> Dictionary:
	if FOREARM_SLOTS.has(slot):
		return plan.attach_prosthesis(str(FOREARM_SLOTS[slot]), material_id, materials)
	return plan.attach_inlay(slot, material_id, materials, icfg)


## Baut ein Fremdteil ein. Der Aufrufer bucht die Herkunft der Masse und ruft danach LifeSimulation.after_body_change bzw. refresh_body.
static func attach(ctx: LifeContext, cr: Creature, slot: String, material_id: String) -> Dictionary:
	var pv := preview(ctx, cr, slot, material_id)
	if not pv["ok"]:
		return pv
	var r := _attach(cr.plan, slot, material_id, ctx.sim.materials, cfg(ctx))
	r["kg"] = pv["kg"]
	return r


## Baut das Fremdteil einer Stelle aus; es liegt danach als Stück neben dem Wesen.
static func detach(ctx: LifeContext, cr: Creature, slot: String) -> Dictionary:
	var pid := part_at(ctx, cr, slot)
	if pid == "":
		return {"ok": false, "message": "%s: hier ist nichts eingebaut." % slot_label(cfg(ctx), slot)}
	cr.plan.remove_part(pid, "ausgebaut")
	cr.health.part_damage.erase(pid)
	var piece := drop(ctx, cr, pid, "ausgebaut:%d" % cr.id)
	return {"ok": true, "id": pid, "piece": piece, "kg": cr.plan.part_mass(pid, ctx.sim.materials), "material": str(cr.plan.parts[pid]["material_id"])}


static func part_at(ctx: LifeContext, cr: Creature, slot: String) -> String:
	if FOREARM_SLOTS.has(slot):
		return cr.plan.present_prosthesis(str(FOREARM_SLOTS[slot]))
	return cr.plan.inlay_on(str(cfg(ctx).get("slots", {}).get(slot, {}).get("parent", "")))


## Aus einem abgefallenen Fremdteil wird ein Materialstück am Boden (gleiche Masse). Rückgabe: ID des Stücks (0 = nicht möglich).
static func drop(ctx: LifeContext, cr: Creature, pid: String, origin: String) -> int:
	var p: Dictionary = cr.plan.parts[pid]
	var sz: Array = p["size"]
	var r := ConstructionSystem.new_piece(ctx, str(p["material_id"]), "block", Vector3(sz[0], sz[1], sz[2]),
		ctx.sim.thermal.ambient_temperature_k, cr.position + Vector3(sin(cr.heading), 0.05, cos(cr.heading)) * 0.35, origin, "", false, 0.0, cr.plan.model_volume(pid))
	if not r["ok"]:
		ctx.log_event("inlay_lost", [cr.id], {"part": pid, "material": str(p["material_id"]), "message": str(r["message"])}, "warning")
		return 0
	return int(r["id"])


## Zerbrochene Einlagen (Health.damage_part → "broken"): als Stück am Boden, Ereignis.
static func drop_broken(ctx: LifeContext, cr: Creature, ids: Array) -> void:
	for pid in ids:
		var piece := drop(ctx, cr, str(pid), "zerbrochen:%d" % cr.id)
		ctx.log_event("inlay_broken", [cr.id], {"part": str(pid), "material": str(cr.plan.parts[str(pid)]["material_id"]), "piece": piece}, "warning")
