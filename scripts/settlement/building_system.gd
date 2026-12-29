class_name BuildingSystem
extends RefCounted
## Alpha 1.12 (Prompt 9 §6–8, §10; Plan S3–S8): Bauen aus echten Bauteilen nach im Code unterstützten, parametrisierten
## Bauplänen (data/config/settlement.json → blueprints): Plätze je Rolle (Pfosten, Riegel, Balken, Ablage, Dach, Marker)
## und Verbindungen (joints) zwischen zwei Plätzen mit einer Schnur. Teile bleiben Weltobjekte; das Bauwerk führt Verweise.
## Abstützung: Riegel/Balken nur auf gesetzten Pfosten, Ablage/Dach nur auf gebundenen Riegeln/Balken.
## Funktion nur aus dem Gebauten (evaluate): Lagerfläche und Tragkraft, überdachte Fläche (Regen erreicht ein Feuer darunter
## nicht – Regen und Löschen sind simuliert), Zaun sperrt die Spalten zwischen gebundenen Pfosten (Wegsuche), die Öffnung bleibt.

static func scfg(ctx: LifeContext) -> Dictionary:
	return ctx.db.config("settlement") if ctx.db != null else {}


static func is_blueprint(ctx: LifeContext, name: String) -> bool:
	return scfg(ctx).get("blueprints", {}).has(name) and not name.begins_with("_")


static func bp(ctx: LifeContext, name: String) -> Dictionary:
	return scfg(ctx).get("blueprints", {}).get(name, {})


static func role_of(ctx: LifeContext, s: Structure, i: int) -> String:
	return str(s.slots[i].get("role", "")) if i >= 0 and i < s.slots.size() else ""


## Partner-Plätze eines Platzes über die Verbindungen des Bauplans.
static func joints_of(ctx: LifeContext, s: Structure, i: int) -> Array:
	var out: Array = []
	var js: Array = bp(ctx, s.blueprint).get("joints", [])
	for k in js.size():
		var j: Array = js[k]
		if int(j[0]) == i or int(j[1]) == i:
			out.append(k)
	return out


static func joint_done(s: Structure, k: int) -> bool:
	for j in s.joints:
		if int(j.get("joint", -1)) == k and not bool(j.get("broken", false)):
			return true
	return false


static func create_site(ctx: LifeContext, blueprint: String, pos: Vector3, heading: float, initiator: int, origin: String, label: String = "") -> Structure:
	var b := bp(ctx, blueprint)
	if b.is_empty():
		return null
	var s := Structure.new()
	s.blueprint = blueprint
	s.label = label if label != "" else str(b.get("label", blueprint))
	s.position = pos
	s.heading = heading
	s.initiator = initiator
	s.origin = origin
	s.created_t = ctx.now()
	for sl in b.get("slots", []):
		s.slots.append({"local": (sl["local"] as Array).duplicate(), "part_id": 0, "role": str(sl["role"])})
	s.id = ctx.sim.add_entity(s, "structure")
	ctx.structures[s.id] = s
	s.add_history(ctx.now(), "Baustelle angelegt (%s)" % origin)
	ctx.log_event("structure_site_created", [s.id, initiator] if initiator != 0 else [s.id], {"blueprint": blueprint, "origin": origin, "slots": s.slots.size()})
	ctx.publish({"type": "site_marked", "actor": initiator, "target": 0, "position": pos,
		"consequences": {"structure": s.id, "blueprint": blueprint, "plätze": s.slots.size()}, "visibility_m": 10.0})
	return s


## Eignung eines Stücks für einen Platz nach seiner Rolle. Ohne Seiteneffekte.
static func check_part(ctx: LifeContext, s: Structure, i: int, piece_id: int) -> ActionResult:
	var role := role_of(ctx, s, i)
	var rc: Dictionary = scfg(ctx).get("roles", {}).get(role, {})
	if rc.is_empty():
		return ActionResult.fail("bad_slot", "Platz %d hat keine bekannte Rolle." % (i + 1))
	if ctx.assemblies.has(piece_id):
		return ActionResult.fail("unsuitable_part", "Ein zusammengesetzter Gegenstand ist kein Bauteil (%s)." % role)
	var p: MaterialPiece = ctx.material_pieces.get(piece_id, null)
	if p == null:
		return ActionResult.fail("target_lost", "Stück #%d fehlt." % piece_id)
	if not p.material_id in rc.get("materials", []):
		return ActionResult.fail("unsuitable_material", "%s passt nicht als %s (verlangt: %s)." % [p.material_id, role, ", ".join(rc.get("materials", []))])
	if not p.shape in rc.get("shapes", []):
		return ActionResult.fail("unsuitable_shape", "Form %s passt nicht als %s (verlangt: %s)." % [p.shape, role, ", ".join(rc.get("shapes", []))])
	if rc.has("min_len_m") and p.dims_m.x < float(rc["min_len_m"]):
		return ActionResult.fail("too_short", "#%d ist zu kurz als %s (%.2f m < %.2f m)." % [piece_id, role, p.dims_m.x, float(rc["min_len_m"])])
	if rc.has("min_d_m") and minf(p.dims_m.y, p.dims_m.z) < float(rc["min_d_m"]):
		return ActionResult.fail("too_thin", "#%d ist zu dünn als %s (%.0f mm < %.0f mm)." % [piece_id, role, minf(p.dims_m.y, p.dims_m.z) * 1000.0, float(rc["min_d_m"]) * 1000.0])
	if rc.has("min_area_m2") and p.dims_m.x * p.dims_m.y < float(rc["min_area_m2"]):
		return ActionResult.fail("too_small", "#%d ist zu klein als %s (%.2f m² < %.2f m²)." % [piece_id, role, p.dims_m.x * p.dims_m.y, float(rc["min_area_m2"])])
	if rc.has("min_kg") and p.mass_kg < float(rc["min_kg"]):
		return ActionResult.fail("too_small", "#%d ist zu leicht als %s." % [piece_id, role])
	if rc.has("max_kg") and p.mass_kg > float(rc["max_kg"]):
		return ActionResult.fail("too_big", "#%d ist zu schwer als %s – erst zerkleinern." % [piece_id, role])
	if p.temperature_k() > 333.0 or p.liquid_fraction() > 0.0:
		return ActionResult.fail("too_hot", "#%d ist zu heiß." % piece_id)
	# Alpha 1.18: Rollen (Scheiben mit Loch), Seile (Reißkraft, Länge), Plattformen (Standfläche)
	if bool(rc.get("wheel", false)) and (ctx.mechanics == null or not ctx.mechanics.is_sheave(p)):
		return ActionResult.fail("no_sheave", "#%d ist keine Scheibe mit einem Loch in der Mitte." % piece_id)
	if rc.has("kinds") and not str(p.lithic.get("kind", "")) in rc["kinds"]:
		return ActionResult.fail("unsuitable_part", "#%d ist kein Seil." % piece_id)
	if rc.has("min_n") and float(p.lithic.get("break_n", 0.0)) * (1.0 - p.wear) < float(rc["min_n"]):
		return ActionResult.fail("too_weak", "#%d ist zu schwach als %s (%.0f N < %.0f N)." % [piece_id, role, float(p.lithic.get("break_n", 0.0)) * (1.0 - p.wear), float(rc["min_n"])])
	if rc.has("min_rope_m") and FiberSystem.length_of(p) < maxf(float(rc["min_rope_m"]), ctx.mechanics.rope_need_m(s) if ctx.mechanics != null else 0.0):
		return ActionResult.fail("too_short", "#%d ist zu kurz als Seil (%.1f m, nötig %.1f m)." % [piece_id, FiberSystem.length_of(p), maxf(float(rc["min_rope_m"]), ctx.mechanics.rope_need_m(s) if ctx.mechanics != null else 0.0)])
	if rc.has("min_deck_m2") and MechanicsSystem.deck_m2(p) < float(rc["min_deck_m2"]):
		return ActionResult.fail("too_small", "#%d ist als Plattform zu klein (%.2f m²)." % [piece_id, MechanicsSystem.deck_m2(p)])
	for nd in rc.get("needs", []):
		if not _role_bound(ctx, s, str(nd)):
			return ActionResult.fail("no_support", "Erst muss der %s gesetzt und gebunden sein." % str(nd).capitalize())
	# Alpha 1.13: Tonteile müssen getrocknet sein; gerissene und geplatzte taugen nicht
	if rc.has("max_water") and ClaySystem.is_body(p):
		if float(p.lithic.get("water", 0.0)) > float(rc["max_water"]):
			return ActionResult.fail("too_wet", "#%d ist noch zu feucht als %s (%.0f %% > %.0f %%) – erst trocknen lassen." % [piece_id, role, float(p.lithic.get("water", 0.0)) * 100.0, float(rc["max_water"]) * 100.0])
		if bool(p.lithic.get("cracked", false)):
			return ActionResult.fail("cracked", "#%d ist gerissen." % piece_id)
	# Alpha 1.13: Mauersteine nur auf gesetzten Steinen der Reihe darunter
	if role == "mauerstein":
		var my_y := float((s.slots[i]["local"] as Array)[1])
		for k3 in joints_of(ctx, s, i):
			var j3: Array = bp(ctx, s.blueprint)["joints"][k3]
			var o3 := int(j3[0]) if int(j3[1]) == i else int(j3[1])
			if float((s.slots[o3]["local"] as Array)[1]) < my_y - 1e-6 and int(s.slots[o3].get("part_id", 0)) == 0:
				return ActionResult.fail("no_support", "Keine Abstützung: erst den Stein darunter (Platz %d) setzen." % (o3 + 1))
	# Abstützung: Riegel/Balken nur auf gesetzten Pfosten; Ablage/Dach nur auf gebundenen Riegeln/Balken
	if role in ["riegel", "balken", "ausleger"]:
		for k in joints_of(ctx, s, i):
			var j: Array = bp(ctx, s.blueprint)["joints"][k]
			var other := int(j[0]) if int(j[1]) == i else int(j[1])
			if int(s.slots[other].get("part_id", 0)) == 0:
				return ActionResult.fail("no_support", "Keine Abstützung: erst den %s (Platz %d) setzen." % [role_of(ctx, s, other), other + 1])
	if role in ["ablage", "dach"]:
		var need := "riegel" if role == "ablage" else "balken"
		var ok_n := 0
		for k2 in s.slots.size():
			if role_of(ctx, s, k2) == need and int(s.slots[k2].get("part_id", 0)) != 0:
				var all_bound := true
				for jk in joints_of(ctx, s, k2):
					if not joint_done(s, jk):
						all_bound = false
				if all_bound:
					ok_n += 1
		if ok_n < 2:
			return ActionResult.fail("no_support", "Keine tragende Auflage: zwei %s müssen gesetzt und gebunden sein (%d)." % [need, ok_n])
	return ActionResult.success()


## Nächster freier Platz, dessen Abstützung erfüllt wäre (für Planung und Aufgaben); −1 wenn keiner.
static func next_buildable(ctx: LifeContext, s: Structure, role_filter: String = "") -> int:
	for i in s.slots.size():
		if int(s.slots[i].get("part_id", 0)) != 0:
			continue
		if role_filter != "" and role_of(ctx, s, i) != role_filter:
			continue
		if buildable(ctx, s, i):
			return i
	return -1


## Freier Platz mit erfüllter Abstützung.
static func buildable(ctx: LifeContext, s: Structure, i: int) -> bool:
	if i < 0 or i >= s.slots.size() or int(s.slots[i].get("part_id", 0)) != 0:
		return false
	if true:
		var role := role_of(ctx, s, i)
		var supported := true
		if role in ["riegel", "balken", "ausleger"]:
			for k in joints_of(ctx, s, i):
				var j: Array = bp(ctx, s.blueprint)["joints"][k]
				var other := int(j[0]) if int(j[1]) == i else int(j[1])
				if int(s.slots[other].get("part_id", 0)) == 0:
					supported = false
		elif role in ["ablage", "dach"]:
			var need := "riegel" if role == "ablage" else "balken"
			var ok_n := 0
			for k2 in s.slots.size():
				if role_of(ctx, s, k2) == need and int(s.slots[k2].get("part_id", 0)) != 0:
					var all_bound := true
					for jk in joints_of(ctx, s, k2):
						if not joint_done(s, jk):
							all_bound = false
					if all_bound:
						ok_n += 1
			supported = ok_n >= 2
		for nd in scfg(ctx).get("roles", {}).get(role, {}).get("needs", []):          # Alpha 1.18
			supported = supported and _role_bound(ctx, s, str(nd))
		return supported
	return false


## Alpha 1.18: Sind alle Teile dieser Rolle gesetzt und mit ihren Pfosten verbunden?
static func _role_bound(ctx: LifeContext, s: Structure, role: String) -> bool:
	for i in s.slots.size():
		if role_of(ctx, s, i) != role:
			continue
		if int(s.slots[i].get("part_id", 0)) == 0:
			return false
		for jk in joints_of(ctx, s, i):
			if not joint_done(s, jk):
				return false
	return true


## Alpha 1.18: Hängt der Platz über der Tiefe (Seil, Rolle, Plattform eines Hebewerks)? Dann zählt die Höhe vom Rand aus, nicht vom Boden darunter.
static func slot_over(ctx: LifeContext, s: Structure, i: int) -> bool:
	var sl: Array = bp(ctx, s.blueprint).get("slots", [])
	return i >= 0 and i < sl.size() and bool(sl[i].get("over", false))


## Alpha 1.18: Lage eines verbauten Teils für die Darstellung. Pfosten stehen, Riegel und Balken liegen auf ihren Pfosten, alles dreht sich mit dem
## Bauwerk. Stabmodelle liegen entlang +x mit dem Ursprung in der Mitte der Unterseite.
static func part_transform(ctx: LifeContext, s: Structure, i: int) -> Transform3D:
	var mp: MaterialPiece = ctx.material_pieces.get(int(s.slots[i].get("part_id", 0)), null)
	if mp == null:
		return Transform3D.IDENTITY
	var yaw := Basis(Vector3.UP, s.heading)
	var role := role_of(ctx, s, i)
	var up := Basis(Vector3.UP, Vector3(-1, 0, 0), Vector3(0, 0, 1))          # +x zeigt nach oben
	match role:
		"pfosten", "pfosten_hoch":
			return Transform3D(yaw * up, mp.position + Vector3(0, mp.dims_m.x * 0.5, 0))
		"riegel", "balken", "ausleger":
			var ends: Array = []
			for k in joints_of(ctx, s, i):
				var j: Array = bp(ctx, s.blueprint)["joints"][k]
				ends.append(StructureSystem.slot_world(s, int(j[0]) if int(j[1]) == i else int(j[1])))
			if ends.size() >= 2:
				var d: Vector3 = ends[1] - ends[0]
				if Vector2(d.x, d.z).length() > 0.05:
					return Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x)), mp.position)
		"trommel":
			return Transform3D(yaw * Basis(Vector3.UP, PI * 0.5), mp.position)
		"kurbel":
			return Transform3D(yaw * up, mp.position)
		"rolle":
			return Transform3D(yaw * Basis(Vector3(1, 0, 0), PI * 0.5), mp.position + Vector3(0, mp.dims_m.y * 0.5, 0))
	return Transform3D(yaw, mp.position)


## Offene Verbindung: beide Teile gesetzt, noch nicht gebunden. −1 wenn keine.
static func next_joint(ctx: LifeContext, s: Structure) -> int:
	var js: Array = bp(ctx, s.blueprint).get("joints", [])
	for k in js.size():
		var j: Array = js[k]
		if joint_done(s, k):
			continue
		if int(s.slots[int(j[0])].get("part_id", 0)) != 0 and int(s.slots[int(j[1])].get("part_id", 0)) != 0:
			return k
	return -1


static func joint_world(ctx: LifeContext, s: Structure, k: int) -> Vector3:
	var j: Array = bp(ctx, s.blueprint)["joints"][k]
	return (StructureSystem.slot_world(s, int(j[0])) + StructureSystem.slot_world(s, int(j[1]))) * 0.5


## Alpha 1.18: wo die Schnur einer Verbindung wirklich sitzt (Darstellung): am Pfosten in der Höhe des Balkens.
static func joint_place(ctx: LifeContext, s: Structure, k: int) -> Vector3:
	var j: Array = bp(ctx, s.blueprint)["joints"][k]
	var a := StructureSystem.slot_world(s, int(j[0]))
	var b := StructureSystem.slot_world(s, int(j[1]))
	var post := a if role_of(ctx, s, int(j[0])) in ["pfosten", "pfosten_hoch"] else (b if role_of(ctx, s, int(j[1])) in ["pfosten", "pfosten_hoch"] else (a + b) * 0.5)
	return Vector3(post.x, maxf(a.y, b.y) - 0.02, post.z)


## Teil gesetzt (StructureSystem.place ruft das für Baupläne aus settlement.json).
static func placed(ctx: LifeContext, s: Structure, i: int, p: MaterialPiece) -> void:
	var w := StructureSystem.slot_world(s, i)
	var l: Array = s.slots[i]["local"]
	var gy := w.y
	if ctx.nav != null and ctx.nav.in_bounds(ctx.nav.world_to_col(w)):
		gy = ctx.nav.stand_y(ctx.nav.world_to_col(w), w.y)
	if slot_over(ctx, s, i):
		gy = s.position.y                  # Alpha 1.18
	p.position = Vector3(w.x, gy + float(l[1]) + 0.01, w.z)
	after_change(ctx, s)


## Verbinden: Schnur (Reißkraft ≥ joint.min_n) wird Teil des Bauwerks.
static func bind(ctx: LifeContext, s: Structure, k: int, cord_id: int, actor_id: int) -> Dictionary:
	var jc: Dictionary = scfg(ctx).get("joint", {})
	var js: Array = bp(ctx, s.blueprint).get("joints", [])
	if k < 0 or k >= js.size():
		return {"ok": false, "code": "bad_joint", "message": "keine solche Verbindung"}
	if joint_done(s, k):
		return {"ok": false, "code": "done", "message": "schon gebunden"}
	var j: Array = js[k]
	if int(s.slots[int(j[0])].get("part_id", 0)) == 0 or int(s.slots[int(j[1])].get("part_id", 0)) == 0:
		return {"ok": false, "code": "no_parts", "message": "beide Teile müssen gesetzt sein"}
	var cord: MaterialPiece = ctx.material_pieces.get(cord_id, null)
	var mortar := str(bp(ctx, s.blueprint).get("joint_binding", "")) == "moertel"
	var hold := 0.0
	if mortar:
		# Alpha 1.13: Mauerfuge mit Kalkmörtel (mindestens mortar_min_kg); Haltekraft wächst mit dem Erhärten (LimeSystem)
		if cord == null or cord.material_id != "lime_mortar" or cord.assembly_id != 0 or cord.structure_id != 0:
			return {"ok": false, "code": "no_mortar", "message": "kein freier Kalkmörtel"}
		if cord.mass_kg < float(jc.get("mortar_min_kg", 0.15)):
			return {"ok": false, "code": "too_little_mortar", "message": "zu wenig Mörtel (%.2f kg < %.2f kg)" % [cord.mass_kg, float(jc.get("mortar_min_kg", 0.15))]}
		hold = LimeSystem.hold_n(ctx, cord)
	else:
		if cord == null or str(cord.lithic.get("kind", "")) not in ["cord", "yarn"] or cord.assembly_id != 0 or cord.structure_id != 0:
			return {"ok": false, "code": "no_cord", "message": "keine freie Schnur"}
		hold = float(cord.lithic.get("break_n", 0.0)) * (1.0 - cord.wear)
		if hold < float(jc.get("min_n", 80.0)):
			return {"ok": false, "code": "weak_connection", "message": "Schnur zu schwach für diese Verbindung (%.0f N < %.0f N)" % [hold, float(jc.get("min_n", 80.0))]}
	var w := joint_world(ctx, s, k)
	if cord.carrier_id != 0:
		var holder := ctx.creature(cord.carrier_id)
		if holder != null and holder.held_object_id == cord.id:
			holder.held_object_id = 0
			holder.hold_mode = ""
	cord.carrier_id = 0
	cord.position = w
	cord.structure_id = s.id
	cord.role = "bindung"
	s.joints.append({"joint": k, "cord": cord.id, "hold_n": snappedf(hold, 0.01), "by": actor_id, "t": snappedf(ctx.now(), 0.1)})
	s.add_history(ctx.now(), "Verbindung %d mit Schnur #%d (%.0f N) von #%d" % [k + 1, cord.id, hold, actor_id])
	after_change(ctx, s)
	ctx.publish({"type": "parts_bound", "actor": actor_id, "target": 0, "position": w,
		"consequences": {"structure": s.id, "joint": k + 1, "cord": cord.id, "hold_n": snappedf(hold, 0.1)}, "visibility_m": 8.0})
	return {"ok": true, "message": "Verbindung %d gebunden (hält %.0f N)" % [k + 1, hold]}


## Nach jeder Änderung: Status, Lagerplatz, Zaun-Spalten.
static func after_change(ctx: LifeContext, s: Structure) -> void:
	var complete := StructureSystem.next_free_slot(s) == -1 and next_joint(ctx, s) == -1 and _all_joints(ctx, s)
	var broken := false
	for j in s.joints:
		if bool(j.get("broken", false)):
			broken = true
	s.status = "beschädigt" if broken else ("fertig" if complete else ("im Bau" if s.filled() > 0 else "geplant"))
	var b := bp(ctx, s.blueprint)
	if complete and bool(b.get("creates_storage", false)) and s.storage_id == 0:
		var sz: Array = b.get("size_m", [2.0, 2.0])
		var center := StructureSystem.slot_world(s, 0) + Vector3(float(sz[0]) * 0.5, 0, float(sz[1]) * 0.5).rotated(Vector3.UP, -s.heading)
		var st := StorageSystem.create(ctx, center, Vector2(float(sz[0]), float(sz[1])), "Lagerplatz (Bauwerk #%d)" % s.id, "gebaut", s.initiator)
		if st != null:
			s.storage_id = st.id
	if s.blueprint == "zaun":
		update_fence(ctx, s)
	if b.has("lift") and ctx.mechanics != null:
		ctx.mechanics.on_lift_changed(s)          # Alpha 1.18


static func _all_joints(ctx: LifeContext, s: Structure) -> bool:
	var js: Array = bp(ctx, s.blueprint).get("joints", [])
	for k in js.size():
		if not joint_done(s, k):
			return false
	return true


## Zaun: Spalten zwischen zwei Pfosten, deren Riegel an beiden Pfosten gebunden ist, sind gesperrt (für Wesen und Tiere).
## Die Öffnung (gaps) bleibt frei. Gesperrt werden nur Spalten, die vorher frei waren (fence_cols merkt sie).
static func update_fence(ctx: LifeContext, s: Structure) -> void:
	var nav: NavigationService = ctx.nav
	if nav == null:
		return
	for i in s.fence_cols:
		if int(i) >= 0 and int(i) < nav.blocked.size():
			nav.blocked[int(i)] = 0
	var cols: Array = []
	var b := bp(ctx, s.blueprint)
	var js: Array = b.get("joints", [])
	for ri in s.slots.size():
		if role_of(ctx, s, ri) != "riegel" or int(s.slots[ri].get("part_id", 0)) == 0:
			continue
		var posts: Array = []
		var ok := true
		for k in js.size():
			var j: Array = js[k]
			if int(j[1]) == ri or int(j[0]) == ri:
				if not joint_done(s, k):
					ok = false
				posts.append(int(j[0]) if int(j[1]) == ri else int(j[1]))
		if not ok or posts.size() < 2:
			continue
		var a := StructureSystem.slot_world(s, int(posts[0]))
		var c := StructureSystem.slot_world(s, int(posts[1]))
		var n := int(ceil(a.distance_to(c) / (nav.cell * 0.5))) + 1
		for t in n + 1:
			var q := a.lerp(c, float(t) / float(n))
			var col := nav.world_to_col(q)
			if nav.in_bounds(col):
				var idx := col.x + nav.w * col.y
				if nav.blocked[idx] == 0 and not idx in cols:
					cols.append(idx)
	for idx in cols:
		nav.blocked[int(idx)] = 1
	s.fence_cols = cols
	nav.invalidate_all()


## Last auf einem Lagergestell: übersteigt sie die schwächste Verbindung, reißt sie – die Last fällt herunter.
static func check_load(ctx: LifeContext, s: Structure) -> Dictionary:
	if s.blueprint != "lagergestell" or s.storage_id == 0 and s.shelf_items.is_empty():
		return {"ok": true}
	var load := 0.0
	for id in s.shelf_items:
		load += ConstructionSystem.mass_of(ctx, int(id)) if not ctx.items.has(int(id)) else (ctx.items[int(id)] as FoodItem).mass_kg
	var cap := capacity_kg(ctx, s)
	if load <= cap:
		return {"ok": true, "load_kg": load, "capacity_kg": cap}
	var weakest := -1
	var wh := INF
	for q in s.joints.size():
		var j: Dictionary = s.joints[q]
		if not bool(j.get("broken", false)) and float(j["hold_n"]) < wh:
			wh = float(j["hold_n"])
			weakest = q
	if weakest >= 0:
		s.joints[weakest]["broken"] = true
		var cord: MaterialPiece = ctx.material_pieces.get(int(s.joints[weakest]["cord"]), null)
		if cord != null:
			cord.damage = 1.0
			cord.label = "zerrissene Schnur"
	var k := 0
	for id in s.shelf_items:
		var p := s.position + Vector3(0.2 + 0.1 * k, 0, 0.5)
		if ctx.nav != null and ctx.nav.in_bounds(ctx.nav.world_to_col(p)):
			p.y = ctx.nav.stand_y(ctx.nav.world_to_col(p), s.position.y)
		if ctx.items.has(int(id)):
			(ctx.items[int(id)] as FoodItem).position = p
		elif ctx.material_pieces.has(int(id)):
			(ctx.material_pieces[int(id)] as MaterialPiece).position = p
		k += 1
	s.shelf_items.clear()
	s.add_history(ctx.now(), "Verbindung gerissen: Last %.1f kg > Tragkraft %.1f kg" % [load, cap])
	after_change(ctx, s)
	ctx.publish({"type": "structure_failed", "actor": 0, "target": 0, "position": s.position,
		"consequences": {"structure": s.id, "load_kg": snappedf(load, 0.01), "capacity_kg": snappedf(cap, 0.01)}, "visibility_m": 10.0}, "warning")
	return {"ok": false, "load_kg": load, "capacity_kg": cap, "message": "Verbindung gerissen: Last %.1f kg > Tragkraft %.1f kg" % [load, cap]}


## Tragkraft eines Gestells: Summe der Haltekräfte der intakten Verbindungen ÷ g (gleichmäßige Lastverteilung, Annahme).
static func capacity_kg(ctx: LifeContext, s: Structure) -> float:
	var n := 0.0
	for j in s.joints:
		if not bool(j.get("broken", false)):
			n += float(j["hold_n"])
	return n / 9.81


## Etwas auf das Gestell legen (gehaltenes Stück oder getragene Portion des Wesens, in Reichweite).
static func put_on_shelf(ctx: LifeContext, cr: Creature, s: Structure, obj_id: int) -> Dictionary:
	if s.blueprint != "lagergestell" or s.status != "fertig":
		return {"ok": false, "message": "kein fertiges Lagergestell"}
	var shelf := StructureSystem.slot_world(s, 4) + Vector3(0, float(bp(ctx, s.blueprint).get("shelf_height_m", 0.6)), 0)
	if ctx.distance_xz(cr.position, shelf) > 1.4:
		return {"ok": false, "message": "Gestell nicht in Reichweite"}
	if obj_id == cr.carried_item_id and ctx.items.has(obj_id):
		cr.carried_item_id = 0
		(ctx.items[obj_id] as FoodItem).carrier_id = 0
		(ctx.items[obj_id] as FoodItem).position = shelf
	elif obj_id == cr.held_object_id:
		ToolUseSystem.release_at(ctx, cr, shelf, "aufs Gestell gelegt")
	else:
		return {"ok": false, "message": "nichts in der Hand"}
	s.shelf_items.append(obj_id)
	var r := check_load(ctx, s)
	return {"ok": true, "message": "aufs Gestell gelegt" + ("" if r.get("ok", true) else (" – " + str(r["message"])))}


## Messbare Funktion aus den tatsächlich gebauten Teilen.
static func evaluate(ctx: LifeContext, s: Structure) -> Dictionary:
	var b := bp(ctx, s.blueprint)
	var out := {"teile": s.filled(), "plaetze": s.slots.size(), "verbindungen": s.joints.size(), "status": s.status}
	match s.blueprint:
		"lagerplatz":
			out["lagerplatz"] = s.storage_id
			out["funktion"] = "markierter Lagerplatz (Lager #%d)" % s.storage_id if s.storage_id != 0 else "Markierung unvollständig – noch kein Lagerplatz"
		"lagergestell":
			var area := 0.0
			for i in s.slots.size():
				if role_of(ctx, s, i) == "ablage" and int(s.slots[i]["part_id"]) != 0:
					var p: MaterialPiece = ctx.material_pieces.get(int(s.slots[i]["part_id"]), null)
					if p != null:
						area += p.dims_m.x * p.dims_m.y
			out["ablageflaeche_m2"] = area
			out["hoehe_m"] = float(b.get("shelf_height_m", 0.6)) if area > 0.0 else 0.0
			out["tragkraft_kg"] = capacity_kg(ctx, s)
			out["funktion"] = "Ablage %.2f m² in %.1f m Höhe, trägt %.1f kg" % [area, float(out["hoehe_m"]), float(out["tragkraft_kg"])] if s.status == "fertig" else "unfertig – keine tragende Ablage"
		"unterstand":
			var roof := roof_area(ctx, s)
			out["dachflaeche_m2"] = roof
			out["ueberdacht"] = s.status == "fertig" and roof > 0.0
			out["funktion"] = "überdacht %.2f m² in %.1f m Höhe: Schatten; ein Feuer darunter wird vom Regen nicht gelöscht" % [roof, float(b.get("roof_height_m", 1.4))] if out["ueberdacht"] else "ohne fertiges Dach keine Überdachung"
		"aufzug", "winde":
			var ls: Dictionary = ctx.mechanics.lift_spec(s.id) if ctx.mechanics != null else {}
			out["funktion"] = str(ls.get("why", "unfertig"))
		"zaun":
			out["gesperrte_spalten"] = s.fence_cols.size()
			out["oeffnung"] = not (b.get("gaps", []) as Array).is_empty()
			out["funktion"] = "sperrt %d Spalten für Wesen und Tiere; die Öffnung bleibt passierbar" % s.fence_cols.size() if not s.fence_cols.is_empty() else "noch keine gebundenen Felder – sperrt nichts"
	return out


static func roof_area(ctx: LifeContext, s: Structure) -> float:
	if s.blueprint != "unterstand":
		return 0.0
	var a := 0.0
	for i in s.slots.size():
		if role_of(ctx, s, i) == "dach" and int(s.slots[i]["part_id"]) != 0:
			var p: MaterialPiece = ctx.material_pieces.get(int(s.slots[i]["part_id"]), null)
			if p != null:
				a += p.dims_m.x * p.dims_m.y
	var sz: Array = bp(ctx, s.blueprint).get("size_m", [1.6, 1.6])
	return minf(a, float(sz[0]) * float(sz[1]))


## Liegt ein Ort unter einem fertigen Dach?
static func covered(ctx: LifeContext, pos: Vector3) -> bool:
	for sid in ctx.structures:
		var s: Structure = ctx.structures[sid]
		if s.blueprint != "unterstand" or s.status != "fertig" or roof_area(ctx, s) <= 0.0:
			continue
		var sz: Array = bp(ctx, s.blueprint).get("size_m", [1.6, 1.6])
		var loc := (pos - StructureSystem.slot_world(s, 0)).rotated(Vector3.UP, s.heading)
		if loc.x >= -0.05 and loc.x <= float(sz[0]) + 0.05 and loc.z >= -0.05 and loc.z <= float(sz[1]) + 0.05:
			return true
	return false


## Verbindung prüfen (inspect_structure) und reparieren (repair_connection: gerissene Verbindung mit neuer Schnur).
static func inspect(ctx: LifeContext, s: Structure) -> Dictionary:
	var open_j := next_joint(ctx, s)
	var broken: Array = []
	for j in s.joints:
		if bool(j.get("broken", false)):
			broken.append(int(j["joint"]) + 1)
	var ev := evaluate(ctx, s)
	return {"ok": true, "status": s.status, "broken": broken, "open_joint": open_j + 1 if open_j >= 0 else 0, "next_slot": next_buildable(ctx, s) + 1,
		"message": "%s: %s; %s" % [s.label, s.status, str(ev.get("funktion", ""))]}


static func repair(ctx: LifeContext, s: Structure, cord_id: int, actor_id: int) -> Dictionary:
	var k := -1
	for q in s.joints.size():
		if bool(s.joints[q].get("broken", false)):
			k = q
			break
	if k < 0:
		return {"ok": false, "message": "keine gerissene Verbindung"}
	var jk := int(s.joints[k]["joint"])
	var old: Dictionary = s.joints[k]
	s.joints.remove_at(k)
	var r := bind(ctx, s, jk, cord_id, actor_id)
	if not r.get("ok", false):
		s.joints.insert(k, old)
		return r
	var oc: MaterialPiece = ctx.material_pieces.get(int(old["cord"]), null)
	if oc != null:
		oc.structure_id = 0
		oc.role = ""
	r["message"] = "Verbindung %d repariert" % (jk + 1)
	return r


## Spielstand: Zaun-Spalten nach dem Laden neu setzen.
static func after_load(ctx: LifeContext) -> void:
	for sid in SaveManager.sorted_keys(ctx.structures):
		var s: Structure = ctx.structures[sid]
		if s.blueprint == "zaun" and is_blueprint(ctx, "zaun"):
			s.fence_cols = []
			update_fence(ctx, s)


static func audit(ctx: LifeContext) -> Array:
	var p: Array = []
	var cords := {}
	for sid in ctx.structures:
		var s: Structure = ctx.structures[sid]
		for j in s.joints:
			var cid := int(j["cord"])
			if cords.has(cid):
				p.append("Schnur #%d in zwei Verbindungen" % cid)
			cords[cid] = true
			var c: MaterialPiece = ctx.material_pieces.get(cid, null)
			if c == null:
				p.append("Bauwerk #%d: Schnur #%d fehlt" % [s.id, cid])
	return p
