class_name EntityRegistry
extends RefCounted
## Vergibt eindeutige ganzzahlige IDs und verwaltet registrierte Objekte.
## Ein Objekt muss eine Eigenschaft `id: int` besitzen.

signal entity_registered(id: int)
signal entity_unregistered(id: int)

var _next_id: int = 1
var _entities: Dictionary = {}
var _physical: Array = []        # Alpha 1.5.1: IDs der physikalischen Objekte (Wärme, Phasen) – aufsteigend
var _phys_dirty: bool = false
var _phys_objs: Array[PhysicalObject] = []   # Alpha 1.9: dieselben Objekte in derselben Reihenfolge (für die Schleifen je Takt)
var _objs_dirty: bool = false


func allocate_id() -> int:
	var id := _next_id
	_next_id += 1
	return id


## Registriert ein Objekt. id == 0 → neue ID wird vergeben.
## Gibt die ID zurück oder -1 bei Fehler (doppelte ID / ungültig).
func register(entity: Object) -> int:
	if entity == null or not ("id" in entity):
		push_error("EntityRegistry: Objekt ohne id-Eigenschaft abgewiesen.")
		return -1
	if entity.id == 0:
		entity.id = allocate_id()
	elif entity.id < 0:
		push_error("EntityRegistry: negative ID %d abgewiesen." % entity.id)
		return -1
	if _entities.has(entity.id):
		push_error("EntityRegistry: doppelte ID %d abgewiesen." % entity.id)
		return -1
	_entities[entity.id] = entity
	if entity is PhysicalObject:
		_physical.append(entity.id)
		_phys_dirty = true
		_objs_dirty = true
	if entity.id >= _next_id:
		_next_id = entity.id + 1
	entity_registered.emit(entity.id)
	return entity.id


## Nächste freie ID mindestens auf n setzen (Laden eines Spielstands).
func ensure_next_id(n: int) -> void:
	if n > _next_id:
		_next_id = n


func next_id() -> int:
	return _next_id


func unregister(id: int) -> bool:
	if not _entities.has(id):
		return false
	if _entities[id] is PhysicalObject:
		_physical.erase(id)
		_objs_dirty = true
	_entities.erase(id)
	entity_unregistered.emit(id)
	return true


func get_entity(id: int) -> Object:
	return _entities.get(id, null)


func has_id(id: int) -> bool:
	return _entities.has(id)


func ids() -> Array:
	var result := _entities.keys()
	result.sort()
	return result


## Alpha 1.5.1: nur die physikalischen Objekte, aufsteigend nach ID (gleiche Reihenfolge wie ids(), ohne die vielen
## übrigen Entitäten wie Nahrungsquellen) – für Wärme und Phasen in jedem Takt. Nicht verändern.
func physical_ids() -> Array:
	if _phys_dirty:
		_physical.sort()
		_phys_dirty = false
	return _physical


## Alpha 1.9: die physikalischen Objekte selbst, Reihenfolge wie physical_ids(). Nicht verändern.
func physical_objects() -> Array[PhysicalObject]:
	if _objs_dirty:
		_phys_objs.clear()
		for id in physical_ids():
			_phys_objs.append(_entities[id])
		_objs_dirty = false
	return _phys_objs


func count() -> int:
	return _entities.size()


## Entfernt alle Objekte. Mit reset_counter beginnt die Vergabe wieder bei 1.
func clear(reset_counter: bool = false) -> void:
	for id in ids():
		unregister(id)
	if reset_counter:
		_next_id = 1
