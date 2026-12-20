class_name PlantViews
extends RefCounted
## Alpha 1.5 (AP10, Muss 3 „sichtbare Wachstumsstufen“, Plan E10): Darstellung der Pflanzendatensätze im Profil
## „kreislauf“. Die Pflanze ist die Quelle der Wahrheit; ihr Weltobjekt zeigt nur an:
##   - Größe nach der Lebensstufe (Keimling klein, reif voll), Farbe nach der Phase (Laubfall gelblich, Winterruhe kahl-braun,
##     tot grau, Pilz ohne Fruchtkörper flach);
##   - Standorte des Kartengenerators behalten ihr Modell; neue Pflanzen (gekeimt, Ausläufer, Sporen) bekommen ein Modell
##     ihres Aussehens erst in Sichtweite (`view_radius_m` um die Kamera), höchstens `max_nodes`; ferne Modelle werden abgebaut.
## Meshes werden je Art und Variante einmal erzeugt und geteilt.

const KIND_OF := {"P007": "bush", "P008": "bush", "P009": "mushroom_red", "P010": "mushroom_brown", "P011": "grass", "P012": "grass",
	"P013": "fern", "P017": "grass", "P018": "grass", "P019": "fern"}
const VARIANTS := 6
const TINTS := {"autumn": Color(1.0, 0.78, 0.42), "winter": Color(0.62, 0.52, 0.42), "dead": Color(0.42, 0.40, 0.38)}

var life: LifeSimulation
var root: Node3D
var view_radius_m: float = 45.0
var max_nodes: int = 2400        # Alpha 1.5.1: 700 → 2400 (Wildbestand: auf der Lichtung bis rund 1.700 Pflanzen)
var nodes: Dictionary = {}          # Pflanzen-ID → Node3D (eigene, neu erzeugte)
var spot_nodes: Dictionary = {}     # Pflanzen-ID → Node3D (Standort des Generators)
var _meshes: Dictionary = {}        # "kind:variante" → Mesh
var _mats: Dictionary = {}
var _bound: bool = false


func setup(p_life: LifeSimulation, parent: Node3D) -> void:
	life = p_life
	root = Node3D.new()
	root.name = "Pflanzenansicht"
	parent.add_child(root)


func eco() -> EcologySystem:
	var pm = life.modules.get_module("ecology.plants")
	return pm.eco if pm != null and pm.eco.enabled() else null


## Ordnet die Standort-Modelle ihren Pflanzendatensätzen zu (gleiche Lage).
func _bind_spots(e: EcologySystem) -> void:
	_bound = true
	var by_pos := {}
	for spot in life._plants_from_objects():
		var pos: Vector3 = spot["position"]
		by_pos[_key(pos)] = spot["node"]
	for fid in life.plant_nodes:
		if life.ctx.foods.has(fid):
			by_pos[_key((life.ctx.foods[fid] as FoodSource).position)] = life.plant_nodes[fid]
	for id in e.plants:
		var pl: Plant = e.plants[id]
		var n = by_pos.get(_key(pl.position), null)
		if n != null and is_instance_valid(n):
			spot_nodes[id] = n


## Modell einer Art: feste Zuordnung der Excel-Arten, sonst „model“ der Artentabelle (eigene Arten, Alpha 1.5.1).
static func kind_of(e: EcologySystem, sid: String) -> String:
	if KIND_OF.has(sid):
		return str(KIND_OF[sid])
	var m := str(e.species(sid).get("model", "")) if e != null else ""
	return m if PlantGenerator.KINDS.has(m) else ""


static func _key(p: Vector3) -> String:
	return "%d_%d" % [int(round(p.x * 100.0)), int(round(p.z * 100.0))]


## Je Aufruf (alle 0,5 s): Größe und Farbe aller sichtbaren Pflanzen, neue Modelle in Sichtweite, ferne abbauen.
func refresh(cam_target: Vector3) -> Dictionary:
	var e := eco()
	if e == null:
		return {"aktiv": false}
	if not _bound:
		_bind_spots(e)
	var made := 0
	var removed := 0
	# eigene Modelle: verwaiste und ferne abbauen
	for id in nodes.keys():
		var n: Node3D = nodes[id]
		var pl: Plant = e.plants.get(id, null)
		if pl == null or Vector2(pl.position.x - cam_target.x, pl.position.z - cam_target.z).length() > view_radius_m * 1.15:
			n.queue_free()
			nodes.erase(id)
			removed += 1
	for id in spot_nodes.keys():
		if not e.plants.has(id):
			var sn = spot_nodes[id]
			if is_instance_valid(sn):
				(sn as Node3D).visible = false      # Datensatz zerfallen: der Standort ist leer
			spot_nodes.erase(id)
	var cs := life.ctx.terrain.cell_size()
	for id in e.plants:
		var pl: Plant = e.plants[id]
		var n: Node3D = spot_nodes.get(id, null)
		if n == null:
			n = nodes.get(id, null)
		if n == null:
			if nodes.size() >= max_nodes or kind_of(e, pl.species) == "":
				continue
			if Vector2(pl.position.x - cam_target.x, pl.position.z - cam_target.z).length() > view_radius_m:
				continue
			n = _make_node(pl, cs)
			nodes[id] = n
			made += 1
		_style(n, pl, e)
	return {"aktiv": true, "eigene": nodes.size(), "standorte": spot_nodes.size(), "neu": made, "abgebaut": removed}


func _make_node(pl: Plant, cs: float) -> Node3D:
	var kind: String = kind_of(eco(), pl.species)
	var var_i := pl.id % VARIANTS
	var mk := "%s:%d" % [kind, var_i]
	if not _meshes.has(mk):
		var model := PlantGenerator.generate(kind, 1000 + var_i * 7919, PlantGenerator.height_for(kind, life.db), 0.05)
		var tmp := model.build_node(life.sim.materials, "vorlage", false)
		_meshes[mk] = (tmp.get_node("Netz") as MeshInstance3D).mesh
		tmp.free()
	var n := Node3D.new()
	n.name = "Pflanze_%d" % pl.id
	var mi := MeshInstance3D.new()
	mi.name = "Netz"
	mi.mesh = _meshes[mk]
	mi.material_override = MaterialVisuals.vertex_color_material()
	n.add_child(mi)
	var cx := int(pl.position.x / cs)
	var cz := int(pl.position.z / cs)
	var y := float(life.ctx.terrain.surface_height(cx, cz)) * cs
	n.position = Vector3(pl.position.x, y, pl.position.z)
	n.rotation.y = float(pl.id % 17) * 0.37
	root.add_child(n)
	return n


## Größe nach Lebensstufe, Farbe nach Phase.
func _style(n: Node3D, pl: Plant, e: EcologySystem) -> void:
	var sp := e.species(pl.species)
	var s := 1.0
	var tint := ""
	if str(sp.get("kind", "")) == EcologySystem.KIND_FUNGUS:
		var shown := pl.food_id != 0 and life.ctx.foods.has(pl.food_id) and (life.ctx.foods[pl.food_id] as FoodSource).amount_kg > 1e-4
		s = 1.0 if shown else 0.35
		if not pl.alive():
			tint = "dead"
	else:
		var f := clampf(e.size_fraction(pl, sp), 0.0, 1.0)
		s = 0.25 + 0.75 * pow(f, 1.0 / 3.0)
		if not pl.alive():
			tint = "dead"
		elif pl.dormant:
			tint = "winter"
			s *= 0.8
		elif pl.phase == "laubfall":
			tint = "autumn"
	n.scale = Vector3.ONE * s
	var mi := n.get_node_or_null("Netz") as MeshInstance3D
	if mi != null:
		mi.material_override = _mat(tint)


func _mat(tint: String) -> StandardMaterial3D:
	if tint == "":
		return MaterialVisuals.vertex_color_material()
	if not _mats.has(tint):
		var m := (MaterialVisuals.vertex_color_material() as StandardMaterial3D).duplicate() as StandardMaterial3D
		m.albedo_color = TINTS[tint]
		_mats[tint] = m
	return _mats[tint]


## Nächste Pflanze am Klickstrahl (Abstand zum Strahl höchstens max_d, auf Höhe der halben Pflanze). 0 = keine.
func pick(origin: Vector3, dir: Vector3, max_d: float = 0.6) -> int:
	var e := eco()
	if e == null:
		return 0
	var best := 0
	var bd := max_d
	var cs := life.ctx.terrain.cell_size()
	for id in e.plants:
		var pl: Plant = e.plants[id]
		var n: Node3D = spot_nodes.get(id, nodes.get(id, null))
		var base: Vector3 = n.position if n != null else Vector3(pl.position.x, float(life.ctx.terrain.surface_height(int(pl.position.x / cs), int(pl.position.z / cs))) * cs, pl.position.z)
		var c := base + Vector3(0, 0.5 * e.plant_height(pl) if pl.leaf + pl.wood > 0.0 else 0.15, 0)
		var t := (c - origin).dot(dir)
		if t < 0.0:
			continue
		var d := (origin + dir * t).distance_to(c)
		if d < bd:
			bd = d
			best = id
	return best


func clear() -> void:
	for id in nodes:
		if is_instance_valid(nodes[id]):
			(nodes[id] as Node3D).queue_free()
	nodes.clear()
	spot_nodes.clear()
	_bound = false
