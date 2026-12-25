class_name SynthSong
extends RefCounted
## コードで合成する曲。パート（キック・ベース・ハイハット・スネア・和音・アルペジオ・リード）を重ねて、16分音符を1つずつ書き出す。
## 4小節のコード進行（Am - F - C - G）を繰り返す。リードの決めのフレーズ（オリジナル・4小節）は、lead_start_bar 小節目から2回くり返して8小節だけ入る（ウェーブの山場）。
## 鳴らすパート（next_layers）とテンポ（next_bpm）は次の小節の頭から変わる。パートは RAMP_BARS 小節かけて少しずつ入り、消える。
## 無音から鳴り始めるときは、ビート → ベース → 和音の順に時間をずらして入る（ENTRY_BARS）。
## 今どきの EDM に寄せた音色: 和音とリードは音程を少しずつずらした鋸波を重ねる（スーパーソウ）。キックのたびに一瞬小さくする（サイドチェインのうねり）。
## 同じ音は一度だけ合成して使い回す（毎回合成すると重い）。

const MIX_RATE := Sfx.MIX_RATE
const STEPS_PER_BAR := 16
## すべてのパート。鳴らす順に重ねる
const LAYERS: Array[String] = ["kick", "bass", "hat", "snare", "chords", "arp", "lead"]
## ビートを刻むパート
const BEAT_LAYERS: Array[String] = ["kick", "hat", "snare"]
const BASE_LAYERS: Array[String] = ["kick", "bass"]
## パートが入りきる・消えきるまでの小節の数
const RAMP_BARS := 2
## 無音から鳴り始めたとき、パートが入り始めるまでに待つ小節の数（書いていないパートは待たない）。
## 楽器はウェーブごとに1つずつ増える（Bgm.BUILD_ORDER）ので、効くのは続きから始めて一度に何種類も鳴らすとき
const ENTRY_BARS := {"hat": 2, "snare": 2, "bass": 4, "chords": 8, "arp": 8}
## 全体の音量。重ねた音はなめらかに頭打ちにする（割れない）
const GAIN := 0.75
## キックのたびに小さくする深さ（パートごと）と、元の大きさに戻るまでの拍の割合
const PUMP := {"chords": 0.75, "arp": 0.45, "lead": 0.4}
const PUMP_RELEASE := 0.55
## 小節ごとのベースの音と和音（Am - F - C - G）
const BASS_ROOTS: Array[float] = [55.0, 43.65, 65.41, 49.0]
const CHORDS := [[220.0, 261.63, 329.63], [174.61, 220.0, 261.63], [261.63, 329.63, 392.0], [196.0, 246.94, 293.66]]
## リードの決めのフレーズ（オリジナル）。小節ごとに {16分音符の位置: [周波数, 長い音か]}
const A4 := 440.0
const B4 := 493.88
const C5 := 523.25
const D5 := 587.33
const E5 := 659.26
const F5 := 698.46
const G5 := 783.99
## リードが鳴る小節の数（フレーズを2回くり返す）
const LEAD_REPEAT := 2
const LEAD_BARS := 8
const LEAD_RIFF := [
	{0: [E5, false], 3: [E5, false], 6: [D5, false], 8: [C5, false], 10: [D5, false], 11: [E5, false], 14: [A4, false]},
	{0: [C5, false], 3: [C5, false], 6: [D5, false], 8: [E5, false], 10: [F5, false], 11: [E5, false], 14: [C5, false]},
	{0: [E5, false], 3: [E5, false], 6: [G5, false], 8: [E5, false], 10: [D5, false], 11: [C5, false], 14: [D5, false]},
	{0: [D5, false], 3: [B4, false], 6: [D5, false], 8: [E5, true]},
]

## 合成した音（声の書き方 -> サンプル）。プロセスの中で共有する
static var _notes := {}
## 曲で使うすべての声（前もって合成する順）と、次に合成するものの番号
static var _all_voices: Array = []
static var _warm_index := 0

var bpm: float
## 次の小節から使うテンポとパート
var next_bpm: float
var next_layers: Array
## 次の小節から静かにするか（ショップの画面）。ビートを刻まず、ベースと和音は小節の頭の長い音だけにする
var next_calm := false
var _calm := false
## リードの決めのフレーズを始める小節（曲の始めから数える）。-1 なら鳴らさない
var lead_start_bar := -1
## パートを鳴らし始めた小節（ENTRY_BARS を数える元）と、鳴らしている最中か
var _entry_from := 0
var _sounding := false
## 今のテンポで書き出した16分音符の数（テンポが変わると0から数え直す）
var _steps := 0
## 曲の始めから書き出した16分音符の数（何小節目かを決める）
var _step_total := 0
## パートごとの今の音量（0〜1）と目指す音量、まだ書き出していない音の余韻
var _gains := {}
var _targets := {}
var _tails := {}


func _init(p_bpm: float, layers: Array = BASE_LAYERS) -> void:
	bpm = p_bpm
	next_bpm = p_bpm
	next_layers = layers.duplicate()
	# はじめから渡されたパートは、待たせずに鳴らす
	_sounding = not layers.is_empty()
	_entry_from = -ENTRY_BARS.values().max()
	for layer in LAYERS:
		var on := 1.0 if layers.has(layer) else 0.0
		_gains[layer] = on
		_targets[layer] = on
		_tails[layer] = PackedFloat32Array()


## 次の16分音符1つ分の音を書き出す
func render_step() -> PackedFloat32Array:
	var step := _step_total % STEPS_PER_BAR
	var bar := _step_total / STEPS_PER_BAR
	if step == 0:
		_calm = next_calm
		if not is_equal_approx(next_bpm, bpm):
			bpm = next_bpm
			_steps = 0
		if not _sounding and not next_layers.is_empty():
			_entry_from = bar
		_sounding = not next_layers.is_empty()
		for layer in LAYERS:
			var entered: bool = bar >= _entry_from + ENTRY_BARS.get(layer, 0)
			_targets[layer] = 1.0 if next_layers.has(layer) and entered else 0.0
	var length := _step_frame(_steps + 1) - _step_frame(_steps)
	var lead_bar := (bar - lead_start_bar) % LEAD_RIFF.size() if lead_start_bar >= 0 and bar >= lead_start_bar and bar < lead_start_bar + LEAD_BARS else -1
	var beat_frames := MIX_RATE * 60.0 / bpm
	var beat_start := (step % 4) * beat_frames / 4.0
	var out := PackedFloat32Array()
	out.resize(length)
	for layer in LAYERS:
		var g0: float = _gains[layer]
		var g1 := move_toward(g0, _targets[layer], 1.0 / (STEPS_PER_BAR * RAMP_BARS))
		_gains[layer] = g1
		if g0 == 0.0 and g1 == 0.0:
			_tails[layer] = PackedFloat32Array()
			continue
		var buffer: PackedFloat32Array = _tails[layer]
		if buffer.size() < length:
			buffer.resize(length)
		for voice in _voices(layer, bar % 4, step, lead_bar, _calm):
			var note := _note(voice)
			if buffer.size() < note.size():
				buffer.resize(note.size())
			for i in note.size():
				buffer[i] += note[i]
		var pump: float = 0.0 if _calm else PUMP.get(layer, 0.0)
		for i in length:
			# 入る・消えるときは、耳に自然に聞こえるよう音量の2乗で変える
			var g := lerpf(g0, g1, float(i) / length)
			g *= g
			if pump > 0.0:
				var x := clampf((beat_start + i) / beat_frames / PUMP_RELEASE, 0.0, 1.0)
				g *= 1.0 - pump * (1.0 - x * x * (3.0 - 2.0 * x))
			out[i] += buffer[i] * g
		_tails[layer] = buffer.slice(length)
	for i in length:
		out[i] = tanh(out[i] * GAIN)
	_steps += 1
	_step_total += 1
	return out


## 今のテンポで n 番目の16分音符が始まるサンプルの位置（丸めの誤差がたまらないよう、毎回はじめから数える）
func _step_frame(n: int) -> int:
	return roundi(n * MIX_RATE * 60.0 / bpm / 4.0)


## layer のパートが、コード進行の bar 小節目（0〜3）の step 番目の16分音符で鳴らす音（Sfx の声の書き方。長さはテンポによらない）。
## lead_bar はリードのフレーズの何小節目か（-1 なら鳴らさない）。calm なら静かなときの音
static func _voices(layer: String, bar: int, step: int, lead_bar := -1, calm := false) -> Array:
	var chord: Array = CHORDS[bar % 4]
	if calm:
		if BEAT_LAYERS.has(layer):
			return []
		if layer == "bass" or layer == "chords":
			return _calm_voices(layer, bar) if step == 0 else []
	match layer:
		"kick":
			if step % 4 == 0:
				return [{"dur": 0.3, "f": [160.0, 45.0], "wave": "sine", "amp": 0.85, "decay": 0.12}]
		"bass":
			# 8分音符。裏拍はオクターブ上
			if step % 2 == 0:
				var root: float = BASS_ROOTS[bar % 4] * (2.0 if step % 4 == 2 else 1.0)
				return [{"dur": 0.22, "f": [root, root], "wave": "saw", "amp": 0.3, "attack": 0.005, "decay": 0.2, "lp": 500.0}]
		"hat":
			# 16分音符。裏拍を強く
			return [{"dur": 0.05, "f": [0.0, 0.0], "wave": "noise", "amp": 0.11 if step % 4 == 2 else 0.035, "decay": 0.015}]
		"snare":
			if step == 4 or step == 12:
				return [
					{"dur": 0.2, "f": [0.0, 0.0], "wave": "noise", "amp": 0.35, "decay": 0.07, "lp": 4000.0},
					{"dur": 0.12, "f": [220.0, 160.0], "wave": "tri", "amp": 0.3, "decay": 0.05},
				]
		"chords":
			# 拍ごとに和音を鳴らし直す（キックのたびのうねりと合わせて、EDM のパッドの揺れになる）
			if step % 4 == 0:
				var voices := []
				for f in chord:
					voices.append_array(_supersaw(f, 0.6, 0.045, 3, 12.0, 2000.0, 0.03, 2.0))
				return voices
		"arp":
			# 和音の音を1オクターブ上で、16分音符で上下する
			var f: float = chord[[0, 1, 2, 1][step % 4]] * 2.0
			return [{"dur": 0.15, "f": [f, f], "wave": "square", "amp": 0.06, "decay": 0.06, "lp": 2400.0}]
		"lead":
			if lead_bar >= 0:
				var riff: Dictionary = LEAD_RIFF[lead_bar]
				if riff.has(step):
					var f: float = riff[step][0]
					var long: bool = riff[step][1]
					var voices := _supersaw(f, 0.9 if long else 0.32, 0.05, 5, 18.0, 3500.0, 0.004, 0.45 if long else 0.14)
					voices.append({"dur": 0.9 if long else 0.32, "f": [f / 2.0, f / 2.0], "wave": "sine", "amp": 0.12, "decay": 0.45 if long else 0.14})
					return voices
	return []


## 静かなときの、bar 小節目のベースと和音。小節の頭で鳴らして、ゆっくり消えるまで伸ばす（テンポが速くても次の和音と濁らない長さ）
static func _calm_voices(layer: String, bar: int) -> Array:
	var notes: Array = [BASS_ROOTS[bar % 4] * 2.0] if layer == "bass" else CHORDS[bar % 4]
	var amp := 0.18 if layer == "bass" else 0.08
	return notes.map(func(f: float): return {"dur": 2.4, "f": [f, f], "wave": "tri", "amp": amp, "attack": 0.08, "decay": 0.9})


## 曲で使う音を、budget_usec マイクロ秒を使い切るまで前もって合成する。すべて合成し終えていれば true。
## 初めて鳴らす瞬間にまとめて合成すると止まるので、曲が鳴る前から毎フレーム少しずつ進める
static func warm(budget_usec: int) -> bool:
	if _all_voices.is_empty():
		var keys := {}
		for layer in LAYERS:
			for bar in 4:
				for step in STEPS_PER_BAR:
					for lead_bar in range(-1, LEAD_RIFF.size()):
						for voice in _voices(layer, bar, step, lead_bar):
							keys[str(voice)] = voice
		for layer in ["bass", "chords"]:
			for bar in 4:
				for voice in _calm_voices(layer, bar):
					keys[str(voice)] = voice
		_all_voices = keys.values()
	if _notes.is_empty():
		_warm_index = 0
	var started := Time.get_ticks_usec()
	while _warm_index < _all_voices.size():
		if Time.get_ticks_usec() - started >= budget_usec:
			return false
		_note(_all_voices[_warm_index])
		_warm_index += 1
	return true


## 音程を少しずつずらした鋸波を count 本重ねた音（スーパーソウ）。spread はいちばん外のずれ（セント）
static func _supersaw(f: float, dur: float, amp: float, count: int, spread: float, lp: float, attack: float, decay: float) -> Array:
	var voices := []
	for i in count:
		var cents := lerpf(-spread, spread, float(i) / (count - 1)) if count > 1 else 0.0
		var detuned := f * pow(2.0, cents / 1200.0)
		voices.append({"dur": dur, "f": [detuned, detuned], "wave": "saw", "amp": amp, "attack": attack, "decay": decay, "lp": lp})
	return voices


## voice の音のサンプル（初めてなら合成して取っておく）
static func _note(voice: Dictionary) -> PackedFloat32Array:
	var key := str(voice)
	if _notes.has(key):
		return _notes[key]
	var voice_at_zero := voice.duplicate()
	voice_at_zero["t"] = 0.0
	var buffer := PackedFloat32Array()
	buffer.resize(ceili(voice["dur"] * MIX_RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	Sfx._add_voice(buffer, voice_at_zero, rng)
	_notes[key] = buffer
	return buffer
