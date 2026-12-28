class_name ObjectGenerator
extends RefCounted
## Prozedurale Modelle für Gegenstände der Lebenswelt (Prompt 6) aus den TATSÄCHLICHEN Daten:
## Form + Maße (verformt → neue Maße), Material (Farbe aus dem Physikmaterial), Schaden (Risse),
## Temperatur (Glühen ab ~800 K, Schmelze). Voxelmodell über VoxelModel (gleicher Generatorweg wie
## Pflanzen und Wesen). Der Name eines Gegenstands beeinflusst das Modell nie.
##
## Ursprung des Modells: Mitte der Unterseite. Stäbe liegen entlang +x, Verbünde werden aus ihren
## Bauteilen an den Verbund-Abständen zusammengesetzt (stabile Anschluss- und Griffpunkte).

const VOXEL := 0.005
const COIL_FROM_M := 0.4       # Alpha 1.9: eine längere lose Schnur liegt aufgerollt da (vorher als gerade Linie quer durchs Gelände)


const FLAT_SHAPES := ["mat", "net"]


## Signatur für Neuaufbau: ändert sich bei Verformung, Bruch, Glühen, Schmelzen.
static func signature(mp: MaterialPiece) -> String:
	return "%s|%s|%d|%d|%s|%d" % [mp.material_id, mp.shape, mp.visual_version, int(mp.damage * 4.0), _glow_state(mp), mp.assembly_id]


static func _glow_state(mp: MaterialPiece) -> String:
	if mp.liquid_fraction() > 0.0:
		return "melt"
	var t := mp.temperature_k()
	if t >= 1100.0:
		return "hell"
	if t >= 798.0:
		return "dunkelrot"
	return ""


static func glow_color(mp: MaterialPiece, base: Color) -> Color:
	match _glow_state(mp):
		"melt":
			return Color(1.0, 0.72, 0.25)
		"hell":
			return Color(1.0, 0.55, 0.15)
		"dunkelrot":
			return base.lerp(Color(0.85, 0.15, 0.05), 0.65)
	return base


static func build_piece(mp: MaterialPiece, materials: MaterialRegistry) -> Node3D:
	if mp.shape == "heap":
		return _build_heap(mp, materials)
	if mp.shape == "cord" and mp.assembly_id == 0 and mp.dims_m.x > COIL_FROM_M:
		return _build_coil(mp, materials)
	var d := mp.dims_m
	if mp.shape in FLAT_SHAPES and mp.assembly_id == 0:
		d = Vector3(d.x, d.z, d.y)          # Matten, Netze, Häute, Blätter: Maße Länge × Breite × Dicke – lose liegen sie flach, nicht auf der Kante
	var nx := maxi(1, int(round(d.x / VOXEL)))
	var ny := maxi(1, int(round(d.y / VOXEL)))
	var nz := maxi(1, int(round(d.z / VOXEL)))
	var vm := VoxelModel.new(Vector3i(nx, ny, nz), VOXEL, Vector3(-nx * VOXEL * 0.5, 0.0, -nz * VOXEL * 0.5))
	var base := MaterialVisuals.color(materials, mp.material_id)
	var col := glow_color(mp, base)
	vm.define_type(1, mp.material_id, "", false, col)
	vm.define_type(2, mp.material_id, "", false, col.darkened(0.35))
	var rng := RandomNumberGenerator.new()
	rng.seed = mp.id * 7919 + 3
	match mp.shape:
		"rod", "cord":
			var r := ny * 0.5
			for x in nx:
				for y in ny:
					for z in nz:
						if Vector2(y + 0.5 - r, z + 0.5 - nz * 0.5).length() <= r:
							vm.set_v(x, y, z, 1)
		"lump":
			vm.fill_sphere(Vector3(nx, ny, nz) * 0.5, minf(nx, minf(ny, nz)) * 0.5, 1)
		"flake":
			# Alpha 1.8: Abschlag – flache Linse (Ellipse in x/z, eine bis wenige Zellen dick)
			for x in nx:
				for y in ny:
					for z in nz:
						var u := (x + 0.5) / nx * 2.0 - 1.0
						var w := (z + 0.5) / nz * 2.0 - 1.0
						if u * u + w * w <= 1.0:
							vm.set_v(x, y, z, 1 if (x + z) % 4 != 0 else 2)
		"bundle":
			for x in nx:
				for y in ny:
					for z in nz:
						if rng.randf() < 0.55:
							vm.set_v(x, y, z, 1 if (z + y) % 3 != 0 else 2)
		"cup", "mold", "basket":
			# Wandstärke je Richtung (Form: Innenraum 60 % × 60 % der Außenmaße, wie MaterialPiece.inner_floor_m)
			var f := 0.17 if mp.shape == "cup" else 0.2
			var wall := maxi(1, int(round(nx * f)))
			var wall_z := maxi(1, int(round(nz * f)))
			var floor_h := maxi(1, ny - int(round(mp.cavity_m3 / ((d.x * 0.6) * (d.z * 0.6)) / VOXEL))) if mp.shape == "mold" else wall
			for x in nx:
				for y in ny:
					for z in nz:
						var inside := x >= wall and x < nx - wall and z >= wall_z and z < nz - wall_z and y >= floor_h
						if not inside:
							vm.set_v(x, y, z, 1)
		_:
			for x in nx:
				for y in ny:
					for z in nz:
						vm.set_v(x, y, z, 1)
	# Schaden sichtbar: dunkle Risszellen
	if mp.damage >= 0.25:
		var n := int(mp.damage * nx * ny * nz * 0.08)
		for i in n:
			var x := rng.randi_range(0, nx - 1)
			var y := rng.randi_range(0, ny - 1)
			var z := rng.randi_range(0, nz - 1)
			if vm.get_v(x, y, z) != 0:
				vm.set_v(x, y, z, 2)
	var node := vm.build_node(materials, "Stück_%d" % mp.id, false)
	if _glow_state(mp) != "":
		var mi: MeshInstance3D = node.get_node("Netz")
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.5 if _glow_state(mp) == "dunkelrot" else 2.5
		mi.material_override = m
	node.set_meta("signature", signature(mp))
	return node


## Alpha 1.4: Haufen Schüttgut als grober Kegel (höchstens 16 Würfel Durchmesser – ein Haufen kann Meter
## messen, die feine Auflösung der Gegenstände wäre dafür zu teuer). Maße = MaterialPiece.dims_m.
static func _build_heap(mp: MaterialPiece, materials: MaterialRegistry) -> Node3D:
	var d := mp.dims_m
	var vox := maxf(0.02, d.x / 16.0)
	var n := maxi(2, int(ceil(d.x / vox)))
	var ny := maxi(1, int(ceil(d.y / vox)))
	var vm := VoxelModel.new(Vector3i(n, ny, n), vox, Vector3(-n * vox * 0.5, 0.0, -n * vox * 0.5))
	var base := MaterialVisuals.color(materials, mp.material_id)
	vm.define_type(1, mp.material_id, "", false, base.lightened(0.08))
	vm.define_type(2, mp.material_id, "", false, base.darkened(0.12))
	var r := n * 0.5
	for x in n:
		for z in n:
			var dist := Vector2(x + 0.5 - r, z + 0.5 - r).length()
			if dist > r:
				continue
			var top := maxi(1, int(round(float(ny) * (1.0 - dist / r))))
			for y in top:
				vm.set_v(x, y, z, 1 if (x * 7 + z * 13 + y * 5) % 4 != 0 else 2)
	var node := vm.build_node(materials, "Haufen_%d" % mp.id, false)
	node.set_meta("signature", signature(mp))
	return node


## Alpha 1.9: lose Schnur als Rolle. Ringradius fest, Dicke des Rings aus dem Volumen der Schnur (locker gewickelt).
static func _build_coil(mp: MaterialPiece, materials: MaterialRegistry) -> Node3D:
	var d := maxf(mp.dims_m.y, 0.002)
	var big := clampf(0.05 + 0.01 * mp.dims_m.x, 0.06, 0.14)
	var small := maxf(VOXEL, sqrt(PI * 0.25 * d * d * mp.dims_m.x * 1.6 / (2.0 * PI * PI * big)))
	var n := int(ceil(2.0 * (big + small) / VOXEL)) + 1
	var ny := maxi(1, int(round(2.0 * small / VOXEL)))
	var vm := VoxelModel.new(Vector3i(n, ny, n), VOXEL, Vector3(-n * VOXEL * 0.5, 0.0, -n * VOXEL * 0.5))
	var base := MaterialVisuals.color(materials, mp.material_id)
	vm.define_type(1, mp.material_id, "", false, base)
	vm.define_type(2, mp.material_id, "", false, base.darkened(0.3))
	for x in n:
		for z in n:
			var v := Vector2(x + 0.5 - n * 0.5, z + 0.5 - n * 0.5) * VOXEL
			var off := absf(v.length() - big)
			for y in ny:
				if Vector2(off, (y + 0.5 - ny * 0.5) * VOXEL).length() <= small:
					vm.set_v(x, y, z, 1 if int(v.length() / VOXEL) % 2 == 0 else 2)
	var node := vm.build_node(materials, "Schnur_%d" % mp.id, false)
	node.set_meta("signature", signature(mp))
	return node


## Alpha 1.9: gebogener Bogenstab mit gespannter Sehne, flach in der x-z-Ebene; Ursprung = Griff in der Mitte des Stabs.
static func _build_bow(stave: MaterialPiece, string: MaterialPiece, materials: MaterialRegistry) -> Node3D:
	var l := stave.dims_m.x * 0.95
	var th := maxi(2, int(round(stave.dims_m.y / VOXEL)))
	var sag := stave.dims_m.x * 0.13
	var nx := int(l / VOXEL)
	var nz := int(sag / VOXEL) + th + 1
	var vm := VoxelModel.new(Vector3i(nx, th, nz), VOXEL, Vector3(-nx * VOXEL * 0.5, 0.0, -th * VOXEL * 0.5))
	vm.define_type(1, stave.material_id, "", false, MaterialVisuals.color(materials, stave.material_id))
	vm.define_type(2, string.material_id if string != null else "plant_fiber", "", false, MaterialVisuals.color(materials, string.material_id if string != null else "plant_fiber").lightened(0.2))
	for x in nx:
		var u := (x + 0.5) / nx * 2.0 - 1.0
		var zc := sag * u * u / VOXEL + th * 0.5
		for y in th:
			for z in range(maxi(0, int(zc) - th), mini(nz, int(zc) + th + 1)):
				if Vector2(y + 0.5 - th * 0.5, z + 0.5 - zc).length() <= th * 0.5:
					vm.set_v(x, y, z, 1)
		if string != null and vm.get_v(x, th / 2, nz - 1 - th / 2) == 0:
			vm.set_v(x, th / 2, nz - 1 - th / 2, 2)
	return vm.build_node(materials, "Bogen", false)


## Verbund: Teile an ihren Abständen entlang +x vom Griffpunkt (Ursprung = Griffpunkt).
static func build_assembly(a: Assembly, ctx: LifeContext) -> Node3D:
	var root := Node3D.new()
	root.name = "Verbund_%d" % a.id
	var by_role := {}
	for pid0 in a.part_ids:
		var p0: MaterialPiece = ctx.material_pieces.get(pid0, null)
		if p0 != null:
			by_role[p0.role] = by_role.get(p0.role, []) + [p0]
	if by_role.has("bogenstab"):
		root.add_child(_build_bow(by_role["bogenstab"][0], by_role["sehne"][0] if by_role.has("sehne") else null, ctx.sim.materials))
		root.set_meta("signature", assembly_signature(a, ctx))
		return root
	# Leiter (Alpha 1.9 sichtbar): Holme nebeneinander entlang +x, Sprossen quer dazwischen, Bindungen an den Kreuzungen
	var half_w := 0.0
	for r0 in by_role.get("sprosse", []):
		half_w = maxf(half_w, (r0 as MaterialPiece).dims_m.x * 0.43)
	var rail_i := 0
	for pid in a.part_ids:
		var p: MaterialPiece = ctx.material_pieces.get(pid, null)
		if p == null:
			continue
		var n := build_piece(p, ctx.sim.materials)
		var off := float(a.offsets.get(pid, 0.0))
		match p.role:
			"handle", "grip":
				n.position = Vector3(off, 0.0, 0.0) + Vector3(0, -p.dims_m.y * 0.5, 0)
			"head", "cup", "body":
				n.position = Vector3(off, -p.dims_m.y * 0.5, 0.0)
			"holm":
				n.position = Vector3(off, 0.0, half_w * (1.0 if rail_i % 2 == 0 else -1.0))
				rail_i += 1
			"sprosse":
				n.position = Vector3(off, 0.0, 0.0)
				n.rotation = Vector3(0.0, PI * 0.5, 0.0)
				for side in [-1.0, 1.0]:
					root.add_child(_wrap(by_role.get("binding", []), Vector3(off, p.dims_m.y * 0.5, half_w * side), p.dims_m.y, ctx.sim.materials))
			"binding":
				if half_w > 0.0:
					n.free()          # an den Sprossen schon gezeichnet
					continue
				n.position = Vector3(off, -p.dims_m.y * 0.5, 0.0)
				n.scale = Vector3(0.45, 1.25, 1.25)
		root.add_child(n)
	root.set_meta("signature", assembly_signature(a, ctx))
	return root


## Umwicklung einer Kreuzung (kleiner Würfel in der Farbe der Bindung).
static func _wrap(bindings: Array, pos: Vector3, thick: float, materials: MaterialRegistry) -> Node3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(thick * 1.7, thick * 2.0, thick * 1.7)
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = MaterialVisuals.color(materials, (bindings[0] as MaterialPiece).material_id if not bindings.is_empty() else "plant_fiber")
	mi.material_override = m
	mi.position = pos
	return mi


static func assembly_signature(a: Assembly, ctx: LifeContext) -> String:
	var s := "%d|%d" % [a.id, a.visual_version]
	for pid in a.part_ids:
		var p: MaterialPiece = ctx.material_pieces.get(pid, null)
		if p != null:
			s += "|" + signature(p)
	return s
