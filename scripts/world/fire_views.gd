class_name FireViews
extends RefCounted
## Alpha 1.10 (Plan B16): Flammen, Rauch und Feuerschein. FireSystem ist die Quelle der Wahrheit (burning, cells); hier wird nur gezeichnet.
## Brennende Stücke dicht beieinander sind ein Feuer. Die Flammenhöhe folgt aus der Leistung (Heskestad 1984: L = 0,235 · Q^0,4 − 1,02 · D, Q in kW,
## D = Durchmesser der Brandfläche in m), der Rauch zieht mit dem Wind des Wetters. Unter einer Erdabdeckung (Holzkohle) und aus Holz, in dem es nach
## einem Blitzschlag glimmt, gibt es nur Rauch.
## Gezeichnet wird mit kleinen Würfeln (MultiMesh); ihre Bewegung rechnet der Shader aus einer Uhr, die bei Pause stehen bleibt.

const PER_FIRE := 72
const PER_SMOKE := 14
const MAX_FIRES := 48          # die nächsten zuerst; brennt mehr (Buschfeuer), fehlen die fernsten
const MAX_LIGHTS := 5
const VIEW_M := 80.0
const JOIN_M := 0.5

const FLAME_CODE := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float u_t = 0.0;
varying vec3 v_col;
float h1(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
void vertex() {
	float s = INSTANCE_CUSTOM.x * 57.0 + 1.0;
	float len = INSTANCE_CUSTOM.z;
	float p = u_t * INSTANCE_CUSTOM.y + h1(s);
	float life = pow(fract(p), 1.35);
	float cyc = floor(p);
	float a = h1(s + cyc * 0.37) * 6.2832;
	float far = sqrt(h1(s + cyc * 0.83));
	float reach = (0.4 + 0.6 * h1(s + cyc * 0.61)) * (1.0 - 0.45 * far);
	float r = INSTANCE_CUSTOM.w * far * (1.0 - 0.8 * life);
	float sway = 0.08 * len * life * sin(u_t * 6.0 + s);
	float big = clamp(0.7 + len * 0.8, 0.7, 2.2) * (1.0 + 0.7 * INSTANCE_CUSTOM.w) * mix(1.0, 0.35, life);
	if (len < 0.01) { big = 0.0; }
	VERTEX = VERTEX * big + vec3(cos(a) * r + sway, len * life * reach, sin(a) * r + sway * 0.7);
	float hot = life / max(0.05, reach);
	v_col = hot < 0.3 ? mix(vec3(1.0, 0.93, 0.6), vec3(1.0, 0.66, 0.14), hot / 0.3) : mix(vec3(1.0, 0.66, 0.14), vec3(0.78, 0.13, 0.03), clamp((hot - 0.3) / 0.9, 0.0, 1.0));
}
void fragment() { ALBEDO = v_col; }
"""

const SMOKE_CODE := """
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform float u_t = 0.0;
uniform vec2 u_wind = vec2(0.0);
varying float v_a;
float h1(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
void vertex() {
	float s = INSTANCE_CUSTOM.x * 57.0 + 3.0;
	float p = u_t * INSTANCE_CUSTOM.y + h1(s);
	float life = fract(p);
	float cyc = floor(p);
	float a = h1(s + cyc * 0.41) * 6.2832;
	float up = 0.6 * INSTANCE_CUSTOM.z + (1.2 + 1.2 * INSTANCE_CUSTOM.z) * life;
	float r = INSTANCE_CUSTOM.w * 0.5 + 0.25 * life;
	float big = mix(0.7, 2.6, life) * clamp(0.5 + INSTANCE_CUSTOM.z, 0.5, 2.0);
	if (INSTANCE_CUSTOM.z < 0.01) { big = 0.0; }
	vec2 drift = u_wind * life * 0.9;
	VERTEX = VERTEX * big + vec3(cos(a) * r + drift.x, up, sin(a) * r + drift.y);
	v_a = 0.42 * smoothstep(0.0, 0.2, life) * (1.0 - life);
}
void fragment() { ALBEDO = vec3(0.32, 0.31, 0.30); ALPHA = v_a; }
"""

var life: LifeSimulation
var root: Node3D
var flames: MultiMeshInstance3D
var smoke: MultiMeshInstance3D
var lights: Array = []
var fires: Array = []          # was gerade gezeichnet wird [{key, pos, q_w, d_m, len_m, covered, held, slot}]
var _slots: Dictionary = {}          # Schlüssel → Platz im Netz (bleibt, solange das Feuer brennt)
var _set: Dictionary = {}          # Platz → {pos, len, r, smoke} (nur Änderungen schreiben)
var _t: float = 0.0


func setup(p_life: LifeSimulation, parent: Node3D) -> void:
	life = p_life
	root = Node3D.new()
	root.name = "Feueransicht"
	parent.add_child(root)
	flames = _mesh(FLAME_CODE, 0.055, PER_FIRE)
	smoke = _mesh(SMOKE_CODE, 0.1, PER_SMOKE)
	for i in MAX_LIGHTS:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.62, 0.28)
		l.shadow_enabled = false
		l.visible = false
		root.add_child(l)
		lights.append(l)


func _mesh(code: String, size: float, per: int) -> MultiMeshInstance3D:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * size
	bm.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = bm
	mm.instance_count = MAX_FIRES * per
	mm.visible_instance_count = 0
	for i in mm.instance_count:
		mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1.0e4, -1.0e3, -1.0e4), Vector3(2.0e4, 2.0e3, 2.0e4))          # der Shader verschiebt die Würfel
	root.add_child(mi)
	return mi


## Flammenhöhe [m] nach Heskestad (1984), Q in W, D in m; auch ein kleines Feuer bleibt sichtbar.
static func flame_height_m(q_w: float, d_m: float) -> float:
	return clampf(0.235 * pow(maxf(0.0, q_w) / 1000.0, 0.4) - 1.02 * d_m, 0.08, 3.0)


## Alle sichtbaren Feuer im Umkreis des Blicks. piece_nodes: gezeichnete Stücke (für die Fackel in der Hand).
func collect(focus: Vector3, piece_nodes: Dictionary = {}) -> Array:
	var ctx := life.ctx
	var fs: FireSystem = ctx.fire
	var out: Array = []
	if fs == null or not fs.active():
		return out
	var ids := fs.burning.keys()
	ids.sort()
	for id in ids:
		var mp: MaterialPiece = ctx.material_pieces.get(id, null)
		if mp == null or mp.position.distance_to(focus) > VIEW_M:
			continue
		var f := FireSystem.fuel(mp)
		var covered := bool(fs.burning[id].get("covered", false))
		var q := fs.burn_rate_kg_s(mp, f, float(fs.cfg.get("char_air", 0.08)) if covered else 1.0) * float(f.get("hoc", 0.0))
		var asm: Assembly = ctx.assemblies.get(mp.assembly_id, null)
		var held := mp.carrier_id != 0 or (asm != null and asm.carrier_id != 0)
		var pos := mp.position + Vector3(0, 0.02, 0)
		var area := maxf(0.0004, mp.dims_m.x * mp.dims_m.z)
		if bool(fs.burning[id].get("candle", false)):
			area = 0.0001          # Alpha 1.11: an der Kerze brennt nur der Docht, oben auf dem Wachs
			var cn: Node3D = piece_nodes.get(mp.assembly_id, null)
			pos = (cn.global_position if cn != null and cn.is_inside_tree() else mp.position) + Vector3(0, mp.dims_m.y, 0)
		elif held:
			area = 0.002          # die Fackel brennt am freien Ende (gegriffen wird das andere, LivingWorld._place_held)
			var n: Node3D = piece_nodes.get(id, null)
			if n != null and n.is_inside_tree():
				pos = n.global_position + n.global_transform.basis.x * mp.dims_m.x * 0.5
			else:
				pos += Vector3(0, 0.3, 0)
		var joined := false
		if not held and not bool(fs.burning[id].get("candle", false)):
			for c in out:
				if not c["held"] and bool(c["covered"]) == covered and (c["pos"] as Vector3).distance_to(pos) <= JOIN_M:
					c["pos"] = ((c["pos"] as Vector3) * float(c["area"]) + pos * area) / (float(c["area"]) + area)
					c["area"] = float(c["area"]) + area
					c["q_w"] = float(c["q_w"]) + q
					joined = true
					break
		if not joined:
			out.append({"key": "s%d" % id, "pos": pos, "q_w": q, "area": area, "covered": covered, "held": held})
	if ctx.ecology != null:
		var qc := float(fs.cfg.get("cell_burn_kg_s", 0.02)) * (0.5 + fs.dryness()) * float(fs.cfg.get("veg_hoc_j_kg", 1.6e7))
		var cs := fs.cells.keys()
		cs.sort()
		for c in cs:
			var cp := fs.cell_center(int(c))
			if cp.distance_to(focus) <= VIEW_M:
				out.append({"key": "z%d" % int(c), "pos": cp, "q_w": qc, "area": ctx.ecology.cell_area * 0.6, "covered": false, "held": false})
		# Glut im Holz nach einem Blitzschlag (Plan B18): nur Rauch
		for c in SaveManager.sorted_keys(fs.smolders):
			var sp := fs.cell_center(int(c))
			var pl: Plant = ctx.ecology.plants.get(int(fs.smolders[c]["plant"]), null)
			if pl != null:
				sp = pl.position + Vector3(0, 0.3, 0)
			elif ctx.material_pieces.has(int(fs.smolders[c]["piece"])):
				sp = (ctx.material_pieces[int(fs.smolders[c]["piece"])] as MaterialPiece).position
			if sp.distance_to(focus) <= VIEW_M:
				out.append({"key": "g%d" % int(c), "pos": sp, "q_w": 500.0, "area": 0.01, "covered": true, "held": false})
	for c in out:
		c["d_m"] = 2.0 * sqrt(float(c["area"]) / PI)
		c["len_m"] = flame_height_m(float(c["q_w"]), float(c["d_m"]))
		c["far"] = (c["pos"] as Vector3).distance_to(focus)
	if out.size() > MAX_FIRES:
		out.sort_custom(func(a, b): return float(a["far"]) < float(b["far"]))
		out = out.slice(0, MAX_FIRES)
	return out


## Je Bild: Uhr weiter (delta = 0 bei Pause), Feuer eintragen, Licht flackern lassen.
func sync(focus: Vector3, delta: float, piece_nodes: Dictionary = {}) -> void:
	_t = fmod(_t + minf(delta, 0.1), 3600.0)
	fires = collect(focus, piece_nodes)
	var live := {}
	for c in fires:
		live[c["key"]] = true
	for k in _slots.keys():
		if not live.has(k):
			_write(int(_slots[k]), Vector3.ZERO, 0.0, 0.0, 0.0)
			_slots.erase(k)
	var used := {}
	for k in _slots:
		used[_slots[k]] = true
	var top := 0
	for c in fires:
		if not _slots.has(c["key"]):
			var s := 0
			while used.has(s):
				s += 1
			_slots[c["key"]] = s
			used[s] = true
		var slot := int(_slots[c["key"]])
		c["slot"] = slot
		top = maxi(top, slot + 1)
		_write(slot, c["pos"], 0.0 if c["covered"] else float(c["len_m"]), float(c["d_m"]) * 0.5, clampf(float(c["len_m"]), 0.25, 2.0))
	flames.multimesh.visible_instance_count = top * PER_FIRE
	smoke.multimesh.visible_instance_count = top * PER_SMOKE
	flames.visible = top > 0
	smoke.visible = top > 0
	if top > 0:
		(flames.multimesh.mesh as BoxMesh).material.set_shader_parameter("u_t", _t)
		(smoke.multimesh.mesh as BoxMesh).material.set_shader_parameter("u_t", _t)
		(smoke.multimesh.mesh as BoxMesh).material.set_shader_parameter("u_wind", wind())
	_light(delta)


## Wohin der Wind weht [m/s], gleiche Richtung wie in FireSystem._step_cells.
func wind() -> Vector2:
	var cl = life.ctx.climate
	if cl == null or not cl.enabled:
		return Vector2(0.3, 0.1)
	var wd := deg_to_rad(float(cl.weather.wind_dir_deg) + 180.0)
	return Vector2(cos(wd), sin(wd)) * float(cl.weather.wind_m_s)


func _write(slot: int, pos: Vector3, len_m: float, r: float, smoke_m: float) -> void:
	var was: Dictionary = _set.get(slot, {})
	if not was.is_empty() and (was["pos"] as Vector3).is_equal_approx(pos) and absf(float(was["len"]) - len_m) < 0.01 and absf(float(was["r"]) - r) < 0.01 and absf(float(was["smoke"]) - smoke_m) < 0.02:
		return
	_set[slot] = {"pos": pos, "len": len_m, "r": r, "smoke": smoke_m}
	var tr := Transform3D(Basis.IDENTITY, pos)
	var n := clampi(int(18.0 + 54.0 * len_m), 18, PER_FIRE) if len_m > 0.0 else 0
	var mm := flames.multimesh
	for i in PER_FIRE:
		var k := slot * PER_FIRE + i
		mm.set_instance_transform(k, tr)
		mm.set_instance_custom_data(k, Color(fposmod(float(k) * 0.6180339, 1.0), 0.9 + 0.7 * fposmod(float(i) * 0.379, 1.0), len_m if i < n else 0.0, maxf(0.03, r)))
	var ms := smoke.multimesh
	for i in PER_SMOKE:
		var k2 := slot * PER_SMOKE + i
		ms.set_instance_transform(k2, tr)
		ms.set_instance_custom_data(k2, Color(fposmod(float(k2) * 0.7548777, 1.0), 0.22 + 0.14 * fposmod(float(i) * 0.569, 1.0), smoke_m, maxf(0.05, r)))


func _light(delta: float) -> void:
	var near := fires.filter(func(c): return not c["covered"])
	near.sort_custom(func(a, b): return float(a["far"]) < float(b["far"]))
	for i in MAX_LIGHTS:
		var l: OmniLight3D = lights[i]
		l.visible = i < near.size()
		if not l.visible:
			continue
		var c: Dictionary = near[i]
		var h := float(c["len_m"])
		l.position = (c["pos"] as Vector3) + Vector3(0, 0.25 + 0.5 * h, 0)
		l.omni_range = clampf(3.0 + 6.0 * h, 3.0, 14.0)
		if delta > 0.0 or l.light_energy <= 0.0:
			var ph := _t * 9.0 + float(int(c["slot"])) * 2.4
			l.light_energy = clampf(1.0 + 1.6 * h, 1.0, 4.0) * (0.88 + 0.12 * sin(ph) * sin(ph * 0.63 + 1.3))
