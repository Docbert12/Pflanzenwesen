class_name GameCalendar
extends RefCounted
## Kalender (Alpha 1.3, docs/plan_alpha_1_3.md E2): Spieltag → Jahreszeit → Jahr als reine Funktion der
## Simulationszeit. Kein eigener Zustand: dieselbe Zeit ergibt nach dem Laden dasselbe Datum.
## Das Jahr beginnt mit dem Frühlingsanfang (Tagundnachtgleiche). Alle Werte sind konfigurierbar
## (data/config/climate.json → calendar, je Kartenvorlage überschreibbar).
## Die Tageszählung benutzt denselben Ausdruck wie DayNightSystem.day_number (Tag 1 = Spielbeginn).

var day_length_s: float = 600.0
var start_time_of_day: float = 0.3
var days_per_season: int = 8
var season_names: Array = ["Frühling", "Sommer", "Herbst", "Winter"]
var start_day_of_year: int = 0
var south: bool = false          # Alpha 1.17: südlich des Äquators liegen die Jahreszeiten ein halbes Jahr versetzt (setzt DayNightSystem aus der Breite)


## Prüft eine Kalenderangabe. Leere Liste = in Ordnung.
static func check(c: Dictionary) -> Array:
	var errs: Array = []
	if c.has("days_per_season") and int(c["days_per_season"]) < 1:
		errs.append("Kalender: days_per_season muss mindestens 1 sein.")
	if c.has("seasons"):
		var s = c["seasons"]
		if typeof(s) != TYPE_ARRAY or s.is_empty():
			errs.append("Kalender: seasons muss eine nicht leere Liste von Namen sein.")
		else:
			for n in s:
				if typeof(n) != TYPE_STRING or str(n).strip_edges() == "":
					errs.append("Kalender: seasons enthält einen leeren oder ungültigen Namen.")
					break
	if c.has("start_day_of_year") and int(c["start_day_of_year"]) < 0:
		errs.append("Kalender: start_day_of_year darf nicht negativ sein.")
	return errs


## Tageslänge und Startuhrzeit (data/config/life.json → day_night) und Kalenderwerte übernehmen.
## Ungültige Kalenderwerte werden nicht übernommen (Rückgabe: Fehlerliste).
func setup(day_cfg: Dictionary, cal_cfg: Dictionary) -> Array:
	day_length_s = float(day_cfg.get("day_length_s", 600.0))
	start_time_of_day = float(day_cfg.get("start_time_of_day", 0.3))
	var errs := check(cal_cfg)
	if not errs.is_empty():
		return errs
	days_per_season = int(cal_cfg.get("days_per_season", 8))
	if cal_cfg.has("seasons"):
		season_names = (cal_cfg["seasons"] as Array).duplicate()
	start_day_of_year = int(cal_cfg.get("start_day_of_year", 0))
	return errs


func season_count() -> int:
	return season_names.size()


func days_per_year() -> int:
	return days_per_season * season_names.size()


func year_length_s() -> float:
	return day_length_s * float(days_per_year())


## Tage seit Spielbeginn (0 = erster Spieltag); wie DayNightSystem.day_number − 1.
func day_index(sim_time: float) -> int:
	return int(floor(start_time_of_day + sim_time / day_length_s))


## Tage seit dem Frühlingsanfang des Jahres 1.
func _abs_day(sim_time: float) -> int:
	return start_day_of_year + day_index(sim_time)


## Jahr, beginnend mit 1.
func year(sim_time: float) -> int:
	return _abs_day(sim_time) / days_per_year() + 1


## Tag im Jahr, 0 = erster Frühlingstag.
func day_of_year(sim_time: float) -> int:
	return _abs_day(sim_time) % days_per_year()


func season_index(sim_time: float) -> int:
	var i := day_of_year(sim_time) / days_per_season
	return (i + season_count() / 2) % season_count() if south else i


func season_name(sim_time: float) -> String:
	return str(season_names[season_index(sim_time)])


## Tag in der Jahreszeit, beginnend mit 1.
func day_of_season(sim_time: float) -> int:
	return day_of_year(sim_time) % days_per_season + 1


## Anteil des Jahres 0…1, stetig über den Tag; 0 = Mitternacht zu Beginn des ersten Frühlingstags.
func year_fraction(sim_time: float) -> float:
	var days := float(start_day_of_year) + start_time_of_day + sim_time / day_length_s
	return fposmod(days, float(days_per_year())) / float(days_per_year())


## Tage seit dem Frühlingsanfang des Jahres 1, stetig (für Mond und Sterne).
func days_since_epoch(sim_time: float) -> float:
	return float(start_day_of_year) + start_time_of_day + sim_time / day_length_s


## Simulationszeit, zu der der Tag `day_idx` (Tage seit Spielbeginn) um die Tageszeit `tod` (0…1) erreicht ist.
func time_at(day_idx: int, tod: float) -> float:
	return (float(day_idx) + tod - start_time_of_day) * day_length_s


func date(sim_time: float) -> Dictionary:
	return {"day": day_index(sim_time) + 1, "year": year(sim_time), "day_of_year": day_of_year(sim_time) + 1,
		"season": season_index(sim_time), "season_name": season_name(sim_time), "day_of_season": day_of_season(sim_time),
		"year_fraction": year_fraction(sim_time)}


## Anzeige für den Spieler, z. B. „Jahr 1 · Frühling, Tag 3“.
func date_text(sim_time: float) -> String:
	return "Jahr %d · %s, Tag %d" % [year(sim_time), season_name(sim_time), day_of_season(sim_time)]


func to_dict() -> Dictionary:
	return {"days_per_season": days_per_season, "seasons": season_names.duplicate(), "start_day_of_year": start_day_of_year}
