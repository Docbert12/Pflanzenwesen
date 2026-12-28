class_name ResourceLedger
extends RefCounted
## Weltweite Nahrungsbilanz [kg]:
##   Anfangsmenge + Testauffüllung + göttliche Gaben + gewachsen + gefangen = Σ Quellen + Σ Gegenstände + gegessen + zu Streu + verdorben + ins Beet (1.6)
##   gegessen = assimiliert + Abfall (Abfall wird nur bilanziert, nicht als Weltobjekt erzeugt)
## Alpha 1.5 (Ökosystem, Profil „kreislauf“): „gewachsen“ = Frucht, die Pflanzen aus ihrem Biomassehaushalt gebildet
## haben; „zu Streu“ = abgefallene Frucht. Beide werden nur gespeichert, wenn sie nicht 0 sind (Profil „statisch“
## schreibt dieselbe Bilanz wie bis Alpha 1.4).
## Alpha 1.5.1: „gefangen“ = Fische aus dem Bestand der Gewässer (Modul ecology.fish), „verdorben“ = Verderb im Vorrat;
## beide ebenso nur gespeichert, wenn nicht 0.

var initial_kg: float = 0.0
var refill_kg: float = 0.0
var god_kg: float = 0.0          # externe Zufuhr durch Göttereingriffe (Prompt 4)
var taken_from_sources_kg: float = 0.0
var eaten_kg: float = 0.0
var assimilated_kg: float = 0.0
var waste_kg: float = 0.0
var digest_efficiency: float = 0.8
var grown_kg: float = 0.0        # Alpha 1.5: von Pflanzen gebildete Frucht
var to_litter_kg: float = 0.0    # Alpha 1.5: abgefallene Frucht (Streu)
var caught_kg: float = 0.0       # Alpha 1.5.1: gefangene Fische (Portionen aus dem Fischbestand)
var spoiled_kg: float = 0.0      # Alpha 1.5.1: im Vorrat verdorbene Nahrung
var to_tree_kg: float = 0.0      # Alpha 1.6: ins Wurzelbeet eines Lebensbaums gegeben
var animal_eaten_kg: float = 0.0 # Alpha 1.9: von Tieren gefressen (Nahrungsquellen und Portionen)
var from_carcass_kg: float = 0.0 # Alpha 1.9: Fleisch, Fett, Innereien aus Kadavern (aus der Masse eines toten Tieres)
var cooking_loss_kg: float = 0.0 # Alpha 1.10: beim Garen/Rösten verdampftes Wasser
var sown_kg: float = 0.0         # Alpha 1.11: als Saat in den Boden gebrachte Portionen (Körner → Samenbank des Ökosystems)
var dried_loss_kg: float = 0.0   # Alpha 1.11: beim Trocknen, Räuchern, Auslassen verdampftes Wasser
var used_kg: float = 0.0         # Alpha 1.11: Nahrung als Werkstoff verbraucht (Fett zum Abdichten, Innereien zum Gerben)
var ferment_gas_kg: float = 0.0  # Alpha 1.11 (D19): bei Gärung und Verderb im Gärgefäß entwichenes Gas (CO₂)
var ferment_o2_kg: float = 0.0   # Alpha 1.11 (D19): aus der Luft aufgenommener Sauerstoff (Essiggärung, Atmung fremder Mikroben)
var ferment_water_kg: float = 0.0 # Alpha 1.11 (D19): Wasser aus dem Gefäß in den Gäransatz
var salt_added_kg: float = 0.0   # Alpha 1.11 (D19): Salz in Nahrung (Einsalzen, Gäransatz)
var from_seed_kg: float = 0.0    # Alpha 1.11 (D19): Öl und Presskuchen aus gepressten Samen (Saatgut-Stücke)
var honey_kg: float = 0.0        # Alpha 1.11 (D19): Honig aus einem Bienenvolk (Vorrat des Volkes)
var exported_kg: float = 0.0     # Alpha 1.17: mit einem Boot zu einer anderen Insel gebracht
var imported_kg: float = 0.0     # Alpha 1.17: mit einem Boot von einer anderen Insel gekommen
var from_extract_kg: float = 0.0 # Alpha 1.13 (D19): Auszug aus einem Tongefäß getrunken (Wasser + gelöster Wirkstoff)


func balance_error(ctx: LifeContext) -> float:
	var s := 0.0
	for id in ctx.foods:
		s += ctx.foods[id].amount_kg
	for id in ctx.items:
		s += ctx.items[id].mass_kg
	if ctx.ferment != null:
		s += ctx.ferment.food_mass_kg()        # Alpha 1.11 (D19): Nahrung in Gäransätzen
	return (initial_kg + refill_kg + god_kg + grown_kg + caught_kg + from_carcass_kg + ferment_o2_kg + ferment_water_kg + salt_added_kg + from_seed_kg + honey_kg + from_extract_kg + imported_kg) \
		- (s + eaten_kg + to_litter_kg + spoiled_kg + to_tree_kg + animal_eaten_kg + cooking_loss_kg + sown_kg + dried_loss_kg + used_kg + ferment_gas_kg + exported_kg)


func sources_total(ctx: LifeContext) -> float:
	var s := 0.0
	for id in ctx.foods:
		s += ctx.foods[id].amount_kg
	return s


func to_dict() -> Dictionary:
	var d := {"initial_kg": initial_kg, "refill_kg": refill_kg, "god_kg": god_kg, "taken_from_sources_kg": taken_from_sources_kg, "eaten_kg": eaten_kg,
		"assimilated_kg": assimilated_kg, "waste_kg": waste_kg, "digest_efficiency": digest_efficiency}
	if grown_kg != 0.0:
		d["grown_kg"] = grown_kg
	if to_litter_kg != 0.0:
		d["to_litter_kg"] = to_litter_kg
	if caught_kg != 0.0:
		d["caught_kg"] = caught_kg
	if spoiled_kg != 0.0:
		d["spoiled_kg"] = spoiled_kg
	if to_tree_kg != 0.0:
		d["to_tree_kg"] = to_tree_kg
	if animal_eaten_kg != 0.0:
		d["animal_eaten_kg"] = animal_eaten_kg
	if from_carcass_kg != 0.0:
		d["from_carcass_kg"] = from_carcass_kg
	if cooking_loss_kg != 0.0:
		d["cooking_loss_kg"] = cooking_loss_kg
	if sown_kg != 0.0:
		d["sown_kg"] = sown_kg
	if exported_kg != 0.0:
		d["exported_kg"] = exported_kg
	if imported_kg != 0.0:
		d["imported_kg"] = imported_kg
	if dried_loss_kg != 0.0:
		d["dried_loss_kg"] = dried_loss_kg
	if used_kg != 0.0:
		d["used_kg"] = used_kg
	for k in ["ferment_gas_kg", "ferment_o2_kg", "ferment_water_kg", "salt_added_kg", "from_seed_kg", "honey_kg", "from_extract_kg"]:
		if float(get(k)) != 0.0:
			d[k] = get(k)
	return d


static func from_dict(d: Dictionary) -> ResourceLedger:
	var l := ResourceLedger.new()
	for k in d:
		l.set(k, float(d[k]))
	return l
