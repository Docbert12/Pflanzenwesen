extends SceneTree
## Abbauzeiten je Zelle (Alpha 1.4, AP3): rechnet für das Standardwesen aus Schwungmodell, Wirkungsgrad und Arbeit je
## Zelle, wie lange Hand, Holzstab und Stein für eine Zelle jedes Materials brauchen. Misst – stellt nichts ein.
## godot --headless --path . -s res://tools/observe_digging.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var db := DefinitionDB.new()
	db.load_all()
	var sc := MindScenarios.new(db)
	var life := sc.env(4711, 1)
	var ctx := life.ctx
	var a: Creature = ctx.creatures[ctx.creatures.keys()[0]]
	var T := ctx.sim.thermal.ambient_temperature_k
	var ew: EarthworksSystem = ctx.earthworks
	var cs := ctx.terrain.cell_size()
	print("Wesen: %.2f kg, Tragegrenze eine Hand %.2f kg, beide Hände %.2f kg" % [a.mass_kg, ToolUseSystem.carry_limit_kg(a, ctx), ToolUseSystem.carry_limit_two_kg(a, ctx)])
	var stick: Dictionary = ConstructionSystem.new_piece(ctx, "wood", "rod", Vector3(0.45, 0.025, 0.025), T, a.position, "messung", "Grabstock")
	var stone: Dictionary = ConstructionSystem.new_piece(ctx, "stone", "lump", Vector3(0.07, 0.07, 0.07), T, a.position, "messung", "Stein")
	var tools := [["Hand", 0], ["Holzstab", int(stick["id"])], ["Stein", int(stone["id"])]]
	var mats := ["sand", "soil", "gravel", "clay", "limestone", "stone", "ore_rock", "blackstone", "deepstone"]
	print("material;name;kg_je_zelle;schuett_m3;arbeit_j;hand_s;stab_s;stein_s")
	for tk in mats:
		var t := ctx.world.palette.id_of(tk)
		var line := "%s;%s;%.1f;%.4f;%.0f" % [tk, ctx.world.palette.display_name(t), ew.mats.cell_mass_kg(t, cs), ew.mats.loose_volume_m3(t, cs), ew.required_j(t)]
		for tl in tools:
			var sw := ToolUseSystem.swing(ctx, a, int(tl[1]))
			var te := ew.tool_efficiency(sw, t)
			var per: float = float(sw.get("energy_j", 0.0)) * float(te["eff"])
			line += ";%s" % (("%.0f" % (ceilf(ew.required_j(t) / per) * float(sw["duration_s"]))) if per > 0.0 else "-")
		print(line)
	for tl in tools:
		var sw := ToolUseSystem.swing(ctx, a, int(tl[1]))
		print("werkzeug;%s;%.2f J je Schlag;%.2f s je Schlag;Härte %.1f;%s" % [tl[0], float(sw["energy_j"]), float(sw["duration_s"]), float(sw["contact_hardness"]), str(sw["contact_shape"])])
	sc.cleanup()
	quit(0)
