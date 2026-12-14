extends Node
## Persistent storage: JSON in user://, `version` field + migrations,
## atomic writes (temp file -> replace) and a .bak copy of the previous save.

const SAVE_VERSION: int = 2
const PROFILE_PATH: String = "user://profile.json"
const RUN_PATH: String = "user://run.json"


func save_json(path: String, data: Dictionary) -> bool:
	var payload: Dictionary = data.duplicate(true)
	payload["version"] = SAVE_VERSION
	var tmp_path: String = path + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_error("Save failed (%s): %s" % [tmp_path, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify(payload))
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
		DirAccess.remove_absolute(path)
	var err: Error = DirAccess.rename_absolute(tmp_path, path)
	if err != OK:
		push_error("Save rename failed (%s): %s" % [path, error_string(err)])
		return false
	return true


## Returns {} when there is no readable save. Falls back to the .bak copy.
func load_json(path: String) -> Dictionary:
	for candidate: String in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var text: String = FileAccess.get_file_as_string(candidate)
		var json := JSON.new()
		if json.parse(text) == OK and json.data is Dictionary:
			return migrate(json.data as Dictionary)
		push_warning("Corrupted save, trying backup: " + candidate)
	return {}


func delete(path: String) -> void:
	for p: String in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


## Upgrades old save dictionaries step by step to SAVE_VERSION.
func migrate(data: Dictionary) -> Dictionary:
	var d: Dictionary = data.duplicate(true)
	var version: int = int(d.get("version", 0))
	if version < 1:
		# v0 (pre-release prototype): gold was stored as "coins".
		if d.has("coins") and not d.has("gold"):
			d["gold"] = d["coins"]
			d.erase("coins")
		version = 1
	if version < 2:
		# v1 (0.2.x): runs had no class (Knight only) and no doors; a v1 profile
		# kept currencies flat at the top level.
		if d.has("run_seed") or d.has("floor_number"):
			if not d.has("class_id"):
				d["class_id"] = "knight"
			if not d.has("next_door"):
				d["next_door"] = 0
		else:
			var cur: Dictionary = d.get("currencies", {})
			for key: String in Profile.CURRENCIES:
				if d.has(key) and not cur.has(key):
					cur[key] = d[key]
					d.erase(key)
			d["currencies"] = cur
		version = 2
	d["version"] = version
	return d


func has_run() -> bool:
	return FileAccess.file_exists(RUN_PATH) or FileAccess.file_exists(RUN_PATH + ".bak")


func save_run(run: RunState) -> bool:
	return save_json(RUN_PATH, run.to_dict())


func load_run() -> RunState:
	var d: Dictionary = load_json(RUN_PATH)
	if d.is_empty():
		return null
	return RunState.from_dict(d)


func load_profile() -> Profile:
	var d: Dictionary = load_json(PROFILE_PATH)
	if d.is_empty():
		return Profile.new()
	return Profile.from_dict(d)


func save_profile(profile: Profile) -> bool:
	return save_json(PROFILE_PATH, profile.to_dict())


func clear_run() -> void:
	delete(RUN_PATH)
