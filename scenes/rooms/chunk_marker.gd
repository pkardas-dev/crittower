@tool
class_name ChunkMarker
extends Marker2D
## Marks a spot inside a room chunk / arena: enemy spawn, trap slot, player start, exit, boss.

enum Kind { GROUND_SPAWN, AIR_SPAWN, SPIKES, PLAYER_START, EXIT, BOSS }

@export var kind: Kind
## For SPIKES: width of the spike strip.
@export var width: float = 120.0
