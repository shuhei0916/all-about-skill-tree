class_name SynthMusic
extends Node
## 合成した曲（SynthSong）を流す係。書き出した音の量と鳴り終えた量から、曲の時計と拍の格子を出す。
## テンポを変えると、新しいテンポの小節の頭が鳴った瞬間に、新しい時計と格子に替えて song_changed を出す。

signal song_changed

## 再生の先読みの長さ（秒）。短いほどテンポの変更が早く効くが、音が途切れやすい
const BUFFER_SECONDS := 0.25

var player := AudioStreamPlayer.new()
var clock: SongClock
var grid: BeatGrid
var song: SynthSong
## 書き出したが、まだ再生に渡していない音
var _pending := PackedFloat32Array()
## 書き出した音・鳴り終えた音のサンプルの数（曲の始めから）
var _rendered := 0
var _played := 0
## これから鳴るテンポの変わり目 [{frame, bpm}]
var _changes: Array[Dictionary] = []
## 今の時計が数えはじめた小節（曲の始めから数える）
var _segment_bar := 0
## 再生しているか（テストでは鳴らさずに数だけ進める）
var _live := false
var _pushed := 0
var _capacity := 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	Settings.music_bus()
	player.bus = Settings.MUSIC_BUS
	add_child(player)


func has_music() -> bool:
	return clock != null


## bpm の曲を、どのパートも鳴らさない状態で始めから用意する（鳴らすのは play、パートは set_layers）
func start(bpm: float) -> void:
	song = SynthSong.new(bpm, [])
	_pending.clear()
	_rendered = 0
	_played = 0
	_changes.clear()
	_segment_bar = 0
	grid = BeatGrid.new(bpm)
	clock = SynthClock.new(self, 0)


## 用意した曲を鳴らし始める
func play() -> void:
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = SynthSong.MIX_RATE
	stream.buffer_length = BUFFER_SECONDS
	player.stream = stream
	player.play()
	_live = true
	_pushed = 0
	_capacity = (player.get_stream_playback() as AudioStreamGeneratorPlayback).get_frames_available()


## 次の小節の頭から、鳴らすパートを layers にする（少しずつ入り、消える）
func set_layers(layers: Array) -> void:
	song.next_layers = layers.duplicate()


## 次の小節の頭からテンポを変える
func set_bpm(bpm: float) -> void:
	song.next_bpm = bpm


## 次の frames サンプルの音（足りなければ書き出す）
func take_frames(frames: int) -> PackedFloat32Array:
	while _pending.size() < frames:
		var before := song.bpm
		var at := _rendered
		var at_bar := song._step_total / SynthSong.STEPS_PER_BAR
		var step := song.render_step()
		if not is_equal_approx(song.bpm, before):
			_changes.append({"frame": at, "bpm": song.bpm, "bar": at_bar})
		_pending.append_array(step)
		_rendered += step.size()
	var out := _pending.slice(0, frames)
	_pending = _pending.slice(frames)
	return out


## 曲の始めから frames サンプル鳴り終えた。テンポの変わり目を越えたら時計と格子を替える
func set_played(frames: int) -> void:
	_played = frames
	while not _changes.is_empty() and _played >= _changes[0]["frame"]:
		var change: Dictionary = _changes.pop_front()
		grid = BeatGrid.new(change["bpm"])
		clock = SynthClock.new(self, change["frame"])
		_segment_bar = change["bar"]
		song_changed.emit()


## 今の時計の時刻 time が、曲の始めから何小節目の頭に近いか
func bar_at(time: float) -> int:
	return _segment_bar + roundi(time * grid.bpm / 240.0)


func played_frames() -> int:
	return _played


func _process(_delta: float) -> void:
	if not _live:
		return
	var playback := player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return
	var available := playback.get_frames_available()
	if available > 0:
		var frames := PackedVector2Array()
		for s in take_frames(available):
			frames.append(Vector2(s, s))
		playback.push_buffer(frames)
		_pushed += available
	# 渡した量から、まだ再生の待ちに残っている量を引くと、鳴り終えた量になる
	set_played(maxi(_pushed - (_capacity - playback.get_frames_available()), 0))


## 合成した曲の時計。start_frame（テンポが変わった小節の頭）から鳴り終えた秒数
class SynthClock extends SongClock:
	var _music: SynthMusic
	var _start: int

	func _init(music: SynthMusic, start_frame: int) -> void:
		_music = music
		_start = start_frame

	func time() -> float:
		return (_music.played_frames() - _start) / float(SynthSong.MIX_RATE)

	func duration() -> float:
		return INF
