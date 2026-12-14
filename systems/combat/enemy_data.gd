class_name EnemyData
extends Resource
## An enemy type. Behaviour is chosen by `behaviour`; numbers are all here.

enum Behaviour { STAND, WALK, SHOOT }

@export var id: StringName
@export var display_name: String
@export var visual_scene: PackedScene
@export var behaviour: Behaviour
@export var body_size: Vector2
@export var body_color: Color

@export_group("Stats")
@export var max_hp: float
@export var armor: float
@export var move_speed: float
@export var contact_damage: float
## Knockback resistance: incoming knockback is divided by (1 + poise).
@export var poise: float
@export var gravity: float
@export var coin_drop: int

@export_group("Shooting")
@export var shoot_interval: float
@export var shoot_range: float
@export var telegraph_time: float
@export var projectile_speed: float
@export var projectile_damage: float
