class_name Bgm
extends Node
## BGM。コードで合成した曲（SynthMusic）を流し、曲の時計と拍の格子をウェーブに渡して、スキルを曲の拍で撃たせる。
## 攻撃速度が上がると曲のテンポが上がる（次の小節の頭から）。ショップ（ツリー）の画面では、小さく、水の中のようにくぐもらせる。

signal song_changed

## 起動したときに Main が曲を流すか（テストと動作確認のツールでは流さない）
static var autoplay := true
## 曲のテンポの範囲。攻撃速度 100% で Stage.DEFAULT_BPM
const MIN_BPM := 60.0
const MAX_BPM := 180.0
## くぐもらせたときの音量（dB）と、削る高い音の境目（Hz）。切り替えにかける秒数
const MUFFLED_VOLUME_DB := -9.0
const MUFFLED_CUTOFF_HZ := 600.0
const OPEN_CUTOFF_HZ := 20000.0
const MUFFLE_SECONDS := 0.4

var synth_music := SynthMusic.new()
## 流している曲の時計と拍の格子。流す前は null
var clock: SongClock
var grid: BeatGrid
var _muffled := false
var _tween: Tween


func _init() -> void:
	# 一時停止で曲も止める（Main は一時停止中も動くので、明示する）
	process_mode = Node.PROCESS_MODE_PAUSABLE
	synth_music.song_changed.connect(_on_synth_changed)
	add_child(synth_music)


func has_music() -> bool:
	return clock != null


## 攻撃速度 speed（%）のときの曲のテンポ
static func tempo(speed: float) -> float:
	return clampf(Stage.DEFAULT_BPM * speed / 100.0, MIN_BPM, MAX_BPM)


## 曲を始めから流す
func play() -> void:
	synth_music.start(Stage.DEFAULT_BPM)
	if is_inside_tree():
		synth_music.play()
	_on_synth_changed()


## 曲のテンポを、次の小節の頭から bpm にする。流す前なら何もしない
func set_tempo(bpm: float) -> void:
	if synth_music.song != null:
		synth_music.set_bpm(bpm)


func _on_synth_changed() -> void:
	clock = synth_music.clock
	grid = synth_music.grid
	song_changed.emit()


## on なら曲を小さくくぐもらせ、off なら元に戻す。seconds 秒かけて移る
func muffle(on: bool, seconds := MUFFLE_SECONDS) -> void:
	_muffled = on
	var volume := MUFFLED_VOLUME_DB if on else 0.0
	var cutoff := MUFFLED_CUTOFF_HZ if on else OPEN_CUTOFF_HZ
	if _tween != null:
		_tween.kill()
	var filter := low_pass()
	if seconds <= 0.0 or not is_inside_tree():
		synth_music.player.volume_db = volume
		filter.cutoff_hz = cutoff
		return
	_tween = create_tween().set_parallel()
	_tween.tween_property(synth_music.player, "volume_db", volume, seconds)
	_tween.tween_property(filter, "cutoff_hz", cutoff, seconds)


func is_muffled() -> bool:
	return _muffled


## 音楽のバスの、高い音を削るフィルター（無ければ足す）
func low_pass() -> AudioEffectLowPassFilter:
	var bus := Settings.music_bus()
	for i in AudioServer.get_bus_effect_count(bus):
		var effect := AudioServer.get_bus_effect(bus, i)
		if effect is AudioEffectLowPassFilter:
			return effect
	var filter := AudioEffectLowPassFilter.new()
	filter.cutoff_hz = OPEN_CUTOFF_HZ
	AudioServer.add_bus_effect(bus, filter)
	return filter
