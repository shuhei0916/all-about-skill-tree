class_name Bgm
extends Node
## BGM。既定では、コードで合成した曲（SynthMusic）を流し、攻撃速度でテンポを上げる（B の案）。
## synth を切ると、曲のフォルダ（music_dir）の、解析の JSON（曲.beats.json）がある曲を順に流す（A の案）。
## どちらも、曲の時計と拍の格子をウェーブに渡し、スキルを曲の拍で撃たせる。

signal song_changed

const DEFAULT_MUSIC_DIR := "res://music"

## 曲を探すフォルダ（テストで差し替える）
static var music_dir := DEFAULT_MUSIC_DIR
## 起動したときに Main が曲を流すか（テストと動作確認のツールでは流さない）
static var autoplay := true
## 合成した曲を流すか（false ならフォルダの曲）
static var synth := true
## 合成した曲のテンポの範囲。攻撃速度 100% で Stage.DEFAULT_BPM
const MIN_BPM := 60.0
const MAX_BPM := 180.0

var player := AudioStreamPlayer.new()
var synth_music := SynthMusic.new()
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
	synth_music.song_changed.connect(_on_synth_changed)
	add_child(synth_music)


func has_music() -> bool:
	return clock != null


## 攻撃速度 speed（%）のときの、合成した曲のテンポ
static func tempo(speed: float) -> float:
	return clampf(Stage.DEFAULT_BPM * speed / 100.0, MIN_BPM, MAX_BPM)


## 合成した曲のテンポを、次の小節の頭から bpm にする
func set_tempo(bpm: float) -> void:
	if synth and synth_music.song != null:
		synth_music.set_bpm(bpm)


func _on_synth_changed() -> void:
	clock = synth_music.clock
	grid = synth_music.grid
	song_changed.emit()


## 次の曲を流す（合成した曲なら始めから）。曲がなければ何もしない
func play_next() -> void:
	if synth:
		synth_music.start(Stage.DEFAULT_BPM)
		if is_inside_tree():
			synth_music.play()
		_on_synth_changed()
		return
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
