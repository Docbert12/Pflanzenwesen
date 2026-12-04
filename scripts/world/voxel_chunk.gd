class_name VoxelChunk
extends Node3D
## Darstellung + Kollision eines Terrainabschnitts. Die Daten liegen in VoxelData.

var chunk_coord: Vector3i
var origin_cell: Vector3i
var dims: Vector3i
var mesh_instance: MeshInstance3D
var body: StaticBody3D
var rebuild_count: int = 0
var face_count: int = 0
var collision_triangles: int = 0


func setup(coord: Vector3i, p_dims: Vector3i) -> void:
	chunk_coord = coord
	dims = p_dims
	origin_cell = Vector3i(coord.x * dims.x, coord.y * dims.y, coord.z * dims.z)
	name = "Chunk_%d_%d_%d" % [coord.x, coord.y, coord.z]
	mesh_instance = MeshInstance3D.new()
	mesh_instance.material_override = MaterialVisuals.vertex_color_material()
	add_child(mesh_instance)
	body = StaticBody3D.new()
	body.name = "Kollision"
	body.set_meta("terrain_chunk", true)
	add_child(body)


## Baut Netz und Kollision aus den Daten neu auf (alles im aufrufenden Thread).
func rebuild(data: VoxelData, palette: VoxelPalette) -> void:
	var ox := origin_cell.x
	var oy := origin_cell.y
	var oz := origin_cell.z
	var local := data.copy_box(origin_cell, dims)   # Alpha 1.2: aus den Speicher-Chunks
	var outside := func(x: int, y: int, z: int) -> int:
		return data.get_cell(ox + x, oy + y, oz + z)
	var cs := data.cell_size
	var r := VoxelMesher.build(dims, local, palette.colors, cs, Vector3(origin_cell) * cs,
		palette.solid, palette.collide, outside, 0.06, origin_cell.y == 0)
	apply_built(r)


## Alpha 1.2 (AP3b): Auftrag für den Hintergrund. Im Hauptthread: Schnappschuss der Zellen mit einer Randzelle
## je Seite (Chunk-Nachbarn) und aller Parameter – der Auftrag liest danach weder VoxelData noch die Palette.
func make_job(data: VoxelData, palette: VoxelPalette) -> Dictionary:
	var cs := data.cell_size
	return {"dims": dims, "cells": data.copy_box(origin_cell - Vector3i.ONE, dims + Vector3i(2, 2, 2)),
		"colors": palette.colors, "cs": cs, "origin": Vector3(origin_cell) * cs, "solid": palette.solid,
		"collide": palette.collide, "below": origin_cell.y == 0}


## Führt einen Auftrag aus (beliebiger Thread): reine Felder, keine Engine-Objekte.
static func run_job(job: Dictionary) -> Dictionary:
	return VoxelMesher.build_arrays(job["dims"], job["cells"], job["colors"], job["cs"], job["origin"],
		job["solid"], job["collide"], Callable(), 0.06, job["below"], 1)


## Übergabe im Hauptthread: Netz und Kollision aus dem Ergebnis eines Auftrags.
func apply_job_result(arrays: Dictionary) -> void:
	apply_built(VoxelMesher.finish(arrays))


func apply_built(r: Dictionary) -> void:
	mesh_instance.mesh = r["mesh"]
	face_count = r["faces"]
	collision_triangles = ChunkCollision.apply(body, r["collision"])
	rebuild_count += 1
