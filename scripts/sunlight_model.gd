extends RefCounted
## Grid-based direct-sun model for the Vesperhold prototype.
## sun_direction describes the direction sunlight travels across the map.
## Roofs and structures occupy their own tiles; both cast finite shadows downstream.

const MIN_SHADOW_LENGTH_TILES: float = 2.0
const MAX_SHADOW_LENGTH_TILES: float = 8.0

static func calculate_exposed_cells(
	map_size: Vector2i,
	roof_cells: Dictionary,
	structure_cells: Dictionary,
	sun_direction: Vector2,
	daylight_strength: float
) -> Array[Vector2i]:
	var exposed: Array[Vector2i] = []
	if daylight_strength < 0.06 or map_size.x <= 0 or map_size.y <= 0:
		return exposed

	var direction := sun_direction.normalized()
	if direction.length_squared() < 0.001:
		direction = Vector2.RIGHT

	# A low sun casts longer shadows; a high midday sun casts shorter ones.
	# ceil() keeps the grid result readable and avoids fractional tile lengths.
	var shadow_length := ceili(lerpf(
		MAX_SHADOW_LENGTH_TILES,
		MIN_SHADOW_LENGTH_TILES,
		clampf(daylight_strength, 0.0, 1.0)
	))

	for y in range(map_size.y):
		for x in range(map_size.x):
			var cell := Vector2i(x, y)
			if roof_cells.has(cell) or structure_cells.has(cell):
				continue
			if not _is_in_shadow(cell, roof_cells, structure_cells, direction, shadow_length, map_size):
				exposed.append(cell)

	return exposed

static func _is_in_shadow(
	cell: Vector2i,
	roof_cells: Dictionary,
	structure_cells: Dictionary,
	ray_direction: Vector2,
	shadow_length: int,
	map_size: Vector2i
) -> bool:
	# Trace back toward the light source. An obstruction only shades a finite
	# number of tiles, rather than making an entire enclosed room permanently dark.
	for distance in range(1, shadow_length + 1):
		var source_cell := Vector2i(
			roundi(float(cell.x) - ray_direction.x * float(distance)),
			roundi(float(cell.y) - ray_direction.y * float(distance))
		)
		if source_cell.x < 0 or source_cell.y < 0 or source_cell.x >= map_size.x or source_cell.y >= map_size.y:
			continue
		if roof_cells.has(source_cell) or structure_cells.has(source_cell):
			return true
	return false
