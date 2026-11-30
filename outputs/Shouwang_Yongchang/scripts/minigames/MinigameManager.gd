extends CanvasLayer
class_name MinigameManager

## 成员 A：公共小游戏管理器（A1）
##
## 职责（对应分工文档 4.2 节「管理器负责」七条）：
##   1. 接收交互请求 → open_game(game_id)
##   2. 按 game_id 加载对应小游戏场景
##   3. 暂停玩家输入
##   4. 显示小游戏（叠在 3D/2D 场景之上）
##   5. 接收 game_finished / game_exited 信号
##   6. 保存通关状态
##   7. 关闭小游戏并恢复玩家输入与相机
##
## 每款小游戏的约定（B 的两款已符合）：
##   signal game_finished(game_id: String, success: bool)
##   signal game_exited(game_id: String)
##   可选：get_game_id() / start_game() / pause_game() / resume_game()
##
## 用法：
##   var mgr := MinigameManager.new()
##   add_child(mgr)
##   mgr.add_pause_target(player)
##   mgr.set_camera(camera)
##   mgr.register_game("tetris_fort", preload(".../TetrisFort.tscn"))
##   mgr.open_game("tetris_fort")

## 小游戏上报通关结果（success = false 表示失败，仍算一次结束）
signal game_finished(game_id: String, success: bool)

## 小游戏主动请求退出（玩家点「退出」而非分出胜负）
signal game_exited(game_id: String)

## 以下两个是管理器自身的状态广播，方便 HUD / 调试面板刷新
signal game_opened(game_id: String)
signal game_closed(game_id: String, success: bool)

## 连按交互键的防抖冷却（秒）。小于这个间隔的重复 open 请求会被直接忽略。
const OPEN_COOLDOWN := 0.35

## 通关后停留多久再自动关闭，留出结算界面时间
const FINISH_CLOSE_DELAY := 0.9

## game_id -> PackedScene
var _registry: Dictionary = {}

## game_id -> bool（是否已通关）
var _cleared: Dictionary = {}

var _current_id := ""
var _current_game: Control = null
var _cooldown := 0.0
var _closing := false

## 小游戏打开期间需要暂停输入的节点（玩家控制器等）
var _pause_targets: Array[Node] = []

## 相机状态快照，关闭小游戏后恢复
var _camera: Camera3D = null
var _camera_state: Dictionary = {}


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)


func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown = maxf(_cooldown - delta, 0.0)


# ---------------------------------------------------------------- 注册

## 注册一款小游戏。game_id 必须与场景内上报的 id 一致。
func register_game(game_id: String, scene: PackedScene) -> void:
	if game_id.is_empty() or scene == null:
		push_warning("[MinigameManager] 注册失败：game_id 或场景为空")
		return
	_registry[game_id] = scene


## 批量注册，参数形如 {"tetris_fort": preload(...), ...}
func register_games(table: Dictionary) -> void:
	for game_id in table.keys():
		register_game(str(game_id), table[game_id])


func has_game(game_id: String) -> bool:
	return _registry.has(game_id)


func get_registered_ids() -> Array:
	var ids := _registry.keys()
	ids.sort()
	return ids


# ---------------------------------------------------------------- 玩家 / 相机挂接

## 挂接需要暂停的玩家节点。管理器会在小游戏打开时暂停它、关闭时恢复。
## 支持三种控制器写法，按优先级自动识别：
##   set_input_enabled(bool) → 自定义接口
##   active 属性            → 项目里的 actor.gd 用的就是这个
##   兜底                   → 直接关掉 process_input / physics_process
func add_pause_target(node: Node) -> void:
	if node == null or _pause_targets.has(node):
		return
	_pause_targets.append(node)


func remove_pause_target(node: Node) -> void:
	_pause_targets.erase(node)


## 挂接相机。小游戏打开前记录位置/旋转/FOV，关闭后还原。
func set_camera(camera: Camera3D) -> void:
	_camera = camera


# ---------------------------------------------------------------- 对外状态

func is_open() -> bool:
	return _current_game != null and is_instance_valid(_current_game)


func current_game_id() -> String:
	return _current_id


func current_game() -> Control:
	return _current_game


func is_cleared(game_id: String) -> bool:
	return bool(_cleared.get(game_id, false))


func mark_cleared(game_id: String) -> void:
	_cleared[game_id] = true


func clear_progress() -> void:
	_cleared.clear()


func get_progress() -> Dictionary:
	return _cleared.duplicate()


# ---------------------------------------------------------------- 打开 / 关闭

## 打开一款小游戏。返回是否真的打开了。
## 已经在小游戏里、处于冷却期、或 id 未注册时返回 false，不会重复叠场景。
func open_game(game_id: String) -> bool:
	if is_open() or _closing:
		return false
	if _cooldown > 0.0:
		return false
	if not _registry.has(game_id):
		push_warning("[MinigameManager] 未注册的小游戏：%s" % game_id)
		return false

	var scene: PackedScene = _registry[game_id]
	var instance: Node = scene.instantiate()
	if instance == null:
		push_error("[MinigameManager] 实例化失败：%s" % game_id)
		return false

	if not (instance is Control):
		push_error("[MinigameManager] %s 的根节点必须是 Control" % game_id)
		instance.queue_free()
		return false

	var game := instance as Control
	_current_id = game_id
	_current_game = game
	_closing = false
	_cooldown = OPEN_COOLDOWN

	_save_camera_state()
	_set_player_paused(true)

	add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	if game.has_signal("game_finished"):
		game.connect("game_finished", _on_game_finished)
	else:
		push_warning("[MinigameManager] %s 缺少信号 game_finished" % game_id)

	if game.has_signal("game_exited"):
		game.connect("game_exited", _on_game_exited)
	else:
		push_warning("[MinigameManager] %s 缺少信号 game_exited" % game_id)

	game_opened.emit(game_id)
	return true


## 外部（比如 ESC 键 / 暂停菜单）强制关闭当前小游戏。
func close_game(success: bool = false) -> void:
	if not is_open() or _closing:
		return
	_close_internal(_current_id, success)


func _on_game_finished(game_id: String, success: bool) -> void:
	if _closing:
		return

	var resolved_id := game_id if not game_id.is_empty() else _current_id
	var closing_instance := _current_game

	if success:
		_cleared[resolved_id] = true

	game_finished.emit(resolved_id, success)

	if closing_instance == null or not is_instance_valid(closing_instance):
		return

	# 留一点时间给结算界面，再自动收起
	if FINISH_CLOSE_DELAY > 0.0:
		await get_tree().create_timer(FINISH_CLOSE_DELAY).timeout

	# 等待期间可能已经被外部关掉了，确认还是同一个实例再收
	if _current_game == closing_instance:
		_close_internal(resolved_id, success)


func _on_game_exited(game_id: String) -> void:
	if _closing:
		return

	var resolved_id := game_id if not game_id.is_empty() else _current_id
	game_exited.emit(resolved_id)
	_close_internal(resolved_id, false)


func _close_internal(game_id: String, success: bool) -> void:
	if _closing:
		return
	_closing = true

	var instance := _current_game
	_current_game = null
	_current_id = ""
	_cooldown = OPEN_COOLDOWN

	if instance != null and is_instance_valid(instance):
		if instance.get_parent() == self:
			remove_child(instance)
		instance.queue_free()

	_restore_camera_state()
	_set_player_paused(false)

	_closing = false
	game_closed.emit(game_id, success)


# ---------------------------------------------------------------- 内部工具

func _set_player_paused(paused: bool) -> void:
	for node in _pause_targets:
		if node == null or not is_instance_valid(node):
			continue

		if node.has_method("set_input_enabled"):
			node.call("set_input_enabled", not paused)
		elif _has_property(node, "active"):
			node.set("active", not paused)
		else:
			node.set_process_input(not paused)
			node.set_physics_process(not paused)


func _has_property(obj: Object, property_name: String) -> bool:
	for info in obj.get_property_list():
		if str(info.get("name", "")) == property_name:
			return true
	return false


func _save_camera_state() -> void:
	if _camera == null or not is_instance_valid(_camera):
		return
	_camera_state = {
		"position": _camera.global_position,
		"rotation": _camera.global_rotation,
		"fov": _camera.fov,
	}


func _restore_camera_state() -> void:
	if _camera_state.is_empty():
		return
	if _camera != null and is_instance_valid(_camera):
		_camera.global_position = _camera_state["position"]
		_camera.global_rotation = _camera_state["rotation"]
		_camera.fov = _camera_state["fov"]
	_camera_state.clear()
