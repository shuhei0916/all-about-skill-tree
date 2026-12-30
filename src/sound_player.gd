class_name SoundPlayer
extends Node
## 効果音を鳴らす。素材の置き場（samples_dir）に素材があればそれを、なければ合成した音を鳴らす。
## 合成した音は名前ごとに一度だけ作って使い回す。
## 弾が一度にたくさん当たっても音が割れないよう、同じ音は MIN_INTERVAL 秒あけ、同時に鳴らすのは VOICES 個までにする。

## 同時に鳴らせる音の数
const VOICES := 12
## 同じ音を続けて鳴らすときの最短の間隔（秒）
const MIN_INTERVAL := 0.05
## 鳴らすたびに音程をこの割合の範囲で揺らす（同じ音の繰り返しを単調にしない）
const PITCH_VARIATION := 0.08
const VOLUME_DB := -6.0

## 素材の置き場（SoundSamples）。"" なら素材を使わず合成した音だけを鳴らす（テストで差し替える）
static var samples_dir := SoundSamples.DIR

## 合成した音。同じ音は何度作っても同じなので、プロセスの中で一度だけ作って共有する
static var _cache := {}
var _streams := _cache
var _voices: Array[AudioStreamPlayer] = []
## 再生器ごとの、鳴り終わる時刻
var _busy_until: Array[float] = []
## 音の名前 -> 最後に鳴らした時刻
var _last_played := {}
var _now := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.volume_db = VOLUME_DB
		Settings.sfx_bus()
		voice.bus = Settings.SFX_BUS
		add_child(voice)
		_voices.append(voice)
		_busy_until.append(0.0)


## 起動したときに、すべての音を合成し、素材を読んでおく。初めて鳴らすときに作ると、その場で数十ミリ秒止まるため。
func _ready() -> void:
	prepare()


func prepare() -> void:
	# 全部で0.3秒ほど（2026-12-22 に計測）。起動したときに一度だけ
	for name in Sfx.NAMES:
		if not _streams.has(name):
			_streams[name] = Sfx.make(name)
		SoundSamples.load_stream(name, samples_dir)


func _process(delta: float) -> void:
	advance(delta)


## 時計を進める（テストからも呼ぶ）。
func advance(delta: float) -> void:
	_now += delta


## name の効果音を鳴らす。鳴らせなかったら（知らない音・間隔が短い・再生器がふさがっている）false。
func play(name: String) -> bool:
	if not Sfx.has(name):
		return false
	if _last_played.has(name) and _now - _last_played[name] < MIN_INTERVAL - 0.0001:
		return false
	var index := _busy_until.find_custom(func(until: float): return until <= _now)
	if index < 0:
		return false
	var sample := SoundSamples.load_stream(name, samples_dir)
	var stream: AudioStream = sample if sample != null else _synthesized(name)
	var voice := _voices[index]
	voice.stream = stream
	voice.volume_db = VOLUME_DB + (SoundSamples.volume_db(name) if sample != null else 0.0)
	voice.pitch_scale = 1.0 if Sfx.is_tuned(name) else 1.0 + _rng.randf_range(-PITCH_VARIATION, PITCH_VARIATION)
	voice.play()
	_busy_until[index] = _now + stream.get_length() / voice.pitch_scale
	_last_played[name] = _now
	return true


func _synthesized(name: String) -> AudioStream:
	if not _streams.has(name):
		_streams[name] = Sfx.make(name)
	return _streams[name]


## いま鳴っている音（確認用）。
func playing_streams() -> Array[AudioStream]:
	var streams: Array[AudioStream] = []
	for i in VOICES:
		if _busy_until[i] > _now:
			streams.append(_voices[i].stream)
	return streams
