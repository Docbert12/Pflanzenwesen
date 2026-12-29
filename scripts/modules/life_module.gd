class_name LifeModule
extends SimModule
## Leben: Licht → Photosynthese, Stoffwechsel, Mangelschaden, Tod – je lebendem Wesen.

var _light: float = 1.0
var _mcfg: Dictionary = {}
var _climate_on: bool = false      # Alpha 1.3 (AP7): Temperatur wirkt auf Stoffwechsel und Photosynthese (nur im Jahreslauf)

func _init() -> void:
	id = "life"
	title = "Leben (Stoffwechsel, Photosynthese, Tod)"
	depends_on = ["technology.tools"]
	per_actor = true
	tick_hz = {"A": 0.0, "B": 0.0, "C": 0.0}   # AP9: Körper und Bilanz in jeder Zone jedes Simulationsbild


func tick(_dt: float, _zone: int) -> void:
	_light = ctx.day_night.light(ctx.now())
	_mcfg = ctx.c("metabolism")
	_climate_on = ctx.climate != null and ctx.climate.enabled


func actor_tick(cr: Creature, dt: float) -> void:
	if cr.tech.has("worn") or cr.worn_kg > 0.0:
		WireCraft.worn_tick(ctx, cr)                           # Alpha 1.19: Gewicht des Getragenen, Schutz des Kettenhemds
	var shade := Photosynthesis.shade_at(ctx, cr.position)
	var lw := Photosynthesis.power_w(float(cr.caps.get("leaf_area_m2", 0.0)), _light, shade, ctx.cfg)
	if _climate_on:
		# Kälte bremst Photosynthese und Stoffwechsel, Hitze treibt den Verbrauch an (docs/climate.md Abschnitt 9)
		var air_c: float = ctx.climate.air_c(cr.position)
		if cr.tech.has("worn"):
			air_c = AnimalCraft.body_temp_c(ctx, cr, air_c)    # Alpha 1.9: Körperhülle (Vereinfachung: wärmt das ganze Wesen)
		if ctx.fire != null and ctx.fire.active():
			air_c += ctx.fire.warmth_k(cr.position)            # Alpha 1.10: Wärme eines nahen Feuers
		lw *= float(ctx.climate.photosynthesis_factor_c(air_c))
		cr.metabolism.rate_factor = float(ctx.climate.metabolic_factor_c(air_c))
	var aw := 0.0
	if ctx.executor.running.has(cr.id):
		var a: GameAction = ctx.executor.running[cr.id]
		aw = (ctx.executor.impls[a.type] as ActionImpl).power_w(a, ctx)
	if cr.pull_w > 0.0:
		aw += cr.pull_w                                        # Alpha 1.18: Arbeit beim Ziehen eines Karrens
		cr.pull_w = 0.0
	var res := cr.metabolism.step(dt, cr.living_kg(), int(cr.caps.get("leaf_count", 0)), cr.tick_moved_m, aw, lw, ctx.cfg, cr.foreign_kg + cr.worn_kg)
	cr.stats["light_j"] = float(cr.stats.get("light_j", 0.0)) + lw * dt
	if res["energy_empty"]:
		cr.health.starvation = minf(1.0, cr.health.starvation + float(_mcfg.get("starvation_damage_per_s", 0.004)) * dt)
	if res["nutrients_empty"]:
		cr.health.starvation = minf(1.0, cr.health.starvation + float(_mcfg.get("nutrient_starvation_damage_per_s", 0.002)) * dt)
	if cr.health.is_dead():
		var cause := "Verhungert (Energie leer)" if cr.metabolism.energy_j <= 0.0 else "Mangel an Nährstoffen"
		if cr.health.starvation < 1.0:
			cause = "Lebenswichtiges Körperteil zerstört"
		cr.die(cause, ctx)
