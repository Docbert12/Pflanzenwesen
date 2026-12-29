class_name TestMechanics
extends TestBoats
## Abnahmetests Alpha 1.18 – Mechanik II (Plan: docs/plan_alpha_1_18.md; Prompt 12 §11; D16).
##   M1  Rechnung: Rollen, Rad und Achse, Hindernis, Winde, Flaschenzug, gekoppelte Räder, Balken – gegen Handrechnung; keine Vorrichtung erzeugt Energie


func run_all(p_only: String = "") -> Array:
	only = p_only
	results.clear()
	notes.clear()
	db = DefinitionDB.new()
	db.load_all()
	sc = MindScenarios.new(db)
	for f in [_m01_physics]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		var t0 := Time.get_ticks_msec()
		f.call()
		print("  Mechanik-Test: %s (%.1f s)" % [str(f.get_method()), float(Time.get_ticks_msec() - t0) / 1000.0])
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Mechanik] " + name, "ok": ok, "detail": detail})


func _near(a: float, b: float, tol: float = 0.002) -> bool:
	return absf(a - b) <= tol * maxf(1.0, absf(b))


# ── M1 ────────────────────────────────────────────

func _m01_physics() -> void:
	var P := MechanicsPhysics
	# Rollen: 100 kg auf Rollen von 10 cm, δ = 0,8 mm + 12 mm → 981 N · 0,0128 / 0,1 = 125,6 N; gleiten auf Erde braucht 588,6 N
	var fr := P.roller_force(100.0, 0.0, 0.1, 0.0008, 0.012)
	_check("M1 Rollen unter 100 kg: %.0f N statt %.0f N beim Schleifen" % [fr, 0.6 * 981.0], _near(fr, 125.57) and P.roller_force(100.0, 0.0, 0.2, 0.0008, 0.012) < 0.51 * fr)
	# Rad: Lager 981 · 0,35 · 0,02/0,2 = 34,3 N; Boden 110 · 9,81 · 0,012/0,2 = 64,7 N
	var fw := P.wheel_force(100.0, 10.0, 0.2, 0.02, 0.35, 0.012)
	var fg := P.wheel_force(100.0, 10.0, 0.2, 0.02, 0.12, 0.012)
	var fh := P.wheel_force(100.0, 10.0, 0.2, 0.02, 0.35, 0.012, atan(0.1))
	_check("M1 Wagen mit 100 kg: %.0f N, geschmiert %.0f N, bei 10 %% Steigung %.0f N" % [fw, fg, fh], _near(fw, 99.08) and _near(fg, 76.52) and _near(fh, 98.59 + 107.38, 0.003))
	var o1 := P.obstacle_force(50.0, 0.2, 0.05)
	_check("M1 Ein Rad von 40 cm braucht für eine Kante von 5 cm %.0f N, für 10 cm %.0f N; ab 20 cm kommt es gar nicht hinüber" % [o1, P.obstacle_force(50.0, 0.2, 0.1)],
		_near(o1, 432.6, 0.003) and _near(P.obstacle_force(50.0, 0.2, 0.1), 849.6, 0.003) and P.obstacle_force(50.0, 0.2, 0.2) == INF and P.obstacle_force(50.0, 0.2, 0.0) == 0.0)
	# Winde: 300 N · 0,04 / (0,25 · 0,75) = 64 N; Weg der Hand 6,25 m je Meter Hub
	var hn := P.winch_hand_n(300.0, 0.04, 0.25, 0.75)
	_check("M1 Winde: %.0f N an der Kurbel heben 300 N; Arbeit der Hand %.0f J je Meter für %.0f J Hub" % [hn, hn * 0.25 / 0.04, 300.0], _near(hn, 64.0) and hn * 0.25 / 0.04 > 300.0)
	# Flaschenzug: Σ 0,9^i (i = 1…4) = 3,0951 → 96,9 N; mitfahrend 1 + 3,0951 → 73,3 N
	var t4 := P.tackle_hand_n(300.0, 4, 0.9)
	var t4b := P.tackle_hand_n(300.0, 4, 0.9, true)
	var free := P.tackle_hand_n(300.0, 1, P.capstan_eta(0.3))
	_check("M1 Flaschenzug mit 4 Strängen: %.0f N, wer mitfährt braucht %.0f N; ein Seil über einen glatten Ast %.0f N" % [t4, t4b, free],
		_near(t4, 96.93) and _near(t4b, 73.26) and _near(free, 300.0 / 0.38966, 0.003) and t4 * P.tackle_ratio(4) > 300.0 and t4b * P.tackle_ratio(4, true) > 300.0)
	var c := P.coupled(10.0, 2.0, 0.1, 0.3, 0.9)
	_check("M1 Gekoppelte Räder 1 : 3: %.0f N·m bei %.2f statt 2 rad/s, Verlust %.0f W; Leistung hinein = Leistung heraus + Verlust" % [c["torque_nm"], c["omega"], c["loss_w"]],
		_near(c["torque_nm"], 27.0) and _near(c["omega"], 2.0 / 3.0) and _near(float(c["torque_nm"]) * float(c["omega"]) + float(c["loss_w"]), 20.0))
	# Energie: über einen weiten Bereich nie mehr heraus als hinein
	var gain := false
	for n in range(1, 7):
		for eta in [0.4, 0.7, 0.9, 0.99]:
			gain = gain or P.tackle_hand_n(100.0, n, eta) * P.tackle_ratio(n) < 100.0 - 1e-9 or P.tackle_hand_n(100.0, n, eta, true) * P.tackle_ratio(n, true) < 100.0 - 1e-9
			for q in [1.5, 4.0, 12.0]:
				gain = gain or P.winch_hand_n(100.0, 0.05, 0.05 * q, eta) * q < 100.0 - 1e-9
	_check("M1 Keine Vorrichtung gibt mehr Arbeit ab, als hineingeht (72 Fälle)", not gain)
	var bm := P.beam_max_n(1.2, 0.08, 2.0e7)
	_check("M1 Ein Balken von 8 cm über 1,2 m trägt in der Mitte %.0f N; doppelt so dick achtmal so viel" % bm, _near(bm, 3351.0, 0.003) and _near(P.beam_max_n(1.2, 0.16, 2.0e7), 8.0 * bm))
	_check("M1 Fall aus 5 m: %.1f m/s; Hub mit 20 W und 75 %% gegen 300 N: %.3f m/s" % [P.fall_speed(5.0), P.lift_speed(300.0, 20.0, 0.75, 6.25, 0.8)], _near(P.fall_speed(5.0), 9.905) and _near(P.lift_speed(300.0, 20.0, 0.75, 6.25, 0.8), 0.05))
