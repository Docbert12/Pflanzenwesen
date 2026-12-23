class_name TreeMinerals
extends RefCounted
## Alpha 1.9 (Entscheidung D23 a des Nutzers, docs/reproduction_and_trees.md): Metall und Stein im Lebensbaum.
## Ein Stück Kupfer oder Stein im Wurzelbeet bleibt, was es ist: Es wird nie Biomasse (Prompt 7 §6) und nie ein Merkmal in den
## Genen (Prompt 7 §3). Der Baum führt es als eigenen Vorrat je Material und baut es in seinen Nachwuchs ein, solange der Vorrat
## reicht – dieselben Fremdteile wie beim Einbau in ein lebendes Wesen (BodyPlan.attach_inlay), mit Schutz, Masse und Tempo.
## Ist der Vorrat leer, kommen wieder Wesen ohne Metall zur Welt.
## Beim Start eines Keims wird die Menge zurückgelegt, bei der Freigabe eingebaut. Bilanz je Material:
##   Vorrat + zurückgelegt = aufgenommen − eingebaut


static func cfg(tree_cfg: Dictionary) -> Dictionary:
	return tree_cfg.get("minerals", {})


static func accepts(material_id: String, tree_cfg: Dictionary) -> bool:
	return material_id in cfg(tree_cfg).get("materials", [])


static func total_kg(t: LifeTree) -> float:
	var s := 0.0
	for m in t.minerals:
		s += float(t.minerals[m])
	return s


static func room_kg(t: LifeTree, tree_cfg: Dictionary) -> float:
	return maxf(0.0, float(cfg(tree_cfg).get("max_kg", 40.0)) - total_kg(t))


static func add(t: LifeTree, material_id: String, kg: float) -> void:
	t.minerals[material_id] = float(t.minerals.get(material_id, 0.0)) + kg
	t.mineral_in[material_id] = float(t.mineral_in.get(material_id, 0.0)) + kg


## Einbauwerte gewachsener Platten: dünner und mit weniger Schutz als von Hand eingebaute (life_tree.json → minerals).
static func inlay_cfg(ctx: LifeContext, tree_cfg: Dictionary) -> Dictionary:
	var c := cfg(tree_cfg)
	var i := BodyInlay.cfg(ctx)
	return i.merged({"thickness_m": float(c.get("thickness_m", 0.012)),
		"shield_per_hardness": float(i.get("shield_per_hardness", 1.0)) * float(c.get("shield_factor", 0.7))}, true)


## Fremdteile für den nächsten Keim: ein Material (nach seinem Anteil am Vorrat, fest aus dem Startwert), dann die Stellen in der
## Reihenfolge aus life_tree.json → minerals.slot_groups, soweit Vorrat und Körper (max_share der lebenden Masse) es zulassen.
## Eine Gruppe (beide Arme, beide Beine) kommt ganz oder gar nicht.
static func choose(t: LifeTree, plan: BodyPlan, seed_v: int, ctx: LifeContext, tree_cfg: Dictionary) -> Array:
	var out: Array = []
	var sum := total_kg(t)
	if sum <= 1e-9 or plan == null:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v * 40503 + 11
	var mats: Array = t.minerals.keys()
	mats.sort()
	var mat := str(mats.back())
	var x := rng.randf() * sum
	for m in mats:
		x -= float(t.minerals[m])
		if x <= 0.0:
			mat = str(m)
			break
	var cp := BodyPlan.from_dict(plan.to_dict(), null)
	if not cp["ok"]:
		return out
	var probe: BodyPlan = cp["plan"]
	var icfg := inlay_cfg(ctx, tree_cfg)
	var c := cfg(tree_cfg)
	var most := probe.total_mass(ctx.sim.materials) * float(c.get("max_share", 0.45))
	var left := float(t.minerals[mat])
	var used := 0.0
	for group in c.get("slot_groups", []):
		var add: Array = []
		var kg := 0.0
		for slot in group:
			var r := probe.attach_inlay(str(slot), mat, ctx.sim.materials, icfg)
			if r["ok"]:
				var m := probe.part_mass(str(r["id"]), ctx.sim.materials)
				kg += m
				add.append({"slot": str(slot), "material": mat, "kg": m})
		if add.size() < (group as Array).size() or kg > left or used + kg > most:
			continue
		left -= kg
		used += kg
		out.append_array(add)
	return out


## Legt die Menge für einen Keim zurück (verlässt den freien Vorrat, bleibt im Baum).
static func reserve(t: LifeTree, seedling: Dictionary, parts: Array) -> void:
	if parts.is_empty():
		return
	for p in parts:
		_change(t, str(p["material"]), -float(p["kg"]))
	seedling["inlays"] = parts


## Baut das Zurückgelegte in das fertige Jungwesen ein (vor Creature.refresh_body). Rückgabe: {Material: kg}.
static func build(t: LifeTree, seedling: Dictionary, cr: Creature, ctx: LifeContext, tree_cfg: Dictionary) -> Dictionary:
	var done := {}
	var icfg := inlay_cfg(ctx, tree_cfg)
	for p in seedling.get("inlays", []):
		var mat := str(p["material"])
		var r := cr.plan.attach_inlay(str(p["slot"]), mat, ctx.sim.materials, icfg)
		if not r["ok"]:
			_change(t, mat, float(p["kg"]))      # bleibt im Baum
			ctx.log_event("tree_inlay_failed", [cr.id], {"tree": t.id, "slot": p["slot"], "material": mat, "message": str(r["message"])}, "warning")
			continue
		done[mat] = float(done.get(mat, 0.0)) + float(p["kg"])
		t.mineral_out[mat] = float(t.mineral_out.get(mat, 0.0)) + float(p["kg"])
	return done


static func _change(t: LifeTree, mat: String, kg: float) -> void:
	var v := float(t.minerals.get(mat, 0.0)) + kg
	if v <= 1e-12:
		t.minerals.erase(mat)
	else:
		t.minerals[mat] = v


static func reserved(t: LifeTree) -> Dictionary:
	var out := {}
	for s in t.slots:
		for p in (s as Dictionary).get("inlays", []):
			out[str(p["material"])] = float(out.get(str(p["material"]), 0.0)) + float(p["kg"])
	return out


## Größter Buchungsfehler über alle Materialien [kg].
static func balance_err(t: LifeTree) -> float:
	var err := 0.0
	var res := reserved(t)
	var mats := {}
	for d in [t.minerals, t.mineral_in, t.mineral_out, res]:
		for m in d:
			mats[m] = true
	for m in mats:
		err = maxf(err, absf(float(t.minerals.get(m, 0.0)) + float(res.get(m, 0.0)) - float(t.mineral_in.get(m, 0.0)) + float(t.mineral_out.get(m, 0.0))))
	return err


## „Kupfer 3,2 kg, Stein 1,0 kg“
static func text(d: Dictionary, materials: MaterialRegistry) -> String:
	var L: Array = []
	var keys := d.keys()
	keys.sort()
	for m in keys:
		L.append("%s %s kg" % [AppearanceSystem.material_name(materials, str(m)), ("%.1f" % float(d[m])).replace(".", ",")])
	return ", ".join(L)
