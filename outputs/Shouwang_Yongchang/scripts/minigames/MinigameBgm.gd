extends AudioStreamPlayer
class_name MinigameBgm

## 小游戏背景乐：与 MinigameSfx 分工，这里只放长循环的曲子。
## 一条播放器全程复用，换曲走淡出淡入，避免切歌时"啪"的一声。
##
## 挂在 MinigameManager 下而不是小游戏自己身上：
## 小游戏退出时会被 queue_free，挂在自己身上就来不及淡出。

## 曲目表：路径 + 该曲的基准音量（两首电平不一样，单独给）
const TRACKS := {
	"fort": {"path": "res://audio/minigames/story_peach.ogg", "db": -11.0},
	"memory": {"path": "res://audio/minigames/story_lantern.ogg", "db": -12.0},
}

## 淡入 / 淡出 / 换曲时的过渡时长
const FADE_IN := 1.1
const FADE_OUT := 0.9

## 静音电平（不是 -80，留一点尾巴，渐变更顺）
const SILENT_DB := -46.0

## 弹结算面板时压低多少分贝
const DUCK_DB := 7.0

## 主场景书房音乐在开小游戏时压低多少分贝
const WORLD_DUCK_DB := 9.0

var _track := ""
var _base_db := -12.0
var _has_base := false
var _ducked := false
var _closing := false
var _fade: Tween

var _world_music: AudioStreamPlayer
var _world_base_db := 0.0


func _ready() -> void:
	bus = "Master"
	volume_db = SILENT_DB
	autoplay = false
	# 小游戏 BGM 不该被 AudioStreamPlayer 的默认 2D 衰减影响
	process_mode = Node.PROCESS_MODE_ALWAYS


## 在宿主节点下取（或建）唯一的播放器。宿主一般传小游戏自己，内部会往上挂到管理器。
static func attach(owner_node: Node) -> MinigameBgm:
	if owner_node == null or not owner_node.is_inside_tree() or owner_node.has_meta("chapter_music_managed"):
		return null
	var host: Node = owner_node.get_parent()
	if host == null:
		host = owner_node
	var existing := host.get_node_or_null("MinigameBgm") as MinigameBgm
	if existing != null:
		return existing
	var bgm := MinigameBgm.new()
	bgm.name = "MinigameBgm"
	host.add_child(bgm)
	return bgm


## 开始放某一首；重复调用同一首不会重头再来
func open(track: String) -> void:
	if not TRACKS.has(track):
		return
	var info: Dictionary = TRACKS[track]
	var path := String(info["path"])
	if not ResourceLoader.exists(path):
		# 缺曲目时宁可安静，也不要报错打断游戏
		return

	if _track == track and playing:
		_closing = false
		_set_duck(false)
		return

	_track = track
	_base_db = float(info["db"])
	_has_base = true
	_closing = false
	_ducked = false

	var stream_res := load(path)
	if stream_res is AudioStreamMP3:
		var mp3 := stream_res as AudioStreamMP3
		mp3.loop = true
		mp3.loop_offset = 0.0
	elif stream_res is AudioStreamOggVorbis:
		(stream_res as AudioStreamOggVorbis).loop = true
	elif stream_res is AudioStreamWAV:
		var wav := stream_res as AudioStreamWAV
		wav.loop_begin = 0
		wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD

	stream = stream_res
	volume_db = SILENT_DB
	play()
	_tween_to(_base_db, FADE_IN)
	_duck_world(true)


## 结算面板 / 暂停时压低，回来再抬起来
func duck(on: bool) -> void:
	_set_duck(on)


## 退出：淡出后停掉，并把主场景音乐还回去
func close() -> void:
	if _closing:
		return
	_closing = true
	_duck_world(false)
	if not playing:
		return
	_tween_to(SILENT_DB, FADE_OUT)
	if _fade != null:
		_fade.tween_callback(stop)


func is_closing() -> bool:
	return _closing


# ---------------------------------------------------------------- 内部

func _set_duck(on: bool) -> void:
	if _ducked == on:
		return
	_ducked = on
	if not _has_base or not playing:
		return
	var target := _base_db - (DUCK_DB if on else 0.0)
	_tween_to(target, 0.35)


func _tween_to(db: float, time: float) -> void:
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_fade = create_tween()
	_fade.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_fade.tween_property(self, "volume_db", db, time)


## 主场景的 study.wav 是 autoplay，小游戏一开就叠在一起，必须让一让
func _duck_world(on: bool) -> void:
	if on:
		if _world_music != null:
			return
		var tree := get_tree()
		if tree == null:
			return
		var node := tree.root.find_child("StudyMusic", true, false) as AudioStreamPlayer
		if node == null:
			return
		_world_music = node
		_world_base_db = node.volume_db
		_fade_volume(node, _world_base_db - WORLD_DUCK_DB)
	else:
		if _world_music == null or not is_instance_valid(_world_music):
			_world_music = null
			return
		_fade_volume(_world_music, _world_base_db)
		_world_music = null


func _fade_volume(target: AudioStreamPlayer, db: float) -> void:
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(target, "volume_db", db, 0.9)
