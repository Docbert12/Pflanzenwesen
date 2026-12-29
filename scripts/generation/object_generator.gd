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
const MAX_CELLS := 20000.0          # Alpha 1.17: größere Stücke werden gröber gezeichnet (voxel_for)
const COIL_FROM_M := 0.4       # Alpha 1.9: eine längere lose Schnur liegt aufgerollt da (vorher als gerade Linie quer durchs Gelände)


const FLAT_SHAPES := ["mat", "net"]


## Signatur für Neuaufbau: ändert sich bei Verformung, Bruch, Glühen, Schmelzen.
static func signature(mp: MaterialPiece) -> String:
	return "%s|%s|%d|%d|%s|%d" % [mp.material_id, mp.shape, mp.visual_version, int(mp.damage * 4.0), _glow_state(mp), mp.assembly_id]


static func _glow_state(mp: MaterialPiece) -> String:
	if mp.liquid_fraction() > 0.0:
		return "melt"
	var t := mp.temperature_k()
	if t >= 1350.0:
		return "gelb"          # Alpha 1.19: Schmiede- und Schweißhitze
	if t >= 1100.0:
		return "hell"
	if t >= 798.0:
		return "dunkelrot"
	return ""


static func glow_color(mp: MaterialPiece, base: Color) -> Color:
	match _glow_state(mp):
		"melt":
			return Color(1.0, 0.72, 0.25)
		"gelb":
			return Color(1.0, 0.76, 0.32)
		"hell":
			return Color(1.0, 0.55, 0.15)
		"dunkelrot":
			return base.lerp(Color(0.85, 0.15, 0.05), 0.65)
	return base


## Alpha 1.17: Kantenlänge der Zellen eines Stücks. Kleine Stücke fein (VOXEL), Stämme und Balken gröber: höchstens rund MAX_CELLS Zellen,
## sonst dauert das Zeichnen eines einzigen Stamms Sekunden.
static func voxel_for(d: Vector3) -> float:
	var n := (d.x / VOXEL) * maxf(1.0, d.y / VOXEL) * maxf(1.0, d.z / VOXEL)
	if n <= MAX_CELLS:
		return VOXEL
	return minf(VOXEL * pow(n / MAX_CELLS, 1.0 / 3.0), maxf(VOXEL, minf(d.y, d.z) / 3.0))


static func build_piece(mp: MaterialPiece, materials: MaterialRegistry) -> Node3D:
	if mp.shape == "heap":
		return _build_heap(mp, materials)
	if mp.shape == "lump" and mp.origin.begins_with("abtrag:") and mp.size_m > 0.06 and mp.assembly_id == 0:
		# Alpha 1.17: viele Späne liegen als flacher, lockerer Haufen da (dreifaches Volumen, Höhe ein Viertel der Breite), nicht als Kugel
		var w := pow(mp.shape_volume_m3() * 3.0 * 12.0 / (PI * 0.25), 1.0 / 3.0)
		return _build_heap(mp, materials, Vector3(w, w * 0.25, w))
	if bool(mp.lithic.get("canoe", false)):
		var cn := _build_canoe(mp, materials)          # Alpha 1.17
		cn.set_meta("signature", signature(mp))
		return cn
	if mp.shape == "cord" and mp.assembly_id == 0 and mp.dims_m.x > COIL_FROM_M:
		return _build_coil(mp, materials)
	if mp.shape == "rod" and mp.dims_m.y >= 0.1 and mp.dims_m.x <= 0.45 * mp.dims_m.y:
		var dn := _build_disc(mp, materials, mp.assembly_id != 0)          # Alpha 1.18: Scheibe oder Rad – lose liegt sie flach
		dn.set_meta("signature", signature(mp))
		return dn
	var d := mp.dims_m
	if mp.shape in FLAT_SHAPES and mp.assembly_id == 0:
		d = Vector3(d.x, d.z, d.y)          # Matten, Netze, Häute, Blätter: Maße Länge × Breite × Dicke – lose liegen sie flach, nicht auf der Kante
	var vx := voxel_for(d)
	var nx := maxi(1, int(round(d.x / vx)))
	var ny := maxi(1, int(round(d.y / vx)))
	var nz := maxi(1, int(round(d.z / vx)))
	var vm := VoxelModel.new(Vector3i(nx, ny, nz), vx, Vector3(-nx * vx * 0.5, 0.0, -nz * vx * 0.5))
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
			var floor_h := maxi(1, ny - int(round(mp.cavity_m3 / ((d.x * 0.6) * (d.z * 0.6)) / vx))) if mp.shape == "mold" else wall
			for x in nx:
				for y in ny:
					for z in nz:
						var inside := x >= wall and x < nx - wall and z >= wall_z and z < nz - wall_z and y >= floor_h
						if not inside:
							vm.set_v(x, y, z, 1)
		_:
			var tool := str(mp.lithic.get("tool", ""))
			for x in nx:
				for y in ny:
					for z in nz:
						if tool == "" or _in_head(tool, (x + 0.5) / nx, (y + 0.5) / ny, (z + 0.5) / nz):
							vm.set_v(x, y, z, 1)
			if mp.lithic.has("holes_mm"):          # Alpha 1.19: Lochreihen des Zieheisens
				for x in range(1, nx - 1, 2):
					for z in range(1, nz - 1, 2):
						vm.set_v(x, ny - 1, z, 2)
	if mp.material_id == "bloom":          # Alpha 1.19: Schlacke in den Poren der Luppe
		for i in int(OreSystem.frac(mp, "gan") * nx * ny * nz * 0.8):
			var bx := rng.randi_range(0, nx - 1)
			var by := rng.randi_range(0, ny - 1)
			var bz := rng.randi_range(0, nz - 1)
			if vm.get_v(bx, by, bz) != 0:
				vm.set_v(bx, by, bz, 2)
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
		m.emission_energy_multiplier = float({"dunkelrot": 1.5, "gelb": 3.2}.get(_glow_state(mp), 2.5))
		mi.material_override = m
	node.set_meta("signature", signature(mp))
	return node


## Alpha 1.19: Umriss eines gegossenen oder geschmiedeten Kopfs in seinen wirklichen Maßen (u entlang der Länge, v Dicke, w Breite; je 0…1).
## Nur Darstellung – was das Stück kann, steht in Kanten und Spitze.
static func _in_head(tool: String, u: float, v: float, w: float) -> bool:
	match tool:
		"messer":          # Klinge läuft zur Spitze zu, hinten schmale Angel
			if u < 0.2:
				return absf(w - 0.6) < 0.22
			return w > (0.0 if u < 0.7 else (u - 0.7) / 0.3 * 0.85)
		"beil":            # zur Schneide hin breiter und dünner
			return absf(w - 0.5) <= lerpf(0.32, 0.5, u) and absf(v - 0.5) <= lerpf(0.5, 0.18, u)
		"pickel":          # beidseitig spitz
			var k := 1.0 - maxf(0.0, absf(u - 0.5) * 2.0 - 0.25) / 0.75 * 0.8
			return maxf(absf(w - 0.5), absf(v - 0.5)) * 2.0 <= k
		"meissel":
			return absf(v - 0.5) * 2.0 <= (1.0 if u < 0.65 else 1.0 - (u - 0.65) / 0.35 * 0.75)
		"sichel":          # Bogen
			return absf(w - (0.2 + 2.4 * (u - 0.5) * (u - 0.5))) < 0.22
		"nagel":
			return maxf(absf(w - 0.5), absf(v - 0.5)) * 2.0 <= 1.0 - u * 0.7
		"pflugschar":
			return absf(w - 0.5) * 2.0 <= (1.0 if u < 0.45 else 1.0 - (u - 0.45) / 0.55)
	return true


## Alpha 1.19: Zange – zwei Schenkel, am Gelenk gekreuzt und gebunden; vorn halten die Backen das Stück. Griffpunkt = Ursprung.
static func _build_tongs(root: Node3D, a: Assembly, ctx: LifeContext, by_role: Dictionary) -> void:
	var mats := ctx.sim.materials
	var arms: Array = by_role.get("handle", []) + by_role.get("part", [])
	var L := (arms[0] as MaterialPiece).dims_m.x
	var load: MaterialPiece = by_role["load"][0] if by_role.has("load") else null
	var open := 0.09 if load == null else clampf((minf(load.dims_m.z, load.dims_m.y) * 0.5 + 0.004) / (L * 0.3), 0.03, 0.2)
	var pivot := Vector3(L * 0.7 - L * 0.25, 0, 0)
	for i in arms.size():
		var side := 1.0 if i == 0 else -1.0
		var mp := arms[i] as MaterialPiece
		var arm := Node3D.new()
		arm.position = pivot
		arm.rotation = Vector3(0, open * side, 0)
		var n := build_piece(mp, mats)
		n.position = Vector3(-L * 0.2, -mp.dims_m.y * 0.5 + mp.dims_m.y * 0.5 * side, 0)
		arm.add_child(n)
		root.add_child(arm)
	root.add_child(_wrap(by_role.get("binding", []), pivot, (arms[0] as MaterialPiece).dims_m.y * 0.8, mats))
	if load != null:
		var ln := build_piece(load, mats)
		ln.position = pivot + Vector3(L * 0.3 + load.dims_m.x * 0.35, -load.dims_m.y * 0.5, 0)
		root.add_child(ln)


## Alpha 1.4: Haufen Schüttgut als grober Kegel (höchstens 16 Würfel Durchmesser – ein Haufen kann Meter
## messen, die feine Auflösung der Gegenstände wäre dafür zu teuer). Maße = MaterialPiece.dims_m.
static func _build_heap(mp: MaterialPiece, materials: MaterialRegistry, dims: Vector3 = Vector3.ZERO) -> Node3D:
	var d := dims if dims != Vector3.ZERO else mp.dims_m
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


## Alpha 1.17: Boot aus seinen Teilen – Bug in Richtung +z. Stämme nebeneinander mit Bindungen an beiden Enden (Floß) oder der ausgehöhlte
## Stamm; darüber Mast, Segel (Rahtuch) und Schot. Ursprung = Mitte der Unterseite.
static func _build_boat(root: Node3D, a: Assembly, ctx: LifeContext, by_role: Dictionary) -> void:
	var mats := ctx.sim.materials
	var h := 0.1
	var logs: Array = by_role.get("stamm", [])
	var b := 0.0
	for p in logs:
		b += (p as MaterialPiece).dims_m.y
	var x := -b * 0.5
	for p in logs:
		var mp := p as MaterialPiece
		var n := build_piece(mp, mats)
		n.rotation = Vector3(0, PI * 0.5, 0)
		n.position = Vector3(x + mp.dims_m.y * 0.5, 0, 0)
		x += mp.dims_m.y
		h = maxf(h, mp.dims_m.y)
		root.add_child(n)
	if logs.size() > 0:
		var L := (logs[0] as MaterialPiece).dims_m.x
		for e in [-0.36, 0.36]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(b * 1.02, h * 1.12, 0.035)
			mi.mesh = bm
			var sm := StandardMaterial3D.new()
			sm.albedo_color = MaterialVisuals.color(mats, "plant_fiber")
			mi.material_override = sm
			mi.position = Vector3(0, h * 0.5, L * e)
			root.add_child(mi)
	for p in by_role.get("rumpf", []):
		var hull := _build_canoe(p, mats)
		root.add_child(hull)
		h = (p as MaterialPiece).dims_m.y * 0.75
	for p in by_role.get("mast", []):
		var mp2 := p as MaterialPiece
		var mn := build_piece(mp2, mats)
		mn.rotation = Vector3(0, 0, PI * 0.5)
		mn.position = Vector3(0, h + mp2.dims_m.x * 0.5, 0)
		root.add_child(mn)
		for s in by_role.get("segel", []):
			var cloth := s as MaterialPiece
			var area := float(cloth.lithic.get("area_m2", cloth.dims_m.x * cloth.dims_m.y))
			var sw := sqrt(area * 1.2)
			var sh := minf(area / sw, mp2.dims_m.x * 0.8)
			var sail := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(sw, sh, 0.008)
			sail.mesh = pm
			var sm2 := StandardMaterial3D.new()
			sm2.albedo_color = MaterialVisuals.color(mats, cloth.material_id).lightened(0.25)
			sm2.cull_mode = BaseMaterial3D.CULL_DISABLED
			sail.material_override = sm2
			sail.position = Vector3(0, h + mp2.dims_m.x * 0.95 - sh * 0.5, 0.03)
			root.add_child(sail)


## Alpha 1.18: Scheibe mit Jahresringen und, wenn vorhanden, dem Achsloch in seiner wirklichen Weite. upright: Achse entlang x (am Karren,
## Ursprung = Mitte), sonst liegt sie flach (Ursprung = Mitte der Unterseite).
static func _build_disc(mp: MaterialPiece, materials: MaterialRegistry, upright: bool) -> Node3D:
	var vox := maxf(VOXEL, mp.dims_m.y / 34.0)
	var n := maxi(8, int(roundf(mp.dims_m.y / vox)))
	var nt := maxi(1, int(roundf(mp.dims_m.x / vox)))
	var dim := Vector3i(nt, n, n) if upright else Vector3i(n, nt, n)
	var org := Vector3(-nt * vox * 0.5, -n * vox * 0.5, -n * vox * 0.5) if upright else Vector3(-n * vox * 0.5, 0.0, -n * vox * 0.5)
	var vm := VoxelModel.new(dim, vox, org)
	var col := glow_color(mp, MaterialVisuals.color(materials, mp.material_id))
	vm.define_type(1, mp.material_id, "", false, col.lightened(0.12))
	vm.define_type(2, mp.material_id, "", false, col.darkened(0.12))
	vm.define_type(3, mp.material_id, "", false, col.darkened(0.45))
	var hole := float(mp.lithic.get("bore_m", 0.0)) * 0.5 / vox
	for u in n:
		for w in n:
			var r := Vector2(u + 0.5 - n * 0.5, w + 0.5 - n * 0.5).length()
			if r > n * 0.5 or r < hole:
				continue
			var t := 3 if r > n * 0.5 - 1.2 else (1 if int(r / 2.0) % 2 == 0 else 2)
			if absf(float(u) - n * 0.5) < 0.6 and w > n * 0.62:
				t = 3          # Riss vom Trocknen: so sieht man das Rad drehen
			for k in nt:
				vm.set_v(k if upright else u, u if upright else k, w, t)
	return vm.build_node(materials, "Scheibe_%d" % mp.id, false)


## Alpha 1.18: Karren aus seinen Teilen – Deichsel in Richtung +z, Ursprung = Mitte der (ersten) Achse. Die Räder heißen „Rad“ und drehen sich
## mit dem gefahrenen Weg (LivingWorld).
static func _build_cart(root: Node3D, a: Assembly, ctx: LifeContext, by_role: Dictionary) -> void:
	var mats := ctx.sim.materials
	var axles: Array = by_role.get("achse", [])
	var wheels: Array = by_role.get("rad", [])
	var rope := StandardMaterial3D.new()
	rope.albedo_color = MaterialVisuals.color(mats, "plant_fiber")
	var track := (axles[0] as MaterialPiece).dims_m.x
	var ra := (axles[0] as MaterialPiece).dims_m.y * 0.5
	var wide := (wheels[0] as MaterialPiece).dims_m.x if not wheels.is_empty() else 0.05
	for i in axles.size():
		var ax := axles[i] as MaterialPiece
		var z := float(a.offsets.get(ax.id, 0.0))
		var an := build_piece(ax, mats)
		an.position = Vector3(0, -ax.dims_m.y * 0.5, z)
		root.add_child(an)
		for k in 2:
			if 2 * i + k >= wheels.size():
				continue
			var hub := Node3D.new()
			hub.name = "Rad_%d_%d" % [i, k]
			hub.position = Vector3((track * 0.5 - wide * 0.5 - 0.01) * (1.0 if k == 0 else -1.0), 0, z)
			hub.add_child(_build_disc(wheels[2 * i + k], mats, true))
			root.add_child(hub)
	var poles: Array = by_role.get("holm", [])
	var inner := track * 0.5 - wide - 0.05
	var top := ra
	for i in poles.size():
		var pl := poles[i] as MaterialPiece
		var pn := build_piece(pl, mats)
		var x := lerpf(-inner, inner, float(i) / float(maxi(1, poles.size() - 1)))
		pn.rotation = Vector3(0, PI * 0.5, 0)
		pn.position = Vector3(x, ra, pl.dims_m.x * 0.18)
		root.add_child(pn)
		top = maxf(top, ra + pl.dims_m.y)
		for ax2 in axles:
			var knot := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(pl.dims_m.y * 1.5, (ra + pl.dims_m.y * 0.5) * 2.0, ra * 2.6)
			knot.mesh = bm
			knot.material_override = rope
			knot.position = Vector3(x, pl.dims_m.y * 0.5, float(a.offsets.get((ax2 as MaterialPiece).id, 0.0)))
			root.add_child(knot)
	# Querhölzer aus Schnur und Ruten deuten die Ladefläche an; Bretter und Matten liegen wirklich obenauf
	var decks: Array = by_role.get("boden", [])
	for p in decks:
		var dn := build_piece(p, mats)
		dn.position = Vector3(0, top, -0.05)
		root.add_child(dn)
		top += minf((p as MaterialPiece).dims_m.y, (p as MaterialPiece).dims_m.z)
	if decks.is_empty() and not poles.is_empty():
		var L := (poles[0] as MaterialPiece).dims_m.x
		for k in 6:
			var bar := MeshInstance3D.new()
			var bm2 := BoxMesh.new()
			bm2.size = Vector3(inner * 2.0 + 0.04, 0.012, 0.018)
			bar.mesh = bm2
			bar.material_override = rope
			bar.position = Vector3(0, top + 0.006, -0.3 * L + 0.1 * L * float(k))
			root.add_child(bar)


## Einbaum: außen Rundung aus Stufen, innen ausgehöhlt (gleiches Voxelraster wie alle Stücke).
static func _build_canoe(mp: MaterialPiece, materials: MaterialRegistry) -> Node3D:
	var vox := maxf(0.02, mp.dims_m.y / 9.0)
	var nl := maxi(6, int(roundf(mp.dims_m.x / vox)))
	var nw := maxi(5, int(roundf(mp.dims_m.y / vox)))
	var nh := maxi(3, int(roundf(mp.dims_m.y * 0.75 / vox)))
	var vm := VoxelModel.new(Vector3i(nw, nh, nl), vox, Vector3(-nw * vox * 0.5, 0.0, -nl * vox * 0.5))
	var col := MaterialVisuals.color(materials, mp.material_id)
	vm.define_type(1, mp.material_id, "", false, col)
	vm.define_type(2, mp.material_id, "", false, col.darkened(0.35))
	for z in nl:
		var u := absf((z + 0.5) / nl * 2.0 - 1.0)
		var taper := 1.0 if u < 0.6 else 1.0 - (u - 0.6) / 0.4 * 0.75
		for x in nw:
			var w := absf((x + 0.5) / nw * 2.0 - 1.0)
			for y in nh:
				var r := sqrt(clampf(0.25 + 0.75 * (y + 1.0) / nh, 0.0, 1.0)) * taper
				if w > r:
					continue
				var inside := w < r - 0.32 and y >= 1 and u < 0.86
				if not inside:
					vm.set_v(x, y, z, 1 if y > 0 else 2)
	return vm.build_node(materials, "Einbaum", false)


## Verbund: Teile an ihren Abständen entlang +x vom Griffpunkt (Ursprung = Griffpunkt).
static func build_assembly(a: Assembly, ctx: LifeContext) -> Node3D:
	var root := Node3D.new()
	root.name = "Verbund_%d" % a.id
	var by_role := {}
	for pid0 in a.part_ids:
		var p0: MaterialPiece = ctx.material_pieces.get(pid0, null)
		if p0 != null:
			by_role[p0.role] = by_role.get(p0.role, []) + [p0]
	if by_role.has("stamm") or by_role.has("rumpf"):
		_build_boat(root, a, ctx, by_role)          # Alpha 1.17
		root.set_meta("signature", assembly_signature(a, ctx))
		return root
	if by_role.has("rad") and by_role.has("achse"):
		_build_cart(root, a, ctx, by_role)          # Alpha 1.18
		root.set_meta("signature", assembly_signature(a, ctx))
		return root
	if IronCraft.is_tongs(ctx, a.id) and by_role.has("handle"):
		_build_tongs(root, a, ctx, by_role)          # Alpha 1.19
		root.set_meta("signature", assembly_signature(a, ctx))
		return root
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
