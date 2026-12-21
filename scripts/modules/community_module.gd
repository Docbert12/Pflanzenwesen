class_name CommunityModule
extends SimModule
## Alpha 1.12 (Prompt 9): gemeinsame Projekte, Besitzansprüche und Tausch als Modul „settlement.community“ (optionaler
## Speicherabschnitt). Läuft auf jeder Karte, tut aber nichts, solange es kein Projekt, keinen Anspruch und kein Angebot
## gibt (Karte „Lichtung“: {"community_on": false}).

var projects := ProjectSystem.new()
var claims := OwnershipClaims.new()
var trades := TradeSystem.new()
var _acc: float = 0.0
var _pending: Dictionary = {}


func _init() -> void:
	id = "settlement.community"
	title = "Gemeinschaft: Projekte, Ansprüche, Tausch"
	depends_on = ["settlement", "technology"]
	has_section = true
	section_optional = true
	load_order = 47


func setup(p_life, p_ctx: LifeContext) -> void:
	super.setup(p_life, p_ctx)
	projects.setup(ctx)
	claims.setup(ctx)
	trades.setup(ctx)
	ctx.community = self
	ctx.projects = projects
	ctx.claims = claims
	ctx.trades = trades


func _any() -> bool:
	return projects.active() or claims.active() or trades.active()


func tick(dt: float, _zone: int) -> void:
	if not _any():
		return
	_acc += dt
	if _acc >= 1.0:
		_acc = 0.0
		projects.tick()
		trades.tick()


func on_event(ev: Dictionary, perceivers: Array) -> void:
	if not _any():
		return
	projects.on_event(ev, perceivers)
	claims.on_event(ev, perceivers)


func save_section() -> Dictionary:
	if not _any():
		return {"community_on": false}
	return {"community_on": true, "projects": projects.to_dict(), "claims": claims.to_dict(), "trades": trades.to_dict()}


func load_section(d: Dictionary) -> Dictionary:
	projects = ProjectSystem.new()
	claims = OwnershipClaims.new()
	trades = TradeSystem.new()
	projects.setup(ctx)
	claims.setup(ctx)
	trades.setup(ctx)
	ctx.projects = projects
	ctx.claims = claims
	ctx.trades = trades
	_pending = d if bool(d.get("community_on", false)) else {}
	return {"ok": true}


func after_load() -> Array:
	BuildingSystem.after_load(ctx)
	if _pending.is_empty():
		return []
	var errs: Array = []
	errs.append_array(projects.from_dict(_pending.get("projects", {})))
	errs.append_array(claims.from_dict(_pending.get("claims", {})))
	errs.append_array(trades.from_dict(_pending.get("trades", {})))
	_pending = {}
	return errs


func metrics() -> Dictionary:
	var open_p := 0
	for pid in projects.projects:
		if str(projects.projects[pid]["status"]) in ["aktiv", "pausiert"]:
			open_p += 1
	return {"projekte_offen": open_p, "projekte_fertig": int(projects.stats["completed"]), "ansprueche": claims.claims.size(),
		"tausch_abgeschlossen": int(trades.stats["completed"])}


func audit() -> Array:
	return projects.audit() + BuildingSystem.audit(ctx)


func dispose() -> void:
	if ctx != null and ctx.community == self:
		ctx.community = null
		ctx.projects = null
		ctx.claims = null
		ctx.trades = null
