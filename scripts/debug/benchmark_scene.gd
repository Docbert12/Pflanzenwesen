class_name BenchmarkScene
extends Node
## Alpha 1.2 (AP11, M12, W17, A7): Messszene „Leistungsprobe“ für den PC des Nutzers.
## Läuft in der echten Spielszene (LivingWorld, Modus „messung“): neues Spiel auf einem Messprofil, dann feste
## Kamerafahrt in Phasen (Start, Flug über die Karte, Übersicht). Gemessen werden je Bild die Bildzeit, die
## Grafikzeit (CPU-Seite und Grafikkarte, RenderingServer), Hauptthread und Physik, Zeichenaufrufe, Dreiecke,
## Darstellungs-Chunks, geladene Chunk-Spalten und Videospeicher; getrennt davon die Simulationszeit je Takt
## (LifeSimulation.perf, Module). Mehrere Profile laufen nacheinander (die Szene wird je Profil neu gestartet),
## am Ende steht ein Bericht in user://benchmark_report.txt (dieselbe Datei wie tools/benchmark_world.gd).
## Nur Messung: Die Simulation läuft wie im Spiel; Speichern ist in der Messszene abgeschaltet.

const REPORT := "user://benchmark_report.txt"

## Messprofile: Karte und Blockgröße. „weite_landschaft_025“ = Standardkarte bei 0,25 m (gleiche physische Größe).
const PROFILES := {
	"lichtung": {"map": "lichtung", "cell": 0.5, "title": "Lichtung 32 m (Ausgang, ganz geladen)"},
	"weite_landschaft": {"map": "weite_landschaft", "cell": 0.5, "title": "Weite Landschaft 144 m, Blockgröße 0,50 m (Standard)"},
	"weite_landschaft_025": {"map": "weite_landschaft", "cell": 0.25, "title": "Weite Landschaft 144 m, Blockgröße 0,25 m (experimentell)"},
	"tal_256": {"map": "tal_256", "cell": 0.5, "title": "Tal 256 m, Blockgröße 0,50 m (Messvorlage)"},
	"experimentell_512": {"map": "experimentell_512", "cell": 0.5, "title": "experimentell 512 m, Blockgröße 0,50 m (Messvorlage, lange Ladezeit)"},
}
## Auswahl im Startbildschirm (Reihenfolge = Anzeige). „standard“ ist die empfohlene Messung.
const SETS := [
	{"id": "standard", "title": "Standardmessung (≈ 5 min): Lichtung, Weite Landschaft 0,50 m und 0,25 m, Tal 256 m",
		"profiles": ["lichtung", "weite_landschaft", "weite_landschaft_025", "tal_256"]},
	{"id": "blockgroesse", "title": "Blockgrößenvergleich (≈ 3 min): Weite Landschaft 0,50 m und 0,25 m", "profiles": ["weite_landschaft", "weite_landschaft_025"]},
	{"id": "standardkarte", "title": "Nur Standardkarte (≈ 1,5 min): Weite Landschaft 0,50 m", "profiles": ["weite_landschaft"]},
	{"id": "gross", "title": "Große Messvorlagen (≈ 5 min + Ladezeit): Tal 256 m, experimentell 512 m", "profiles": ["tal_256", "experimentell_512"]},
]
## Phasen in Sekunden (ohne Aufwärmzeit). scale < 1 verkürzt alles (Tests).
const PHASES := [{"id": "start", "title": "Start (Kamera am Lebensbaum)", "secs": 15.0},
	{"id": "flug", "title": "Flug über die Karte (Streaming)", "secs": 40.0},
	{"id": "uebersicht", "title": "Übersicht (weit herausgezoomt, Drehung)", "secs": 12.0}]
const WARMUP_S := 3.0

## Ablauf über mehrere Szenenstarts hinweg (statisch, weil LivingWorld je Profil neu entsteht).
static var queue: Array = []        # Profil-IDs, die noch laufen
static var results: Array = []      # Ergebnisse fertiger Profile
static var scale: float = 1.0
static var set_title: String = ""
static var on_finished: Callable = Callable()   # Tests: statt Rückkehr ins Menü

var lw: LivingWorld
var profile_id: String = ""
var profile: Dictionary = {}
var new_game_ms: float = 0.0
var phase_i: int = -1               # -1 = Aufwärmen
var phase_t: float = 0.0
var samples: Array = []             # je Phase: Liste der Bildwerte
var phase_res: Array = []
var done: bool = false
var report_text: String = ""
var _vp_rid: RID
var _vsync_before: int = -1
var _sim0 := {}
var _rs0 := {}
var _st0 := {}
var _start_target := Vector3.ZERO
var _size_m := Vector3.ZERO
var _panel: PanelContainer
var _status: Label


## Startet eine Messreihe (Startbildschirm): Profile nacheinander, Bericht am Ende.
static func begin(tree: SceneTree, profile_ids: Array, p_scale: float = 1.0, title: String = "") -> void:
	queue = profile_ids.duplicate()
	results = []
	scale = p_scale
	set_title = title
	_next(tree)


static func _next(tree: SceneTree) -> void:
	if queue.is_empty():
		return
	var pid := str(queue.pop_front())
	LivingWorld.pending = {"mode": "messung", "profile": pid}
	Nav.go(tree, LivingWorld.SCENE)


## Vorlage eines Profils (mit Blockgröße), oder Fehlertext.
static func template_for(pid: String) -> MapTemplate:
	var p: Dictionary = PROFILES.get(pid, {})
	if p.is_empty():
		var t0 := MapTemplate.new()
		t0.errors.append("Unbekanntes Messprofil '%s'." % pid)
		return t0
	var t := MapTemplate.load_id(str(p["map"]))
	if t.errors.is_empty() and absf(t.cell_size_m - float(p["cell"])) > 1e-9:
		t = t.with_cell_size(float(p["cell"]))
	return t


func setup(p_lw: LivingWorld, pid: String, ng_ms: float) -> void:
	lw = p_lw
	profile_id = pid
	profile = PROFILES.get(pid, {})
	new_game_ms = ng_ms
	name = "Messszene"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_size_m = lw.life.ctx.terrain.size_m()
	_start_target = lw.camera.target
	_vp_rid = lw.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp_rid, true)
	if DisplayServer.get_name() != "headless":
		_vsync_before = DisplayServer.window_get_vsync_mode()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)   # echte Bildzeiten, nicht auf die Bildwiederholrate begrenzt
	_build_overlay()


func _exit_tree() -> void:
	if _vsync_before >= 0:
		DisplayServer.window_set_vsync_mode(_vsync_before)
	if _vp_rid.is_valid():
		RenderingServer.viewport_set_measure_render_time(_vp_rid, false)


func _process(delta: float) -> void:
	if done or lw == null or not lw.start_ok:
		return
	phase_t += delta
	if phase_i < 0:
		if phase_t >= WARMUP_S * scale:
			_begin_phase(0)
		return
	_drive_camera(phase_t)
	samples.append(_sample(delta))
	if phase_t >= float(PHASES[phase_i]["secs"]) * scale:
		phase_res.append(_finish_phase())
		if phase_i + 1 < PHASES.size():
			_begin_phase(phase_i + 1)
		else:
			_finish_profile()
	if Engine.get_process_frames() % 15 == 0:
		_status.text = "LEISTUNGSPROBE – %s\nPhase %d/%d: %s (%.0f s)\nBitte nicht bedienen; Bericht am Ende: %s" % [str(profile.get("title", profile_id)), phase_i + 1, PHASES.size(),
			str(PHASES[phase_i]["title"]), maxf(0.0, float(PHASES[phase_i]["secs"]) * scale - phase_t), ProjectSettings.globalize_path(REPORT)]


func _begin_phase(i: int) -> void:
	phase_i = i
	phase_t = 0.0
	samples = []
	_sim0 = lw.life.perf.duplicate(true)
	lw.life.modules.reset_timing()
	_rs0 = lw.world.render_summary()
	_st0 = lw.world.streamer.summary() if lw.world.streamer != null else {}


## Feste Kamerafahrt je Phase (wiederholbar): Start ruhig, Flug auf einer Acht über die Karte, Übersicht.
func _drive_camera(t: float) -> void:
	var cam := lw.camera
	var id := str(PHASES[phase_i]["id"])
	if id == "start":
		cam.target = _start_target
		cam.distance = 22.0
		cam.pitch = -0.55
	elif id == "flug":
		var dur := float(PHASES[phase_i]["secs"]) * scale
		var u := TAU * clampf(t / maxf(dur, 0.001), 0.0, 1.0)
		var ctr := Vector3(_size_m.x * 0.5, _start_target.y, _size_m.z * 0.5)
		var amp := Vector2(_size_m.x * 0.38, _size_m.z * 0.3)
		var p := ctr + Vector3(amp.x * sin(u), 0.0, amp.y * sin(2.0 * u))
		# vom Lebensbaum zur Acht und zurück: weich einblenden
		var w := clampf(minf(u, TAU - u) / 0.6, 0.0, 1.0)
		cam.target = _start_target.lerp(p, w)
		var top := lw.life.ctx.terrain.surface_height(int(cam.target.x / lw.life.ctx.terrain.cell_size()), int(cam.target.z / lw.life.ctx.terrain.cell_size()))
		cam.target.y = maxf(_start_target.y, (top + 1) * lw.life.ctx.terrain.cell_size() + 1.0) if top >= 0 else _start_target.y
		cam.distance = 24.0
		cam.pitch = -0.5
		cam.yaw = u * 0.5
	else:
		cam.target = Vector3(_size_m.x * 0.5, _start_target.y, _size_m.z * 0.5) if lw.world.render_streamed else _start_target
		cam.distance = cam.max_distance
		cam.pitch = -0.95
		cam.yaw += 0.25 * get_process_delta_time()
	cam._apply()


func _sample(delta: float) -> Dictionary:
	var vs := lw.life.ctx.terrain.view_stats()
	return {"dt": delta * 1000.0, "proc": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"phys": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		"cpu_render": RenderingServer.viewport_get_measured_render_time_cpu(_vp_rid) + RenderingServer.get_frame_setup_time_cpu(),
		"gpu": RenderingServer.viewport_get_measured_render_time_gpu(_vp_rid),
		"draws": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "prims": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"chunks": float(vs["render_chunks"]), "cols": float(vs["loaded_columns"]), "far": float(vs["far_visible"]),
		"vmem": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0}


static func _stats(vals: Array) -> Dictionary:
	if vals.is_empty():
		return {"avg": 0.0, "p50": 0.0, "p95": 0.0, "p99": 0.0, "max": 0.0}
	var s := vals.duplicate()
	s.sort()
	var sum := 0.0
	for v in s:
		sum += float(v)
	return {"avg": sum / s.size(), "p50": float(s[s.size() / 2]), "p95": float(s[mini(s.size() - 1, int(s.size() * 0.95))]),
		"p99": float(s[mini(s.size() - 1, int(s.size() * 0.99))]), "max": float(s[s.size() - 1])}


func _col(key: String) -> Array:
	var out: Array = []
	for smp in samples:
		out.append(float(smp[key]))
	return out


func _finish_phase() -> Dictionary:
	var ph: Dictionary = PHASES[phase_i]
	var res := {"id": ph["id"], "title": ph["title"], "frames": samples.size(), "secs": phase_t}
	for key in ["dt", "proc", "phys", "cpu_render", "gpu", "draws", "prims", "chunks", "cols", "far", "vmem"]:
		res[key] = _stats(_col(key))
	var perf: Dictionary = lw.life.perf
	var ticks := int(perf["ticks"]) - int(_sim0.get("ticks", 0))
	res["sim_ticks"] = ticks
	res["sim_avg_ms"] = (float(perf["sum_us"]) - float(_sim0.get("sum_us", 0))) / maxf(ticks, 1) / 1000.0
	res["sim_max_ms"] = float(perf["max_us"]) / 1000.0   # längster Takt seit Spielbeginn (Spitze)
	var rep := lw.life.modules.timing_report()
	var mods: Dictionary = rep["modules"]
	var keys: Array = mods.keys()
	keys.sort_custom(func(a, b): return float(mods[a]["avg_ms"]) > float(mods[b]["avg_ms"]))
	var top: Array = []
	for mid in keys.slice(0, 4):
		top.append("%s Ø %.2f ms" % [mid, float(mods[mid]["avg_ms"])])
	res["modules"] = ", ".join(top)
	var rs := lw.world.render_summary()
	var jobs := int(rs["completed"]) - int(_rs0.get("completed", 0))
	res["mesh_jobs"] = jobs
	res["mesh_job_avg_ms"] = (float(rs["job_ms"]) - float(_rs0.get("job_ms", 0.0))) / maxf(jobs, 1)
	res["mesh_commits"] = int(rs["committed"]) - int(_rs0.get("committed", 0))
	res["mesh_commit_max_ms"] = float(rs["max_commit_ms"])
	if lw.world.streamer != null:
		var st := lw.world.streamer.summary()
		res["col_loads"] = int(st["loads"]) - int(_st0.get("loads", 0))
		res["col_unloads"] = int(st["unloads"]) - int(_st0.get("unloads", 0))
		res["col_install_max_ms"] = float(st.get("max_install_ms", 0.0))
		res["col_gen_job_max_ms"] = float(st.get("max_gen_job_ms", 0.0))
	return res


func _finish_profile() -> void:
	done = true
	var ta := lw.life.ctx.terrain
	var ms := lw.world.data.memory_stats()
	var r := {"profile": profile_id, "title": profile.get("title", profile_id), "map": lw.life.map.id, "cell": ta.cell_size(), "world": WorldInfo.player_text(lw.life),
		"new_game_ms": new_game_ms, "phases": phase_res, "creatures": lw.life.ctx.creatures.size(), "alive": int(lw.life.population_summary()["alive"]),
		"audit": lw.life.audit().size(), "mem_static_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		"cells_mb": (int(ms["pool"]) + int(ms["index"]) + int(ms["profile"])) / 1048576.0, "render_radius_m": float(lw.world.render_p.get("render_radius_m", 0.0)),
		"far_view_m": float(lw.world.far.p["far_view_m"]) if lw.world.far != null else 0.0, "chunk_dims": str(lw.world.chunk_dims), "streamed": lw.world.render_streamed}
	results.append(r)
	if not queue.is_empty():
		_next.call_deferred(lw.get_tree())
		return
	report_text = report(results)
	var f := FileAccess.open(REPORT, FileAccess.WRITE)
	if f:
		f.store_string(report_text + "\n")
		f.close()
	_status.text = "LEISTUNGSPROBE fertig. Bericht: %s\n%s" % [ProjectSettings.globalize_path(REPORT), _short_summary(results)]
	_add_back_button()
	if on_finished.is_valid():
		on_finished.call(report_text)


static func _short_summary(rs: Array) -> String:
	var out: Array = []
	for r in rs:
		var fl: Dictionary = {}
		for ph in r["phases"]:
			if ph["id"] == "flug":
				fl = ph
		if not fl.is_empty():
			out.append("%s: Flug Ø %.1f ms je Bild (%.0f Bilder/s), 99 %% %.1f ms; Simulation Ø %.2f ms je Takt" % [r["title"], fl["dt"]["avg"], 1000.0 / maxf(fl["dt"]["avg"], 0.001), fl["dt"]["p99"], fl["sim_avg_ms"]])
	return "\n".join(out)


## Bericht (W17): Hardware, Weltgröße, Sichtweite, aktive Chunks, Bildzeiten, Simulationszeiten, Speicher,
## Netz- und Kollisionsdauer; Grafik und Simulation getrennt (A7).
static func report(rs: Array) -> String:
	var lines: Array = []
	var headless := DisplayServer.get_name() == "headless"
	lines.append("Pflanzenwesen – Leistungsprobe (Messszene, Alpha 1.2)")
	lines.append("Version %s · Godot %s · %s · %s" % [str(ProjectSettings.get_setting("application/config/version")), Engine.get_version_info()["string"], OS.get_name(), Time.get_datetime_string_from_system()])
	lines.append("Hardware: Prozessor %s (%d Kerne) · Grafik %s" % [OS.get_processor_name(), OS.get_processor_count(),
		"keine (headless – Bildzeiten nicht aussagekräftig)" if headless else "%s, %s, %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor(), RenderingServer.get_video_adapter_api_version()]])
	if not headless:
		lines.append("Fenster %s · Darstellung %s · Bildsynchronisation während der Messung aus" % [str(DisplayServer.window_get_size()), str(ProjectSettings.get_setting("rendering/renderer/rendering_method"))])
	if set_title != "":
		lines.append("Messreihe: " + set_title)
	lines.append("Phasen: " + ", ".join(PHASES.map(func(p): return "%s %.0f s" % [p["title"], float(p["secs"]) * scale])) + " (nach %.0f s Aufwärmen)" % (WARMUP_S * scale))
	lines.append("Grafik = Bildzeit, Grafikkarte (GPU) und Zeichnen auf dem Prozessor; Simulation = Takt der Lebenssimulation (1/60 s, unabhängig von der Grafik).")
	for r in rs:
		lines.append("")
		lines.append("── %s" % r["title"])
		lines.append("  Welt: %s · Darstellungs-Chunks %s Zellen · %s · neues Spiel %.0f ms · %d Wesen (%d lebend, Prüfung %s)" % [r["world"], r["chunk_dims"],
			("Sichtweite genaue Darstellung %.0f m, Fernsicht bis %.0f m" % [r["render_radius_m"], r["far_view_m"]]) if bool(r["streamed"]) else "ganze Karte geladen und dargestellt", r["new_game_ms"], r["creatures"], r["alive"], "ohne Befund" if int(r["audit"]) == 0 else "%d Befunde" % r["audit"]])
		lines.append("  Speicher: Prozess %.0f MB, Zellspeicher %.1f MB" % [r["mem_static_mb"], r["cells_mb"]])
		for ph in r["phases"]:
			var dt: Dictionary = ph["dt"]
			lines.append("  %s – %d Bilder in %.0f s:" % [ph["title"], ph["frames"], ph["secs"]])
			lines.append("    Grafik: Bildzeit Ø %.2f ms (%.0f Bilder/s) · Median %.2f · 95 %% %.2f · 99 %% %.2f · längstes %.1f ms; Grafikkarte Ø %.2f / 99 %% %.2f ms; Zeichnen (Prozessor) Ø %.2f ms; Hauptthread Ø %.2f ms" % [
				dt["avg"], 1000.0 / maxf(dt["avg"], 0.001), dt["p50"], dt["p95"], dt["p99"], dt["max"], ph["gpu"]["avg"], ph["gpu"]["p99"], ph["cpu_render"]["avg"], ph["proc"]["avg"]])
			lines.append("    Szene: Zeichenaufrufe Ø %.0f · Dreiecke Ø %.0f · Darstellungs-Chunks Ø %.0f (max %.0f) · Chunk-Spalten geladen Ø %.0f (max %.0f) · Fernsicht-Kacheln sichtbar Ø %.0f · Videospeicher max %.0f MB" % [
				ph["draws"]["avg"], ph["prims"]["avg"], ph["chunks"]["avg"], ph["chunks"]["max"], ph["cols"]["avg"], ph["cols"]["max"], ph["far"]["avg"], ph["vmem"]["max"]])
			lines.append("    Netze und Kollision: %d Aufträge (Ø %.2f ms im Hintergrund), %d Übergaben (längste %.2f ms im Hauptthread)%s" % [ph["mesh_jobs"], ph["mesh_job_avg_ms"], ph["mesh_commits"], ph["mesh_commit_max_ms"],
				("; Spalten geladen %d, entladen %d (Übergabe längste %.2f ms, Erzeugung längste %.1f ms)" % [ph["col_loads"], ph["col_unloads"], ph["col_install_max_ms"], ph["col_gen_job_max_ms"]]) if ph.has("col_loads") else ""])
			lines.append("    Simulation: %d Takte, Ø %.2f ms je Takt, längster Takt seit Spielbeginn %.1f ms (Physik Ø %.2f ms je Bild); Module: %s" % [ph["sim_ticks"], ph["sim_avg_ms"], ph["sim_max_ms"], ph["phys"]["avg"], ph["modules"]])
	var cmp := compare(rs)
	if cmp != "":
		lines.append("")
		lines.append(cmp)
	return "\n".join(lines)


## Blockgrößenvergleich (M5): Standardkarte 0,50 m gegen 0,25 m, Phase „Flug“.
static func compare(rs: Array) -> String:
	var a: Dictionary = {}
	var b: Dictionary = {}
	for r in rs:
		if r["profile"] == "weite_landschaft":
			a = r
		elif r["profile"] == "weite_landschaft_025":
			b = r
	if a.is_empty() or b.is_empty():
		return ""
	var fa: Dictionary = a["phases"][1] if a["phases"].size() > 1 else {}
	var fb: Dictionary = b["phases"][1] if b["phases"].size() > 1 else {}
	if fa.is_empty() or fb.is_empty():
		return ""
	var rows := [["Bildzeit Ø ms (Flug)", fa["dt"]["avg"], fb["dt"]["avg"]], ["Bildzeit 99 % ms (Flug)", fa["dt"]["p99"], fb["dt"]["p99"]],
		["Grafikkarte Ø ms (Flug)", fa["gpu"]["avg"], fb["gpu"]["avg"]], ["Dreiecke Ø (Flug)", fa["prims"]["avg"], fb["prims"]["avg"]],
		["Simulation Ø ms je Takt (Flug)", fa["sim_avg_ms"], fb["sim_avg_ms"]], ["Netzauftrag Ø ms", fa["mesh_job_avg_ms"], fb["mesh_job_avg_ms"]],
		["Übergabe längste ms", fa["mesh_commit_max_ms"], fb["mesh_commit_max_ms"]], ["Neues Spiel ms", a["new_game_ms"], b["new_game_ms"]],
		["Prozess-Speicher MB", a["mem_static_mb"], b["mem_static_mb"]], ["Videospeicher max MB (Flug)", fa["vmem"]["max"], fb["vmem"]["max"]]]
	var out: Array = ["Blockgrößenvergleich Standardkarte (gleiche physische Größe 144 × 48 × 144 m):", "| Größe | 0,50 m | 0,25 m | Faktor |", "|---|---|---|---|"]
	for row in rows:
		out.append("| %s | %.2f | %.2f | %s |" % [row[0], float(row[1]), float(row[2]), ("%.1f×" % (float(row[2]) / float(row[1]))) if absf(float(row[1])) > 1e-9 else "–"])
	return "\n".join(out)


func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_panel = PanelContainer.new()
	_panel.position = Vector2(16, 16)
	layer.add_child(_panel)
	var v := VBoxContainer.new()
	_panel.add_child(v)
	_status = Label.new()
	_status.text = "LEISTUNGSPROBE – %s: Aufwärmen …" % str(profile.get("title", profile_id))
	_status.add_theme_font_size_override("font_size", 16)
	_status.modulate = Color(1.0, 0.9, 0.5)
	v.add_child(_status)


func _add_back_button() -> void:
	var b := Button.new()
	b.text = "Zurück zum Startbildschirm"
	b.pressed.connect(func(): Nav.go(get_tree(), Nav.MENU))
	_panel.get_child(0).add_child(b)
