extends RefCounted

const DEFAULT_PATH := "user://memory_stories.cfg"
const FRAGMENTS := {"letter": "未寄之笺", "lantern": "长街灯火", "peach": "旧枝新春"}

enum Award { NEW, OWNED, FAILED }

var path: String

func _init(save_path := DEFAULT_PATH) -> void:
	path = save_path

func owns(id: String) -> bool:
	return _read().get_value("fragments", id, false) == true

func all_collected() -> bool:
	var config := _read()
	for id in FRAGMENTS:
		if config.get_value("fragments", id, false) != true:
			return false
	return true

func award(id: String) -> Award:
	if not FRAGMENTS.has(id):
		return Award.FAILED
	var config := ConfigFile.new()
	var status := config.load(path)
	if status != OK and status != ERR_FILE_NOT_FOUND:
		return Award.FAILED
	if config.get_value("fragments", id, false) == true:
		return Award.OWNED
	config.set_value("fragments", id, true)
	if config.save(path) != OK:
		return Award.FAILED
	return Award.NEW

func _read() -> ConfigFile:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		config.clear()
	return config
