extends RefCounted

const SAVE_DIRECTORY := "user://night_mission_saves"
const LEGACY_SAVE := "user://night_mission_save.cfg"
const ACTIVE_SLOT_META := &"night_mission_active_slot"

static func list_slots() -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	if DirAccess.dir_exists_absolute(SAVE_DIRECTORY):
		for file_name in DirAccess.get_files_at(SAVE_DIRECTORY):
			if file_name.get_extension() == "cfg":
				_add_slot(slots, SAVE_DIRECTORY.path_join(file_name))
	_add_slot(slots, LEGACY_SAVE)
	slots.sort_custom(func(first: Dictionary, second: Dictionary) -> bool:
		return int(first["timestamp_ms"]) > int(second["timestamp_ms"])
	)
	var checkpoints: Array[Dictionary] = []
	var by_milestone: Dictionary = {}
	for slot in slots:
		var milestone: String = slot["milestone"]
		if not by_milestone.has(milestone):
			by_milestone[milestone] = slot
			checkpoints.append(slot)
		elif _is_minor_label(str(by_milestone[milestone]["label"])) and not _is_minor_label(str(slot["label"])):
			by_milestone[milestone]["label"] = slot["label"]
	for slot in checkpoints:
		if _is_minor_label(str(slot["label"])):
			slot["label"] = "Cabin chores" if str(slot["milestone"]).begins_with("chores:") else "Story checkpoint"
	return checkpoints

static func _add_slot(slots: Array[Dictionary], path: String) -> void:
	var config := ConfigFile.new()
	if config.load(path) != OK or not config.has_section_key("progress", "story_stage"):
		return
	var stage := int(config.get_value("progress", "story_stage"))
	if stage == 0 and not config.has_section_key("progress", "player_position"):
		return
	var modified_ms := FileAccess.get_modified_time(path) * 1000
	slots.append({
		"path": path,
		"timestamp_ms": int(config.get_value("slot", "timestamp_ms", modified_ms)),
		"local_time": str(config.get_value("slot", "local_time", "")),
		"milestone": _milestone(config),
		"label": str(config.get_value("slot", "label", "Cabin chores" if stage == 0 else "Night checkpoint"))
	})

static func _milestone(config: ConfigFile) -> String:
	var stage := int(config.get_value("progress", "story_stage", 0))
	if stage != 0:
		return "story:%d" % stage
	if bool(config.get_value("chores", "latrine_unlocked", false)):
		return "chores:latrine"
	if bool(config.get_value("chores", "shovel_quest_complete", false)) or int(config.get_value("chores", "snow_scoops", 0)) >= 3:
		return "chores:snow"
	if int(config.get_value("chores", "logs_in_fireplace", 0)) >= 3:
		return "chores:stove"
	return "chores:start"

static func _is_minor_label(label: String) -> bool:
	return label in ["Inventory updated", "Scarf equipped", "Scarf removed"] or label.begins_with("Filling stove") or label.begins_with("Clearing snow")

static func select_slot(tree: SceneTree, path: String) -> void:
	tree.set_meta(ACTIVE_SLOT_META, path)

static func active_slot(tree: SceneTree) -> String:
	if tree.has_meta(ACTIVE_SLOT_META):
		return str(tree.get_meta(ACTIVE_SLOT_META))
	var slots := list_slots()
	return "" if slots.is_empty() else str(slots[0]["path"])

static func save_slot(tree: SceneTree, config: ConfigFile, label: String) -> Error:
	var error := DirAccess.make_dir_recursive_absolute(SAVE_DIRECTORY)
	if error != OK:
		return error
	var stamp := int(Time.get_unix_time_from_system() * 1000.0)
	var current := active_slot(tree)
	var previous := ConfigFile.new()
	var has_previous := current.get_base_dir() == SAVE_DIRECTORY and previous.load(current) == OK
	if has_previous:
		stamp = maxi(stamp, int(previous.get_value("slot", "timestamp_ms", 0)) + 1)
	var replace_current := has_previous and _milestone(previous) == _milestone(config)
	var path := current if replace_current else SAVE_DIRECTORY.path_join("%d.cfg" % stamp)
	while not replace_current and FileAccess.file_exists(path):
		stamp += 1
		path = SAVE_DIRECTORY.path_join("%d.cfg" % stamp)
	config.set_value("slot", "timestamp_ms", stamp)
	config.set_value("slot", "local_time", Time.get_datetime_string_from_system(false, true))
	config.set_value("slot", "label", label)
	var temporary_path := path + ".tmp"
	error = config.save(temporary_path)
	if error == OK:
		error = DirAccess.rename_absolute(temporary_path, path)
	if error == OK:
		select_slot(tree, path)
	elif FileAccess.file_exists(temporary_path):
		DirAccess.remove_absolute(temporary_path)
	return error

static func display_time(slot: Dictionary) -> String:
	var date_time := str(slot["local_time"])
	if date_time.length() < 19:
		var unix_seconds := floori(float(slot["timestamp_ms"]) / 1000.0)
		var utc_offset := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
		date_time = Time.get_datetime_string_from_unix_time(unix_seconds + utc_offset, true)
	return "%s.%s.%s  %s" % [date_time.substr(8, 2), date_time.substr(5, 2), date_time.substr(0, 4), date_time.substr(11, 8)]
