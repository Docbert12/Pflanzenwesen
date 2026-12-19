class_name SkyAwarenessModule
extends SimModule
## Geist: Himmel und Wetter wahrnehmen (Alpha 1.3, AP8). Einmal je Spielstunde (25 s) nimmt jedes lebende Wesen
## wahr, was es von seinem Ort aus sehen und spüren kann: hell oder dunkel, Niederschlag, dunkle Wolken, Wind,
## Kälte, Blitz und den Mond. Aus der Folge dieser Wahrnehmungen entstehen VERMUTUNGEN über Regelmäßigkeiten im
## vorhandenen Überzeugungsmodell (BeliefStore, Art „sky_pattern“) – z. B. „Auf dunkle Wolken folgt Regen“.
## Kein Kalenderwissen, keine Namen, keine Uhrzeit: Die Wesen bekommen nur, was sie selbst erlebt haben.
## Nur in Welten mit Jahreszeiten; im Profil „gleichmaessig“ tut das Modul nichts. Kein Zufall.
## Zustand (optionaler Abschnitt): je Wesen die letzte Wahrnehmung und die Zähler für die Vermutungen.
## Noch keine Wirkung auf Entscheidungen – die Wesen handeln wegen des Wetters nicht anders (spätere Versionen).

const STEP_S := 25.0
const KIND := "sky_pattern"
const STATEMENTS := {"wolken_regen": "Auf dunkle Wolken folgt bald Regen oder Schnee", "dunkel_hell": "Nach der Dunkelheit wird es wieder hell",
	"kalt_bleibt": "Auf einen kalten Tag folgt wieder ein kalter Tag", "mond_waechst": "Wird der Mond heller, ist er in der nächsten Nacht noch heller"}
const LIGHT_BRIGHT := 0.25      # ab hier „hell“
const LIGHT_DARK := 0.02        # darunter „dunkel“
const CLOUD_DARK := 0.7
const WIND_STRONG := 8.0
const COLD_C := 5.0
const MOON_MIN_ELEV := 5.0

var sense: Dictionary = {}     # Wesen-ID → Aufzeichnung (letzte Wahrnehmung + Zähler)
var done: int = -1
var stats := {"proben": 0, "vermutungen": 0}


func _init() -> void:
	id = "mind.sky"
	title = "Geist: Himmel und Wetter wahrnehmen"
	depends_on = ["world.climate", "mind.exploration"]
	has_section = true
	section_optional = true


func on_world_built() -> void:
	sense.clear()
	done = -1
	stats = {"proben": 0, "vermutungen": 0}


static func new_record() -> Dictionary:
	return {"t": -1.0, "tag": -1, "licht": -1, "niederschlag": false, "schnee": false, "wolken": false, "wind": false, "kalt": false, "blitz": false, "mond": -1.0,
		"war_dunkel": false, "proben": 0, "kalt_proben": 0, "vortag_kalt": -1, "nacht_mond": -1.0, "mond_vor": -1.0, "mond_vorvor": -1.0}


func tick(dt: float, _zone: int) -> void:
	if not ctx.day_night.seasons or ctx.climate == null or not ctx.climate.enabled:
		return
	var now := ctx.now()
	if done < 0:
		done = floori(maxf(now - dt, 0.0) / STEP_S + 1e-6)
	var target := floori(now / STEP_S + 1e-6)
	if target > done:
		done = target
		_sample_all(now)


func _sample_all(now: float) -> void:
	var dn: DayNightSystem = ctx.day_night
	var cm: ClimateModule = ctx.climate
	var ws: WeatherSystem = cm.weather
	var ambient := dn.ambient_light(now)
	var light_class := 2 if ambient >= LIGHT_BRIGHT else (0 if ambient < LIGHT_DARK else 1)
	var precip := ws.rain_mm_h > 0.5
	var moon := -1.0
	if light_class < 2 and ws.cloud < CLOUD_DARK and dn.moon_elevation_deg(now) > MOON_MIN_ELEV:
		moon = dn.moon_illumination(now)
	var flash_t := float(cm.last_flash.get("t", -999.0)) if not cm.last_flash.is_empty() else -999.0
	var day := dn.calendar.day_index(now)
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	for cid in ids:
		var cr: Creature = ctx.creatures[cid]
		if not cr.alive:
			sense.erase(cid)
			continue
		if not sense.has(cid):
			sense[cid] = new_record()
		var percept := {"t": now, "tag": day, "licht": light_class, "niederschlag": precip, "schnee": precip and ws.snowing, "wolken": ws.cloud >= CLOUD_DARK,
			"wind": ws.wind_m_s >= WIND_STRONG, "kalt": cm.air_c(cr.position) < COLD_C, "blitz": now - flash_t <= STEP_S, "mond": moon}
		stats["vermutungen"] += observe(sense[cid], percept, cr.beliefs, now, ctx.mind_cfg)
		stats["proben"] += 1


## Verarbeitet EINE Wahrnehmung eines Wesens: aktualisiert die Vermutungen aus dem Vergleich mit der Aufzeichnung
## und schreibt die Wahrnehmung in die Aufzeichnung. Rückgabe: Anzahl aktualisierter Vermutungen.
static func observe(rec: Dictionary, percept: Dictionary, beliefs: BeliefStore, now: float, mind_cfg: Dictionary) -> int:
	var n := 0
	# 1. Dunkle Wolken ohne Niederschlag → kommt in der nächsten Spielstunde Niederschlag?
	if int(rec["licht"]) >= 0 and bool(rec["wolken"]) and not bool(rec["niederschlag"]):
		n += _learn(beliefs, "wolken_regen", bool(percept["niederschlag"]), now, mind_cfg)
	# 2. Nach der Dunkelheit wird es wieder hell
	if int(percept["licht"]) == 0:
		rec["war_dunkel"] = true
	elif int(percept["licht"]) == 2 and bool(rec["war_dunkel"]):
		n += _learn(beliefs, "dunkel_hell", true, now, mind_cfg)
		rec["war_dunkel"] = false
	# 3./4. Tageswechsel: war der Tag kalt, wie hell war der Mond in dieser Nacht?
	if int(rec["tag"]) >= 0 and int(percept["tag"]) != int(rec["tag"]):
		var day_cold := int(rec["kalt_proben"]) * 2 > int(rec["proben"])
		if int(rec["vortag_kalt"]) == 1:
			n += _learn(beliefs, "kalt_bleibt", day_cold, now, mind_cfg)
		rec["vortag_kalt"] = 1 if day_cold else 0
		var m := float(rec["nacht_mond"])
		if m >= 0.0 and float(rec["mond_vor"]) >= 0.0 and float(rec["mond_vorvor"]) >= 0.0 and float(rec["mond_vor"]) > float(rec["mond_vorvor"]) + 0.02:
			n += _learn(beliefs, "mond_waechst", m > float(rec["mond_vor"]) + 0.02, now, mind_cfg)
		rec["mond_vorvor"] = rec["mond_vor"]
		rec["mond_vor"] = m
		rec["nacht_mond"] = -1.0
		rec["proben"] = 0
		rec["kalt_proben"] = 0
	rec["tag"] = int(percept["tag"])
	rec["proben"] = int(rec["proben"]) + 1
	if bool(percept["kalt"]):
		rec["kalt_proben"] = int(rec["kalt_proben"]) + 1
	if float(percept["mond"]) >= 0.0:
		rec["nacht_mond"] = maxf(float(rec["nacht_mond"]), float(percept["mond"]))
	for k in ["t", "licht", "niederschlag", "schnee", "wolken", "wind", "kalt", "blitz", "mond"]:
		rec[k] = percept[k]
	return n


static func _learn(beliefs: BeliefStore, subject: String, success: bool, now: float, mind_cfg: Dictionary) -> int:
	var key := "sky:" + subject
	beliefs.get_or_create(key, KIND, subject, "self", now, mind_cfg)
	if not beliefs.has_belief(key):
		return 0
	beliefs.update(key, success, 1.0, now, mind_cfg, {"t": now})
	return 1


## Was ein Wesen gerade vom Himmel wahrnimmt, in Worten (für den Spieler; leer = noch keine Wahrnehmung).
func sense_text(cid: int) -> String:
	if not sense.has(cid) or int(sense[cid]["licht"]) < 0:
		return ""
	var r: Dictionary = sense[cid]
	var parts: Array = [["dunkel", "dämmerig", "hell"][int(r["licht"])]]
	if bool(r["schnee"]):
		parts.append("Schnee")
	elif bool(r["niederschlag"]):
		parts.append("Regen")
	elif bool(r["wolken"]):
		parts.append("dunkle Wolken")
	if bool(r["wind"]):
		parts.append("starker Wind")
	if bool(r["kalt"]):
		parts.append("kalt")
	if bool(r["blitz"]):
		parts.append("Blitz")
	if float(r["mond"]) >= 0.0:
		parts.append("Mond hell" if float(r["mond"]) >= 0.6 else ("Mond halb" if float(r["mond"]) >= 0.15 else "Mond schmal"))
	return ", ".join(parts)


func save_section() -> Dictionary:
	var out := {}
	var ids: Array = sense.keys()
	ids.sort()
	for cid in ids:
		out[str(cid)] = (sense[cid] as Dictionary).duplicate()
	return {"sky_sense": out}


func load_section(d: Dictionary) -> Dictionary:
	sense.clear()
	var sd = d.get("sky_sense", {})
	if typeof(sd) != TYPE_DICTIONARY:
		return {"ok": false, "code": "invalid", "message": "Abschnitt mind.sky: sky_sense muss ein Objekt sein."}
	for k in sd:
		var rec := new_record()
		var src: Dictionary = sd[k]
		for f in rec:
			if src.has(f):
				rec[f] = bool(src[f]) if typeof(rec[f]) == TYPE_BOOL else (int(src[f]) if typeof(rec[f]) == TYPE_INT else float(src[f]))
		sense[int(k)] = rec
	done = -1
	return {"ok": true}


func metrics() -> Dictionary:
	return {"wesen": sense.size(), "proben": int(stats["proben"]), "vermutungen": int(stats["vermutungen"])}


func audit() -> Array:
	var problems: Array = []
	for cid in sense:
		if not ctx.creatures.has(cid):
			problems.append("Himmelswahrnehmung: Aufzeichnung für unbekanntes Wesen #%d" % int(cid))
			break
	return problems
