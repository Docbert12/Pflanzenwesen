class_name Actor
extends RefCounted
## Alpha 1.9 (Roadmap Muss 1, Prompt 8 §7): gemeinsame Akteursbasis für Pflanzenwesen (`Creature`) und Tiere (`Animal`).
## Hier steht alles, was Körper, Bewegung, Stoffwechsel, Gesundheit und Handlungen eines Akteurs brauchen – genau einmal.
## Der Geist (Wesen) bzw. das Verhalten (Tier) bleibt in der Unterklasse; je Akteur gibt es genau einen Entscheider.
## Reine Umschichtung: die Felder hießen schon so in `Creature` (Alpha 1.0–1.8), Verhalten und Spielstand unverändert.

var id: int = 0
var display_name: String = ""
var plan: BodyPlan
var health := Health.new()
var metabolism := Metabolism.new()
var position := Vector3.ZERO
var heading: float = 0.0
var alive: bool = true
var death: Dictionary = {}
var behavior_state: String = "neu"
var behavior_reason: String = ""
var goal: Dictionary = {}
var last_result: Dictionary = {}
var path: Array = []
var path_i: int = 0
var path_target = null
var path_floors := PackedInt32Array()   # Alpha 1.15: Standhöhe [Zellen] je Wegpunkt; leer = Oberfläche
var moving: bool = false
var tick_moved_m: float = 0.0
var speed_now: float = 0.0
var caps: Dictionary = {}
var mass_kg: float = 0.0
var rng := RandomNumberGenerator.new()
var next_decision_t: float = 0.0
var next_perception_t: float = 0.0
var behavior_enabled: bool = true    # Entwicklermodus/Tests: Verhalten anhalten (Handlungen laufen weiter)
var stats := {"distance_m": 0.0, "eaten_kg": 0.0, "decisions": 0, "light_j": 0.0}
var body_version: int = 0            # erhöht sich bei jeder Körperänderung (Darstellung neu bauen)
var pull_id: int = 0                  # Alpha 1.18: Karren, den der Akteur vorn zieht (MechanicsSystem.carts; nicht gespeichert, folgt aus dem Gespann)
var pull_factor: float = 1.0          # so viel langsamer geht er dabei (Kraft × Geschwindigkeit ≤ Leistung; 0 = zu schwer)
var pull_w: float = 0.0               # Muskelleistung für das Ziehen in diesem Takt [W]
var lift_id: int = 0                  # Alpha 1.18: Aufzug, auf dessen Plattform der Akteur steht (nicht gespeichert, folgt aus MechanicsSystem.lifts)
var growth: float = 1.0               # Jugendzeit (Fortbewegung und Greifen × growth, wächst auf 1); 1 = erwachsen


## Art des Akteurs: "creature" (Pflanzenwesen) oder "animal".
func actor_kind() -> String:
	return "actor"


func refresh_body(_ctx: LifeContext) -> void:
	pass


func speed_m_s(_ctx: LifeContext) -> float:
	return 0.0


## Alpha 1.15: Körperhöhe [m] (Gänge: lichte Höhe). Unterklassen geben die wirkliche Höhe an.
func body_height_m() -> float:
	return 0.9


## Körperhöhe in Zellen der Kantenlänge cell: so viel Luft braucht der Körper in einem Gang.
func body_cells(cell: float) -> int:
	return maxi(1, int(ceil((body_height_m() - 0.1) / maxf(0.01, cell))))


func on_action_finished(_a: GameAction, _ctx: LifeContext) -> void:
	pass


func die(_cause: String, _ctx: LifeContext) -> void:
	pass
