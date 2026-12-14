class_name EnemyData
extends Resource
## An enemy type. Behaviour is chosen by `behaviour`; numbers are all here.

enum Behaviour { STAND, WALK, SHOOT, BOMB, FLY, BOSS }

@export var id: StringName
@export var display_name: String
@export var visual_scene: PackedScene
@export var behaviour: Behaviour
@export var body_size: Vector2
@export var body_color: Color
## Bestiary description.
@export_multiline var lore: String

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

@export_group("Bombs / flying")
## Gravity applied to this enemy's projectiles (bombs arc).
@export var projectile_gravity: float
## Explosion radius; 0 = plain projectile.
@export var explode_radius: float
@export var fuse_time: float
## Flying enemies bob up and down by this many pixels.
@export var hover_amplitude: float
