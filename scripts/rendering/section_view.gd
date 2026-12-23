class_name SectionView
extends Node3D
## Alpha 1.15 (Plan V23): Schnittansicht (Taste X). Schneidet die Darstellung des Geländes über einer waagerechten Ebene weg, damit Stollen,
## Höhlen und Wesen unter Tage zu sehen sind. Reine Darstellung: Gelände, Simulation und Spielstand bleiben unberührt.
## Die Ebene liegt über dem Kopf des ausgewählten Wesens und folgt ihm; ohne Auswahl über dem Kamerapunkt. Bild auf/ab verschiebt sie
## blockweise. Durchschnittene feste Blöcke bekommen eine Deckfläche in der Farbe ihres Materials (abgedunkelt); Erz bleibt so erkennbar.
## Ausgeblendet werden solange Wasser, Fernsicht und alles, was über der Ebene steht (Pflanzen, Tiere, Wesen, Gegenstände).

const RADIUS_COLS := 44
const SHADER := "shader_type spatial;
uniform float clip_y = 100000.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (wp.y > clip_y + 0.002) { discard; }
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.85;
}
"

var on: bool = false
var offset: int = 0              # Verschiebung der Ebene in Blöcken (Bild auf/ab)
var level: int = 0               # erste weggeschnittene Zelle
var center: Vector2i = Vector2i(-9999, -9999)
var _version: int = -1
var _mat: ShaderMaterial
var _cap: MeshInstance3D
var _acc: float = 1.0
var _hidden: Array = []          # [Node3D] – von hier ausgeblendet
var _lw = null                   # LivingWorld


func setup(p_lw) -> void:
	_lw = p_lw
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_cap = MeshInstance3D.new()
	_cap.material_override = MaterialVisuals.vertex_color_material()
	_cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cap)


func toggle() -> void:
	on = not on
	offset = 0
	_acc = 1.0
	center = Vector2i(-9999, -9999)
	if on:
		_process(1.0)
	else:
		_apply_material(MaterialVisuals.vertex_color_material())
		_show_all()
		_cap.mesh = null


## Fokus: ausgewähltes Wesen, sonst Kamerapunkt. {"pos": Vector3, "level": int}
func focus() -> Dictionary:
	var ctx: LifeContext = _lw.life.ctx
	var cs := ctx.nav.cell
	if _lw.selected_id != 0 and ctx.creatures.has(_lw.selected_id):
		var cr: Creature = ctx.creatures[_lw.selected_id]
		return {"pos": cr.position, "level": int(round(cr.position.y / cs)) + cr.body_cells(cs)}
	var t: Vector3 = _lw.camera.target
	return {"pos": t, "level": int(round(t.y / cs)) + 2}


func _process(dt: float) -> void:
	if not on or _lw == null:
		return
	_acc += dt
	var f := focus()
	var ctx: LifeContext = _lw.life.ctx
	var lv := maxi(2, int(f["level"]) + offset)
	var c: Vector2i = ctx.nav.world_to_col(f["pos"])
	var moved := (c - center).length_squared() > 64
	if lv != level or moved or _version != ctx.nav.version:
		level = lv
		center = c
		_version = ctx.nav.version
		_mat.set_shader_parameter("clip_y", float(level) * ctx.nav.cell)
		_cap.mesh = _build_cap(ctx)
		_acc = 1.0
	if _acc >= 0.25:   # neu geladene Chunks und bewegte Dinge
		_acc = 0.0
		_apply_material(_mat)
		_hide_above(float(level) * ctx.nav.cell)


func _apply_material(m: Material) -> void:
	for ch in _lw.world.chunks.values():
		(ch as VoxelChunk).mesh_instance.material_override = m


func _hide_above(y: float) -> void:
	_show_all()
	for n in [_lw.world._water_mesh, _lw.world._sea_mesh, _lw.world.far]:
		_hide(n)
	for set_ in [_lw.views, _lw.piece_nodes, _lw.item_nodes]:
		for id in set_:
			var n = set_[id]["view"] if typeof(set_[id]) == TYPE_DICTIONARY else set_[id]
			if n is Node3D and (n as Node3D).global_position.y > y - 0.02:
				_hide(n)
	for n3 in _lw.plant_views.nodes.values() + _lw.plant_views.spot_nodes.values():
		if is_instance_valid(n3) and (n3 as Node3D).global_position.y > y - 0.02:
			_hide(n3)
	for n2 in _lw.life.objects_root.get_children():   # Pflanzen, Tiere, Bäume, Keimlinge, Fundstellen
		if n2 is Node3D and (n2 as Node3D).global_position.y > y - 0.02:
			_hide(n2)


func _hide(n) -> void:
	if n is Node3D and is_instance_valid(n) and (n as Node3D).visible:
		(n as Node3D).visible = false
		_hidden.append(n)


func _show_all() -> void:
	for n in _hidden:
		if is_instance_valid(n):
			(n as Node3D).visible = true
	_hidden.clear()


## Deckflächen der durchschnittenen festen Blöcke (Zelle unter der Ebene fest, darüber auch fest) – freie Oberflächen zeichnet das Gelände.
func _build_cap(ctx: LifeContext) -> ArrayMesh:
	var nav := ctx.nav
	var cs := nav.cell
	var ta := ctx.terrain
	var y := float(level) * cs
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var norms := PackedVector3Array()
	for z in range(maxi(0, center.y - RADIUS_COLS), mini(nav.d - 1, center.y + RADIUS_COLS) + 1):
		for x in range(maxi(0, center.x - RADIUS_COLS), mini(nav.w - 1, center.x + RADIUS_COLS) + 1):
			if nav.ground[x + nav.w * z] <= level:
				continue
			var t := ta.type_at(Vector3i(x, level - 1, z))
			if t == 0 or not ta.is_solid(Vector3i(x, level, z)):
				continue
			var col: Color = ctx.world.palette.colors[t].darkened(0.18)
			var a := Vector3(x * cs, y, z * cs)
			var b := Vector3((x + 1) * cs, y, z * cs)
			var c := Vector3((x + 1) * cs, y, (z + 1) * cs)
			var d := Vector3(x * cs, y, (z + 1) * cs)
			verts.append_array([a, b, c, a, c, d])
			for k in 6:
				cols.append(col)
				norms.append(Vector3.UP)
	var m := ArrayMesh.new()
	if verts.is_empty():
		return m
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_NORMAL] = norms
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func text() -> String:
	return "Schnittansicht an (Taste X): Gelände über Block %d weggeschnitten, Bild auf/ab verschiebt die Ebene." % level if on else "Schnittansicht aus."
