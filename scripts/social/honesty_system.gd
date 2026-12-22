class_name HonestySystem
extends RefCounted
## Alpha 1.14 (Prompt 10 §11): Ehrlichkeit, Irrtum und Täuschung. Täuschen kann nur, wer selbst etwas anderes glaubt: das
## Wesen nennt einen Ort, an dem es selbst KEINE Nahrung kennt, und behält die gekannte Quelle für sich. Die Aussage geht
## über den normalen Gesprächsweg (CommunicationSystem → ClaimEvaluator); der Zuhörer erkennt keine Absicht. Prüft er
## später selbst, wird die Aussage wie jeder Irrtum „fehler“/„widersprochen“ und senkt das Vertrauen – eine Lüge wird
## nie automatisch als Lüge erkannt. Die Täuschung steht nur hier als Weltfakt (Spielerdiagnose).

var ctx: LifeContext
var cfg: Dictionary = {}
var deceptions: Array = []         # Weltfakt (Diagnose): {t, speaker, listener, true_food, said_pos, utterance}


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func active() -> bool:
	return not deceptions.is_empty()


func hc() -> Dictionary:
	return cfg.get("honesty", {})


## Würde das Wesen täuschen? Nur bei wenig Vertrauen zum Zuhörer, eigenem Hunger und einer selbst gekannten Quelle.
func would_deceive(s: Creature, listener_id: int) -> bool:
	return s.relations.trust(listener_id) <= float(hc().get("deceive_max_trust", 0.35)) and s.metabolism.hunger() >= float(hc().get("deceive_hunger", 0.7)) \
		and not s.food_memory.is_empty()


## Täuschende Aussage: ein Ort ohne bekannte Nahrung (said_pos) wird als Nahrungsquelle genannt. Gleiche Form wie eine
## ehrliche Aussage „point_food“, eigene Sicherheit wie sonst.
func deceive(s: Creature, listener_id: int, said_pos: Vector3, claimed_id: int = 0) -> Dictionary:
	if ctx.comm == null:
		return {"ok": false, "message": "keine Gespräche"}
	var true_food := 0
	for fid in s.food_memory:
		true_food = int(fid)
		break
	var topic := {"absicht": "point_food", "about": "Nahrungsquelle (Aussage)", "eigene_sicherheit": 0.8,
		"statement": {"type": "food_source", "id": claimed_id, "pos": [snappedf(said_pos.x, 0.01), snappedf(said_pos.y, 0.01), snappedf(said_pos.z, 0.01)], "kind": "", "kg": 0.5},
		"source": {"kind": "eigene_beobachtung", "creature": s.id, "t": ctx.now(), "chain": []}}
	var r: Dictionary = ctx.comm.start(s, listener_id, topic, "lokal", ctx)
	if bool(r.get("ok", false)):
		deceptions.append({"t": snappedf(ctx.now(), 0.1), "speaker": s.id, "listener": listener_id, "true_food": true_food,
			"said_pos": [snappedf(said_pos.x, 0.01), snappedf(said_pos.y, 0.01), snappedf(said_pos.z, 0.01)], "utterance": int(r["utterance"].get("id", 0))})
		if deceptions.size() > 100:
			deceptions.pop_front()
	return r


func to_dict() -> Dictionary:
	return {"deceptions": deceptions.duplicate(true)}


func from_dict(d: Dictionary) -> Array:
	deceptions = (d.get("deceptions", []) as Array).duplicate(true)
	return []
