class_name Bgm
extends Node
## BGM。曲のフォルダ（music_dir）の、解析の JSON（曲.beats.json）がある曲を順に流す。
## 曲の再生位置の時計（MusicClock）と解析の拍の格子をウェーブに渡し、スキルを曲の拍で撃たせる。

signal song_changed

const DEFAULT_MUSIC_DIR := "res://music"

## 曲を探すフォルダ（テストで差し替える）
static var music_dir := DEFAULT_MUSIC_DIR
## 起動したときに Main が曲を流すか（テストと動作確認のツールでは流さない）
static var autoplay := true

var player := AudioStreamPlayer.new()
## 流している曲の時計と拍の格子。曲がなければ null
var clock: SongClock
var grid: BeatGrid
## 次に流す曲の番号
var _next := 0


func _init() -> void:
	# 一時停止で曲も止める（Main は一時停止中も動くので、明示する）
	process_mode = Node.PROCESS_MODE_PAUSABLE
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	Settings.music_bus()
	player.bus = Settings.MUSIC_BUS
	player.finished.connect(play_next)
	add_child(player)


func has_music() -> bool:
	return clock != null


## フォルダの次の曲を流す。曲がなければ何もしない
func play_next() -> void:
	var songs := SongLibrary.songs(music_dir)
	if songs.is_empty():
		return
	var path: String = songs[_next % songs.size()]["path"]
	_next += 1
	var stream := _load(path)
	if stream == null:
		return
	player.stream = stream
	grid = BeatGrid.from_json(SongFiles.read_text(SongFiles.beats_path(path)), Stage.DEFAULT_BPM)
	clock = MusicClock.new(player)
	clock.start()
	song_changed.emit()


## 取り込み済みならそのまま読み、取り込んでいない曲（user:// など）はファイルから読む
static func _load(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path)
	match path.get_extension().to_lower():
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"mp3":
			return AudioStreamMP3.load_from_file(path)
	return null
