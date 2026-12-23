class_name SynthSong
extends RefCounted
## コードで合成する曲（試作: ドラムとベースの4小節を繰り返す）。16分音符を1つずつ書き出す。
## テンポ（next_bpm）は次の小節の頭から変わる。音程は変わらない。
## 音が16分音符より長く鳴る分（キックの余韻など）は、次に書き出す分に足す。

const MIX_RATE := Sfx.MIX_RATE
const STEPS_PER_BAR := 16
const LOOP_BARS := 4
## 全体の音量（重なっても割れないように）
const GAIN := 0.7
## 小節ごとのベースの音（Am - F - C - G）
const BASS_ROOTS: Array[float] = [55.0, 43.65, 65.41, 49.0]

var bpm: float
## 次の小節から使うテンポ
var next_bpm: float
## 今のテンポで書き出した16分音符の数（テンポが変わると0から数え直す）
var _steps := 0
## 書き出した小節の数（繰り返しの位置を決める）
var _step_total := 0
## まだ書き出していない、前の音の余韻
var _tail := PackedFloat32Array()


func _init(p_bpm: float) -> void:
	bpm = p_bpm
	next_bpm = p_bpm


## 次の16分音符1つ分の音を書き出す
func render_step() -> PackedFloat32Array:
	var step := _step_total % STEPS_PER_BAR
	if step == 0 and not is_equal_approx(next_bpm, bpm):
		bpm = next_bpm
		_steps = 0
	var length := _step_frame(_steps + 1) - _step_frame(_steps)
	var buffer := _tail
	if buffer.size() < length:
		buffer.resize(length)
	var bar := (_step_total / STEPS_PER_BAR) % LOOP_BARS
	for voice in _voices(bar, step):
		_add(buffer, voice, hash([bar, step, voice["wave"], voice["amp"]]))
	_steps += 1
	_step_total += 1
	_tail = buffer.slice(length)
	var out := buffer.slice(0, length)
	for i in out.size():
		out[i] = clampf(out[i] * GAIN, -1.0, 1.0)
	return out


## 今のテンポで n 番目の16分音符が始まるサンプルの位置（丸めの誤差がたまらないよう、毎回はじめから数える）
func _step_frame(n: int) -> int:
	return roundi(n * MIX_RATE * 60.0 / bpm / 4.0)


func _step_seconds() -> float:
	return 60.0 / bpm / 4.0


## bar 小節目の step 番目の16分音符で鳴らす音（Sfx の声の書き方）
func _voices(bar: int, step: int) -> Array:
	var voices := []
	if step % 4 == 0:
		# キック（4つ打ち）
		voices.append({"t": 0.0, "dur": 0.3, "f": [160.0, 45.0], "wave": "sine", "amp": 0.8, "decay": 0.12})
	if step == 4 or step == 12:
		# スネア
		voices.append({"t": 0.0, "dur": 0.2, "f": [0.0, 0.0], "wave": "noise", "amp": 0.35, "decay": 0.07, "lp": 4000.0})
		voices.append({"t": 0.0, "dur": 0.12, "f": [220.0, 160.0], "wave": "tri", "amp": 0.3, "decay": 0.05})
	if step % 2 == 0:
		# ハイハット（裏拍を強く）と、8分音符のベース（裏拍はオクターブ上）
		var offbeat := step % 4 == 2
		voices.append({"t": 0.0, "dur": 0.05, "f": [0.0, 0.0], "wave": "noise", "amp": 0.12 if offbeat else 0.05, "decay": 0.015})
		var root: float = BASS_ROOTS[bar] * (2.0 if offbeat else 1.0)
		voices.append({"t": 0.0, "dur": _step_seconds() * 1.8, "f": [root, root], "wave": "saw", "amp": 0.3, "attack": 0.005, "decay": 0.2, "lp": 500.0})
	return voices


static func _add(buffer: PackedFloat32Array, voice: Dictionary, seed: int) -> void:
	var needed := ceili(voice["dur"] * MIX_RATE)
	if buffer.size() < needed:
		buffer.resize(needed)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	Sfx._add_voice(buffer, voice, rng)
