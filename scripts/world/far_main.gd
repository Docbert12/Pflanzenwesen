class_name FarMain
extends Node
## Alpha 1.17: der Fernrechner – derselbe Programmaufruf ohne Fenster (--headless -- --fern=<welt>), gestartet vom laufenden Spiel.
## Er liest alle Sekunde den Auftrag (fern/ziel.json), rechnet die übrigen Inseln nach (FarRunner) und meldet seinen Stand (fern/stand.json).
## Kommt eine Minute lang kein Auftrag mehr (Spiel beendet oder abgestürzt), speichert er und hört auf.

const STALE_S := 60.0
const PREFIX := "--fern="

var slug := ""
var runner := FarRunner.new()
var _order: Dictionary = {}
var _t_poll := 0.0
var _t_state := 0.0


static func requested() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(PREFIX):
			return a.substr(PREFIX.length())
	return ""


## Startet den Fernrechner für eine Welt. Rückgabe: Prozessnummer (−1 = geht hier nicht).
static func launch(p_slug: String) -> int:
	var args: Array = ["--headless"]
	if OS.has_feature("editor"):
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	args.append_array(["--", PREFIX + p_slug])
	return OS.create_process(OS.get_executable_path(), args)


func _ready() -> void:
	Engine.max_fps = 0
	slug = requested()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--welten="):
			WorldStore.root = a.substr(9)          # Testlauf in eigenem Ordner
	var db := DefinitionDB.new()
	db.load_all()
	_read_order()
	if slug == "" or _order.is_empty() or not runner.setup(slug, db, int(_order.get("played", 0))):
		_report("fehler")
		get_tree().quit(1)
		return
	_report("läuft")


func _read_order() -> void:
	var o := WorldStore.read_json(FarRunner.order_path(slug))
	if not o.is_empty():
		_order = o


func _report(status: String) -> void:
	WorldStore.write_json(FarRunner.state_path(slug), runner.state(float(_order.get("t", 0.0)), status, int(_order.get("seq", 0))))


func _process(_delta: float) -> void:
	var now := Time.get_unix_time_from_system()
	if now - _t_poll >= 1.0:
		_t_poll = now
		_read_order()
		runner.refresh()
		runner.first = int(_order.get("first", 0))
	var stop := bool(_order.get("stop", false)) or now - float(_order.get("real", now)) > STALE_S
	var target := float(_order.get("t", 0.0))
	if stop:
		# vor dem Schluss nur noch die verlangte Insel bis zur Weltzeit bringen
		if runner.first != 0 and runner.times.has(runner.first) and float(runner.times[runner.first]) < target - FarRunner.DT * 0.5 and now - float(_order.get("real", now)) <= STALE_S * 20.0:
			runner.advance_one(runner.first, target, 400.0)
			if now - _t_state >= 1.0:
				_t_state = now
				_report("rechnet nach")
			return
		runner.dispose()
		_report("fertig")
		get_tree().quit(0)
		return
	var r := runner.advance(target, 250.0)
	if now - _t_state >= 2.0:
		_t_state = now
		_report("läuft")
	if r["done"]:
		OS.delay_msec(100)
