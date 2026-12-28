class_name BoatPhysics
extends RefCounted
## Alpha 1.17: Rechnungen für schwimmende Fahrzeuge – ohne Zustand, nur Formeln (geprüft gegen die Bilanz in tests/test_boats.gd).
##   Auftrieb    verdrängte Masse = Gesamtmasse (Archimedes); Tiefgang aus Rumpfform und Wasserdichte
##   Widerstand  F = K · v², K = ½·ρ·(Cd·B·T + Cf·S)
##   Paddel      P·η = F·v  →  v = (P·η / K)^(1/3)
##   Segel       Kraft aus scheinbarem Wind und Beiwerten; Seitenkraft gegen den Seitenwiderstand von Rumpf und Kielbrett → Abdrift;
##               hoch an den Wind kommt nur, wer genug Seitenwiderstand hat (Floß ohne Kiel: nur vor und quer zum Wind)
## Beiwerte: data/config/boats.json (Annahmen).

## Rumpf eines Floßes aus Rundstämmen: {"kind", "l", "b", "h", "vol", "kg"}; vol = Volumen des Holzes (ganz unter Wasser verdrängt).
static func raft(logs: Array, extra_kg: float) -> Dictionary:
	var l := INF
	var b := 0.0
	var h := 0.0
	var vol := 0.0
	var kg := extra_kg
	for e in logs:
		l = minf(l, float(e["l"]))
		b += float(e["d"])
		h += float(e["d"])
		vol += float(e["vol"])
		kg += float(e["kg"])
	return {"kind": "floss", "l": l if logs.size() > 0 else 0.0, "b": b, "h": h / maxf(1.0, float(logs.size())), "vol": vol, "kg": kg}


## Einbaum: Außenmaße, Masse des Rumpfs, Hohlraum. vol = Volumen bis zur Bordkante (Holz + Hohlraum).
static func dugout(l: float, d: float, hull_kg: float, extra_kg: float) -> Dictionary:
	return {"kind": "einbaum", "l": l, "b": d, "h": d * 0.75, "vol": l * d * d * 0.75 * 0.82, "kg": hull_kg + extra_kg}


## Schwimmlage bei einer Zuladung: {"draught_m", "freeboard_m", "fill", "ok", "reserve_kg", "why"}.
static func float_state(hull: Dictionary, load_kg: float, rho: float, c: Dictionary, wave_m: float = 0.0) -> Dictionary:
	var hc: Dictionary = c.get("hull", {})
	var m := float(hull["kg"]) + load_kg
	var cap := rho * float(hull["vol"])
	if cap <= 0.0:
		return {"draught_m": 0.0, "freeboard_m": 0.0, "fill": 1.0, "ok": false, "reserve_kg": 0.0, "why": "kein Rumpf"}
	var fill := m / cap
	var dr := minf(fill, 1.0) * float(hull["h"])
	var fb := float(hull["h"]) - dr
	var lim := float(hc.get("max_fill", 0.92))
	if str(hull["kind"]) == "einbaum":
		lim = 1.0 - (float(hc.get("min_freeboard_m", 0.03)) + wave_m * 0.5) / float(hull["h"])
	return {"draught_m": dr, "freeboard_m": fb, "fill": fill, "ok": fill <= lim, "reserve_kg": cap * lim - m,
		"why": "" if fill <= lim else ("das Floß liegt unter Wasser" if str(hull["kind"]) == "floss" else "der Einbaum läuft voll")}


## Widerstandsbeiwert K [N·s²/m²] bei einem Tiefgang.
static func drag_k(hull: Dictionary, draught: float, rho: float, c: Dictionary) -> float:
	var hc: Dictionary = c.get("hull", {})
	var cd := float(hc.get("raft_cd", 0.9)) if str(hull["kind"]) == "floss" else float(hc.get("dugout_cd", 0.2))
	var t := maxf(draught, 0.02)
	return 0.5 * rho * (cd * float(hull["b"]) * t + float(hc.get("cf", 0.006)) * float(hull["l"]) * (float(hull["b"]) + 2.0 * t))


static func paddle_speed(power_w: float, k: float) -> float:
	return pow(maxf(0.0, power_w) / maxf(k, 1e-6), 1.0 / 3.0)


## Seitenwiderstand K_y [N·s²/m²]: Rumpflänge × Tiefgang und Kielbrett.
static func side_k(hull: Dictionary, draught: float, keel_m2: float, rho: float, c: Dictionary) -> float:
	return 0.5 * rho * float(c.get("hull", {}).get("keel_side_cd", 1.2)) * (float(hull["l"]) * maxf(draught, 0.02) + keel_m2)


## Kräfte des Segels in Fahrtrichtung und quer dazu. gamma = Winkel zwischen Kurs und der Richtung, AUS der der Wind kommt (0 = genau
## gegen den Wind, 180° = vor dem Wind). Beste Trimmung aus zwei Stellungen: angeströmt (Auftrieb) oder quer (Widerstand).
static func sail_force(area: float, wind: float, gamma: float, v: float, c: Dictionary) -> Dictionary:
	var sc: Dictionary = c.get("sail", {})
	var wx := -wind * cos(gamma)              # Rückenwind positiv
	var wy := wind * sin(gamma)
	var ax := wx - v
	var a2 := ax * ax + wy * wy
	if a2 < 1e-9:
		return {"fx": 0.0, "fy": 0.0}
	var a := sqrt(a2)
	var q := 0.5 * float(c.get("water", {}).get("rho_air", 1.2)) * a2 * area
	var cosb := -ax / a                        # Winkel des scheinbaren Winds zum Bug
	var sinb := absf(wy) / a
	var cl := float(sc.get("cl_max", 1.1))
	var cd := float(sc.get("cd_at_cl", 0.35))
	var f1 := q * (cl * sinb - cd * cosb)
	var s1 := q * absf(cl * cosb + cd * sinb)
	var cr := float(sc.get("cd_run", 1.25))
	var f2 := q * cr * -cosb
	var s2 := q * cr * sinb * 0.5
	return {"fx": f1, "fy": s1} if f1 >= f2 else {"fx": f2, "fy": s2}


## Gleichgewichtsfahrt unter Segel: {"v" [m/s], "leeway_deg", "ok", "vmg" (Fortschritt auf dem Kurs)}.
static func sail_speed(hull: Dictionary, draught: float, area: float, keel_m2: float, wind: float, gamma: float, rho: float, c: Dictionary) -> Dictionary:
	var k := drag_k(hull, draught, rho, c)
	if float(sail_force(area, wind, gamma, 0.0, c)["fx"]) <= 0.0:
		return {"v": 0.0, "leeway_deg": 90.0, "ok": false, "vmg": 0.0}
	var lo := 0.0
	var hi := 8.0
	for _i in 40:
		var mid := (lo + hi) * 0.5
		if float(sail_force(area, wind, gamma, mid, c)["fx"]) > k * mid * mid:
			lo = mid
		else:
			hi = mid
	var v := lo
	var side := float(sail_force(area, wind, gamma, v, c)["fy"])
	var vy := sqrt(maxf(0.0, side) / maxf(1e-6, side_k(hull, draught, keel_m2, rho, c)))
	var lee := rad_to_deg(atan2(vy, maxf(v, 1e-6)))
	var ok := v > 0.03 and lee <= float(c.get("sail", {}).get("leeway_max_deg", 35.0))
	return {"v": v, "leeway_deg": lee, "ok": ok, "vmg": v * cos(deg_to_rad(lee)) if ok else 0.0}


## Mittlere Fahrt [m/s] über Grund auf einem Kurs. Lässt er sich nicht direkt segeln oder geht es im Zickzack schneller, wird gekreuzt:
## abwechselnd unter +g und −g zum Wind (g zwischen Kurs und 90°) kommt man mit v·cos g ÷ cos γ auf dem Kurs voran.
static func course_speed(hull: Dictionary, draught: float, area: float, keel_m2: float, wind: float, gamma: float, rho: float, c: Dictionary) -> float:
	var g0 := absf(gamma)
	var best := float(sail_speed(hull, draught, area, keel_m2, wind, g0, rho, c)["vmg"])
	if g0 >= PI * 0.5 - 0.02:
		return best
	for i in range(1, 9):
		var g := deg_to_rad(10.0 * float(i))
		if g <= g0:
			continue
		best = maxf(best, float(sail_speed(hull, draught, area, keel_m2, wind, g, rho, c)["vmg"]) * cos(g) / cos(g0))
	return best
