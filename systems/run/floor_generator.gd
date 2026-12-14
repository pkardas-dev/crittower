class_name FloorGenerator
extends RefCounted
## Builds a floor from hand-made chunks (spec §7.1). Deterministic for
## (run seed, floor number), so a resumed run gets the same floor.

const ROOM_WIDTH: float = 1080.0
const WALL_THICKNESS: float = 40.0


static func floor_rng(run_seed: int, floor_number: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d" % [run_seed, floor_number])
	return rng


static func generate(biome: BiomeData, floor_number: int, run_seed: int, cfg: GameConfig) -> FloorLayout:
	var rng: RandomNumberGenerator = floor_rng(run_seed, floor_number)
	var layout := FloorLayout.new()
	layout.root = Node2D.new()
	layout.root.name = "Floor%d" % floor_number
	var sequence: Array[PackedScene] = []
	if floor_number == biome.boss_floor:
		layout.is_boss_floor = true
		layout.boss = biome.boss
		sequence.append(biome.boss_arena)
	elif floor_number == biome.miniboss_floor:
		layout.is_miniboss_floor = true
		layout.boss = biome.miniboss
		sequence.append(biome.miniboss_arena)
	else:
		sequence.append(biome.start_chunk)
		var order: Array[int] = []
		for i: int in range(biome.chunks.size()):
			order.append(i)
		_shuffle(order, rng)
		for i: int in range(biome.middle_chunk_count(floor_number)):
			sequence.append(biome.chunks[order[i % order.size()]])
		sequence.append(biome.exit_chunk)

	# Stack chunks bottom-up. Arenas are taller than chunks, so measure each one.
	var instances: Array[Node2D] = []
	var heights: Array[float] = []
	for scene: PackedScene in sequence:
		var chunk: Node2D = scene.instantiate() as Node2D
		instances.append(chunk)
		heights.append(_chunk_height(chunk, biome.chunk_height))
	var total: float = 0.0
	for h: float in heights:
		total += h
	var y: float = total
	for i: int in range(instances.size()):
		y -= heights[i]
		instances[i].position = Vector2(0, y)
		layout.root.add_child(instances[i])
	layout.height = total
	_add_walls(layout.root, total, biome)

	# Markers
	var ground: Array[Vector2] = []
	var air: Array[Vector2] = []
	for chunk: Node2D in instances:
		for child: Node in chunk.get_children():
			var m: ChunkMarker = child as ChunkMarker
			if m == null:
				continue
			var pos: Vector2 = chunk.position + m.position
			match m.kind:
				ChunkMarker.Kind.GROUND_SPAWN:
					ground.append(pos)
				ChunkMarker.Kind.AIR_SPAWN:
					air.append(pos)
				ChunkMarker.Kind.PLAYER_START:
					layout.player_start = pos
				ChunkMarker.Kind.EXIT:
					layout.exit_position = pos
				ChunkMarker.Kind.BOSS:
					layout.boss_position = pos
				ChunkMarker.Kind.SPIKES:
					if rng.randf() < biome.trap_chance:
						var spikes := SpikeTrap.new()
						spikes.position = pos
						spikes.width = m.width
						spikes.damage = cfg.trap_damage * pow(cfg.enemy_damage_growth, float(floor_number - 1)) * biome.damage_multiplier
						layout.root.add_child(spikes)
		for child: Node in chunk.get_children():
			if child is Platform and not (child is CrumblingPlatform):
				(child as Platform).color = biome.platform_color

	if layout.boss == null:
		_place_enemies(layout, biome, floor_number, rng, ground, air)
	return layout


static func _place_enemies(layout: FloorLayout, biome: BiomeData, floor_number: int, rng: RandomNumberGenerator,
		ground: Array[Vector2], air: Array[Vector2]) -> void:
	_shuffle_vec(ground, rng)
	_shuffle_vec(air, rng)
	# Keep the area around the player start clear.
	var safe: Array[Vector2] = []
	for p: Vector2 in ground:
		if p.distance_to(layout.player_start) > 420.0:
			safe.append(p)
	var count: int = int(round(biome.enemies_base + biome.enemies_per_floor * float(floor_number - 1)))
	for i: int in range(count):
		var use_air: bool = not air.is_empty() and (rng.randf() < biome.air_enemy_chance or safe.is_empty())
		if use_air:
			layout.spawns.append({"data": _weighted(biome.air_enemies, biome.air_weights, rng), "pos": air.pop_back()})
		elif not safe.is_empty():
			layout.spawns.append({"data": _weighted(biome.ground_enemies, biome.ground_weights, rng), "pos": safe.pop_back()})


static func _chunk_height(chunk: Node2D, default_height: float) -> float:
	var bottom: float = default_height
	for child: Node in chunk.get_children():
		var p: Platform = child as Platform
		if p:
			bottom = maxf(bottom, p.position.y + p.size.y * 0.5)
	return bottom


static func _add_walls(root: Node2D, total: float, biome: BiomeData) -> void:
	var specs: Array[Rect2] = [
		Rect2(-WALL_THICKNESS * 0.5, total * 0.5, WALL_THICKNESS, total + 400.0),
		Rect2(ROOM_WIDTH + WALL_THICKNESS * 0.5, total * 0.5, WALL_THICKNESS, total + 400.0),
		Rect2(ROOM_WIDTH * 0.5, -WALL_THICKNESS * 0.5, ROOM_WIDTH, WALL_THICKNESS),
	]
	for r: Rect2 in specs:
		var wall := Platform.new()
		wall.name = "Wall"
		wall.position = r.position
		wall.size = r.size
		wall.one_way = false
		wall.color = biome.platform_color.darkened(0.3)
		root.add_child(wall)


static func _weighted(items: Array[EnemyData], weights: PackedFloat32Array, rng: RandomNumberGenerator) -> EnemyData:
	var total: float = 0.0
	for w: float in weights:
		total += w
	var roll: float = rng.randf() * total
	for i: int in range(items.size()):
		roll -= weights[i]
		if roll <= 0.0:
			return items[i]
	return items[items.size() - 1]


static func _shuffle(arr: Array[int], rng: RandomNumberGenerator) -> void:
	for i: int in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: int = arr[i]
		arr[i] = arr[j]
		arr[j] = t


static func _shuffle_vec(arr: Array[Vector2], rng: RandomNumberGenerator) -> void:
	for i: int in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: Vector2 = arr[i]
		arr[i] = arr[j]
		arr[j] = t


## True if the exit is reachable from the start by jumping/falling between
## platforms. Used by tests to validate every generated floor.
static func has_path(layout: FloorLayout, max_jump: float, max_horizontal: float) -> bool:
	var rects: Array[Rect2] = []
	_collect_platform_rects(layout.root, Vector2.ZERO, rects)
	var start: int = _platform_under(rects, layout.player_start)
	var goal: int = _platform_under(rects, layout.exit_position)
	if start < 0 or goal < 0:
		return false
	var visited: PackedByteArray = PackedByteArray()
	visited.resize(rects.size())
	var queue: Array[int] = [start]
	visited[start] = 1
	while not queue.is_empty():
		var a: int = queue.pop_front()
		if a == goal:
			return true
		for b: int in range(rects.size()):
			if visited[b] != 0:
				continue
			var rise: float = rects[a].position.y - rects[b].position.y
			var gap: float = maxf(0.0, maxf(rects[b].position.x - rects[a].end.x, rects[a].position.x - rects[b].end.x))
			var ok: bool = (rise > 0.0 and rise <= max_jump and gap <= max_horizontal) or (rise <= 0.0 and gap <= max_horizontal)
			if ok:
				visited[b] = 1
				queue.append(b)
	return false


static func _collect_platform_rects(node: Node, offset: Vector2, out: Array[Rect2]) -> void:
	for child: Node in node.get_children():
		var p: Platform = child as Platform
		if p and p.name != &"Wall":
			var center: Vector2 = offset + p.position
			out.append(Rect2(center - p.size * 0.5, p.size))
		if child is Node2D:
			_collect_platform_rects(child, offset + (child as Node2D).position, out)


static func _platform_under(rects: Array[Rect2], point: Vector2) -> int:
	var best: int = -1
	var best_dy: float = INF
	for i: int in range(rects.size()):
		var r: Rect2 = rects[i]
		if point.x >= r.position.x - 10.0 and point.x <= r.end.x + 10.0 and r.position.y >= point.y - 5.0:
			var dy: float = r.position.y - point.y
			if dy < best_dy:
				best_dy = dy
				best = i
	return best
