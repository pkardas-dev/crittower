extends GutTest
## Every generated floor must have a path from start to exit (spec §11).

var _biome: BiomeData
var _cfg: GameConfig
var _knight: ClassData
var _controls: ControlsConfig


func before_all() -> void:
	_biome = load("res://data/biomes/goblin_caves.tres") as BiomeData
	_cfg = load("res://data/balance.tres") as GameConfig
	_knight = load("res://data/classes/knight.tres") as ClassData
	_controls = load("res://data/config/controls.tres") as ControlsConfig


## Shortest-tap jump height and a conservative horizontal reach.
func _limits() -> Vector2:
	var v: float = _knight.jump_power * _controls.min_jump_strength
	var jump_h: float = v * v / (2.0 * _knight.gravity) - _knight.body_size.y * 0.1
	var reach: float = _knight.move_speed * (_knight.jump_power / _knight.gravity) * 0.8
	return Vector2(jump_h, reach)


func test_every_floor_has_path() -> void:
	var lim: Vector2 = _limits()
	for run_seed: int in range(1, 41):
		for floor_number: int in range(1, _biome.floor_count + 1):
			var layout: FloorLayout = FloorGenerator.generate(_biome, floor_number, run_seed * 7919, _cfg)
			assert_true(FloorGenerator.has_path(layout, lim.x, lim.y), "no path: seed %d floor %d" % [run_seed, floor_number])
			layout.root.free()


func test_same_seed_same_floor() -> void:
	var a: FloorLayout = FloorGenerator.generate(_biome, 3, 1234, _cfg)
	var b: FloorLayout = FloorGenerator.generate(_biome, 3, 1234, _cfg)
	assert_eq(a.height, b.height)
	assert_eq(a.spawns.size(), b.spawns.size())
	for i: int in range(a.spawns.size()):
		assert_eq(a.spawns[i]["pos"], b.spawns[i]["pos"])
		assert_eq(a.spawns[i]["data"], b.spawns[i]["data"])
	a.root.free()
	b.root.free()


func test_different_seeds_differ() -> void:
	var distinct: Dictionary[String, bool] = {}
	for s: int in range(1, 9):
		var l: FloorLayout = FloorGenerator.generate(_biome, 4, s, _cfg)
		var sig: String = str(l.height)
		for sp: Dictionary in l.spawns:
			sig += str(sp["pos"])
		distinct[sig] = true
		l.root.free()
	assert_gt(distinct.size(), 4, "floors should vary between runs")


func test_boss_floors() -> void:
	var mini_layout: FloorLayout = FloorGenerator.generate(_biome, _biome.miniboss_floor, 1, _cfg)
	assert_true(mini_layout.is_miniboss_floor)
	assert_not_null(mini_layout.boss)
	var boss: FloorLayout = FloorGenerator.generate(_biome, _biome.boss_floor, 1, _cfg)
	assert_true(boss.is_boss_floor)
	assert_eq(boss.boss.id, &"goblin_king")
	mini_layout.root.free()
	boss.root.free()


func test_enemy_hp_scaling_formula() -> void:
	# HP = base * growth^(floor-1) * biome
	var base: float = 60.0
	var hp10: float = base * pow(_cfg.enemy_hp_growth, 9.0) * _biome.hp_multiplier
	assert_almost_eq(hp10, 60.0 * pow(1.13, 9.0), 0.01)
