class_name TreeViews
extends RefCounted
## Alpha 1.6 (Prompt 7 §8 „Keimling sichtbar“, §16): Darstellung der Lebensbaum-Datensätze im Profil „kreislauf“.
##   - Keimlinge an den Entwicklungsplätzen: das Modell des festgelegten Bauplans (Körpergenerator), klein und wachsend
##     (Größe nach dem Anteil an der Zielmasse, Kubikwurzel), am späteren Freigabeort; pausierte Keimlinge bräunlich;
##   - gegründete Bäume: eigenes Baummodell (TreeGenerator) am Standort.
## Nur Anzeige: die Datensätze in LifeTreeModule sind die Quelle der Wahrheit.

var life: LifeSimulation
var root: Node3D
var seedlings: Dictionary = {}     # "baum:platz:startwert" → Node3D
var tree_nodes: Dictionary = {}    # Baum-Nr. → Node3D (nur gegründete Bäume)


func setup(p_life: LifeSimulation, parent: Node3D) -> void:
	life = p_life
	root = Node3D.new()
	root.name = "Baumansicht"
	parent.add_child(root)


func refresh() -> Dictionary:
	var tm = life.ctx.life_trees
	if tm == null or not tm.enabled:
		return {"aktiv": false}
	var keep := {}
	for t in tm.trees:
		var tr: LifeTree = t
		if tr.founded_by != 0 and not tree_nodes.has(tr.id):
			var model := TreeGenerator.generate(int(life.world.world_seed) + 7 + tr.id * 131, {"height_m": 5.0, "voxel_size": 0.2,
				"leaf_color": life.db.palette_color("F001", Color("#2E7D32")).lightened(0.2)})
			var n := model.build_node(life.sim.materials, tr.label, false)
			n.position = tr.position
			root.add_child(n)
			tree_nodes[tr.id] = n
		for i in tr.slots.size():
			var s: Dictionary = tr.slots[i]
			if s.is_empty():
				continue
			var key := "%d:%d:%d" % [tr.id, i, int(s["seed"])]
			keep[key] = true
			var node: Node3D = seedlings.get(key, null)
			if node == null:
				var plan := CreatureGenerator.build_plan(s["genes"], int(s["seed"]), life.db)
				node = CreatureGenerator.build_view(plan, life.sim.materials, float(life.db.generator_parameter("voxel_groesse", 0.1)) * 0.5)
				node.name = "Keimling_%s" % key
				node.position = ReproductionSystem.release_position(tr, life.ctx, i)
				root.add_child(node)
				seedlings[key] = node
			var frac := clampf(float(s["dm"]) / maxf(1e-9, float(s["target_dm"])), 0.0, 1.0)
			node.scale = Vector3.ONE * (0.12 + 0.88 * pow(frac, 1.0 / 3.0))
			node.set_meta("paused", str(s.get("status", "")).begins_with("pausiert"))
	for k in seedlings.keys():
		if not keep.has(k):
			var nd: Node3D = seedlings[k]
			if is_instance_valid(nd):
				nd.queue_free()
			seedlings.erase(k)
	return {"aktiv": true, "keimlinge": seedlings.size(), "baeume": tree_nodes.size()}
