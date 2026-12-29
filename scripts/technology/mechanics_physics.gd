class_name MechanicsPhysics
extends RefCounted
## Alpha 1.18 (Prompt 12 §11, Plan M2–M8): Rollen, Räder, Winden, Flaschenzüge, gekoppelte Räder – reine Rechnung ohne Zustand.
## Kräfte in N, Längen in m, Winkel im Bogenmaß. Übersetzung tauscht Kraft gegen Weg; jede Vorrichtung verliert Energie (Wirkungsgrad < 1).

const G := 9.81


# ── Rollen, Räder, Hindernisse ────────────────────

## Kraft, die eine Last auf untergelegten Rollen in Bewegung hält. δ = Hebelarm der Rollreibung [m] (Last auf Rolle, Rolle auf Boden).
static func roller_force(load_kg: float, roller_kg: float, d_m: float, delta_load: float, delta_ground: float, slope: float = 0.0) -> float:
	var n := load_kg * G * cos(slope)
	return n * (delta_load + delta_ground) / maxf(1e-6, d_m) + roller_kg * G * cos(slope) * delta_ground / maxf(1e-6, d_m) + (load_kg + 0.5 * roller_kg) * G * sin(slope)


## Zugkraft eines Wagens: Lagerreibung an der Achse und Rollwiderstand am Boden, dazu der Hang. body_kg = was auf den Achsen liegt.
static func wheel_force(body_kg: float, wheels_kg: float, r_wheel: float, r_axle: float, mu_bearing: float, delta_ground: float, slope: float = 0.0) -> float:
	var r := maxf(1e-6, r_wheel)
	return body_kg * G * cos(slope) * mu_bearing * r_axle / r + (body_kg + wheels_kg) * G * (cos(slope) * delta_ground / r + sin(slope))


## Waagerechte Kraft an der Achse, um ein Rad über eine Kante der Höhe h zu heben. Ab h = Halbmesser geht es gar nicht (INF).
static func obstacle_force(wheel_load_kg: float, r_wheel: float, h: float) -> float:
	if h <= 0.0:
		return 0.0
	if h >= r_wheel:
		return INF
	return wheel_load_kg * G * sqrt(h * (2.0 * r_wheel - h)) / (r_wheel - h)


# ── Heben ─────────────────────────────────────────

## Winde: Handkraft an der Kurbel (Hebelarm r_crank), Last am Seil auf der Trommel (Halbmesser r_drum, Seildicke mitgerechnet).
static func winch_hand_n(load_n: float, r_drum: float, r_crank: float, eta: float) -> float:
	return load_n * r_drum / maxf(1e-6, r_crank * eta)


## Wirkungsgrad eines Seils, das über einen feststehenden Rundstab gleitet: e^(−μ·θ).
static func capstan_eta(mu: float, theta: float = PI) -> float:
	return exp(-mu * theta)


## Flaschenzug: n tragende Stränge, η je Umlenkung. Zugkraft am freien Ende. on_board: der Ziehende hängt mit an der Last – sein Strang trägt mit.
static func tackle_hand_n(load_n: float, strands: int, eta: float, on_board: bool = false) -> float:
	var s := 1.0 if on_board else 0.0
	for i in range(1, strands + 1):
		s += pow(eta, i)
	return load_n / maxf(1e-6, s)


## Seilweg am freien Ende je Meter Hub.
static func tackle_ratio(strands: int, on_board: bool = false) -> float:
	return float(strands) + (1.0 if on_board else 0.0)


# ── Drehen ────────────────────────────────────────

## Zwei gekoppelte Räder (Seil oder Zapfen): Drehmoment und Drehzahl am zweiten Rad, Verlustleistung.
static func coupled(torque_nm: float, omega: float, r1: float, r2: float, eta: float) -> Dictionary:
	var i := r2 / maxf(1e-6, r1)
	return {"ratio": i, "torque_nm": torque_nm * i * eta, "omega": omega / i, "loss_w": torque_nm * omega * (1.0 - eta)}


# ── Festigkeit und Zeit ───────────────────────────

## Größte Kraft in der Mitte eines Rundbalkens auf zwei Stützen: σ = 8·F·L / (π·d³).
static func beam_max_n(span_m: float, d_m: float, sigma_pa: float) -> float:
	return sigma_pa * PI * pow(d_m, 3.0) / (8.0 * maxf(1e-6, span_m))


## Knicklast eines schlanken Rundstabs (Euler, beide Enden gelenkig): π²·E·I/L².
static func column_max_n(len_m: float, d_m: float, e_pa: float) -> float:
	return PI * PI * e_pa * PI * pow(d_m, 4.0) / 64.0 / maxf(1e-6, len_m * len_m)


## Hubgeschwindigkeit [m/s] aus Muskelleistung: P · η = F_Last · v; die Hand bewegt sich höchstens mit v_hand_max.
static func lift_speed(load_n: float, power_w: float, eta_total: float, ratio: float, v_hand_max: float) -> float:
	return minf(power_w * eta_total / maxf(1e-6, load_n), v_hand_max / maxf(1e-6, ratio))


## Aufprallgeschwindigkeit nach freiem Fall.
static func fall_speed(h_m: float) -> float:
	return sqrt(2.0 * G * maxf(0.0, h_m))
