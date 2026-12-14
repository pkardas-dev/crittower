class_name SoundBank
extends Resource
## Recorded sounds (CC0, see docs/CREDITS.md) and music.
## sounds: id -> {files: [paths], volume_db: float, layers: [other ids played together]}
## music: id -> {file: path, volume_db: float}

@export var sounds: Dictionary = {}
@export var music: Dictionary = {}
