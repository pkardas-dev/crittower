extends Node
## Persistent storage (JSON in user://). Atomic writes, backups and migrations
## are implemented in Stage 2 (run state) and Stage 4 (profile).

const SAVE_VERSION: int = 1
const PROFILE_PATH: String = "user://profile.json"
const RUN_PATH: String = "user://run.json"
