extends SceneTree
## Nur die Tests von Alpha 1.2 (Große Welt): godot --headless --path . -s res://tools/run_world_tests.gd -- [--only=NAME] [--quick]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var tw := TestWorldLarge.new()
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	var res: Array = tw.run_all(only, 60.0 if "--quick" in OS.get_cmdline_user_args() else 600.0)
	var passed := 0
	for r in res:
		if r["ok"]:
			passed += 1
		print("%s %s%s" % ["PASS" if r["ok"] else "FAIL", r["name"], (" | " + r["detail"]) if r["detail"] != "" else ""])
	for n in tw.notes:
		print("- " + n)
	print("ERGEBNIS Große Welt: %d von %d" % [passed, res.size()])
	quit(0 if passed == res.size() else 1)
