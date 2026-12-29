class_name KilnSystem
extends RefCounted
## Alpha 1.13 (Roadmap Muss 3, 7, 8; Plan K4–K10): Brennstellen der Wesen – Brenngrube und Töpferofen – mit Luftzufuhr,
## Brennen von Ton (ClaySystem), Kalkbrennen (begrenzte Reaktion) und Schmelzen im normalen Spiel.
##
## Brennstelle: Grube (eine gegrabene Vertiefung, mindestens pit_depth_m unter den Nachbarzellen) oder Töpferofen (fertiges
## Bauwerk „toepferofen“: Lehmwände um eine Brennkammer, Rost aus Ziegeln). Leistungsbilanz der Kammer (Energie E über der
## Umgebung, Wärmekapazität C = tau · U · A):
##   E += η · P_feuer · dt   (aus der Umgebungsbuchung des Feuers – das Feuer gab seine Wärme an die Umgebung ab)
##   E −= U · A · (T − T_luft) · dt  (Verlust an die Umgebung)
##   T = T_luft + E / C, höchstens T_max(Art, Luft) – darüber geht die Wärme mit dem Abgas
## Stücke in der Kammer tauschen Wärme mit der Kammer statt mit der Luft (h_in · Fläche); die Kammerenergie steht in der
## Wärmebilanz (ThermalSystem.stored_energy_j zusammen mit der gespeicherten Reaktionswärme des Kalks).
## Luftzufuhr (Blasrohr, Blasebalg) für duration_s: Brennrate der Stücke in der Kammer × Faktor und höhere Höchsttemperatur.
## Ohne Luftzufuhr bleibt jede Brennstelle unter dem Schmelzpunkt von Kupfer (1.357,77 K).

var ctx: LifeContext
var cfg: Dictionary = {}
var kilns: Dictionary = {}          # id -> {id, kind, pos [x,y,z], structure_id, energy_j, t_k, peak_k, air, air_until, air_by, built_by, built_t, firings}
var next_id: int = 1
var book := {"clay_in_kg": 0.0, "water_added_l": 0.0, "soak_l": 0.0, "evaporated_l": 0.0, "removed_kg": 0.0,
	"fired_pieces": 0, "cracked": 0, "burst": 0, "ca_mol_in": 0.0, "limestone_kg": 0.0, "co2_kg": 0.0, "cao_kg": 0.0,
	"slake_water_l": 0.0, "mortar_kg": 0.0, "sand_kg": 0.0, "mortar_water_l": 0.0, "co2_bound_kg": 0.0, "carb_water_kg": 0.0,
	"reaction_j": 0.0, "air_s": 0.0, "peak_k": 0.0, "melts": 0}
var _acc: float = 0.0
var _dry_acc: float = 0.0
var _bodies: bool = false           # gibt es Tonkörper oder Kalkstücke? (sonst nichts zu tun)
var shield_last: Dictionary = {}    # Stück-ID -> Brennstelle: Stücke in einer Kammer (tauschen Wärme mit ihr statt mit der Luft)
var loaded_by: Dictionary = {}      # Stück-ID -> Wesen, das es in eine Brennstelle gelegt hat (Chronik)
var extract := ExtractSystem.new()  # Alpha 1.13 (D19): Auszüge in Tongefäßen (im Abschnitt dieses Moduls gespeichert)

const CU_MELT_K := 1357.77


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg
	extract.setup(p_ctx)


func c(section: String) -> Dictionary:
	return cfg.get(section, {})


func active() -> bool:
	return not kilns.is_empty() or _bodies or float(book["clay_in_kg"]) > 0.0 or float(book["ca_mol_in"]) > 0.0 \
		or float(book.get("glass_batch_kg", 0.0)) > 0.0 or extract.active()


# ── Brennstellen anlegen ─────────────────────────

## Tiefe einer Grube an pos [m]: mittlere Höhe der vier Nachbarzellen − Höhe der Zelle.
func pit_depth(pos: Vector3) -> float:
	if ctx.terrain == null:
		return 0.0
	var ta := ctx.terrain
	var cc := ta.world_to_cell(pos)
	var y0 := ta.surface_y_m(cc.x, cc.z)
	var s := 0.0
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		s += ta.surface_y_m(cc.x + d.x, cc.z + d.y)
	return s / 4.0 - y0


func kiln_at(pos: Vector3, r: float = 1.0) -> int:
	var best := 0
	var bd := r
	for kid in SaveManager.sorted_keys(kilns):
		var d := ctx.distance_xz(center(int(kid)), pos)
		if d <= bd:
			bd = d
			best = int(kid)
	return best


## Alpha 1.19: Gemauerter Ofen, in dessen Schacht diese Stelle liegt (0 = keiner; eine offene Grube zählt nicht).
func walled_at(pos: Vector3) -> int:
	for kid in kilns:
		if str(kilns[kid]["kind"]) != "grube" and ctx.distance_xz(center(int(kid)), pos) <= radius(int(kid)):
			return int(kid)
	return 0


## Alpha 1.19: Gibt es eine Brennstelle dieser Art?
func has_kind(kind: String) -> bool:
	for kid in kilns:
		if str(kilns[kid]["kind"]) == kind:
			return true
	return false


func center(kid: int) -> Vector3:
	var k: Dictionary = kilns.get(kid, {})
	var p: Array = k.get("pos", [0, 0, 0])
	return Vector3(float(p[0]), float(p[1]), float(p[2]))


## Brenngrube an pos anlegen (Wesen erkennt seine gegrabene Vertiefung als Brennstelle).
func make_pit(cr: Creature, pos: Vector3) -> Dictionary:
	var depth := pit_depth(pos)
	if depth < float(c("kiln").get("pit_depth_m", 0.2)):
		return {"ok": false, "code": "no_pit", "message": "hier ist keine Grube (Vertiefung %.2f m, nötig %.2f m) – erst graben" % [depth, float(c("kiln").get("pit_depth_m", 0.2))]}
	if kiln_at(pos, 1.2) != 0:
		return {"ok": false, "code": "exists", "message": "hier ist schon eine Brennstelle"}
	var cc := ctx.terrain.world_to_cell(pos)
	var p := Vector3(pos.x, ctx.terrain.surface_y_m(cc.x, cc.z), pos.z)
	var kid := _add("grube", p, 0, cr.id if cr != null else 0)
	ctx.publish({"type": "kiln_made", "actor": cr.id if cr != null else 0, "target": 0, "position": p,
		"consequences": {"kiln": kid, "kind": "grube", "depth_m": snappedf(depth, 0.01)}, "visibility_m": 8.0})
	return {"ok": true, "id": kid, "message": "Brenngrube #%d angelegt (%.2f m tief)" % [kid, depth]}


func _add(kind: String, pos: Vector3, structure_id: int, by: int) -> int:
	var kid := next_id
	next_id += 1
	kilns[kid] = {"id": kid, "kind": kind, "pos": [snappedf(pos.x, 0.001), snappedf(pos.y, 0.001), snappedf(pos.z, 0.001)], "structure_id": structure_id,
		"energy_j": 0.0, "t_k": 0.0, "peak_k": 0.0, "air": "", "air_until": 0.0, "air_by": 0, "built_by": by, "built_t": snappedf(ctx.now(), 0.1), "firings": 0}
	_bodies = true
	return kid


## Bauwerke, die fertig eine Brennstelle sind (Alpha 1.19: Rennofen).
const KIND_OF := {"toepferofen": "ofen", "rennofen": "rennofen"}
const NAMES := {"grube": "Brenngrube", "ofen": "Töpferofen", "rennofen": "Rennofen"}


## Fertige Öfen (KIND_OF) werden Brennstellen; Mitte = Mittelpunkt der Wandteile.
func sync_structures() -> void:
	if ctx.structures.is_empty():
		return
	for sid in SaveManager.sorted_keys(ctx.structures):
		var s: Structure = ctx.structures[sid]
		if not KIND_OF.has(s.blueprint) or s.status != "fertig":
			continue
		var has := false
		for kid in kilns:
			if int(kilns[kid]["structure_id"]) == int(sid):
				has = true
		if has:
			continue
		var sum := Vector3.ZERO
		var n := 0
		for sl in s.slots:
			var p: MaterialPiece = ctx.material_pieces.get(int(sl.get("part_id", 0)), null)
			if p != null:
				sum += p.position
				n += 1
		if n == 0:
			continue
		var cpos := sum / float(n)
		cpos.y = minf(cpos.y, sum_low(s))          # Alpha 1.19: der Rennofen hat zwei Ringe übereinander, die Glut liegt unten
		var kid := _add(str(KIND_OF[s.blueprint]), cpos, int(sid), s.initiator)
		ctx.publish({"type": "kiln_made", "actor": s.initiator, "target": 0, "position": cpos,
			"consequences": {"kiln": kid, "kind": str(KIND_OF[s.blueprint]), "structure": int(sid)}, "visibility_m": 10.0})


## Höhe des untersten Wandteils eines Rennofens; andere Öfen: unverändert (sehr groß).
func sum_low(s: Structure) -> float:
	if s.blueprint != "rennofen":
		return INF
	var y := INF
	for sl in s.slots:
		var p: MaterialPiece = ctx.material_pieces.get(int(sl.get("part_id", 0)), null)
		if p != null:
			y = minf(y, p.position.y)
	return y


# ── Luftzufuhr ───────────────────────────────────

## Ist das gehaltene Objekt ein Blasrohr (gebrannte Tondüse) oder ein Blasebalg (Verbund mit Verbindung „blasebalg“)?
func air_tool(id: int) -> String:
	if id == 0:
		return ""
	var a: Assembly = ctx.assemblies.get(id, null)
	if a != null:
		for cn in a.connections:
			if str(cn.get("method", "")) == "blasebalg":
				return "blasebalg"
		return ""
	var mp: MaterialPiece = ctx.material_pieces.get(id, null)
	if mp != null and ClaySystem.is_body(mp) and str(mp.lithic.get("product", "")) == "duese" and float(mp.lithic.get("fired", 0.0)) >= 1.0 and not bool(mp.lithic.get("cracked", false)):
		return "blasrohr"
	return ""


## Luft in die Brennstelle blasen (Wesen in Reichweite, Werkzeug in der Hand oder Blasebalg neben dem Ofen).
func blow(cr: Creature, kid: int, tool: String, seconds: float) -> Dictionary:
	if not kilns.has(kid):
		return {"ok": false, "message": "keine Brennstelle"}
	if tool == "":
		return {"ok": false, "code": "no_tool", "message": "ohne Blasrohr oder Blasebalg keine Luftzufuhr"}
	var k: Dictionary = kilns[kid]
	var stronger := tool == "blasebalg" or str(k["air"]) != "blasebalg" or ctx.now() >= float(k["air_until"])
	if stronger:
		k["air"] = tool
	k["air_until"] = snappedf(maxf(float(k["air_until"]), ctx.now()) + seconds if stronger else float(k["air_until"]), 0.01)
	k["air_by"] = cr.id if cr != null else 0
	book["air_s"] = float(book["air_s"]) + seconds
	return {"ok": true, "message": "bläst Luft in %s #%d (%s, %.0f s)" % ["die Grube" if str(k["kind"]) == "grube" else "den Ofen", kid, tool, seconds]}


## Luftfaktor für die Brennrate eines brennenden Stücks an pos (FireSystem).
func air_factor(pos: Vector3) -> float:
	if kilns.is_empty():
		return 1.0
	for kid in kilns:
		var k: Dictionary = kilns[kid]
		if str(k["air"]) == "" or ctx.now() >= float(k["air_until"]):
			continue
		if ctx.distance_xz(center(int(kid)), pos) <= radius(int(kid)):
			return float(c("kiln").get("air", {}).get(str(k["air"]), 1.0))
	return 1.0


## Lehmwände eines Töpferofens halten die Strahlung eines Feuers in der Kammer: ein Stück außerhalb bekommt keine
## Strahlung von einem Feuer darin (die Wärme geht über die Kammerbilanz). Die offene Grube hält nichts zurück.
func blocks_radiation(fire_pos: Vector3, obj_pos: Vector3) -> bool:
	if kilns.is_empty():
		return false
	for kid in kilns:
		if str(kilns[kid]["kind"]) == "grube":
			continue
		var cpos := center(int(kid))
		var r := radius(int(kid))
		if ctx.distance_xz(fire_pos, cpos) <= r and ctx.distance_xz(obj_pos, cpos) > r + 0.1:
			return true
	return false


func radius(kid: int) -> float:
	return float(c("kiln").get(str(kilns[kid]["kind"]), {}).get("radius_m", 0.5))


func t_max(kid: int) -> float:
	var k: Dictionary = kilns[kid]
	var kc: Dictionary = c("kiln").get(str(k["kind"]), {})
	var t := float(kc.get("t_max_k", 1100.0))
	if str(k["air"]) != "" and ctx.now() < float(k["air_until"]):
		t += float(c("kiln").get("air_bonus_k", {}).get(str(k["air"]), 0.0))
	return t


func capacity_j_k(kid: int) -> float:
	var kc: Dictionary = c("kiln").get(str(kilns[kid]["kind"]), {})
	return float(kc.get("tau_s", 240.0)) * float(kc.get("u_w_m2k", 8.0)) * float(kc.get("area_m2", 2.0))


func chamber_k(kid: int) -> float:
	var t_air := ctx.sim.thermal.ambient_temperature_k
	return t_air + float(kilns[kid]["energy_j"]) / maxf(1.0, capacity_j_k(kid))


# ── Takt ─────────────────────────────────────────

func tick(dt: float) -> void:
	if not active():
		return
	_acc += dt
	var step := float(c("kiln").get("step_s", 0.5))
	if _acc < step:
		return
	var sdt := _acc
	_acc = 0.0
	sync_structures()
	var shield := {}
	for kid in SaveManager.sorted_keys(kilns):
		_step_kiln(int(kid), sdt, shield)
	shield_last = shield
	ctx.sim.thermal.shielded = shield
	_step_bodies(sdt, shield)
	_dry_acc += sdt
	if _dry_acc >= 60.0:
		var d := _dry_acc
		_dry_acc = 0.0
		book["cracked"] = int(book["cracked"]) + ClaySystem.dry_step(ctx, d)
		LimeSystem.harden_step(ctx, d)
		extract.step(d)                       # Alpha 1.13 (D19): Auszüge
	_sync_store()


func _step_kiln(kid: int, dt: float, shield: Dictionary) -> void:
	var k: Dictionary = kilns[kid]
	var kc: Dictionary = c("kiln").get(str(k["kind"]), {})
	var th: ThermalSystem = ctx.sim.thermal
	var cpos := center(kid)
	var r := radius(kid)
	var cap := capacity_j_k(kid)
	var t_air := th.ambient_temperature_k
	var e := float(k["energy_j"])
	var p_fire := 0.0
	if ctx.fire != null and ctx.fire.active():
		p_fire = float(ctx.fire.power_near(cpos, r)["power_w"])
	var q_in := float(kc.get("eta", 0.6)) * p_fire * dt
	e += q_in
	th.environment_energy_j -= q_in
	var t := t_air + e / cap
	var ua := float(kc.get("u_w_m2k", 8.0)) * float(kc.get("area_m2", 2.0))
	var loss := minf(e, ua * maxf(0.0, t - t_air) * dt)
	e -= loss
	th.environment_energy_j += loss
	var e_max := cap * maxf(0.0, t_max(kid) - t_air)
	if e > e_max:
		th.environment_energy_j += e - e_max   # mit dem Abgas
		e = e_max
	t = t_air + e / cap
	# Stücke in der Kammer (nicht brennend, nicht gehalten, kein Griff): Konvektion h_c·ΔT und Strahlung ε·σ·(T⁴ − T_o⁴)
	var h_c := float(c("kiln").get("h_conv_w_m2k", 10.0))
	var eps := float(c("kiln").get("emissivity", 0.8))
	var rr := r + 0.1
	for mid in SaveManager.sorted_keys(ctx.material_pieces):
		var mp: MaterialPiece = ctx.material_pieces[mid]
		if mp.carrier_id != 0 or mp.role == "grip" or mp.shape == "heap":
			continue
		if ctx.distance_xz(mp.position, cpos) > rr or absf(mp.position.y - cpos.y) > 1.2:
			continue
		if ctx.fire != null and ctx.fire.is_burning(mp.id):
			continue
		if mp.assembly_id != 0 and ctx.assemblies.has(mp.assembly_id) and (ctx.assemblies[mp.assembly_id] as Assembly).carrier_id != 0:
			continue
		shield[mp.id] = kid
		var to := mp.temperature_k()
		var q := (h_c * (t - to) + eps * 5.670374419e-8 * (pow(t, 4.0) - pow(to, 4.0))) * mp.surface_area_m2() * dt
		if mp.structure_id != 0 and kc.has("wall_share"):          # Alpha 1.19, Rennofen: dicke Wände werden nur innen heiß
			q *= float(kc["wall_share"])
		var mat := mp.material()
		if q > 0.0:
			var room := mp.mass_kg * mat.enthalpy_from_temperature(minf(t, mat.valid_max_k), 1.0) - mp.thermal_energy_j
			q = clampf(q, 0.0, minf(e, maxf(0.0, room)))
		else:
			var floor_e := mp.mass_kg * mat.enthalpy_from_temperature(maxf(t, t_air), 0.0)
			q = -clampf(-q, 0.0, maxf(0.0, mp.thermal_energy_j - floor_e))
		mp.thermal_energy_j += q
		e -= q
	k["energy_j"] = snappedf(maxf(0.0, e), 1e-6)
	t = t_air + float(k["energy_j"]) / cap
	k["t_k"] = snappedf(t, 0.01)
	if t > float(k["peak_k"]):
		k["peak_k"] = snappedf(t, 0.01)
		book["peak_k"] = maxf(float(book["peak_k"]), t)
	if str(k["air"]) != "" and ctx.now() >= float(k["air_until"]):
		k["air"] = ""


## Tonkörper und Kalk: Brennen nach der eigenen Temperatur (in einer Brennstelle oder offenem Feuer); Kalkbrennen.
func _step_bodies(dt: float, shield: Dictionary) -> void:
	var any := false
	var burst_k := float(c("firing").get("burst_k", 450.0))
	for mid in SaveManager.sorted_keys(ctx.material_pieces):
		var mp: MaterialPiece = ctx.material_pieces[mid]
		if ClaySystem.is_body(mp):
			any = true
			var t := mp.temperature_k()
			if t <= burst_k:
				continue
			var f0 := float(mp.lithic.get("fired", 0.0))
			var b0 := bool(mp.lithic.get("burst", false))
			ClaySystem.fire_step(ctx, mp, t, dt)
			if f0 < 1.0 and float(mp.lithic.get("fired", 0.0)) >= 1.0:
				book["fired_pieces"] = int(book["fired_pieces"]) + 1
				if shield.has(mp.id):
					var kd: Dictionary = kilns.get(int(shield[mp.id]), {})
					if not kd.is_empty():
						kd["firings"] = int(kd["firings"]) + 1
			if not b0 and bool(mp.lithic.get("burst", false)):
				book["burst"] = int(book["burst"]) + 1
			if mp.material_id == "earthenware" and mp.lithic.has("glaze"):
				GlassSystem.glaze_step(ctx, mp, dt)
		elif GlassSystem.is_batch(mp):
			# Alpha 1.13 (D19): Glasgemenge – Zerfall der Carbonate, Schmelzen über der Liquidustemperatur
			any = true
			if mp.temperature_k() >= 850.0:
				GlassSystem.melt_step(ctx, mp, dt)
		elif mp.material_id == "earthenware" and mp.lithic.has("glaze") and float(mp.lithic.get("glazed", 0.0)) < 1.0:
			any = true
			if mp.temperature_k() >= 850.0:
				GlassSystem.glaze_step(ctx, mp, dt)
		elif mp.material_id in ["limestone", "quicklime", "slaked_lime", "lime_mortar"]:
			any = true
			if mp.material_id == "limestone" and mp.temperature_k() >= float(c("lime").get("calc_k", 1173.0)):
				LimeSystem.calcine_step(ctx, mp, dt)
	_bodies = any
	# geschmolzenes Metall in einer Brennstelle (Messwert)
	for mid in shield:
		var m2: MaterialPiece = ctx.material_pieces.get(int(mid), null)
		if m2 != null and m2.material_id == "copper" and m2.liquid_fraction() >= 1.0 and not bool(m2.lithic.get("melt_noted", false)):
			m2.lithic["melt_noted"] = true
			book["melts"] = int(book["melts"]) + 1
			ctx.publish({"type": "metal_molten", "actor": int((kilns.get(int(shield[mid]), {}) as Dictionary).get("air_by", 0)), "target": m2.id, "position": m2.position,
				"consequences": {"material": "copper", "kiln": int(shield[mid]), "chamber_k": snappedf(chamber_k(int(shield[mid])), 0.1)}, "visibility_m": 8.0})


## Kammerenergie und gespeicherte Reaktionswärme in die Wärmebilanz.
func _sync_store() -> void:
	var s := float(book["reaction_j"])
	for kid in kilns:
		s += float(kilns[kid]["energy_j"])
	if ctx.metallurgy != null:
		s += float(ctx.metallurgy.book["reaction_j"])   # Alpha 1.15: gespeicherte Reaktionswärme der Erze
	ctx.sim.thermal.stored_energy_j = s


func describe(kid: int) -> String:
	if not kilns.has(kid):
		return ""
	var k: Dictionary = kilns[kid]
	return "%s #%d: Kammer %.0f °C (höchstens %.0f °C%s), gebrannt %d" % [str(NAMES.get(str(k["kind"]), "Brennstelle")), kid,
		chamber_k(kid) - 273.15, t_max(kid) - 273.15, ", Luft: %s" % str(k["air"]) if str(k["air"]) != "" else "", int(k["firings"])]


# ── Prüfungen und Spielstand ─────────────────────

func audit() -> Array:
	var p: Array = []
	var wb := ClaySystem.water_balance(ctx)
	if absf(float(wb["error_kg"])) > 1e-3:
		p.append("Keramik: Wasser-/Massenbilanz des Tons nicht geschlossen (%.6f kg)" % float(wb["error_kg"]))
	p.append_array(extract.audit())
	var lb := LimeSystem.balance(ctx)
	if absf(float(lb["error_mol"])) > 1e-6:
		p.append("Kalk: Calcium-Bilanz nicht geschlossen (%.9f mol)" % float(lb["error_mol"]))
	for kid in kilns:
		var k: Dictionary = kilns[kid]
		if float(k["energy_j"]) < -1e-6:
			p.append("Brennstelle #%d: negative Kammerenergie" % int(kid))
		if int(k["structure_id"]) != 0 and not ctx.structures.has(int(k["structure_id"])):
			p.append("Brennstelle #%d: Bauwerk #%d fehlt" % [int(kid), int(k["structure_id"])])
	return p


func to_dict() -> Dictionary:
	var ks := {}
	for kid in SaveManager.sorted_keys(kilns):
		ks[str(kid)] = (kilns[kid] as Dictionary).duplicate(true)
	var sh: Array = []
	for sid in SaveManager.sorted_keys(shield_last):
		sh.append([int(sid), int(shield_last[sid])])
	var lb: Array = []
	for lid in SaveManager.sorted_keys(loaded_by):
		if ctx.material_pieces.has(int(lid)):
			lb.append([int(lid), int(loaded_by[lid])])
	var out := {"kilns": ks, "next_id": next_id, "book": book.duplicate(true), "acc": snappedf(_acc, 1e-6), "dry_acc": snappedf(_dry_acc, 1e-6), "shield": sh, "loaded_by": lb}
	if extract.active():
		out["extract"] = extract.to_dict()
	return out


func from_dict(d: Dictionary) -> Array:
	kilns.clear()
	for k in d.get("kilns", {}):
		var kd: Dictionary = (d["kilns"][k] as Dictionary).duplicate(true)
		kd["id"] = int(kd["id"])
		kd["structure_id"] = int(kd.get("structure_id", 0))
		kd["firings"] = int(kd.get("firings", 0))
		kd["built_by"] = int(kd.get("built_by", 0))
		kd["air_by"] = int(kd.get("air_by", 0))
		kilns[int(k)] = kd
	next_id = int(d.get("next_id", 1))
	for bk in d.get("book", {}):
		book[bk] = d["book"][bk]
	for ik in ["fired_pieces", "cracked", "burst", "melts"]:
		book[ik] = int(book.get(ik, 0))
	_acc = float(d.get("acc", 0.0))
	_dry_acc = float(d.get("dry_acc", 0.0))
	shield_last = {}
	for e in d.get("shield", []):
		shield_last[int(e[0])] = int(e[1])
	loaded_by = {}
	for e2 in d.get("loaded_by", []):
		loaded_by[int(e2[0])] = int(e2[1])
	_bodies = true
	extract.vessels.clear()
	if d.has("extract"):
		extract.from_dict(d["extract"])
	return []


## Nach dem Laden: Abschirmung der Kammerstücke (gespeichert) und Wärmebilanz-Speicher wiederherstellen.
func after_load() -> void:
	ctx.sim.thermal.shielded = shield_last.duplicate()
	_sync_store()
