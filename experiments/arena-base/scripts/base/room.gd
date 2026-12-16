class_name Room
extends TileMapLayer
## A room built from rows of text. `#` is a wall, `o` a pillar, `P` the player's start. Any other letter is floor
## that a game gives a meaning, such as an exit; `marked` finds it. A room may be any size; one larger than the screen
## is followed by the camera.

const TILE := 16
const FLOOR := Vector2i(0, 0)
const WALL := Vector2i(1, 0)
const PILLAR := Vector2i(2, 0)

var pillars: Array[Pillar] = []

var _layout: Array[String] = []


func build(layout: Array[String], palette: Dictionary) -> void:
	_layout = layout
	tile_set = _make_tile_set([Color(palette.floor), Color(palette.wall), Color(palette.pillar)])
	for y in _layout.size():
		var row := _layout[y]
		for x in row.length():
			var cell := Vector2i(x, y)
			match row[x]:
				"#":
					set_cell(cell, 0, WALL)
				"o":
					set_cell(cell, 0, PILLAR)
					var pillar := Pillar.new()
					pillar.position = map_to_local(cell)
					add_child(pillar)
					pillars.append(pillar)
				_:
					set_cell(cell, 0, FLOOR)


func player_start() -> Vector2:
	for y in _layout.size():
		var x := _layout[y].find("P")
		if x >= 0:
			return map_to_local(Vector2i(x, y))
	assert(false, "room layout has no P")
	return Vector2.ZERO


## The cells marked with `mark` in the layout.
func marked(mark: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in _layout.size():
		for x in _layout[y].length():
			if _layout[y][x] == mark:
				cells.append(Vector2i(x, y))
	return cells


## The whole room in pixels.
func bounds() -> Rect2:
	var width := 0
	for row in _layout:
		width = maxi(width, row.length())
	return Rect2(Vector2.ZERO, Vector2(width, _layout.size()) * TILE)


func is_wall(world_position: Vector2) -> bool:
	return get_cell_atlas_coords(local_to_map(to_local(world_position))) != FLOOR


## Floor tile centers at least `distance` away from `from`, in random order.
func spawn_points(from: Vector2, distance: float) -> Array[Vector2]:
	var points: Array[Vector2] = []
	for cell in get_used_cells_by_id(0, FLOOR):
		var point := map_to_local(cell)
		if point.distance_to(from) >= distance:
			points.append(point)
	points.shuffle()
	return points


func _make_tile_set(colors: Array[Color]) -> TileSet:
	var image := Image.create(TILE * colors.size(), TILE, false, Image.FORMAT_RGBA8)
	for i in colors.size():
		image.fill_rect(Rect2i(Vector2i(TILE * i, 0), Vector2i(TILE, TILE)), colors[i])
	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(image)
	source.texture_region_size = Vector2i(TILE, TILE)
	var tiles := TileSet.new()
	tiles.tile_size = Vector2i(TILE, TILE)
	tiles.add_physics_layer()
	tiles.add_source(source, 0)
	var half := TILE / 2.0
	for i in colors.size():
		source.create_tile(Vector2i(i, 0))
		if Vector2i(i, 0) == FLOOR:
			continue
		var tile := source.get_tile_data(Vector2i(i, 0), 0)
		tile.add_collision_polygon(0)
		tile.set_collision_polygon_points(0, 0, PackedVector2Array([
			Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half),
		]))
	return tiles
