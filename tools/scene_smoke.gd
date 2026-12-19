extends SceneTree
## Startet jede Szene und lässt sie 240 Bilder laufen. Fehler erscheinen in der Konsolenausgabe
## (Aufrufer prüft auf "ERROR"/"SCRIPT ERROR").
## godot --headless --path . -s res://tools/scene_smoke.gd

const SCENES := ["res://scenes/main.tscn", "res://scenes/tests/physics_lab.tscn", "res://scenes/world_preview.tscn",
	"res://scenes/tools/creature_preview.tscn", "res://scenes/living_world.tscn", "res://scenes/tests/mind_lab.tscn"]
## Zusätzlich: Lebenssimulation im Modus Testwerkstatt (Prompt 6) und Testszene Werkzeugkette (Prompt 6B)
const WORKSHOP := "res://scenes/living_world.tscn"
const MODE_NAMES := {"workshop": " [Testwerkstatt]", "werkzeugkette": " [Testszene Werkzeugkette]", "jahreslauf": " [Lichtung im Jahreslauf, Zeitraffer 10×]", "insel": " [Insel mit Meer und Gezeiten]"}


func _initialize() -> void:
	create_timer(900.0, true, false, true).timeout.connect(func(): printerr("ABBRUCH: Zeitlimit"); quit(3))
	_run.call_deferred()


func _run() -> void:
	var runs: Array = []
	for path in SCENES:
		runs.append([path, "new"])
	runs.append([WORKSHOP, "workshop"])
	runs.append([WORKSHOP, "werkzeugkette"])
	runs.append([WORKSHOP, "insel"])           # Alpha 1.3: Karte mit Meer (Meeresfläche, Gezeiten); gestreamte Welt, deshalb nicht als letzte
	runs.append([WORKSHOP, "jahreslauf"])      # Alpha 1.3: Karte mit Jahreszeiten (Himmel, Wetter), mit Zeitraffer 10×
	for run in runs:
		var path: String = run[0]
		var seasons: bool = run[1] == "jahreslauf"
		var island: bool = run[1] == "insel"
		LivingWorld.pending = {"mode": "new", "map": "lichtung_jahreslauf"} if seasons else ({"mode": "new", "map": "insel"} if island else {"mode": run[1]})
		var n: Node = load(path).instantiate()
		root.add_child(n)
		var ticks_before := 0
		for i in 240:
			await process_frame
			if seasons and i == 119:
				var lw := n as LivingWorld       # zweite Hälfte im Zeitraffer 10× (Taste T dreimal)
				ticks_before = lw.life.sim.clock.tick_count
				for k in 3:
					lw.cycle_time_lapse()
		if seasons:
			var lw2 := n as LivingWorld
			var ticks: int = lw2.life.sim.clock.tick_count - ticks_before
			if lw2.time_lapse != 10 or ticks <= 120:
				printerr("ERROR: Zeitraffer 10× hat nicht mehr Schritte gerechnet (Stufe %d, %d Schritte in 120 Bildern)" % [lw2.time_lapse, ticks])
			else:
				print("ZEITRAFFER OK: Stufe 10×, %d Simulationsschritte in 120 Bildern, erreicht %.1f×" % [ticks, lw2.time_lapse_reached])
		if island:
			var lw3 := n as LivingWorld
			var cm: ClimateModule = lw3.life.modules.get_module("world.climate")
			var sea: Node = lw3.life.world.get_node_or_null("Meer")
			if cm == null or not cm.tide.enabled or sea == null or absf((sea as Node3D).position.y - (cm.tide.level_m - 0.01)) > 0.05:
				printerr("ERROR: Insel – Meeresfläche fehlt oder liegt nicht auf Pegelhöhe")
			else:
				print("MEER OK: Meeresfläche auf Pegelhöhe (%.2f m über Mittelwasser), %s" % [cm.tide_offset_m(), cm.tide_text()])
		print("SZENE OK: %s%s (240 Bilder)" % [path, str(MODE_NAMES.get(run[1], ""))])
		n.queue_free()
		await process_frame
		paused = false
	quit(0)
