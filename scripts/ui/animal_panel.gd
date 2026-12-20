class_name AnimalPanel
extends PanelContainer
## Alpha 1.9 (Prompt 8 §18): Tierinspektor und Artenübersicht (Taste L). Spielerwissen – nicht Wissen der Wesen.
## Zeigt den tatsächlichen Grund für Annäherung, Flucht, Fressen, Verweigerung (behavior_reason, letztes Handlungsergebnis),
## keine erfundenen Gedanken. Texte in statischen Funktionen (ohne Oberfläche prüfbar).

var text: RichTextLabel
var animal_id: int = 0
var _last_ms: int = -100000


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.04, 0.93)
	sb.set_content_margin_all(8)
	add_theme_stylebox_override("panel", sb)
	text = RichTextLabel.new()
	text.bbcode_enabled = true
	text.scroll_active = true
	text.custom_minimum_size = Vector2(430, 440)
	text.add_theme_font_size_override("normal_font_size", 11)
	text.add_theme_font_size_override("bold_font_size", 12)
	add_child(text)


func refresh(life: LifeSimulation, force: bool = false) -> void:
	if text == null:
		return
	if not force and Time.get_ticks_msec() - _last_ms < 500:
		return
	_last_ms = Time.get_ticks_msec()
	var t := overview_text(life)
	if animal_id != 0:
		t += "\n\n" + animal_text(life, animal_id)
	text.text = t


static func overview_text(life: LifeSimulation) -> String:
	var sys: AnimalSystem = life.ctx.animals_sys
	if sys == null or not sys.enabled:
		return "[b]Tiere[/b] (Taste L): auf dieser Karte keine Tiere (nur Profil „kreislauf“ mit Startbestand)."
	var L: Array = []
	var m := sys.metrics()
	L.append("[b]Tiere[/b] (Taste L) · %d lebend · %d Kadaver · %.1f kg Tiermasse · %d geboren · %d gestorben · %d Herden fern" % [int(m["tiere"]), int(m["kadaver"]), float(m["tiermasse_kg"]), int(m["geboren"]), int(m["gestorben"]), sys.herds.size()])
	var by: Dictionary = m["tiere_je_art"]
	var keys := by.keys()
	keys.sort()
	for k in keys:
		var sp := sys.species(str(k))
		L.append("  %s (%s): %d" % [str(sp.get("name", k)), {"herbivore": "Pflanzenfresser", "omnivore": "Allesfresser", "carnivore": "Fleischfresser"}.get(str(sp.get("diet", "")), "?"), int(by[k])])
	var b := sys.balance()
	L.append("Bilanzen: Tiermasse %.1e kg, Kadaver %.1e kg · Todesursachen: %s · Grenze: %d Tiere (keine Geburten darüber, nie Löschen; blockiert %d, zu dicht %d)" % [float(b["mass_err"]), float(b["carcass_err"]), str(sys.stats["by_cause"]), int(sys.cfg.get("population", {}).get("max_animals", 400)), int(sys.stats["births_blocked_technical"]), int(sys.stats["births_blocked_crowd"])])
	return "\n".join(L)


static func animal_text(life: LifeSimulation, id: int) -> String:
	var ctx := life.ctx
	var a: Animal = ctx.animals.get(id, null)
	if a == null:
		return "Tier #%d gibt es nicht." % id
	var sys: AnimalSystem = ctx.animals_sys
	var sp := sys.species(a.species_id)
	var sd := a.stage_def(ctx)
	var L: Array = []
	L.append("[b]%s[/b] · %s · Stufe %d/%d (%s, Excel-Stufe L%d) · %s · Generation %d%s" % [a.display_name, str(sp.get("name", a.species_id)), a.stage + 1, (sp.get("stages", []) as Array).size(), str(sd.get("excel", "")), int(sd.get("level", 0)), "weiblich" if a.sex == "f" else "männlich", a.generation, (" · Eltern #%d/#%d" % [int(a.parents[0]), int(a.parents[1])]) if a.parents.size() == 2 else ""])
	if not a.alive:
		L.append("tot: %s" % str(a.death.get("cause", "")))
		return "\n".join(L)
	L.append("Körper: %.2f kg, Größe %.0f %% der Stufe (Körperlänge %.2f m), Fortbewegung %.2f, Tempo %.1f m/s" % [a.mass_kg, a.size * 100.0, AnimalBody.length_m(sd, a.size, a.genes), float(a.caps.get("locomotion", 0.0)), a.speed_m_s(ctx)])
	L.append("Energie %.0f / %.0f J · Hunger %.0f %% · Gesundheit %.0f %% (Mangel %.0f %%)" % [a.metabolism.energy_j, a.metabolism.energy_capacity_j, a.metabolism.hunger() * 100.0, a.health.vitality() * 100.0, a.health.starvation * 100.0])
	L.append("Gefressen: %.2f kg Pflanzen, %.2f kg Fleisch · Stufenfortschritt %.2f kg Pflanzen / %.2f kg Fleisch" % [float(a.book["eaten_plant_kg"]), float(a.book["eaten_meat_kg"]), float(a.stage_progress["plant_kg"]), float(a.stage_progress["meat_kg"])])
	L.append("[b]Verhalten:[/b] %s – %s" % [a.behavior_state, a.behavior_reason])
	if not a.last_result.is_empty():
		L.append("Letzte Handlung: %s → %s (%s)" % [str(a.last_result.get("type", "")), str(a.last_result.get("status", "")), str(a.last_result.get("message", ""))])
	if float(a.repro.get("pregnant_until", -1.0)) >= 0.0:
		L.append("trächtig: %d Junge erwartet in %.0f s" % [int(a.repro.get("litter", 1)), float(a.repro["pregnant_until"]) - ctx.now()])
	if not a.known.is_empty():
		var g: Array = []
		for k in a.known:
			g.append("#%d (%.0f %%)" % [int(k), float(a.known[k].get("threat", 0.0)) * 100.0])
		L.append("Gefahr gemerkt: %s" % ", ".join(g))
	L.append("Futterplätze gemerkt: %d · Reviermitte %.0f m entfernt%s" % [a.food_places.size(), ctx.distance_xz(a.position, a.home), (" · in Herde %d (Fernsimulation)" % a.herd_id) if a.herd_id != 0 else ""])
	return "\n".join(L)
