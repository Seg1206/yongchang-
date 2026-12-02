extends Node
class_name MinigameSfx

## 小游戏共用音效。
##
## 用法：游戏里 add_child 一个实例，然后 `sfx.play("clear")`。
## 内部维护几个 AudioStreamPlayer 轮转，允许短音重叠（比如连消时连响）。

const STREAMS := {
	"tick": preload("res://audio/minigames/sfx_tick.wav"),
	"rotate": preload("res://audio/minigames/sfx_rotate.wav"),
	"lock": preload("res://audio/minigames/sfx_lock.wav"),
	"clear": preload("res://audio/minigames/sfx_clear.wav"),
	"level": preload("res://audio/minigames/sfx_level.wav"),
	"match": preload("res://audio/minigames/sfx_match.wav"),
	"flip": preload("res://audio/minigames/sfx_flip.wav"),
	"error": preload("res://audio/minigames/sfx_error.wav"),
	"win": preload("res://audio/minigames/sfx_win.wav"),
	"lose": preload("res://audio/minigames/sfx_lose.wav"),
}

const VOICE_COUNT := 4

var enabled := true
var volume_db := -4.0

var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for _i in range(VOICE_COUNT):
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		_players.append(player)


func play(sound: String, extra_db: float = 0.0) -> void:
	if not enabled:
		return
	if not STREAMS.has(sound):
		push_warning("未知音效: %s" % sound)
		return
	if _players.is_empty():
		return
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = STREAMS[sound]
	player.volume_db = volume_db + extra_db
	player.play()


## 同一时刻可能有多个实例（切换游戏时），静音方便调试
func stop_all() -> void:
	for player in _players:
		player.stop()
