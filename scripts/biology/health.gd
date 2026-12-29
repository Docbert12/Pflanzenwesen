class_name Health
extends RefCounted
## Gesundheit: lokaler Schaden je Körperteil (0 = intakt … 1 = funktionslos) und
## Mangelschaden durch anhaltenden Energie-/Nährstoffmangel.
## Vitalität = (1 − Mangelschaden) · (1 − Schaden Rumpf) · (1 − Schaden Kopf). Tod bei Vitalität ≤ 0.
## Schaden 1 an einem abnehmbaren Teil (Glieder, Blätter) bedeutet Verlust des Teils
## (BodyPlan.remove_part). Alpha 1.14: Heilung nur über heal_part (CareSystem, registrierte Wunden); verlorene Teile
## wachsen nicht nach.

var part_damage: Dictionary = {}   # part id -> 0..1
var starvation: float = 0.0
var causes: Array = []             # Protokoll {t, part, amount, cause}


func damage_of(pid: String) -> float:
	return float(part_damage.get(pid, 0.0))


## Fügt Schaden zu. Rückgabe {"removed": Array} falls ein Teil verloren ging.
## Alpha 1.7: Widerstandsfähigkeit aus den Genen (Genome.toughness); 1 = Startbevölkerung. Nicht gespeichert.
var toughness: float = 1.0
## Alpha 1.19: Kettenhemd – Anteil eines Stoßes, Bisses oder Hiebs, den es abfängt (nicht am Kopf). Von WireCraft.worn_tick gesetzt, nicht gespeichert;
## armor_taken sammelt das Abgefangene für die Abnutzung.
var armor: float = 0.0
var armor_taken: float = 0.0


## Alpha 1.7 (D22): mechanical = Stoß, Schlag, Einsturz – dann fängt eine Einlage im Teil einen Anteil (shield) ab und nutzt
## sich dabei ab (wear); bei 1 zerbricht sie und fällt ab (Ergebnis "broken"). Gift, Hitze und Mangel schirmt sie nicht ab.
func damage_part(plan: BodyPlan, pid: String, amount: float, cause: String, t: float, mechanical: bool = false) -> Dictionary:
	if not plan.parts.has(pid) or not plan.is_present(pid):
		return {"ok": false, "removed": [], "message": "Teil '%s' nicht vorhanden." % pid}
	var absorbed := 0.0
	var broken: Array = []
	if mechanical and amount > 0.0:
		var inl := plan.guard_on(pid)
		if inl != "":
			var q: Dictionary = plan.parts[inl]
			absorbed = amount * float(q.get("shield", 0.0))
			amount -= absorbed
			part_damage[inl] = clampf(damage_of(inl) + absorbed * float(q.get("wear", 1.0)), 0.0, 1.0)
			if float(part_damage[inl]) >= 1.0:
				plan.remove_part(inl, "zerbrochen (%s)" % cause)
				part_damage.erase(inl)
				broken.append(inl)
	if mechanical and armor > 0.0 and amount > 0.0 and pid != "head" and str(plan.parts[pid].get("type", "")) != "leaf":
		var held := amount * armor
		absorbed += held
		armor_taken += held
		amount -= held
	if toughness != 1.0 and amount > 0.0:
		amount /= toughness           # Alpha 1.7: Merkmal „Widerstandsfähigkeit“
	var d := clampf(damage_of(pid) + amount, 0.0, 1.0)
	part_damage[pid] = d
	causes.append({"t": t, "part": pid, "amount": amount, "cause": cause})
	if causes.size() > 50:
		causes.pop_front()
	var removed: Array = []
	if d >= 1.0 and plan.parts[pid]["parent"] != "" and pid != "head":
		var r := plan.remove_part(pid, "Verlust durch Schaden (%s)" % cause)
		removed = r.get("removed", [])
	return {"ok": true, "removed": removed, "damage": d, "absorbed": absorbed, "broken": broken}


## Alpha 1.14: Heilung eines Teils (CareSystem, natürliche Wundheilung). Nur vorhandene Teile; verlorene wachsen nicht nach.
## Protokolliert als negativer Betrag.
func heal_part(pid: String, amount: float, cause: String, t: float) -> float:
	var d := damage_of(pid)
	if d <= 0.0 or amount <= 0.0:
		return 0.0
	var h := minf(d, amount)
	part_damage[pid] = d - h
	if part_damage[pid] <= 1e-9:
		part_damage.erase(pid)
	if causes.is_empty() or str(causes.back().get("cause", "")) != cause or str(causes.back().get("part", "")) != pid:
		causes.append({"t": t, "part": pid, "amount": -h, "cause": cause})
		if causes.size() > 50:
			causes.pop_front()
	else:
		causes.back()["amount"] = float(causes.back()["amount"]) - h
		causes.back()["t"] = t
	return h


func vitality() -> float:
	return clampf((1.0 - starvation) * (1.0 - damage_of("torso")) * (1.0 - damage_of("head")), 0.0, 1.0)


func is_dead() -> bool:
	return vitality() <= 0.0


func to_dict() -> Dictionary:
	return {"part_damage": part_damage.duplicate(), "starvation": starvation, "causes": causes.duplicate(true)}


static func from_dict(d: Dictionary) -> Health:
	var h := Health.new()
	for k in d.get("part_damage", {}):
		h.part_damage[str(k)] = float(d["part_damage"][k])
	h.starvation = float(d.get("starvation", 0.0))
	h.causes = d.get("causes", []).duplicate(true)
	return h
