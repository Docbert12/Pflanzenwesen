class_name LivingWorld
extends Node3D
## Spielbare Lebenssimulation: Welt, Lebensbaum, Nahrung, 50 Pflanzenwesen, Beobachtungsfenster,
## Pause, Speichern/Laden und Entwicklermodus. Die Logik liegt vollständig in LifeSimulation;
## diese Szene stellt nur dar und leitet Bedienung weiter.
##
## Takt: _physics_process (fester Physiktakt) → LifeSimulation.step. Pause hält den SceneTree und
## die Simulationsuhr an; Kamera und Oberfläche laufen mit PROCESS_MODE_ALWAYS weiter.

## Startauftrag aus dem Menü: {"mode": "new"} oder {"mode": "load", "path": …};
## Alpha 1.2 (AP11): {"mode": "messung", "profile": …} = Messszene (BenchmarkScene)
static var pending: Dictionary = {"mode": "new"}

const SCENE := "res://scenes/living_world.tscn"

@onready var sim: Simulation = $Simulation
@onready var camera: LabCamera = $LabCamera
@onready var world: VoxelWorld = $VoxelWorld

var db := DefinitionDB.new()
var life := LifeSimulation.new()
var objects_root: Node3D
var creature_root: Node3D
var item_root: Node3D
var views: Dictionary = {}           # Wesen-ID -> {"view": CreatureView, "version": int, "anim": String}
var item_nodes: Dictionary = {}      # Gegenstand-ID -> MeshInstance3D
var selected_id: int = 0
var start_message: String = ""
var start_ok: bool = false
var errors: Array = []
var voxel_size: float = 0.02
var save_path: String = SaveManager.path_for()   # Tests verwenden einen eigenen Pfad
var loaded_time_s: float = -1.0      # Simulationszeit direkt nach Start/Laden (Prüfung: keine Offline-Zeit)

var _sun: DirectionalLight3D
## Alpha 1.3 (AP10): Zeitraffer – so viele unveränderte Simulationsschritte je Bild (Taste T: 1× → 2× → 5× → 10×).
const PANEL_TOP := 78                    # Oberkante der Fenster unter der zweizeiligen Kopfzeile
const TIME_LAPSE_STEPS := [1, 2, 5, 10]
const TIME_LAPSE_BUDGET_MS := 40.0
var time_lapse: int = 1
var _lapse_btn: Button
var time_lapse_reached: float = 1.0      # tatsächlich erreichtes Tempo: simulierte Sekunden je echter Sekunde (gemessen)
var real_run_s: float = 0.0              # echte Laufzeit dieser Sitzung ohne Pausen (nur Anzeige)
var _speed_sim_prev: float = 0.0
var _speed_real_acc: float = 0.0
var _sky: SkyView                 # Alpha 1.3 (AP11): sichtbarer Himmel (nur Welten mit Jahreszeiten)
var _env: Environment
var _marker: MeshInstance3D
var _inspector: CreatureInspector
var _population: PopulationPanel
var _events: EventViewer
var _perf: PerformanceMonitor
var _dev_panel: PanelContainer
var _top_label: Label
var _msg: Label
var _block_tip: Label                 # AP10: Block unter dem Mauszeiger (Spielerwissen)
var _work_marks: Node3D               # AP10: Arbeitsfortschritt an Blöcken
var _work_mark_nodes: Array = []
var _pause_btn: Button
var _dev_btn: Button
var _refill_box: CheckBox
var _behavior_box: CheckBox
var _side_opt: OptionButton
var _ui_accum := 0.0
var _item_mesh: SphereMesh
var _god: GodMenu
var _god_btn: Button
var _compare: PanelContainer
var _compare_a: RichTextLabel
var _compare_b: RichTextLabel
var compare_id: int = 0
var _god_ev_accum: int = 0
var piece_nodes: Dictionary = {}     # oberstes Objekt (Stück oder Verbund) -> Node3D (ObjectGenerator)
var lift_nodes: Dictionary = {}          # Alpha 1.18: Bauwerk-ID → gespannte Seile eines Hebewerks
var heater_nodes: Dictionary = {}    # Testheizung -> MeshInstance3D
var _exp: ExperimentInspector
var _know: KnowledgeViewer
var _ws_panel: PanelContainer
var _work_panel: PanelContainer
var work_labels: Dictionary = {}     # Wesen-ID -> Label3D (Arbeitsanzeige über dem Wesen, Prompt 6B)
var effect_nodes: Dictionary = {}    # Eingriffs-ID -> MeshInstance3D (Leuchten)
var storage_nodes: Dictionary = {}   # Lager-ID -> Node3D (Bodenrahmen + Beschriftung)
var site_nodes: Dictionary = {}      # Bauwerk-ID -> Node3D (Platzmarken + Beschriftung)
var social_labels: Dictionary = {}   # Wesen-ID -> Label3D (Symbol der sozialen Handlung)
var effect_root: Node3D
## Für Tests: feste KI-Anbindung statt der Anwendungseinstellungen (z. B. AIService.disabled()).
static var ai_service_override: AIService = null
var _ai_panel: AIStatusPanel
var _conv: ConversationViewer
var _map: OverviewMap                # Alpha 1.2 (AP10): Übersichtskarte (M)
var _eco_panel: EcologyPanel          # Alpha 1.5 (AP10): Ökosystem-Übersicht und Pflanzeninspektor (P)
var _animal_panel: AnimalPanel        # Alpha 1.9: Tierinspektor und Artenübersicht (L)
var _settlement_panel: SettlementPanel   # Alpha 1.12: Siedlung, Projekte, Ansprüche, Tausch (O)
var _doc_panel: DocumentViewer           # Alpha 1.16: Aufzeichnungen, Lernstand, Sammlungen (I)
var _society_panel: SocietyPanel         # Alpha 1.14: Gemeinschaften, Regeln, Deutungen, Konflikte, Gefangenschaft, Fürsorge (U)
var _tree_panel: TreeInspector         # Alpha 1.6: Baumfenster (B)
var _window_btn: MenuButton            # Alpha 1.9: Menü „Fenster“ in der Kopfzeile
var _window_calls: Array = []
var _chronicle_panel: ChroniclePanel   # Alpha 1.8: Erfindungs-Chronik und Ideenkatalog (J)
var plant_views: PlantViews           # Alpha 1.5 (AP10): Pflanzen in Sichtweite, Größe nach Stufe, Farbe nach Phase
var animal_views: AnimalViews         # Alpha 1.9: Tiere und Kadaver
var fire_views: FireViews             # Alpha 1.10: Flammen, Rauch, Feuerschein
var tree_views: TreeViews             # Alpha 1.6: Keimlinge der Lebensbäume, gegründete Bäume
var section_view: SectionView         # Alpha 1.15: Schnittansicht für Stollen (X)
var _pv_accum: float = 0.0
var world_session: WorldSession = null # Alpha 1.17: Inselwelt (null = einzelne Karte)
var _world_panel: WorldPanel
var _switch_label: Label
var benchmark: BenchmarkScene = null # Alpha 1.2 (AP11): Messszene „Leistungsprobe“ (nur im Modus „messung“)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	sim.initialize()
	sim.set_physics_process(false)          # Takt kommt ausschließlich aus LifeSimulation.step
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	if not db.load_all():
		errors.append_array(db.errors)
	voxel_size = float(db.config("world").get("voxel_sizes_m", {}).get("creature", 0.02))
	objects_root = Node3D.new()
	objects_root.name = "Weltobjekte"
	add_child(objects_root)
	creature_root = Node3D.new()
	creature_root.name = "Wesen"
	add_child(creature_root)
	item_root = Node3D.new()
	item_root.name = "Nahrungsportionen"
	add_child(item_root)
	effect_root = Node3D.new()
	effect_root.name = "Eingriffe"
	add_child(effect_root)
	_build_env()
	_build_ui()
	if not sim.is_ready() or not errors.is_empty():
		_fail("Initialisierung fehlgeschlagen:\n" + "\n".join(sim.init_errors + errors))
		return
	if not life.setup(sim, db, world, objects_root, _ai_service()):
		_fail("Lebenssimulation nicht startbar:\n" + "\n".join(life.errors))
		return
	var mode := str(pending.get("mode", "new"))
	if mode == "load":
		var path := str(pending.get("path", SaveManager.path_for()))
		save_path = path if not path.ends_with(".bak") else SaveManager.path_for()
		var r := SaveManager.load_into(life, path)
		if not r["ok"]:
			var bak := SaveManager.backup_path(path)
			var extra := ""
			if r.get("code", "") == "corrupt" and FileAccess.file_exists(bak) and SaveManager.read_file(bak)["ok"]:
				extra = "\n\nEine gültige Sicherung (%s) ist vorhanden – im Menü „Sicherung laden“ wählen." % bak
			_fail("Spielstand konnte nicht geladen werden:\n%s%s" % [r["message"], extra])
			return
		start_message = r["message"]
		if not r.get("cancelled_actions", []).is_empty():
			start_message += " Beim Laden abgebrochen: " + ", ".join(r["cancelled_actions"])
	elif mode == "welt":
		# Alpha 1.17: Insel einer Welt aus mehreren Inseln – laden oder zur Weltzeit neu beginnen
		world_session = WorldSession.new()
		var rs := world_session.open(life, str(pending.get("slug", "")), int(pending.get("nr", 1)), int(pending.get("start_population", -1)))
		if not rs.get("ok", false):
			world_session = null
			_fail("Insel konnte nicht geöffnet werden:\n" + str(rs.get("message", "")))
			return
		save_path = WorldStore.island_path(world_session.slug, world_session.nr)
		start_message = str(rs["message"])
		_world_panel.setup(world_session)
	elif mode == "workshop":
		var seed_w := int(pending.get("seed", db.config("world").get("seed", 12345)))
		save_path = SaveManager.path_for("werkstatt")
		var rw := life.new_workshop(seed_w, bool(pending.get("behavior", false)))
		if not rw.get("ok", false):
			_fail("Testwerkstatt konnte nicht erzeugt werden:\n" + str(rw.get("message", "")))
			return
		start_message = "TESTWERKSTATT (Testausrüstung, nicht im normalen Spiel): %s" % rw["message"]
	elif mode == "werkzeugkette":
		var seed_k := int(pending.get("seed", db.config("world").get("seed", 12345)))
		save_path = SaveManager.path_for("werkzeugkette")
		var rk := life.new_work_scene(seed_k, bool(pending.get("behavior", false)))
		if not rk.get("ok", false):
			_fail("Testszene Werkzeugkette konnte nicht erzeugt werden:\n" + str(rk.get("message", "")))
			return
		start_message = "TESTSZENE WERKZEUGKETTE (Testausrüstung, nicht im normalen Spiel): %s Ketten unten links gezielt auslösen." % rk["message"]
	elif mode == "messung":
		# Alpha 1.2 (AP11): Messszene „Leistungsprobe“ – neues Spiel auf einem Messprofil, Speichern aus
		var pid := str(pending.get("profile", "weite_landschaft"))
		var mt := BenchmarkScene.template_for(pid)
		if not mt.errors.is_empty():
			_fail("Messszene: " + "; ".join(mt.errors))
			return
		save_path = ""
		var tm0 := Time.get_ticks_usec()
		life.sim.settings["fixed_population"] = true      # Alpha 1.6 (D21): die Leistungsprobe misst weiter mit 50 Wesen
		var rm := life.new_game(mt.default_seed, "", mt)
		life.sim.settings.erase("fixed_population")
		var ng_ms := (Time.get_ticks_usec() - tm0) / 1000.0
		if not rm.get("ok", false):
			_fail("Messszene: neues Spiel nicht möglich:\n" + str(rm.get("message", "")))
			return
		benchmark = BenchmarkScene.new()
		add_child(benchmark)
		start_message = "LEISTUNGSPROBE (Messszene): %s – neues Spiel %.0f ms. Bitte nicht bedienen." % [str(BenchmarkScene.PROFILES[pid]["title"]), ng_ms]
		benchmark.set_meta("ng_ms", ng_ms)
		benchmark.set_meta("pid", pid)
	else:
		var map_id := str(pending.get("map", MapTemplate.DEFAULT_ID))
		var seed_value := int(pending.get("seed", db.config("world").get("seed", 12345)))
		# Entwicklerwerkzeuge (tools/capture_sky.gd --cell=…) dürfen eine fertige Vorlage übergeben (z. B. andere Blockgröße, nur im Speicher)
		var tpl: MapTemplate = pending.get("template") as MapTemplate
		life.start_choice = int(pending.get("start_population", -1))   # Alpha 1.6 (D21): Wahl im Neues-Spiel-Dialog
		var r2 := life.new_game(seed_value, map_id) if tpl == null else life.new_game(seed_value, "", tpl)
		if not r2["ok"]:
			_fail("Neues Spiel konnte nicht erzeugt werden:\n" + str(r2["message"]))
			return
		start_message = "Neues Spiel: %s Karte „%s“, Startwert %d." % [r2["message"], life.map.name, seed_value]
	pending = {"mode": "new"}
	start_ok = true
	_setup_large_view()
	loaded_time_s = life.ctx.now()
	var tp: Vector3 = life.tree_node.position
	camera.target = tp + Vector3(0, 1.0, 0)
	camera.distance = 22.0
	if not life.workshop.is_empty():
		var wa := life.ctx.creature(int(life.workshop["a"]))
		if wa != null:
			camera.target = wa.position + Vector3(0, 0.3, 0)
			camera.distance = 4.5
			selected_id = wa.id
	camera.pitch = -0.55
	camera.yaw = 0.6
	camera._apply()
	camera.object_picked.connect(_on_pick)
	plant_views = PlantViews.new()
	plant_views.setup(life, life.objects_root)
	plant_views.refresh(camera.target)
	tree_views = TreeViews.new()
	tree_views.setup(life, life.objects_root)
	section_view = SectionView.new()
	section_view.name = "Schnittansicht"
	add_child(section_view)
	section_view.setup(self)
	tree_views.refresh()
	animal_views = AnimalViews.new()
	animal_views.setup(life, life.objects_root)
	fire_views = FireViews.new()
	fire_views.setup(life, life.objects_root)
	if benchmark != null:
		benchmark.setup(self, str(benchmark.get_meta("pid")), float(benchmark.get_meta("ng_ms")))
	_sync_views(0.0)
	_msg.text = start_message
	_refresh_ui()


func _exit_tree() -> void:
	if world_session != null and world_session.switching.is_empty():
		world_session.close()
	life.dispose()


func _fail(text: String) -> void:
	start_ok = false
	errors.append(text)
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(c)
	var p := Nav.panel(c)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(620, 0)
	p.add_child(v)
	Nav.label(v, text, 15).modulate = Color(1, 0.7, 0.6)
	Nav.back_button(v, self)
	push_warning(text)


# ── Takt ──────────────────────────────────────────

func _physics_process(delta: float) -> void:
	if not start_ok:
		return
	if get_tree().paused:
		if life.ctx.ai != null:
			life.ctx.ai.update(true)     # Pause: Netzwerk weiter abfragen, aber nichts senden oder anwenden
		return
	if time_lapse <= 1:
		life.step(delta)
	else:
		life.step_many(delta, time_lapse, TIME_LAPSE_BUDGET_MS)


## Reale Laufzeit und tatsächlich erreichtes Tempo messen (je Sekunde echter Zeit; reine Anzeige, wirkt nicht auf die Simulation).
func _measure_speed(delta: float) -> void:
	if get_tree().paused:
		_speed_sim_prev = life.ctx.now()
		_speed_real_acc = 0.0
		return
	if real_run_s == 0.0:
		_speed_sim_prev = life.ctx.now()      # erster Aufruf (auch nach dem Laden eines Spielstands)
	real_run_s += delta
	_speed_real_acc += delta
	if _speed_real_acc >= 1.0:
		time_lapse_reached = (life.ctx.now() - _speed_sim_prev) / _speed_real_acc
		_speed_sim_prev = life.ctx.now()
		_speed_real_acc = 0.0


## Zeitangaben getrennt (Prompt 13 §9): simulierte Zeit, reale Laufzeit dieser Sitzung, gewünschtes und erreichtes Tempo.
func time_text() -> String:
	var t := life.ctx.now()
	var sim_days := t / life.ctx.day_night.day_length_s
	return "Simulierte Zeit: %s, %s (%s Spieltage seit Beginn)\nReale Laufzeit in dieser Sitzung: %d min %02d s\nTempo: gewünscht %d×, erreicht %s×" % [
		life.ctx.day_night.date_text(t), life.ctx.day_night.clock_text(t), ("%.2f" % sim_days).replace(".", ","),
		int(real_run_s) / 60, int(real_run_s) % 60, time_lapse, ("%.1f" % time_lapse_reached).replace(".", ",")]


## Zeitraffer weiterschalten (1× → 2× → 5× → 10× → 1×).
func cycle_time_lapse() -> void:
	var i := TIME_LAPSE_STEPS.find(time_lapse)
	time_lapse = TIME_LAPSE_STEPS[(i + 1) % TIME_LAPSE_STEPS.size()]
	if _lapse_btn != null:
		_lapse_btn.text = "Zeitraffer %d× (T)" % time_lapse
	_msg.text = "Zeitraffer aus (1×)." if time_lapse == 1 else "Zeitraffer %d× – gleiche Schritte, nur mehr je Bild (Taste T)." % time_lapse


func _process(delta: float) -> void:
	if not start_ok:
		return
	if world_session != null and world_session.process(delta):
		pending = {"mode": "welt", "slug": world_session.slug, "nr": int(world_session.switching["to"]), "start_population": _switch_population}
		Nav.go(get_tree(), SCENE)
		return
	if _switch_label != null:
		_switch_label.visible = world_session != null and not world_session.switching.is_empty()
		if _switch_label.visible:
			_switch_label.text = world_session.switch_text()
	_measure_speed(delta)
	_sync_views(0.0 if get_tree().paused else delta)
	if animal_views != null:
		animal_views.sync(camera.target, 0.0 if get_tree().paused else delta)
	if fire_views != null:
		fire_views.sync(camera.target, 0.0 if get_tree().paused else delta, piece_nodes)
	_update_light()
	_ui_accum += delta
	_pv_accum += delta
	if plant_views != null and _pv_accum >= 0.5:
		_pv_accum = 0.0
		plant_views.refresh(camera.target)
		if tree_views != null:
			tree_views.refresh()
	if _ui_accum >= 0.25:
		_ui_accum = 0.0
		_refresh_ui()
		_refresh_block_tip()
		_refresh_work_marks()


## AP10 (M10): Block unter dem Mauszeiger anzeigen – Material, Härte, Masse, laufende Arbeit. Spielerwissen.
func _refresh_block_tip() -> void:
	if _block_tip == null or life == null or life.ctx.earthworks == null:
		return
	var vp := get_viewport()
	var mp := vp.get_mouse_position()
	var hovered := vp.gui_get_hovered_control()
	if hovered != null and hovered != _block_tip:
		_block_tip.visible = false
		return
	var text := block_tip_text(camera.project_ray_origin(mp), camera.project_ray_normal(mp))
	_block_tip.visible = text != ""
	_block_tip.text = text
	_block_tip.position = Vector2(minf(mp.x + 16.0, vp.get_visible_rect().size.x - _block_tip.size.x - 8.0), mp.y + 18.0)


## Text zum Block, auf den ein Strahl zeigt (auch für Tests und Aufnahmen aufrufbar).
func block_tip_text(origin: Vector3, dir: Vector3) -> String:
	var h := world.raycast(origin, dir, 120.0)
	if not h.get("hit", false):
		return ""
	return EarthworksSystem.block_text(life.ctx.earthworks.block_info(h["cell"]))


## AP10 (M10): Arbeitsfortschritt am Block – über jeder Zelle, an der gegraben (orange) oder verdichtet (grün) wird,
## ein flacher Balken, so lang wie der Fortschritt.
func _refresh_work_marks() -> void:
	if life == null or life.ctx.earthworks == null:
		return
	if _work_marks == null:
		_work_marks = Node3D.new()
		_work_marks.name = "Arbeitsfortschritt"
		add_child(_work_marks)
	var marks: Array = life.ctx.earthworks.work_markers(48)
	var cs := world.data.cell_size
	while _work_mark_nodes.size() < marks.size():
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1, 1, 1)
		mi.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.no_depth_test = true
		mi.material_override = mat
		_work_marks.add_child(mi)
		_work_mark_nodes.append(mi)
	for i in _work_mark_nodes.size():
		var mi: MeshInstance3D = _work_mark_nodes[i]
		if i >= marks.size():
			mi.visible = false
			continue
		var m: Dictionary = marks[i]
		var c: Vector3i = m["cell"]
		var f := maxf(float(m["dig"]), float(m["build"]))
		var digging := float(m["dig"]) > 0.0
		mi.visible = f > 0.0
		mi.scale = Vector3(cs * maxf(0.05, f), cs * 0.08, cs * 0.18)
		mi.position = Vector3((c.x + 0.5) * cs - cs * (1.0 - maxf(0.05, f)) * 0.5, (c.y + 1) * cs + cs * 0.12, (c.z + 0.5) * cs)
		(mi.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.6, 0.2) if digging else Color(0.4, 0.9, 0.4)


# ── Darstellung ───────────────────────────────────

func _sync_views(delta: float) -> void:
	var ctx := life.ctx
	for id in ctx.creatures:
		var cr: Creature = ctx.creatures[id]
		var e: Dictionary = views.get(id, {})
		if e.is_empty():
			var v := CreatureGenerator.build_view(cr.plan, sim.materials, voxel_size)
			v.name = "Wesen_%d" % id
			v.set_process(false)          # Animation wird hier passend zur Handlung getaktet
			v.set_meta("creature_id", id)
			creature_root.add_child(v)
			e = {"view": v, "version": cr.body_version, "anim": "", "dead_pose": false}
			views[id] = e
		var view: CreatureView = e["view"]
		if int(e["version"]) != cr.body_version:
			view.rebuild()                 # nur bei Körperänderung, nicht pro Bild
			e["version"] = cr.body_version
			e["anim"] = ""
		view.position = cr.position
		var work_yaw := cr.heading
		if cr.alive and ctx.executor.running.has(id) and not ActionPoses.entry(ctx.executor.running[id]).is_empty():
			work_yaw = ActionPoses.view_heading(ctx.executor.running[id], cr, ctx)      # Alpha 1.9: beim Arbeiten zum Ziel gewandt (nur Darstellung)
		view.rotation.y = lerp_angle(view.rotation.y, work_yaw, 0.25) if work_yaw != cr.heading else cr.heading
		if not cr.alive:
			if cr.death.has("im_baum") or cr.death.has("verreist"):
				view.visible = false         # Alpha 1.14 (D23): vom Lebensbaum aufgenommen; Alpha 1.17: verreist
				continue
			if not e["dead_pose"]:
				view.animator.request("idle")
				view.animator.update(0.0)
				view.rotation.z = PI * 0.5   # liegender, inaktiver Körper
				view.position.y += 0.12
				e["dead_pose"] = true
			continue
		var anim := "idle"
		var side := "r"
		var rate := 1.0
		var drive := {}
		var holding := cr.held_object_id != 0
		var hold_mode := (cr.hold_mode if cr.hold_mode != "" else "one") if holding else ""
		var hold_side := cr.hold_side if cr.hold_side != "" else str(cr.caps.get("grasp_side", "r"))
		var walk_rate := clampf(cr.speed_now / float(ctx.c("locomotion").get("base_speed_m_s", 1.0)), 0.2, 1.5)
		e["anim_src"] = ""
		if ctx.executor.running.has(id):
			var a: GameAction = ctx.executor.running[id]
			e["anim_src"] = a.type          # Handlung, aus der die Animation in diesem Bild abgeleitet wurde
			var ad: Dictionary = a.state.get("anim", {})
			if str(ad.get("pose", "")) != "":
				# Prompt 6B: Arbeitshandlung liefert Pose, Phase und Fortschritt (nur lesend)
				anim = str(ad["pose"])
				side = hold_side
				drive = ad
				if anim == "walk_short" and cr.speed_now > 0.05:
					rate = walk_rate
			else:
				match a.type:
					"move_to":
						if holding:
							anim = "carry_two" if hold_mode == "two" else "carry"
							side = hold_side
							drive = {"pose": anim, "phase": "approach", "u": 0.0}
							rate = walk_rate if cr.speed_now > 0.05 else 1.0
						elif cr.lift_id != 0:
							anim = "raise_arms"          # Alpha 1.18: steht auf der Plattform und zieht am Seil
						elif cr.speed_now > 0.05:
							anim = "walk"
							rate = walk_rate
					"pick_up":
						anim = "grasp"
						side = str(a.state.get("side", cr.caps.get("grasp_side", "r")))
					"eat":
						if a.state.get("mode", "") == "carried":
							anim = "eat"
							side = str(a.state.get("side", cr.caps.get("feeding_side", "r")))
					"raise_arms":
						anim = "raise_arms"
					"show_regard":
						anim = {AppearanceSystem.ADMIRE: "admire", AppearanceSystem.AVERSE: "recoil"}.get(str(a.params.get("haltung", "")), "wonder")
					"give_food", "offer_food":
						anim = "grasp"
						side = str(cr.caps.get("grasp_side", "r"))
					_:
						var dv := ActionPoses.drive(a, cr, ctx)      # Alpha 1.9: Arbeitsbewegung zu Handlungen ohne eigene Pose
						if not dv.is_empty():
							anim = str(dv["pose"])
							side = hold_side
							drive = dv
		if anim == "idle" and holding:
			# Gehaltenes bleibt sichtbar in der Hand (Haltepose statt Ruhehaltung)
			anim = "carry_two" if hold_mode == "two" else "carry"
			side = hold_side
			drive = {"pose": anim, "phase": "hold", "u": 0.0}
		if anim != e["anim"]:
			var r := view.animator.request(anim, side)
			if not r.get("ok", false):
				view.animator.request("idle")   # Bewegung für diesen Körper nicht implementiert → Ruhehaltung
				anim = "idle"
				drive = {}
			e["anim"] = anim
		var info := {"tool_h": WorkPose.tool_reach(ctx, cr.held_object_id) if holding else 0.0,
			"hold_mode": "torch" if hold_mode == "one" and ctx.fire != null and ctx.fire.is_burning(cr.held_object_id) else hold_mode,
			"moving": cr.speed_now > 0.05, "target_local": null}
		if drive.has("target"):
			var tg: Array = drive["target"]
			info["target_local"] = WorkPose.to_local(cr.position, cr.heading, Vector3(float(tg[0]), float(tg[1]), float(tg[2])))
		view.animator.drive_data = drive
		view.animator.drive_info = info
		view.animator.update(delta * rate)
	# Nahrungsquellen: Größe zeigt Restmenge (im Profil „kreislauf“ zeigt PlantViews Stufe und Phase der Pflanze)
	var eco_views := plant_views != null and plant_views.eco() != null
	for fid in ([] if eco_views else life.plant_nodes.keys()):
		var n: Node3D = life.plant_nodes[fid]
		if not is_instance_valid(n):
			continue
		var f: FoodSource = ctx.foods[fid]
		var s := lerpf(0.3, 1.0, clampf(f.fraction(), 0.0, 1.0))
		if f.amount_kg <= 1e-6:
			s = 0.22
		n.scale = Vector3.ONE * s
	# Portionen (getragen oder am Boden)
	for iid in ctx.items:
		var it: FoodItem = ctx.items[iid]
		var node: MeshInstance3D = item_nodes.get(iid, null)
		if node == null:
			node = MeshInstance3D.new()
			node.mesh = _item_mesh
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.75, 0.15, 0.3) if it.food_id == "N001" else Color(0.85, 0.75, 0.55)
			node.material_override = m
			item_root.add_child(node)
			item_nodes[iid] = node
		var p := it.position + Vector3(0, 0.05, 0)
		if it.carrier_id != 0 and ctx.creatures.has(it.carrier_id):
			var cr2: Creature = ctx.creatures[it.carrier_id]
			var fwd := Vector3(sin(cr2.heading), 0, cos(cr2.heading))
			p = cr2.position + fwd * 0.18 + Vector3(0, float(cr2.plan.genes.get("stand_height_m", 0.35)) + 0.12, 0)
		node.position = p
		node.scale = Vector3.ONE * clampf(pow(it.mass_kg / 0.1, 1.0 / 3.0), 0.3, 1.2)
	for iid in item_nodes.keys():
		if not ctx.items.has(iid):
			item_nodes[iid].queue_free()
			item_nodes.erase(iid)
	_sync_social_labels()
	_sync_work_labels()
	_sync_pieces_and_effects()
	if selected_id != 0 and ctx.creatures.has(selected_id):
		_marker.visible = true
		_marker.position = ctx.creatures[selected_id].position + Vector3(0, 0.03, 0)
	else:
		_marker.visible = false


const SOCIAL_SYMBOL := {"request_food": "? Nahrung", "give_food": "→ gibt", "offer_food": "→ bietet an", "decline_request": "× nein", "raise_arms": "Arme heben", "talk": "„…“ spricht",
	"show_regard": ""}      # Alpha 1.7 (D22): Text je Haltung, siehe _social_symbol


static func _social_symbol(a: GameAction) -> String:
	if a.type == "show_regard":
		return str(AppearanceSystem.VERB.get(str(a.params.get("haltung", "")), ["", "Staunt über"])[1]).to_lower()
	return str(SOCIAL_SYMBOL[a.type])


## Kurze Symbole über Wesen während sozialer/ausdrucksvoller Handlungen (nur Darstellung).
func _sync_social_labels() -> void:
	var ctx := life.ctx
	var want := {}
	for id in ctx.executor.running:
		var a: GameAction = ctx.executor.running[id]
		if SOCIAL_SYMBOL.has(a.type):
			want[id] = _social_symbol(a) + ((" #%d" % a.target_id) if a.target_id != 0 else "")
	for id in social_labels.keys():
		if not want.has(id):
			social_labels[id].queue_free()
			social_labels.erase(id)
	for id in want:
		var l: Label3D = social_labels.get(id, null)
		if l == null:
			l = Label3D.new()
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.font_size = 40
			l.pixel_size = 0.004
			l.outline_size = 8
			l.no_depth_test = true
			l.modulate = Color(1, 0.95, 0.6)
			add_child(l)
			social_labels[id] = l
		l.text = want[id]
		l.position = ctx.creatures[id].position + Vector3(0, 1.25, 0)


## Prompt 6B: kurze Arbeitsanzeige über Wesen mit laufender Arbeitskette (Ziel, Handlung, Werkzeug, Last).
func _sync_work_labels() -> void:
	var ctx := life.ctx
	var want := {}
	if ctx.work != null:
		for aid in ctx.work.by_actor:
			var cr := ctx.creature(int(aid))
			if cr == null or not cr.alive:
				continue
			var v := ctx.work.status_view(cr, ctx)
			if v.is_empty():
				continue
			var line := "%s · %s" % [str(v["ziel"]), str(v["handlung"])]
			var extra: Array = []
			if int(v["werkzeug"]) != 0:
				extra.append("Werkzeug #%d" % int(v["werkzeug"]))
			if float(v["getragen_kg"]) > 0.0:
				extra.append("trägt %.2f kg" % float(v["getragen_kg"]))
			extra.append("%.0f %%" % (float(v["fortschritt"]) * 100.0))
			want[int(aid)] = line + "\n" + " · ".join(extra)
	for id in work_labels.keys():
		if not want.has(id):
			work_labels[id].queue_free()
			work_labels.erase(id)
	for id in want:
		var l: Label3D = work_labels.get(id, null)
		if l == null:
			l = Label3D.new()
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.font_size = 34
			# feste Bildschirmgröße (≈ 16 px), damit die Anzeige nah nicht das Bild verdeckt und fern lesbar bleibt
			l.fixed_size = true
			l.pixel_size = 0.0008
			l.outline_size = 8
			l.no_depth_test = true
			l.modulate = Color(0.75, 0.95, 1.0)
			add_child(l)
			work_labels[id] = l
		l.text = want[id]
		l.position = ctx.creatures[id].position + Vector3(0, 1.45, 0)


## Alpha 1.18: ein verbautes Teil so zeigen, wie es im Bauwerk sitzt (BuildingSystem.part_transform). Das Hubseil eines fertigen Hebewerks zeichnet
## _sync_lifts als gespannte Stränge, das Stück selbst ist dann nicht zu sehen.
func _place_built(n: Node3D, mp: MaterialPiece) -> void:
	var ctx := life.ctx
	var s: Structure = ctx.structures.get(mp.structure_id, null)
	n.visible = true
	n.position = mp.position
	n.rotation = Vector3.ZERO
	if s == null or not BuildingSystem.is_blueprint(ctx, s.blueprint):
		return
	for i in s.slots.size():
		if int(s.slots[i].get("part_id", 0)) == mp.id:
			n.transform = BuildingSystem.part_transform(ctx, s, i)
			if BuildingSystem.role_of(ctx, s, i) == "hubseil" and lift_nodes.has(s.id):
				n.visible = false
			return
	for j in s.joints:
		if int(j.get("cord", 0)) == mp.id:
			n.position = BuildingSystem.joint_place(ctx, s, int(j["joint"]))
			return


## Alpha 1.18: gespannte Seile der Hebewerke, bei jedem Bild auf die Höhe der Plattform gebracht.
func _sync_lifts() -> void:
	var ctx := life.ctx
	var ms: MechanicsSystem = ctx.mechanics
	var live := {}
	if ms != null:
		for sid in ms.lifts:
			var sp := ms.lift_spec(int(sid))
			if sp.is_empty() or not sp.has("rope_id"):
				continue
			live[sid] = true
			var root: Node3D = lift_nodes.get(sid, null)
			if root == null:
				root = Node3D.new()
				var mat := StandardMaterial3D.new()
				mat.albedo_color = MaterialVisuals.color(sim.materials, (ctx.material_pieces[int(sp["rope_id"])] as MaterialPiece).material_id).lightened(0.15)
				for k in 3:
					var mi := MeshInstance3D.new()
					var bm := BoxMesh.new()
					bm.size = Vector3(0.014, 1.0, 0.014)
					mi.mesh = bm
					mi.material_override = mat
					root.add_child(mi)
				effect_root.add_child(root)
				lift_nodes[sid] = root
			var s: Structure = ctx.structures[sid]
			root.position = Vector3(s.position.x, 0, s.position.z)
			root.rotation = Vector3(0, s.heading, 0)
			var top := s.position.y + 1.25
			var y := float(ms.lifts[sid]["y"])
			var ends := [[-0.05, y + 0.36, top], [0.05, y + 0.36, top], [-0.12, y + 0.95 if int(ms.lifts[sid]["rider"]) != 0 else float(sp["low"]) + 0.3, top]]
			if str(sp["kind"]) == "winde":
				ends = [[0.0, y + 0.03, top], [0.04, y + 0.03, top], [0.0, top - 0.02, top]]
			for k in 3:
				var mi2 := root.get_child(k) as MeshInstance3D
				var lo := float(ends[k][1])
				var hi := maxf(lo + 0.01, float(ends[k][2]))
				mi2.position = Vector3(float(ends[k][0]), (lo + hi) * 0.5, 0.0)
				mi2.scale = Vector3(1, hi - lo, 1)
	for sid in lift_nodes.keys():
		if not live.has(sid):
			(lift_nodes[sid] as Node3D).queue_free()
			lift_nodes.erase(sid)


func _sync_pieces_and_effects() -> void:
	var ctx := life.ctx
	# Gegenstände (Prompt 6): einzelne Stücke und Verbünde aus den tatsächlichen Daten (ObjectGenerator)
	var want := {}
	for pid in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[pid]
		if mp.assembly_id == 0:
			want[pid] = ObjectGenerator.signature(mp)
	for aid in ctx.assemblies:
		var holder: Creature = ctx.creatures.get((ctx.assemblies[aid] as Assembly).carrier_id, null)
		if holder != null and int(holder.tech.get("worn", 0)) == aid:
			continue          # Alpha 1.9: eine angezogene Körperhülle ist am Körper zu sehen (BodyPlan.wrap), nicht als loses Stück
		want[aid] = ObjectGenerator.assembly_signature(ctx.assemblies[aid], ctx)
	var props := {}          # Alpha 1.15: gesetzte Holzstützen stehen aufrecht
	if ctx.earthworks != null:
		for pc in ctx.earthworks.stability.props:
			props[int(ctx.earthworks.stability.props[pc]["piece"])] = true
	for id in want:
		var n: Node3D = piece_nodes.get(id, null)
		if n != null and str(n.get_meta("signature", "")) != str(want[id]):
			n.queue_free()
			n = null
		if n == null:
			n = ObjectGenerator.build_assembly(ctx.assemblies[id], ctx) if ctx.assemblies.has(id) else ObjectGenerator.build_piece(ctx.material_pieces[id], sim.materials)
			SignTexture.attach(n, ctx, id)      # Alpha 1.16: Zeichen auf Tafeln, Blättern, Kerbhölzern
			effect_root.add_child(n)
			piece_nodes[id] = n
		var carrier := ConstructionSystem.carrier_of(ctx, id)
		var pos = ctx.position_of(id)
		if pos == null:
			continue
		if carrier != 0 and ctx.creatures.has(carrier):
			var cr: Creature = ctx.creatures[carrier]
			if not _place_held(n, cr, id):
				n.position = pos
				n.rotation = Vector3(0.0, cr.heading - PI * 0.5, 0.35)
		elif props.has(id) and ctx.material_pieces.has(id):
			n.position = pos + Vector3(0, (ctx.material_pieces[id] as MaterialPiece).dims_m.x * 0.5, 0)
			n.rotation = Vector3(0.0, 0.0, PI * 0.5)
		elif ctx.boats != null and ctx.boats.boats.has(id):
			n.position = pos          # Alpha 1.17: schwimmt; Bug in Fahrtrichtung
			n.rotation = Vector3(0.0, float(ctx.boats.boats[id]["heading"]), 0.0)
		elif ctx.material_pieces.has(id) and (ctx.material_pieces[id] as MaterialPiece).structure_id != 0:
			_place_built(n, ctx.material_pieces[id])          # Alpha 1.18: Pfosten stehen, Balken liegen auf
		elif ctx.mechanics != null and ctx.mechanics.carts.has(id):
			var ct: Dictionary = ctx.mechanics.carts[id]          # Alpha 1.18: Deichsel nach vorn, auf der Rampe geneigt, Räder drehen sich mit dem Weg
			n.position = pos
			n.rotation = Vector3(-float(ct.get("pitch", 0.0)), float(ct["heading"]), 0.0)
			var rr := float(ctx.mechanics.spec(id).get("r", 0.1))
			for ch in n.get_children():
				if str(ch.name).begins_with("Rad_"):
					(ch as Node3D).rotation = Vector3(fposmod(float(ct["m"]) / maxf(0.02, rr), TAU), 0.0, 0.0)
		elif ctx.mechanics != null and ctx.mechanics.ramp_of_piece(id) != 0:
			n.transform = ctx.mechanics.ramp_transform(id)
		elif ctx.ladders.has(id):
			n.transform = LadderSystem.placed_transform(ctx, id)      # Alpha 1.9: aufgestellte Leiter steht an der Wand
		else:
			n.position = pos
			n.rotation = Vector3.ZERO
	_sync_lifts()
	_sync_storages_and_sites()
	for pid in piece_nodes.keys():
		if not want.has(pid):
			piece_nodes[pid].queue_free()
			piece_nodes.erase(pid)
	for hid in ctx.heaters:
		var h: TestHeater = ctx.heaters[hid]
		var hn: MeshInstance3D = heater_nodes.get(hid, null)
		if hn == null:
			hn = MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.22, 0.12, 0.22)
			hn.mesh = bm
			hn.material_override = StandardMaterial3D.new()
			effect_root.add_child(hn)
			heater_nodes[hid] = hn
		hn.position = h.position + Vector3(0, 0.06, 0)
		var hm: StandardMaterial3D = hn.material_override
		var on := h.slot_id != 0
		hm.albedo_color = Color(0.25, 0.25, 0.28)
		hm.emission_enabled = on
		hm.emission = Color(1.0, 0.35, 0.1)
		hm.emission_energy_multiplier = 1.2
	var now := ctx.now()
	var live := {}
	for e in ctx.interventions.effects:
		live[e["id"]] = true
		var n: MeshInstance3D = effect_nodes.get(e["id"], null)
		if n == null:
			n = MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.35
			sm.height = 0.7
			n.mesh = sm
			var em := StandardMaterial3D.new()
			em.albedo_color = Color(1.0, 0.9, 0.4, 0.35)
			em.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			em.emission_enabled = true
			em.emission = Color(1.0, 0.85, 0.3)
			em.emission_energy_multiplier = 2.0
			em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			n.material_override = em
			effect_root.add_child(n)
			effect_nodes[e["id"]] = n
		var left := float(e["until_t"]) - now
		n.position = (e["pos"] as Vector3) + Vector3(0, 0.3, 0)
		n.scale = Vector3.ONE * (0.6 + 0.4 * absf(sin(left * 3.0)))
	for k in effect_nodes.keys():
		if not live.has(k):
			effect_nodes[k].queue_free()
			effect_nodes.erase(k)


## Prompt 6B: gehaltenen Gegenstand an den Griffpunkt der tatsächlich animierten Hand setzen
## (einhändig: Griffrahmen der Hand bzw. des Hakens; zweihändig: zwischen beiden Händen, mittig).
## false → kein passendes Gelenk (Ersatzdarstellung an der Simulationsposition).
func _place_held(n: Node3D, cr: Creature, id: int) -> bool:
	var e: Dictionary = views.get(cr.id, {})
	if e.is_empty() or not cr.alive or cr.held_object_id != id:
		return false
	var view: CreatureView = e["view"]
	if not view.is_inside_tree():
		return false
	var half_h := 0.0
	var rod_len := 0.0
	for p in ConstructionSystem.parts_of(life.ctx, id):
		half_h = maxf(half_h, (p as MaterialPiece).dims_m.y * 0.5)
	if life.ctx.material_pieces.has(id) and (life.ctx.material_pieces[id] as MaterialPiece).shape == "rod":
		rod_len = (life.ctx.material_pieces[id] as MaterialPiece).dims_m.x
	if cr.hold_mode == "two":
		var gl := view.animator.grip_frame("l")
		var gr := view.animator.grip_frame("r")
		if not gl["ok"] or not gr["ok"]:
			return false
		var mid: Vector3 = ((gl["xform"] as Transform3D).origin + (gr["xform"] as Transform3D).origin) * 0.5
		var shift := 0.0          # Alpha 1.9: eine Leiter wird in der Mitte getragen (ihr Ursprung ist das untere Ende)
		if life.ctx.assemblies.has(id) and LadderSystem.check(life.ctx, id)["ok"]:
			shift = -0.5 * float(LadderSystem.check(life.ctx, id)["length_m"])
		n.global_transform = view.global_transform * Transform3D(Basis.IDENTITY, mid + Vector3(shift, -half_h, 0.0))
		return true
	var s := cr.hold_side if cr.hold_side != "" else str(cr.caps.get("grasp_side", "r"))
	var g := view.animator.grip_frame(s)
	if not g["ok"]:
		return false
	# Verbund: Ursprung = Griffpunkt; Stab: am Ende gegriffen; sonstiges Stück: mittig in der Hand
	var off := Vector3.ZERO
	if not life.ctx.assemblies.has(id):
		off = Vector3(rod_len * 0.5, -half_h, 0.0)
	n.global_transform = view.global_transform * (g["xform"] as Transform3D) * Transform3D(Basis.IDENTITY, off)
	return true


## Prompt 6B: Lagerplätze (Bodenrahmen) und Baustellen (Platzmarken: leer/belegt) sichtbar machen.
func _sync_storages_and_sites() -> void:
	var ctx := life.ctx
	for sid in ctx.storages:
		var s: StoragePlace = ctx.storages[sid]
		var sn: Node3D = storage_nodes.get(sid, null)
		if sn == null:
			sn = Node3D.new()
			sn.name = "Lager_%d" % sid
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.55, 0.42, 0.25)
			for k in 4:
				var bar := MeshInstance3D.new()
				var bm := BoxMesh.new()
				var along_x := k < 2
				bm.size = Vector3(s.size_m.x if along_x else 0.03, 0.025, 0.03 if along_x else s.size_m.y)
				bar.mesh = bm
				bar.material_override = mat
				var sgn := -1.0 if k % 2 == 0 else 1.0
				bar.position = Vector3(0.0, 0.0125, sgn * s.size_m.y * 0.5) if along_x else Vector3(sgn * s.size_m.x * 0.5, 0.0125, 0.0)
				sn.add_child(bar)
			var lbl := Label3D.new()
			lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lbl.font_size = 24
			lbl.fixed_size = true    # feste Bildschirmgröße (≈ 14 px)
			lbl.pixel_size = 0.001
			lbl.outline_size = 6
			lbl.position = Vector3(0, 0.3, 0)
			lbl.name = "Text"
			sn.add_child(lbl)
			effect_root.add_child(sn)
			storage_nodes[sid] = sn
		sn.position = s.position
		var u := StorageSystem.used(ctx, s)
		(sn.get_node("Text") as Label3D).text = "%s #%d · %.1f/%.0f kg" % [s.label, s.id, float(u.get("kg", 0.0)), s.capacity_kg]
	for sid in storage_nodes.keys():
		if not ctx.storages.has(sid):
			storage_nodes[sid].queue_free()
			storage_nodes.erase(sid)
	for bid in ctx.structures:
		var st: Structure = ctx.structures[bid]
		var bn: Node3D = site_nodes.get(bid, null)
		if bn == null or int(bn.get_meta("slots", -1)) != st.slots.size():
			if bn != null:
				bn.queue_free()
			bn = Node3D.new()
			bn.name = "Baustelle_%d" % bid
			bn.set_meta("slots", st.slots.size())
			for i in st.slots.size():
				var mk := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.07
				cm.bottom_radius = 0.07
				cm.height = 0.008
				mk.mesh = cm
				mk.material_override = StandardMaterial3D.new()
				mk.name = "Platz_%d" % i
				bn.add_child(mk)
			var lb := Label3D.new()
			lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lb.font_size = 24
			lb.fixed_size = true     # feste Bildschirmgröße (≈ 14 px)
			lb.pixel_size = 0.001
			lb.outline_size = 6
			lb.name = "Text"
			bn.add_child(lb)
			effect_root.add_child(bn)
			site_nodes[bid] = bn
		for i in st.slots.size():
			var mk2: MeshInstance3D = bn.get_node("Platz_%d" % i)
			mk2.position = StructureSystem.slot_world(st, i) + Vector3(0, 0.004, 0)
			var full := int(st.slots[i].get("part_id", 0)) != 0
			(mk2.material_override as StandardMaterial3D).albedo_color = Color(0.35, 0.75, 0.35) if full else Color(0.95, 0.85, 0.3)
			mk2.visible = st.status != "fertig"          # Alpha 1.18: Platzmarken nur, solange gebaut wird
		var lb2: Label3D = bn.get_node("Text")
		lb2.position = StructureSystem.slot_world(st, st.slots.size() / 2) + Vector3(0, 0.3, 0) if not st.slots.is_empty() else st.position + Vector3(0, 0.3, 0)
		lb2.text = "%s #%d · %d/%d · %s" % [st.label if st.label != "" else st.blueprint, st.id, st.filled(), st.slots.size(), st.status]
	for bid in site_nodes.keys():
		if not ctx.structures.has(bid):
			site_nodes[bid].queue_free()
			site_nodes.erase(bid)


func _update_light() -> void:
	var t := life.ctx.now()
	var l := life.ctx.day_night.light(t)
	_sun.rotation_degrees = life.ctx.day_night.sun_rotation_deg(t)
	_sun.light_energy = 0.05 + 1.0 * l
	_env.ambient_light_energy = 0.32 + 0.3 * l     # nachts gedimmt, aber beobachtbar (reine Darstellung)
	_env.background_color = Color(0.07, 0.09, 0.18).lerp(Color(0.55, 0.72, 0.88), l)
	if _sky != null:
		var ctx := life.ctx
		_sky.update(ctx.day_night, ctx.climate, t, camera.global_position, camera.target, camera.far)
		if _sky.active and ctx.climate != null and ctx.climate.enabled:
			# Wolken: Himmel wird grau; Blitz: kurze Aufhellung (reine Darstellung)
			var cl: float = ctx.climate.weather.cloud
			var day := ctx.day_night.clear_sky_light(t)
			_env.background_color = Color(0.07, 0.09, 0.18).lerp(Color(0.55, 0.72, 0.88), day).lerp(Color(0.16, 0.17, 0.2).lerp(Color(0.62, 0.65, 0.69), day), cl * 0.85)
			_env.ambient_light_energy += 1.6 * _sky.flash
	if _env.fog_enabled:
		_env.fog_light_color = _env.background_color


func _build_env() -> void:
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.55, 0.72, 0.88)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.7, 0.72, 0.8)
	_env.ambient_light_energy = 0.55
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-50, -40, 0)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 60.0
	add_child(_sun)
	_sky = SkyView.new()
	add_child(_sky)
	_marker = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.32
	tm.outer_radius = 0.4
	_marker.mesh = tm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(1, 0.9, 0.2)
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker.material_override = mm
	_marker.visible = false
	add_child(_marker)
	_item_mesh = SphereMesh.new()
	_item_mesh.radius = 0.05
	_item_mesh.height = 0.1
	_item_mesh.radial_segments = 8
	_item_mesh.rings = 4


# ── Auswahl ───────────────────────────────────────

func _on_pick(origin: Vector3, dir: Vector3, _additive: bool) -> void:
	if _god != null and _god.visible and _god.picking:
		var h := world.raycast(origin, dir, 200.0)
		if h["hit"]:
			_god.set_picked_position(origin + dir.normalized() * float(h["distance"]))
		else:
			_msg.text = "Kein Boden getroffen."
		return
	var best := 0
	var bd := 0.6
	for id in life.ctx.creatures:
		var cr: Creature = life.ctx.creatures[id]
		var c := cr.position + Vector3(0, 0.45, 0)
		var t := (c - origin).dot(dir)
		if t < 0.0:
			continue
		var d := (origin + dir * t).distance_to(c)
		if d < bd:
			bd = d
			best = id
	if best != 0:
		select(best)
		return
	# Alpha 1.9: Tier am Strahl → Tierinspektor
	if animal_views != null:
		var aid := animal_views.pick(origin, dir)
		if aid != 0:
			_animal_panel.animal_id = aid
			_animal_panel.visible = true
			_animal_panel.refresh(life, true)
			_msg.text = "Tier #%d ausgewählt (Tiere: Taste L)." % aid
			return
	# Alpha 1.5 (AP10): Pflanze am Strahl → Pflanzeninspektor
	if plant_views != null:
		var pid := plant_views.pick(origin, dir)
		if pid != 0:
			_eco_panel.plant_id = pid
			_eco_panel.visible = true
			_eco_panel.refresh(life, true)
			_msg.text = "Pflanze #%d ausgewählt (Ökosystem: Taste P)." % pid
			return
	# Gegenstände (Prompt 6): nächstes Objekt nahe am Strahl → Gegenstandsansicht
	var bo := 0
	var bdo := 0.25
	for id in piece_nodes:
		var p = life.ctx.position_of(id)
		if p == null:
			continue
		var c2: Vector3 = p + Vector3(0, 0.03, 0)
		var t2 := (c2 - origin).dot(dir)
		if t2 < 0.0:
			continue
		var d2 := (origin + dir * t2).distance_to(c2)
		if d2 < bdo:
			bdo = d2
			bo = id
	if bo != 0:
		_exp.object_id = bo
		_exp.visible = true
		_msg.text = "Gegenstand %s ausgewählt (Versuche/Gegenstand: Taste E)." % ConstructionSystem.label_of(life.ctx, bo)
		_refresh_ui()


func select(id: int) -> void:
	selected_id = id
	if _god != null:
		_god.selected_id = id
		_god.refresh_events()
		_god.refresh_preview()
	_refresh_ui()


func toggle_god_menu() -> void:
	_god.visible = not _god.visible
	if _god.visible:
		_god.selected_id = selected_id
		_god.refresh_events()
		_god.refresh_preview()


func toggle_compare() -> void:
	_compare.visible = not _compare.visible
	if _compare.visible and compare_id == 0:
		compare_id = selected_id


# ── Bedienung ─────────────────────────────────────

func toggle_pause() -> void:
	var p := not get_tree().paused
	sim.set_paused(p)                       # hält Uhr UND SceneTree an (Wasser, Bruchstücke)
	get_tree().paused = p
	_pause_btn.text = "▶ Weiter (Leertaste)" if p else "⏸ Pause (Leertaste)"
	_msg.text = "Pausiert – Kamera und Oberfläche bleiben bedienbar." if p else "Simulation läuft."


func do_save() -> void:
	if benchmark != null or save_path == "":
		_msg.text = "In der Messszene wird nicht gespeichert."
		return
	var r := SaveManager.save(life, save_path) if world_session == null else world_session.save()
	_msg.text = r["message"]


func do_load() -> void:
	if not FileAccess.file_exists(save_path):
		_msg.text = "Kein Spielstand vorhanden."
		return
	var check := SaveManager.read_file(save_path)
	if not check["ok"]:
		_msg.text = "Laden nicht möglich: " + str(check["message"])
		return
	pending = {"mode": "load", "path": save_path} if world_session == null else {"mode": "welt", "slug": world_session.slug, "nr": world_session.nr}
	Nav.go(get_tree(), SCENE)                # frische Szene → keine doppelte Registrierung


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	match k.keycode:
		KEY_SPACE:
			toggle_pause()
		KEY_T:
			cycle_time_lapse()
		KEY_F5:
			do_save()
		KEY_F9:
			do_load()
		KEY_G:
			toggle_god_menu()
		KEY_V:
			toggle_compare()
		KEY_K:
			toggle_ai_panel()
		KEY_E:
			_exp.visible = not _exp.visible
			_refresh_ui()
		KEY_W:
			_know.visible = not _know.visible
			_refresh_ui()
		KEY_C:
			toggle_conversations()
		KEY_M:
			toggle_map()
		KEY_P:
			toggle_ecology()
		KEY_L:
			toggle_animals()
		KEY_O:
			toggle_settlement()
		KEY_U:
			toggle_society()
		KEY_B:
			toggle_tree_panel()
		KEY_J:
			toggle_chronicle()
		KEY_X:
			toggle_section()
		KEY_I:
			toggle_documents()
		KEY_N:
			toggle_world()
		KEY_PAGEUP, KEY_PAGEDOWN:
			if section_view != null and section_view.on:
				section_view.offset += 1 if k.keycode == KEY_PAGEUP else -1
				_msg.text = section_view.text()
		KEY_F:
			if selected_id != 0 and life.ctx.creatures.has(selected_id):
				camera.focus_on(life.ctx.creatures[selected_id].position)


## Alpha 1.2 (AP10): Gestreamte Welten – Fernsicht bis zur Sichtweite, Kamera sieht so weit, Dunst am Horizont.
## „Lichtung“ bleibt wie bisher (ganz geladen, keine Fernsicht).
func _setup_large_view() -> void:
	var w := life.world
	if not w.render_streamed:
		return
	var far := w.ensure_far()
	var view := float(far.p["far_view_m"]) if far != null else 192.0
	camera.far = maxf(camera.far, view + 60.0)
	camera.max_distance = 120.0
	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_depth_begin = view * 0.45
	_env.fog_depth_end = view + 20.0
	_env.fog_light_color = _env.background_color
	_env.fog_density = 1.0


func toggle_map() -> void:
	_map.visible = not _map.visible
	if _map.visible:
		if _map.life != life or _map.image == null:
			_map.build(life)
		_map.refresh_terrain()
		_refresh_ui()


## Karte in der Bildmitte (Größe hängt von Kartenformat und Entwickleransicht ab).
func _center_map() -> void:
	_map.reset_size()
	_map.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


func _on_map_point(pos: Vector3) -> void:
	camera.target = pos + Vector3(0, 1.0, 0)
	camera._apply()
	_msg.text = "Kamera: %.0f m / %.0f m" % [pos.x, pos.z]


static func _ai_service() -> AIService:
	return ai_service_override if ai_service_override != null else AIService.shared()


func _dev_ai(kind: String) -> void:
	var cr := life.ctx.creature(selected_id)
	if cr == null:
		_msg.text = "Entwicklermodus: zuerst ein Wesen auswählen."
		return
	var r := life.ctx.ai.request_now(cr, kind)
	_msg.text = "[ENTWICKLERMODUS] " + str(r["message"])


func toggle_ai_panel() -> void:
	_ai_panel.visible = not _ai_panel.visible
	if _ai_panel.visible:
		_ai_panel.load_fields()
		_ai_panel.refresh()


## Alpha 1.5 (AP10): Ökosystem-Übersicht ein/aus.
func toggle_tree_panel() -> void:
	_tree_panel.visible = not _tree_panel.visible
	if _tree_panel.visible:
		_tree_panel.refresh(life, true)


func toggle_chronicle() -> void:
	_chronicle_panel.visible = not _chronicle_panel.visible
	if _chronicle_panel.visible:
		_chronicle_panel.refresh(life, true)


## Alpha 1.15: Gelände über dem Kopf des ausgewählten Wesens wegschneiden (Stollen ansehen).
func toggle_section() -> void:
	section_view.toggle()
	_msg.text = section_view.text()


## Alpha 1.16: Fenster für Aufzeichnungen, Lernstand und Sammlungen; verglichen wird mit dem zuvor ausgewählten Wesen.
func toggle_documents() -> void:
	_doc_panel.visible = not _doc_panel.visible
	if _doc_panel.visible:
		_doc_panel.creature_id = selected_id
		_doc_panel.refresh(true)


## Alpha 1.17: Weltkarte, Stand der Inseln, Wechsel.
var _switch_population := -1

func toggle_world() -> void:
	if world_session == null:
		_msg.text = "Dieses Spiel hat nur eine Karte. Eine Welt aus mehreren Inseln beginnt im Startbildschirm unter „Inselwelt“."
		return
	_world_panel.visible = not _world_panel.visible
	if _world_panel.visible:
		_world_panel.refresh(true)


func _on_switch_wanted(nr: int, start_population: int) -> void:
	var r := world_session.request_switch(nr)
	_msg.text = str(r["message"])
	if r["ok"]:
		_switch_population = start_population
		if not get_tree().paused:
			toggle_pause()
		_world_panel.refresh(true)


func toggle_society() -> void:
	_society_panel.visible = not _society_panel.visible
	if _society_panel.visible:
		_society_panel.creature_id = selected_id
		_society_panel.refresh(life, true)


func toggle_settlement() -> void:
	_settlement_panel.visible = not _settlement_panel.visible
	if _settlement_panel.visible:
		_settlement_panel.refresh(life, true)


func toggle_animals() -> void:
	_animal_panel.visible = not _animal_panel.visible
	if _animal_panel.visible:
		_animal_panel.refresh(life, true)


func toggle_ecology() -> void:
	_eco_panel.visible = not _eco_panel.visible
	if _eco_panel.visible:
		_eco_panel.refresh(life, true)


func toggle_conversations() -> void:
	_conv.visible = not _conv.visible
	if _conv.visible:
		_conv.refresh(life, selected_id)
	if _exp.visible:
		_exp.refresh(life, selected_id)
	if _know.visible:
		_know.refresh(life, selected_id)
	_ws_panel.visible = not life.workshop.is_empty() and not life.workshop.has("work_scene")
	_work_panel.visible = life.workshop.has("work_scene")


func _dev(op: String, material_id: String = "wood") -> void:
	if selected_id == 0:
		_msg.text = "Entwicklermodus: zuerst ein Wesen auswählen."
		return
	var side := "l" if _side_opt.selected == 0 else "r"
	var r := life.dev_body_change(selected_id, op, side, material_id)
	_msg.text = "[ENTWICKLERMODUS] " + str(r.get("message", "ok" if r.get("ok", false) else "fehlgeschlagen"))
	_refresh_ui()


## Eintrag im Menü „Fenster“ (Alpha 1.9).
func _window(text: String, cb: Callable) -> void:
	_window_btn.get_popup().add_item(text, _window_calls.size())
	_window_calls.append(cb)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	# Kopfzeile
	var top := Nav.panel(root)
	top.offset_left = 10
	top.offset_top = 8
	# Zwei Zeilen: Schaltflächen, darunter Datum/Uhr/Tempo – die Zeitangabe passte neben den Schaltflächen nicht mehr auf 1600 px
	var top_rows := VBoxContainer.new()
	top_rows.add_theme_constant_override("separation", 2)
	top.add_child(top_rows)
	var hb := HBoxContainer.new()
	top_rows.add_child(hb)
	Nav.back_button(hb, self).text = "◀ Menü"
	_pause_btn = Nav.button(hb, "⏸ Pause (Leertaste)", toggle_pause)
	_lapse_btn = Nav.button(hb, "Zeitraffer 1× (T)", cycle_time_lapse)
	Nav.button(hb, "Speichern (F5)", do_save)
	Nav.button(hb, "Laden (F9)", do_load)
	_dev_btn = Nav.button(hb, "Entwicklermodus", func():
		life.ctx.dev_mode = not life.ctx.dev_mode
		_dev_panel.visible = life.ctx.dev_mode)
	_god_btn = Nav.button(hb, "Göttermenü (G)", toggle_god_menu)
	Nav.button(hb, "Karte (M)", toggle_map)
	# Alpha 1.9: Die Fenster stehen in einem Menü – als einzelne Schaltflächen passten sie nicht mehr auf 1600 px. Die Tasten sind dieselben.
	_window_btn = MenuButton.new()
	_window_btn.text = "Fenster ▾"
	_window_btn.flat = false
	_window_btn.focus_mode = Control.FOCUS_NONE
	hb.add_child(_window_btn)
	_window_btn.get_popup().id_pressed.connect(func(i: int): (_window_calls[i] as Callable).call())
	_window("Vergleich (V)", toggle_compare)
	_window("KI (K)", toggle_ai_panel)
	_window("Gespräche (C)", toggle_conversations)
	_window("Versuche (E)", func(): _exp.visible = not _exp.visible; _refresh_ui())
	_window("Wissen (W)", func(): _know.visible = not _know.visible; _refresh_ui())
	_window("Pflanzen (P)", toggle_ecology)
	_window("Tiere (L)", toggle_animals)
	_window("Siedlung (O)", toggle_settlement)
	_window("Gemeinschaft (U)", toggle_society)
	_window("Lebensbaum (B)", toggle_tree_panel)
	_window("Chronik der Erfindungen (J)", toggle_chronicle)
	_window("Aufzeichnungen (I)", toggle_documents)
	_window("Welt (N)", toggle_world)
	_top_label = Nav.label(top_rows, "", 14, false)
	# Population links
	_population = PopulationPanel.new()
	root.add_child(_population)
	_population.position = Vector2(10, PANEL_TOP)
	_population.creature_selected.connect(select)
	# Inspektor rechts
	_inspector = CreatureInspector.new()
	root.add_child(_inspector)
	_inspector.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_inspector.offset_left = -410
	_inspector.offset_right = -10
	_inspector.offset_top = PANEL_TOP
	_inspector.offset_bottom = 640
	_inspector.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	# Ereignisse unten
	_events = EventViewer.new()
	root.add_child(_events)
	_events.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_events.offset_left = 10
	_events.offset_top = -230
	_events.offset_bottom = -34
	_events.grow_vertical = Control.GROW_DIRECTION_BEGIN
	# Meldungszeile
	_msg = Label.new()
	_msg.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_msg.offset_left = 12
	_msg.offset_top = -28
	_msg.offset_right = 1200
	_msg.add_theme_font_size_override("font_size", 13)
	_msg.modulate = Color(1, 0.95, 0.7)
	root.add_child(_msg)
	# AP10: Block unter dem Mauszeiger
	_block_tip = Label.new()
	_block_tip.add_theme_font_size_override("font_size", 12)
	_block_tip.modulate = Color(0.85, 0.95, 1.0)
	_block_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tip_bg := StyleBoxFlat.new()
	tip_bg.bg_color = Color(0.05, 0.06, 0.08, 0.95)
	tip_bg.set_content_margin_all(4)
	_block_tip.add_theme_stylebox_override("normal", tip_bg)
	_block_tip.visible = false
	var tip_layer := CanvasLayer.new()    # eigene Ebene: über allen Seitenleisten
	tip_layer.layer = 50
	tip_layer.name = "Blockhinweis"
	add_child(tip_layer)
	tip_layer.add_child(_block_tip)
	# Leistung
	_perf = PerformanceMonitor.new()
	root.add_child(_perf)
	_perf.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_perf.offset_left = -400
	_perf.offset_top = -70
	_perf.offset_right = -10
	_perf.offset_bottom = -8
	_perf.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_perf.grow_vertical = Control.GROW_DIRECTION_BEGIN
	# Entwicklermodus
	_dev_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.25, 0.08, 0.05, 0.92)
	sb.border_color = Color(1, 0.5, 0.2)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(8)
	_dev_panel.add_theme_stylebox_override("panel", sb)
	root.add_child(_dev_panel)
	_dev_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_dev_panel.offset_left = -820
	_dev_panel.offset_right = -420
	_dev_panel.offset_top = PANEL_TOP
	_dev_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_dev_panel.visible = false
	var dv := VBoxContainer.new()
	_dev_panel.add_child(dv)
	Nav.label(dv, "ENTWICKLERMODUS – Testeingriffe, kein Spielinhalt", 14).modulate = Color(1, 0.7, 0.4)
	Nav.label(dv, "Wirkt auf das ausgewählte Wesen. Prothesen sind Entwicklungsobjekte; die Wesen stellen sie noch nicht her.", 11)
	var sr := HBoxContainer.new()
	dv.add_child(sr)
	Nav.label(sr, "Seite:", 12, false)
	_side_opt = OptionButton.new()
	_side_opt.add_item("links")
	_side_opt.add_item("rechts")
	_side_opt.focus_mode = Control.FOCUS_NONE
	sr.add_child(_side_opt)
	var g := GridContainer.new()
	g.columns = 2
	dv.add_child(g)
	Nav.button(g, "Unterarm entfernen", _dev.bind("remove_forearm"))
	Nav.button(g, "Bein verletzen", _dev.bind("injure_leg"))
	Nav.button(g, "Holzprothese anbringen", _dev.bind("attach_prosthesis", "wood"))
	Nav.button(g, "Kupferprothese anbringen", _dev.bind("attach_prosthesis", "copper"))
	Nav.button(g, "Blatt entfernen", _dev.bind("remove_leaf"))
	Nav.button(g, "Wesen töten (Test)", _dev.bind("kill"))
	Nav.button(g, "KI: Plan anfragen (Test)", _dev_ai.bind("plan"))
	Nav.button(g, "KI: Gespräch anfragen (Test)", _dev_ai.bind("talk"))
	_behavior_box = CheckBox.new()
	_behavior_box.text = "Verhalten des Wesens anhalten"
	_behavior_box.focus_mode = Control.FOCUS_NONE
	_behavior_box.toggled.connect(func(on):
		var cr := life.ctx.creature(selected_id)
		if cr != null:
			cr.behavior_enabled = not on)
	dv.add_child(_behavior_box)
	_refill_box = CheckBox.new()
	_refill_box.text = "TESTOPTION: Nahrung regelmäßig nachfüllen"
	_refill_box.focus_mode = Control.FOCUS_NONE
	_refill_box.toggled.connect(func(on):
		life.ctx.refill_enabled = on
		life.ctx.log_event("test_refill_toggled", [], {"enabled": on}, "warning"))
	dv.add_child(_refill_box)
	# Göttermenü
	_god = GodMenu.new()
	_god.life = life
	root.add_child(_god)
	_god.position = Vector2(330, PANEL_TOP)
	_god.visible = false
	# KI-Panel und Gesprächsansicht (Prompt 5)
	_ai_panel = AIStatusPanel.new()
	_ai_panel.service = _ai_service()
	root.add_child(_ai_panel)
	_ai_panel.position = Vector2(330, PANEL_TOP)
	_ai_panel.visible = false
	_conv = ConversationViewer.new()
	root.add_child(_conv)
	_conv.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_conv.offset_left = -280
	_conv.offset_right = 280
	_conv.offset_top = -560
	_conv.offset_bottom = -240
	_conv.visible = false
	# Versuche/Gegenstand und Wissen (Prompt 6)
	_exp = ExperimentInspector.new()
	root.add_child(_exp)
	_exp.position = Vector2(330, PANEL_TOP)
	_exp.visible = false
	_know = KnowledgeViewer.new()
	root.add_child(_know)
	_know.position = Vector2(650, PANEL_TOP + 454)   # unten Mitte: neben der Ereignisliste (bis x ≈ 640), unter der Versuchsansicht
	_know.visible = false
	_build_workshop_panel(root)
	_build_work_panel(root)
	# Ökosystem (Alpha 1.5, AP10): rechts unter dem Inspektor
	_eco_panel = EcologyPanel.new()
	root.add_child(_eco_panel)
	_eco_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_eco_panel.offset_left = -460
	_eco_panel.offset_top = -600
	_eco_panel.offset_right = -10
	_eco_panel.offset_bottom = -120
	_eco_panel.visible = false
	_animal_panel = AnimalPanel.new()
	root.add_child(_animal_panel)
	_animal_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_animal_panel.offset_left = -460
	_animal_panel.offset_top = -600
	_animal_panel.offset_right = -10
	_animal_panel.offset_bottom = -120
	_animal_panel.visible = false
	_settlement_panel = SettlementPanel.new()
	root.add_child(_settlement_panel)
	_settlement_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_settlement_panel.offset_left = -490
	_settlement_panel.offset_top = -620
	_settlement_panel.offset_right = -10
	_settlement_panel.offset_bottom = -120
	_settlement_panel.visible = false
	_doc_panel = DocumentViewer.new()
	root.add_child(_doc_panel)
	_doc_panel.life = life
	_doc_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_doc_panel.offset_left = -510
	_doc_panel.offset_top = -680
	_doc_panel.offset_right = -10
	_doc_panel.offset_bottom = -120
	_doc_panel.visible = false
	_society_panel = SocietyPanel.new()
	root.add_child(_society_panel)
	_society_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_society_panel.offset_left = -510
	_society_panel.offset_top = -640
	_society_panel.offset_right = -10
	_society_panel.offset_bottom = -120
	_society_panel.visible = false
	_tree_panel = TreeInspector.new()
	root.add_child(_tree_panel)
	_tree_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_tree_panel.offset_left = 10
	_tree_panel.offset_top = -600
	_tree_panel.offset_right = 460
	_tree_panel.offset_bottom = -120
	_tree_panel.visible = false
	_world_panel = WorldPanel.new()          # Alpha 1.17
	root.add_child(_world_panel)
	_world_panel.position = Vector2(330, PANEL_TOP)
	_world_panel.visible = false
	_world_panel.switch_wanted.connect(_on_switch_wanted)
	_switch_label = Nav.label(root, "", 20, false)
	_switch_label.position = Vector2(420, 60)
	_switch_label.modulate = Color(1.0, 0.9, 0.5)
	_switch_label.visible = false
	_chronicle_panel = ChroniclePanel.new()
	root.add_child(_chronicle_panel)
	_chronicle_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_chronicle_panel.offset_left = 10
	_chronicle_panel.offset_top = -600
	_chronicle_panel.offset_right = 460
	_chronicle_panel.offset_bottom = -120
	_chronicle_panel.visible = false
	# Übersichtskarte (Alpha 1.2, AP10)
	_map = OverviewMap.new()
	root.add_child(_map)
	_map.set_anchors_preset(Control.PRESET_CENTER)
	_map.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_map.grow_vertical = Control.GROW_DIRECTION_BOTH
	_map.visible = false
	_map.point_chosen.connect(_on_map_point)
	# Vergleichsansicht
	_compare = PanelContainer.new()
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color(0.06, 0.08, 0.12, 0.94)
	cs.set_content_margin_all(8)
	_compare.add_theme_stylebox_override("panel", cs)
	root.add_child(_compare)
	_compare.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_compare.offset_left = -330
	_compare.offset_right = 330
	_compare.offset_top = -470
	_compare.offset_bottom = -240
	_compare.visible = false
	var cv := VBoxContainer.new()
	_compare.add_child(cv)
	var ch := HBoxContainer.new()
	cv.add_child(ch)
	Nav.label(ch, "Vergleich A ↔ B (B = ausgewähltes Wesen)", 13, false)
	Nav.button(ch, "Ausgewähltes als A", func(): compare_id = selected_id; _refresh_ui())
	var cols := HBoxContainer.new()
	cv.add_child(cols)
	for i in 2:
		var rt := RichTextLabel.new()
		rt.bbcode_enabled = true
		rt.custom_minimum_size = Vector2(320, 190)
		rt.add_theme_font_size_override("normal_font_size", 11)
		cols.add_child(rt)
		if i == 0:
			_compare_a = rt
		else:
			_compare_b = rt


func _refresh_ui() -> void:
	if not start_ok:
		return
	var ctx := life.ctx
	var t := ctx.now()
	if _eco_panel != null and _eco_panel.visible:
		_eco_panel.refresh(life)
	if _animal_panel != null and _animal_panel.visible:
		_animal_panel.refresh(life)
	if _settlement_panel != null and _settlement_panel.visible:
		_settlement_panel.creature_id = selected_id
		_settlement_panel.refresh(life)
	if _doc_panel != null and _doc_panel.visible:
		if _doc_panel.creature_id != selected_id:
			_doc_panel.compare_id = _doc_panel.creature_id       # das vorige Wesen bleibt zum Vergleich stehen
			_doc_panel.creature_id = selected_id
		_doc_panel.life = life
		_doc_panel.refresh()
	if _society_panel != null and _society_panel.visible:
		_society_panel.creature_id = selected_id
		_society_panel.refresh(life)
	if _world_panel != null and _world_panel.visible:
		_world_panel.refresh()
	if _tree_panel != null and _tree_panel.visible:
		_tree_panel.refresh(life)
	if _chronicle_panel != null and _chronicle_panel.visible:
		_chronicle_panel.refresh(life)
	# Prompt 13 §9: simulierte Zeit (Datum, Uhr), gewünschte und erreichte Beschleunigung und reale Laufzeit getrennt
	var lapse := "" if time_lapse <= 1 else "  · %d× (erreicht %s×)" % [time_lapse, ("%.1f" % time_lapse_reached).replace(".", ",")]
	_top_label.text = "  %s · %s · %s · Licht %.0f %%%s%s%s" % [ctx.day_night.date_text(t), ctx.day_night.clock_text(t), ctx.day_night.phase_name(t),
		ctx.day_night.light(t) * 100, lapse, "  · PAUSE" if get_tree().paused else "", ("  · ENTWICKLERMODUS" if ctx.dev_mode else "") + ("  · SANDBOX (Ökosystem)" if ctx.ecology != null and ctx.ecology.sandbox else "")]
	if _lapse_btn != null:
		_lapse_btn.tooltip_text = time_text()
	_population.refresh(life, selected_id)
	_inspector.show_creature(life, selected_id)
	_events.refresh(sim, selected_id)
	_perf.refresh(life)
	_dev_panel.visible = ctx.dev_mode
	var cr := ctx.creature(selected_id)
	if cr != null:
		_behavior_box.set_pressed_no_signal(not cr.behavior_enabled)
	_refill_box.set_pressed_no_signal(ctx.refill_enabled)
	if _compare.visible:
		_compare_a.text = CreatureInspector.compact(ctx, compare_id, selected_id)
		_compare_b.text = CreatureInspector.compact(ctx, selected_id, compare_id)
	if _ai_panel.visible:
		_ai_panel.ai = ctx.ai
		_ai_panel.refresh()
	if _conv.visible:
		_conv.refresh(life, selected_id)
	if _exp.visible:
		_exp.refresh(life, selected_id)
	if _know.visible:
		_know.refresh(life, selected_id)
	if _map.visible:
		_map.dev = ctx.dev_mode
		_map.selected_id = selected_id
		_map.set_camera(camera.global_position, -camera.global_transform.basis.z)
		_map.refresh_info()
		_center_map()
	_ws_panel.visible = not life.workshop.is_empty() and not life.workshop.has("work_scene")
	_work_panel.visible = life.workshop.has("work_scene")
	if _god.visible:
		_god.refresh_preview()
		_god_ev_accum += 1
		if _god_ev_accum >= 8:          # Ereignisliste alle ~2 s neu (Auswahl bleibt erhalten)
			_god_ev_accum = 0
			_god.refresh_events()



## Testwerkstatt-Bedienfeld (nur im Werkstatt-Modus sichtbar): gezielte Versuche 1–6.
func _build_workshop_panel(root: Control) -> void:
	_ws_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.09, 0.05, 0.92)
	sb.set_content_margin_all(6)
	_ws_panel.add_theme_stylebox_override("panel", sb)
	root.add_child(_ws_panel)
	# links zwischen Populationsfeld (bis y ≈ PANEL_TOP + 356) und Ereignisliste: überdeckt weder Wesenfenster (rechts),
	# Versuchsansicht (Mitte oben) noch Wissensansicht (Mitte unten)
	_ws_panel.position = Vector2(10, PANEL_TOP + 360)
	_ws_panel.custom_minimum_size = Vector2(312, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	_ws_panel.add_child(v)
	Nav.label(v, "TESTWERKSTATT – gezielt ausgelöst (Wesen A)", 11, true)
	for n in [1, 2, 3, 4, 5, 6]:
		var k: int = n
		_small(Nav.button(v, TestWorkshop.LABELS[k], func():
			var r := TestWorkshop.trigger(life, k)
			_msg.text = str(r["message"])
			_exp.visible = true
			_refresh_ui()))
	_small(Nav.button(v, "B übt das Verbinden (nach 6)", func():
		var r2 := TestWorkshop.trigger_practice(life)
		_msg.text = str(r2["message"])
		_refresh_ui()))
	_small(Nav.button(v, "Beobachtungslauf: eigenes Verhalten an/aus", func():
		var on := false
		for id in life.ctx.creatures:
			var cr: Creature = life.ctx.creatures[id]
			cr.behavior_enabled = not cr.behavior_enabled
			on = cr.behavior_enabled
		_msg.text = "Eigenständiges Verhalten der Testwesen %s (Versuche nur aus eigenem Antrieb)." % ("AN" if on else "AUS – nur gezielte Versuche")))
	_ws_panel.visible = false


## Testszene Werkzeugkette (Prompt 6B): Ketten und Fehlerfälle gezielt auslösen. Alles läuft über
## dieselben Systeme wie im normalen Spiel; die Knöpfe richten nur die Ausgangslage ein.
func _build_work_panel(root: Control) -> void:
	_work_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.1, 0.12, 0.93)
	sb.set_content_margin_all(6)
	_work_panel.add_theme_stylebox_override("panel", sb)
	root.add_child(_work_panel)
	_work_panel.position = Vector2(10, PANEL_TOP + 360)
	_work_panel.custom_minimum_size = Vector2(610, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	_work_panel.add_child(v)
	Nav.label(v, "WERKZEUGKETTE – gezielt ausgelöst (Testwesen) · links Ketten, rechts Fehlerfälle", 11, true)
	# zwei Spalten, damit das Feld die Ereignisliste unten links nicht verdeckt
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 1)
	v.add_child(grid)
	# Knöpfe: [kurze Beschriftung, Aufruf, ausführlicher Hinweis]
	var left: Array = []
	for goal in ["lagern", "bauen", "schmelzen"]:
		var g: String = goal
		left.append([WorkChainScene.GOAL_BUTTONS[g], func():
			var r := WorkChainScene.trigger(life, g)
			_msg.text = str(r.get("message", ""))
			_refresh_ui(), WorkChainScene.GOALS[g]])
	left.append(["Speichern (F5) · Laden (F9) setzt fort", func(): do_save(), "Speichern mitten in der Kette; nach dem Laden (F9) wird die Kette beim nächsten offenen Schritt fortgesetzt"])
	var right: Array = []
	for case in ["material", "weg", "arm", "schwer", "unterbrechen", "ungeeignet", "ohne_ofen"]:
		var c: String = case
		right.append([WorkChainScene.CASE_BUTTONS[c], func():
			var r2 := WorkChainScene.trigger_case(life, c)
			_msg.text = str(r2.get("message", ""))
			_refresh_ui(), WorkChainScene.CASES[c]])
	for i in maxi(left.size(), right.size()):
		for col in [left, right]:
			if i < (col as Array).size():
				var b := Nav.button(grid, str(col[i][0]), col[i][1])
				_small(b)
				b.custom_minimum_size = Vector2(300, 21)
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b.clip_text = true
				b.tooltip_text = str(col[i][2])
			else:
				grid.add_child(Control.new())
	_small(Nav.button(v, "Beobachtungslauf: eigenes Verhalten an/aus (autonom)", func():
		var on := false
		for id in life.ctx.creatures:
			var cr: Creature = life.ctx.creatures[id]
			cr.behavior_enabled = not cr.behavior_enabled
			on = cr.behavior_enabled
		_msg.text = "Eigenständiges Verhalten %s – Ketten nur noch aus eigenem Bedarf (Anzeige „autonom“)." % ("AN" if on else "AUS")))
	_work_panel.visible = false


func _small(b: Button) -> void:
	b.add_theme_font_size_override("font_size", 12)
	b.custom_minimum_size = Vector2(0, 22)
	b.clip_text = true
