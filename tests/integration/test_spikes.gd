extends GutTest
## Spikes hurt only on landing or standing, never while jumping up through
## the platform they stand on (Pawel's note on Stage 3+4).

const RUN_SCENE: PackedScene = preload("res://scenes/run/run.tscn")

var _scene: RunScene
var _saved: Dictionary


func before_all() -> void:
	_saved = GameState.profile.to_dict()


func after_all() -> void:
	GameState.profile = Profile.from_dict(_saved)
	GameState.save_profile()


func after_each() -> void:
	if is_instance_valid(_scene):
		_scene.free()
	SaveManager.clear_run()


func _setup() -> SpikeTrap:
	GameState.debug_god_mode = false
	GameState.new_run(&"knight")
	_scene = RUN_SCENE.instantiate() as RunScene
	get_tree().root.add_child(_scene)
	await wait_physics_frames(3)
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		node.queue_free()
	var p: Player = _scene.player
	for i: int in range(120):
		if p.is_on_floor():
			break
		await wait_physics_frames(1)
	var spikes := SpikeTrap.new()
	spikes.width = 200.0
	spikes.damage = 10.0
	_scene.add_child(spikes)
	# _ready turns physics processing on; the tests drive it themselves.
	spikes.set_physics_process(false)
	spikes.global_position = p.global_position + Vector2(0, p.class_data.body_size.y * 0.5)
	await wait_physics_frames(2)
	return spikes


func test_jumping_up_through_spikes_is_safe() -> void:
	var spikes: SpikeTrap = await _setup()
	var p: Player = _scene.player
	# Rising through the platform: overlapping the spikes, moving up, in the air.
	p.global_position.y = spikes.global_position.y - p.class_data.body_size.y * 0.2
	p.velocity = Vector2(0, -1500)
	assert_false(p.is_on_floor() and p.velocity.y >= 0.0)
	assert_false(spikes.touches(p), "no damage while rising through")


func test_landing_on_spikes_hurts() -> void:
	var spikes: SpikeTrap = await _setup()
	var p: Player = _scene.player
	assert_true(p.is_on_floor(), "hero stands on the floor")
	assert_true(spikes.touches(p), "standing on spikes hurts")
	var hp: float = p.hp
	spikes.set_physics_process(true)
	await wait_physics_frames(2)
	assert_lt(p.hp, hp)
