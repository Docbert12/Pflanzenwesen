class_name AnimalViews
extends RefCounted
## Alpha 1.9 (Plan 1.9 AP8): Darstellung der Tiere und Kadaver. Das Tier (Körperbauplan) ist die Quelle der Wahrheit:
## jeder vorhandene Körperteil wird ein einfaches Netz (Quader, Ellipsoid, Zylinder) mit seiner Größe am Anschlusspunkt.
## Neu gebaut nur bei einer Körperänderung (body_version); sonst folgen Lage und Blickrichtung. Beine schwingen beim Gehen
## (nur Anzeige, die Lage bestimmt die Simulation). Tiere in einer Herde der Fernsimulation und Tiere außerhalb von
## view_radius_m werden nicht gezeigt; Kadaver als flacher Körper mit Farbe nach dem Rest.

var life: LifeSimulation
var root: Node3D
var view_radius_m: float = 60.0
var nodes: Dictionary = {}         # Tier-ID → {node, version, legs}
var carcass_nodes: Dictionary = {} # Kadaver-ID → Node3D
var _mats: Dictionary = {}
var _phase: float = 0.0
const COLORS := {"herbivore": Color(0.62, 0.48, 0.32), "omnivore": Color(0.45, 0.36, 0.28), "carnivore": Color(0.30, 0.30, 0.34)}


func setup(p_life: LifeSimulation, parent: Node3D) -> void:
	life = p_life
	root = Node3D.new()
	root.name = "Tieransicht"
	parent.add_child(root)


func _mat(c: Color) -> StandardMaterial3D:
	var k := c.to_html()
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.9
		_mats[k] = m
	return _mats[k]


func _mesh_for(p: Dictionary) -> Mesh:
	var sz: Array = p["size"]
	var v := Vector3(float(sz[0]), float(sz[1]), float(sz[2]))
	match str(p.get("shape", "box")):
		"ellipsoid":
			var sm := SphereMesh.new()
			sm.radius = 0.5
			sm.height = 1.0
			sm.radial_segments = 10
			sm.rings = 6
			return sm
		"cylinder":
			var cm := CylinderMesh.new()
			cm.top_radius = 0.5
			cm.bottom_radius = 0.5
			cm.height = 1.0
			cm.radial_segments = 8
			return cm
	return BoxMesh.new()


func _build(a: Animal, col: Color) -> Dictionary:
	var n := Node3D.new()
	n.name = "Tier_%d" % a.id
	var legs: Array = []
	var anchors := {"": n}
	for pid in a.plan.order:
		var p: Dictionary = a.plan.parts[pid]
		if not a.plan.is_present(pid):
			continue
		var par: Node3D = anchors.get(str(p["parent"]), n)
		var joint := Node3D.new()
		var at: Array = p["attach"]
		joint.position = Vector3(float(at[0]), float(at[1]), float(at[2]))
		if p.has("rot"):
			var r: Array = p["rot"]
			joint.rotation = Vector3(float(r[0]), float(r[1]), float(r[2]))
		par.add_child(joint)
		var mi := MeshInstance3D.new()
		mi.mesh = _mesh_for(p)
		var sz: Array = p["size"]
		mi.scale = Vector3(float(sz[0]), float(sz[1]), float(sz[2]))
		if str(p.get("extent", "")) == "down":
			mi.position = Vector3(0, -float(sz[1]) * 0.5, 0)
		elif str(p.get("extent", "")) == "up":
			mi.position = Vector3(0, float(sz[1]) * 0.5, 0)
		elif str(p.get("extent", "")) == "back":
			mi.position = Vector3(0, 0, -float(sz[2]) * 0.5)
		var c := col
		if str(p["type"]) == "horn":
			c = Color(0.75, 0.68, 0.5)
		elif str(p["type"]) == "head":
			c = col.darkened(0.1)
		mi.material_override = _mat(c)
		joint.add_child(mi)
		anchors[pid] = joint
		if str(p["type"]) == "leg_upper":
			legs.append(joint)
	root.add_child(n)
	return {"node": n, "version": a.body_version, "legs": legs}


## Jedes Bild: Lage, Richtung, Gangbewegung; neu bauen bei Körperänderung. center = Kamerapunkt.
func sync(center: Vector3, delta: float) -> void:
	var ctx := life.ctx
	var sys: AnimalSystem = ctx.animals_sys
	if sys == null or not sys.enabled:
		return
	_phase += delta * 6.0
	var seen := {}
	for id in sys.living_ids():
		var a: Animal = ctx.animals[id]
		if not a.alive or a.herd_id != 0 or ctx.distance_xz(a.position, center) > view_radius_m:
			continue
		seen[id] = true
		var e: Dictionary = nodes.get(id, {})
		if e.is_empty() or int(e["version"]) != a.body_version:
			if not e.is_empty():
				(e["node"] as Node3D).queue_free()
			e = _build(a, COLORS.get(str(sys.species(a.species_id).get("diet", "herbivore")), Color(0.5, 0.4, 0.3)))
			nodes[id] = e
		var n: Node3D = e["node"]
		n.position = a.position
		n.rotation.y = a.heading
		var sw := sin(_phase * maxf(0.5, a.speed_now)) * clampf(a.speed_now, 0.0, 1.0) * 0.5
		var k := 0
		for leg in e["legs"]:
			(leg as Node3D).rotation.x = sw * (1.0 if k % 2 == 0 else -1.0)
			k += 1
	for id in nodes.keys():
		if not seen.has(id):
			(nodes[id]["node"] as Node3D).queue_free()
			nodes.erase(id)
	# Kadaver
	var cseen := {}
	for cid in sys.carcasses:
		var c: Carcass = sys.carcasses[cid]
		if ctx.distance_xz(c.position, center) > view_radius_m:
			continue
		cseen[cid] = true
		var cn: Node3D = carcass_nodes.get(cid, null)
		var frac := clampf(c.remaining_kg() / maxf(0.01, c.mass_kg), 0.05, 1.0)
		if cn == null:
			cn = MeshInstance3D.new()
			(cn as MeshInstance3D).mesh = SphereMesh.new()
			root.add_child(cn)
			carcass_nodes[cid] = cn
		var L := pow(c.mass_kg / 1059.7, 1.0 / 3.0) * 2.0
		cn.position = c.position + Vector3(0, L * 0.08, 0)
		cn.scale = Vector3(L * 0.5, L * 0.18 * frac, L)
		(cn as MeshInstance3D).material_override = _mat(Color(0.45, 0.2, 0.15).lerp(Color(0.85, 0.82, 0.75), 1.0 - frac))
	for cid in carcass_nodes.keys():
		if not cseen.has(cid):
			carcass_nodes[cid].queue_free()
			carcass_nodes.erase(cid)


## Tier unter einem Strahl (Auswahl mit der Maus). Rückgabe ID oder 0.
func pick(origin: Vector3, dir: Vector3) -> int:
	var best := 0
	var bd := 1e9
	for id in nodes:
		var a: Animal = life.ctx.animals.get(id, null)
		if a == null:
			continue
		var c := a.position + Vector3(0, AnimalBody.height_m(a.plan) * 0.7, 0)
		var t := (c - origin).dot(dir)
		if t < 0.0:
			continue
		var d := (origin + dir * t).distance_to(c)
		if d < maxf(0.4, AnimalBody.length_m({"size_cm": 100.0}, 1.0, {}) * 0.3) and t < bd:
			best = id
			bd = t
	return best
