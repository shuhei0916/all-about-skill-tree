class_name Bgm
extends Node
## BGM。コードで合成した曲（SynthMusic）を流し、曲の時計と拍の格子をウェーブに渡して、スキルを曲の拍で撃たせる。
## スキル列にツリーのスキルが1つ入ると曲がビートから順に鳴り始め（SynthSong.ENTRY_BARS）、スキルごとに系統の楽器が加わって豪華になる。
## 攻撃速度が上がると曲のテンポが上がる（次の小節の頭から）。ショップ（ツリー）の画面では、小さく、水の中のようにくぐもらせ、ビートを刻まない。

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
## スキルの系統ごとに加わる楽器。武器の初期スキルはハイハット
const ARCHETYPE_LAYERS := {"warrior": "snare", "ranger": "chords", "assassin": "arp"}
const WEAPON_LAYER := "hat"

var synth_music := SynthMusic.new()
## 流している曲の時計と拍の格子。流す前は null
var clock: SongClock
var grid: BeatGrid
var _muffled := false
## 鳴らすパート（流す前に頼まれた分も、流したら使う）
var _layers: Array = []
var _tween: Tween


func _init() -> void:
	# 一時停止で曲も止める（Main は一時停止中も動くので、明示する）
	process_mode = Node.PROCESS_MODE_PAUSABLE
	synth_music.song_changed.connect(_on_synth_changed)
	add_child(synth_music)


func has_music() -> bool:
	return clock != null


## 曲の音を毎フレーム少しずつ前もって合成する（1フレームに使うのは WARM_BUDGET_USEC まで）
const WARM_BUDGET_USEC := 2000


func _process(_delta: float) -> void:
	SynthSong.warm(WARM_BUDGET_USEC)


## 攻撃速度 speed（%）のときの曲のテンポ
static func tempo(speed: float) -> float:
	return clampf(Stage.DEFAULT_BPM * speed / 100.0, MIN_BPM, MAX_BPM)


## スキル列 skills（空の枠は ""）で鳴らすパート。ツリーのスキルが1つ入るまでは鳴らさない（ランの始めの射撃とポーションだけなら無音）。
## 入ったら、キックとベースに、スキルごとの楽器を足す。武器の枠のほかがすべてツリーのスキルで埋まったら、ウェーブの山場で鳴るリードも足す
static func layers_for(skills: Array) -> Array:
	var tree_skills := skills.filter(func(s: String): return Skills.DEFS.has(s))
	if tree_skills.is_empty():
		return []
	var wanted := ["kick", "bass"]
	if tree_skills.size() >= Skills.SLOT_COUNT - 1:
		wanted.append("lead")
	for skill: String in skills:
		if Skills.WEAPON_SKILLS.has(skill):
			wanted.append(WEAPON_LAYER)
		else:
			wanted.append(ARCHETYPE_LAYERS.get(Skills.DEFS.get(skill, {}).get("archetype", ""), ""))
	return SynthSong.LAYERS.filter(func(layer: String): return wanted.has(layer))


## スキル列 skills でウェーブを始める。次の小節の頭から、鳴らすパートを合わせる
func set_skills(skills: Array) -> void:
	_layers = layers_for(skills)
	if synth_music.song != null:
		synth_music.set_layers(_layers)


## 今の時計の時刻 time の小節から、リードの決めのフレーズを鳴らす（リードのパートが入っていれば）
func set_climax(time: float) -> void:
	if synth_music.song != null:
		synth_music.song.lead_start_bar = synth_music.bar_at(time)


## 曲を始めから流す（パートは少しずつ入る）
func play() -> void:
	_ensure_reverb()
	synth_music.start(Stage.DEFAULT_BPM)
	synth_music.set_layers(_layers)
	synth_music.song.next_calm = _muffled
	if is_inside_tree():
		synth_music.play()
	_on_synth_changed()


## 音楽のバスに軽い残響を掛ける（無ければ足す）。低い音には掛けず、濁らないようにする
func _ensure_reverb() -> void:
	var bus := Settings.music_bus()
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) is AudioEffectReverb:
			return
	var reverb := AudioEffectReverb.new()
	reverb.room_size = 0.5
	reverb.damping = 0.5
	reverb.hipass = 0.3
	reverb.dry = 1.0
	reverb.wet = 0.15
	AudioServer.add_bus_effect(bus, reverb)


## 曲のテンポを、次の小節の頭から bpm にする。流す前なら何もしない
func set_tempo(bpm: float) -> void:
	if synth_music.song != null:
		synth_music.set_bpm(bpm)


func _on_synth_changed() -> void:
	clock = synth_music.clock
	grid = synth_music.grid
	song_changed.emit()


## on なら曲を小さくくぐもらせてビートも止め（次の小節の頭から。SynthSong.next_calm）、off なら元に戻す。seconds 秒かけて移る
func muffle(on: bool, seconds := MUFFLE_SECONDS) -> void:
	_muffled = on
	if synth_music.song != null:
		synth_music.song.next_calm = on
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
