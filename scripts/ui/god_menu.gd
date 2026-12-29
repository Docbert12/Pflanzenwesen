class_name GodMenu
extends PanelContainer
## Göttermenü: Nahrung schenken, Material platzieren, Verletzung heilen – optional als Reaktion auf
## ein kürzlich beobachtetes Ereignis. Zeigt VOR der Ausführung Art, Ziel/Position, Menge/Umfang und
## das zugeordnete Ereignis. Die Ereigniszuordnung ist privates Spielerwissen (nur im Eingriffsprotokoll).
## Der Spieler spricht nicht mit Wesen und gibt ihnen keine Befehle.

signal want_position_pick(active: bool)

var life: LifeSimulation
var selected_id: int = 0
var picked_position = null           # Vector3 oder null
var picking: bool = false

var _kind: OptionButton
var _food: OptionButton
var _amount: SpinBox
## Platzierbare Stoffe (mind.json → god.materials) mit Anzeigenamen; seit Alpha 1.15 auch Metalle, Erze und Holzkohle.
const MATERIALS := {"stone": "Stein", "wood": "Holz", "copper": "Kupfer", "plant_fiber": "Pflanzenfasern", "tin": "Zinn", "lead": "Blei", "gold": "Gold", "silver": "Silber",
	"bronze": "Bronze", "brass": "Messing", "malachite": "Malachit (Kupfererz)", "tin_ore": "Zinnstein (Zinnerz)", "galena": "Bleiglanz (Bleierz)", "calamine": "Galmei (Zinkerz)", "charcoal": "Holzkohle",
	"iron_ore": "Eisenerz", "iron": "Eisen", "steel": "Stahl"}

var _material: OptionButton
var _heal: SpinBox
var _target_mode: OptionButton
var _pick_btn: Button
var _link: CheckBox
var _only_sel: CheckBox
var _events: ItemList
var _preview: Label
var _status: Label
var _ev_cache: Array = []
var _linked: Dictionary = {}
var _amount_row: HBoxContainer
var _mat_row: HBoxContainer
var _shape: OptionButton
var _heal_row: HBoxContainer
var _food_row: HBoxContainer
var _block_row: HBoxContainer
var _block: OptionButton
# Alpha 1.7 (D22): Teil einbauen/ausbauen
var _slot_row: HBoxContainer
var _tree_row: HBoxContainer
var _tree_mat: OptionButton
var _tree_kg: SpinBox
var _slot: OptionButton
var _inlay_row: HBoxContainer
var _inlay_mat: OptionButton
# Alpha 1.5 (AP11): Sandbox des Ökosystems
var _sandbox: CheckBox
var _sandbox_info: Label
var _species_row: HBoxContainer
var _species: OptionButton
var _eco_amount_row: HBoxContainer
var _eco_amount: SpinBox


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.1, 0.04, 0.93)
	sb.border_color = Color(1.0, 0.85, 0.3)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(8)
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(400, 0)
	var v := VBoxContainer.new()
	add_child(v)
	Nav.label(v, "GÖTTERMENÜ – sichtbare Eingriffe in die Welt", 14).modulate = Color(1, 0.9, 0.5)
	Nav.label(v, "Kein Sprechen, keine Befehle. Wie Wesen einen Eingriff deuten, entscheidet ihr eigener Geist – nur wer ihn sieht, weiß davon.", 11)
	_sandbox = CheckBox.new()
	_sandbox.text = "Sandbox-Modus (Ökosystem): Arten und Ressourcen ergänzen"
	_sandbox.focus_mode = Control.FOCUS_NONE
	_sandbox.tooltip_text = "Nur ausdrücklich: ohne Sandbox kehrt eine ausgestorbene Art nur zurück, wenn Samen hineinwehen. Jede Ergänzung wird gebucht, steht im Protokoll und in der Ökosystem-Übersicht."
	_sandbox.toggled.connect(_on_sandbox)
	v.add_child(_sandbox)
	_sandbox_info = Nav.label(v, "", 11)
	_sandbox_info.modulate = Color(1.0, 0.75, 0.35)
	var r1 := _row(v, "Eingriff:")
	_kind = OptionButton.new()
	for k in GodCommands.KINDS:
		_kind.add_item(GodCommands.KINDS[k])
		_kind.set_item_metadata(_kind.item_count - 1, k)
	_kind.item_selected.connect(func(_i): _update_rows(); refresh_preview())
	r1.add_child(_kind)
	_food_row = _row(v, "Nahrung:")
	_food = OptionButton.new()
	_food.add_item("Beeren (N001)")
	_food.set_item_metadata(0, "N001")
	_food.add_item("Pilz (N002)")
	_food.set_item_metadata(1, "N002")
	_food.item_selected.connect(func(_i): refresh_preview())
	_food_row.add_child(_food)
	_amount_row = _row(v, "Menge kg:")
	_amount = SpinBox.new()
	_amount.min_value = 0.05
	_amount.max_value = 1.0
	_amount.step = 0.05
	_amount.value = 0.2
	_amount.value_changed.connect(func(_x): refresh_preview())
	_amount_row.add_child(_amount)
	_mat_row = _row(v, "Material:")
	_material = OptionButton.new()
	for m in MATERIALS:
		_material.add_item(MATERIALS[m])
		_material.set_item_metadata(_material.item_count - 1, m)
	_material.item_selected.connect(func(_i):
		_pick_shape()
		refresh_preview())
	_mat_row.add_child(_material)
	_shape = OptionButton.new()
	for sh in GodCommands.PIECE_SHAPES:
		_shape.add_item(GodCommands.PIECE_SHAPES[sh]["label"])
		_shape.set_item_metadata(_shape.item_count - 1, sh)
	_shape.item_selected.connect(func(_i): refresh_preview())
	_mat_row.add_child(_shape)
	_block_row = _row(v, "Bodenart:")
	_block = OptionButton.new()
	for bt in ["soil", "sand", "gravel", "clay", "stone"]:
		_block.add_item({"soil": "Erde", "sand": "Sand", "gravel": "Kies", "clay": "Lehm und Ton", "stone": "Stein"}[bt])
		_block.set_item_metadata(_block.item_count - 1, bt)
	_block.item_selected.connect(func(_i): refresh_preview())
	_block_row.add_child(_block)
	_inlay_row = _row(v, "Material:")
	_inlay_mat = OptionButton.new()
	_inlay_mat.item_selected.connect(func(_i): refresh_preview())
	_inlay_row.add_child(_inlay_mat)
	_slot_row = _row(v, "Stelle:")
	_slot = OptionButton.new()
	_slot.item_selected.connect(func(_i): refresh_preview())
	_slot_row.add_child(_slot)
	_tree_row = _row(v, "Für den Baum:")
	_tree_mat = OptionButton.new()
	_tree_mat.item_selected.connect(func(_i): refresh_preview())
	_tree_row.add_child(_tree_mat)
	_tree_kg = SpinBox.new()
	_tree_kg.step = 0.5
	_tree_kg.suffix = "kg"
	_tree_kg.value_changed.connect(func(_x): refresh_preview())
	_tree_row.add_child(_tree_kg)
	_species_row = _row(v, "Art:")
	_species = OptionButton.new()
	_species.item_selected.connect(func(_i): refresh_preview())
	_species_row.add_child(_species)
	_eco_amount_row = _row(v, "Menge kg:")
	_eco_amount = SpinBox.new()
	_eco_amount.step = 0.0005
	_eco_amount.value_changed.connect(func(_x): refresh_preview())
	_eco_amount_row.add_child(_eco_amount)
	_heal_row = _row(v, "Heilen bis:")
	_heal = SpinBox.new()
	_heal.min_value = 0.1
	_heal.max_value = 1.0
	_heal.step = 0.1
	_heal.value = 0.5
	_heal.suffix = "Schaden"
	_heal.value_changed.connect(func(_x): refresh_preview())
	_heal_row.add_child(_heal)
	var r2 := _row(v, "Ziel:")
	_target_mode = OptionButton.new()
	_target_mode.add_item("beim ausgewählten Wesen")
	_target_mode.add_item("angeklickte Position")
	_target_mode.item_selected.connect(func(_i): refresh_preview())
	r2.add_child(_target_mode)
	_pick_btn = Button.new()
	_pick_btn.text = "Position wählen"
	_pick_btn.toggle_mode = true
	_pick_btn.focus_mode = Control.FOCUS_NONE
	_pick_btn.toggled.connect(func(on):
		picking = on
		_target_mode.select(1)
		want_position_pick.emit(on)
		refresh_preview())
	r2.add_child(_pick_btn)
	_link = CheckBox.new()
	_link.text = "als Reaktion auf ausgewähltes Ereignis"
	_link.focus_mode = Control.FOCUS_NONE
	_link.toggled.connect(func(_on): refresh_preview())
	v.add_child(_link)
	_only_sel = CheckBox.new()
	_only_sel.text = "nur Ereignisse des ausgewählten Wesens"
	_only_sel.focus_mode = Control.FOCUS_NONE
	_only_sel.button_pressed = true
	_only_sel.toggled.connect(func(_on): refresh_events())
	v.add_child(_only_sel)
	_events = ItemList.new()
	_events.custom_minimum_size = Vector2(380, 120)
	_events.add_theme_font_size_override("font_size", 11)
	_events.focus_mode = Control.FOCUS_NONE
	_events.item_selected.connect(func(i):
		if i < _ev_cache.size():
			_linked = _ev_cache[i]
			_link.button_pressed = true
		refresh_preview())
	v.add_child(_events)
	_preview = Label.new()
	_preview.add_theme_font_size_override("font_size", 12)
	_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview.custom_minimum_size = Vector2(380, 0)
	v.add_child(_preview)
	Nav.button(v, "Eingriff ausführen", execute)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 12)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(380, 0)
	_status.modulate = Color(1, 0.95, 0.7)
	v.add_child(_status)
	_update_rows()


## Alpha 1.15: nach einem Materialwechsel eine Form wählen, die es für das Material gibt.
func _pick_shape() -> void:
	var ok := GodCommands.shapes_of(str(_material.get_item_metadata(_material.selected)))
	for i in _shape.item_count:
		_shape.set_item_disabled(i, not str(_shape.get_item_metadata(i)) in ok)
	if not str(_shape.get_item_metadata(_shape.selected)) in ok and not ok.is_empty():
		for i in _shape.item_count:
			if str(_shape.get_item_metadata(i)) == str(ok[0]):
				_shape.select(i)


func _row(parent: Control, text: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	parent.add_child(h)
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(90, 0)
	l.add_theme_font_size_override("font_size", 12)
	h.add_child(l)
	return h


func _update_rows() -> void:
	var k := kind()
	_food_row.visible = k == "gift_food"
	_amount_row.visible = k == "gift_food"
	_mat_row.visible = k == "place_material"
	_heal_row.visible = k == "heal"
	_block_row.visible = k == "place_block"
	_slot_row.visible = k in ["build_in", "take_out"]
	_inlay_row.visible = k == "build_in"
	if k in ["build_in", "take_out"]:
		_fill_inlays()
	_tree_row.visible = k == "tree_material"
	if k == "tree_material":
		_fill_tree_materials()
	_species_row.visible = k in ["eco_seed", "eco_plant"]
	_eco_amount_row.visible = k in ["eco_seed", "eco_soil", "eco_litter"]
	if k in GodCommands.ECO_KINDS:
		_fill_species()
		var eco := _eco()
		if eco != null and k != "eco_plant":
			var lim: Array = eco.sandbox_cfg().get("limits_kg", {}).get(k, [0.0005, 1.0])
			_eco_amount.min_value = float(lim[0])
			_eco_amount.max_value = float(lim[1])
			_eco_amount.step = float(lim[0])
			_eco_amount.value = clampf(float(eco.sandbox_cfg().get("defaults_kg", {}).get(k, lim[0])), float(lim[0]), float(lim[1]))
	_refresh_sandbox()


## Stellen und Materialien aus der Konfiguration (creature_defaults.json → inlays) – neue Materialien brauchen kein neues Menü.
func _fill_inlays() -> void:
	if life == null or _slot.item_count > 0:
		return
	var icfg := BodyInlay.cfg(life.ctx)
	for m in icfg.get("materials", []):
		_inlay_mat.add_item(AppearanceSystem.material_name(life.sim.materials, str(m)))
		_inlay_mat.set_item_metadata(_inlay_mat.item_count - 1, str(m))
	for s in BodyInlay.slot_ids(icfg):
		_slot.add_item(BodyInlay.slot_label(icfg, str(s)))
		_slot.set_item_metadata(_slot.item_count - 1, str(s))


## Metall und Stein für den Lebensbaum (life_tree.json → minerals, D23 a).
func _fill_tree_materials() -> void:
	if life == null or _tree_mat.item_count > 0:
		return
	var mc := TreeMinerals.cfg(life.db.config("life_tree"))
	for m in mc.get("materials", []):
		_tree_mat.add_item(AppearanceSystem.material_name(life.sim.materials, str(m)))
		_tree_mat.set_item_metadata(_tree_mat.item_count - 1, str(m))
	var lim: Array = mc.get("god_kg_range", [0.5, 30.0])
	_tree_kg.min_value = float(lim[0])
	_tree_kg.max_value = float(lim[1])
	_tree_kg.value = float(mc.get("god_default_kg", 6.0))


func _eco() -> EcologySystem:
	if life == null:
		return null
	var pm = life.modules.get_module("ecology.plants")
	return pm.eco if pm != null else null


func _fill_species() -> void:
	var eco := _eco()
	if eco == null or _species.item_count > 0:
		return
	var ids: Array = eco.p.get("species", {}).keys()
	ids.sort()
	for sid in ids:
		_species.add_item("%s (%s)" % [str(eco.species(sid).get("name", sid)), sid])
		_species.set_item_metadata(_species.item_count - 1, sid)


func _on_sandbox(on: bool) -> void:
	var pm = life.modules.get_module("ecology.plants") if life != null else null
	if pm == null:
		return
	var r: Dictionary = pm.set_sandbox(on)
	_status.text = str(r["message"])
	_refresh_sandbox()
	refresh_preview()


## Zustand der Sandbox: Haken, Hinweis mit Zahl der Ergänzungen (auf Karten mit Profil „statisch“ ausgeblendet).
func _refresh_sandbox() -> void:
	if _sandbox == null:
		return
	var eco := _eco()
	var on_map := eco != null and eco.enabled()
	_sandbox.visible = on_map
	_sandbox_info.visible = on_map
	if not on_map:
		return
	_sandbox.set_pressed_no_signal(eco.sandbox)
	var st := eco.sandbox_totals()
	_sandbox_info.text = ("SANDBOX EIN – " if eco.sandbox else "Sandbox aus – ") + ("%d Ergänzungen bisher (stehen im Protokoll)." % int(st["count"]) if int(st["count"]) > 0 else "noch keine Ergänzungen.")


func kind() -> String:
	return str(_kind.get_item_metadata(_kind.selected))


func set_kind(k: String) -> void:
	for i in _kind.item_count:
		if _kind.get_item_metadata(i) == k:
			_kind.select(i)
	_update_rows()


## Baut den Befehl aus der aktuellen Auswahl.
func build_command() -> Dictionary:
	var cmd := {"kind": kind()}
	var by_pos := _target_mode.selected == 1
	if kind() in GodCommands.CREATURE_KINDS or not by_pos:
		cmd["target_id"] = selected_id
	if by_pos and not kind() in GodCommands.CREATURE_KINDS and picked_position != null:
		cmd["position"] = picked_position
		cmd["target_id"] = 0
	match kind():
		"gift_food":
			cmd["food_id"] = str(_food.get_item_metadata(_food.selected))
			cmd["amount_kg"] = _amount.value
		"place_material":
			cmd["material_id"] = str(_material.get_item_metadata(_material.selected))
			cmd["shape"] = str(_shape.get_item_metadata(_shape.selected))
		"heal":
			cmd["heal_amount"] = _heal.value
		"build_in", "take_out":
			if _slot.item_count > 0:
				cmd["slot"] = str(_slot.get_item_metadata(maxi(0, _slot.selected)))
				cmd["material_id"] = str(_inlay_mat.get_item_metadata(maxi(0, _inlay_mat.selected)))
		"tree_material":
			if _tree_mat.item_count > 0:
				cmd["material_id"] = str(_tree_mat.get_item_metadata(maxi(0, _tree_mat.selected)))
				cmd["amount_kg"] = _tree_kg.value
		"place_block":
			cmd["block_type"] = str(_block.get_item_metadata(_block.selected))
		"eco_seed", "eco_plant", "eco_soil", "eco_litter":
			if kind() in ["eco_seed", "eco_plant"] and _species.item_count > 0:
				cmd["species"] = str(_species.get_item_metadata(maxi(0, _species.selected)))
			if kind() != "eco_plant":
				cmd["amount_kg"] = _eco_amount.value
	if _link.button_pressed and not _linked.is_empty():
		cmd["linked_event"] = _linked.duplicate()
	return cmd


func set_picked_position(p: Vector3) -> void:
	picked_position = p
	picking = false
	_pick_btn.set_pressed_no_signal(false)
	want_position_pick.emit(false)
	refresh_preview()


func refresh_events() -> void:
	if life == null:
		return
	var keep := int(_linked.get("seq", -1))
	_ev_cache = life.ctx.interventions.recent_events(180.0, 30, selected_id if _only_sel.button_pressed else 0)
	_events.clear()
	for e in _ev_cache:
		_events.add_item("%6.0f s  %s  #%d" % [float(e["t"]), _ev_label(str(e["type"])), int(e["actor"])])
		if int(e["seq"]) == keep:
			_events.select(_events.item_count - 1)


static func _ev_label(t: String) -> String:
	return {"raise_arms": "Arme heben", "food_given": "Nahrung gegeben", "food_requested": "um Nahrung gebeten", "request_declined": "Bitte abgelehnt",
		"food_offered": "Nahrung angeboten", "offer_not_accepted": "Angebot nicht angenommen", "food_eaten": "gegessen", "food_taken": "Nahrung genommen",
		"death": "gestorben", "injury_visible": "Verletzung sichtbar", "food_appeared": "Gabe: Nahrung", "material_appeared": "Gabe: Material", "healed": "geheilt", "ground_changed": "Boden verändert (Eingriff)",
		"terrain_dug": "gegraben", "terrain_built": "verbaut", "terrain_collapsed": "eingestürzt", "plants_appeared": "Sandbox: Pflanzen/Boden ergänzt",
		"body_built_in": "Teil eingebaut (Eingriff)", "body_taken_out": "Teil ausgebaut (Eingriff)", "regard_shown": "Bewunderung oder Abscheu gezeigt",
		"tree_fed_material": "Gabe: Metall oder Stein für den Baum"}.get(t, t)


func refresh_preview() -> void:
	if life == null:
		return
	_refresh_sandbox()
	var cmd := build_command()
	var prep := GodCommands.prepare(life.ctx, cmd)
	var t: String = prep["text"]
	if _target_mode.selected == 1 and picked_position == null and not kind() in GodCommands.CREATURE_KINDS:
		t += "\n→ Erst „Position wählen“ und in die Welt klicken."
	if picking:
		t += "\n→ Klick in die Welt setzt die Position."
	if not prep["ok"]:
		t += "\nNicht ausführbar: " + "; ".join(prep["errors"])
	_preview.text = t


func execute() -> void:
	if life == null:
		return
	var r := life.ctx.interventions.execute(build_command())
	_status.text = str(r["message"])
	if r["ok"]:
		_linked = {}
		_link.button_pressed = false
	refresh_events()
	refresh_preview()
