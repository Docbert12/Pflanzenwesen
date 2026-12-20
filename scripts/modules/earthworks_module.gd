class_name EarthworksModule
extends SimModule
## Welt: Erdarbeiten (Alpha 1.4). Hält das EarthworksSystem (Abbau mit Mengenbilanz, Arbeitsfortschritt je
## Zelle, Funde) im Takt und im Spielstand. Der Abschnitt ist optional: ein Spielstand ohne ihn (bis Alpha 1.3)
## lädt mit leerem Zustand – niemand hat dort je gegraben.

var system := EarthworksSystem.new()


func _init() -> void:
	id = "world.terrain"
	title = "Welt: Erdarbeiten"
	depends_on = ["world.water"]
	has_section = true
	section_optional = true


func setup(p_life, p_ctx: LifeContext) -> void:
	super.setup(p_life, p_ctx)
	system.setup(p_life, p_ctx)
	p_ctx.earthworks = system


func on_world_built() -> void:
	system.on_world_built()


func tick(dt: float, _zone: int) -> void:
	system.tick(dt)


func save_section() -> Dictionary:
	return system.to_section()


func load_section(d: Dictionary) -> Dictionary:
	system.from_section(d)
	return {"ok": true}


func metrics() -> Dictionary:
	return {"zellen_abgebaut": int(system.totals["cells_dug"]), "kg_abgebaut": float(system.totals["kg_dug"]), "arbeit_j": float(system.totals["work_j"]),
		"funde": int(system.totals["finds"]), "offene_arbeit": system.work.size()}


func audit() -> Array:
	return system.audit()
