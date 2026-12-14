class_name BiomeData
extends Resource
## A biome: chunks for procedural floors, enemy table, bosses and scaling.

@export var id: StringName
@export var display_name: String
@export var floor_count: int
@export var hp_multiplier: float
@export var damage_multiplier: float

@export_group("Chunks")
@export var start_chunk: PackedScene
@export var exit_chunk: PackedScene
@export var chunks: Array[PackedScene] = []
## Middle chunks per floor, indexed by floor - 1 (last value repeats).
@export var chunks_per_floor: PackedInt32Array
@export var chunk_height: float
@export var trap_chance: float

@export_group("Enemies")
@export var ground_enemies: Array[EnemyData] = []
@export var ground_weights: PackedFloat32Array
@export var air_enemies: Array[EnemyData] = []
@export var air_weights: PackedFloat32Array
@export var enemies_base: float
@export var enemies_per_floor: float
@export var air_enemy_chance: float

@export_group("Bosses")
@export var miniboss_floor: int
@export var miniboss: EnemyData
@export var miniboss_arena: PackedScene
@export var boss_floor: int
@export var boss: EnemyData
@export var boss_arena: PackedScene

@export_group("Look")
@export var bg_top: Color
@export var bg_bottom: Color
@export var platform_color: Color
@export var music_hint: String


func middle_chunk_count(floor_number: int) -> int:
	if chunks_per_floor.is_empty():
		return 3
	return chunks_per_floor[clampi(floor_number - 1, 0, chunks_per_floor.size() - 1)]
