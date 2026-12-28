extends SceneTree
## Alpha 1.17: Weltkarte eines Startwerts als Bild und Liste der Inseln:
## godot --headless --path . -s res://tools/print_world_map.gd -- <startwert> [bild.png] [maßstab]

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var s := int(a[0]) if a.size() > 0 else 4711
	var t0 := Time.get_ticks_usec()
	var m := WorldMap.of(s)
	print("Weltkarte %d in %.1f ms: %d Inseln" % [s, float(Time.get_ticks_usec() - t0) / 1000.0, m.islands.size()])
	for e in m.islands:
		var nb := m.neighbours(int(e["nr"]))
		var t := MapTemplate.load_id(str(e["id"]))
		print("  %2d %-14s %5.1f° %-14s %3d m  nächste: %s (%.1f km), %s (%.1f km) %s" % [e["nr"], e["name"], e["lat"], e["zone"], e["size_m"], m.island(nb[0]["nr"])["name"], float(nb[0]["dist_m"]) / 1000.0,
			m.island(nb[1]["nr"])["name"], float(nb[1]["dist_m"]) / 1000.0, str(t.errors) if not t.errors.is_empty() else ""])
	if a.size() > 1:
		m.image(int(a[2]) if a.size() > 2 else 12).save_png(a[1])
	quit()
