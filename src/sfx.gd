class_name Sfx
extends RefCounted
## 効果音を音声ファイルなしでその場で合成する。レトロゲーム風の短い音。
## 1つの音は「声」（波形・周波数の変化・音量・減衰）を時間をずらして重ねたもの。

const MIX_RATE := 22050
## 音の終わりで0に戻すまでの秒数（プツッという音を防ぐ）
const FADE_OUT := 0.005

## 音の名前 -> 声の並び。
## t: 鳴り始め（秒） / dur: 長さ / f: [始めの周波数, 終わりの周波数]（Hz）/ wave: sine, square, tri, saw, noise
## amp: 音量（0〜1） / decay: 減衰の時定数（秒。省くと減衰しない） / attack: 立ち上がり（秒）
## lp: ローパスの周波数（Hz。省くと掛けない）。雑音に掛けると「ドスッ」「グシャッ」のようなこもった音になる
const SOUNDS := {
	# ウェーブ
	"shoot": [
		{"t": 0.0, "dur": 0.07, "f": [1500.0, 650.0], "wave": "square", "amp": 0.1, "decay": 0.03},
	],
	# ストライク: 振る風切り音
	"strike": [
		{"t": 0.0, "dur": 0.09, "f": [0.0, 0.0], "wave": "noise", "amp": 0.35, "attack": 0.03, "decay": 0.03, "lp": 2500.0},
		{"t": 0.0, "dur": 0.08, "f": [300.0, 140.0], "wave": "tri", "amp": 0.2, "decay": 0.03},
	],
	"hit": [
		{"t": 0.0, "dur": 0.1, "f": [150.0, 55.0], "wave": "sine", "amp": 0.55, "decay": 0.04},
		{"t": 0.0, "dur": 0.07, "f": [0.0, 0.0], "wave": "noise", "amp": 0.7, "decay": 0.025, "lp": 900.0},
	],
	"crit": [
		{"t": 0.0, "dur": 0.14, "f": [180.0, 50.0], "wave": "sine", "amp": 0.65, "decay": 0.05},
		{"t": 0.0, "dur": 0.1, "f": [0.0, 0.0], "wave": "noise", "amp": 0.7, "decay": 0.035, "lp": 1400.0},
		{"t": 0.0, "dur": 0.06, "f": [0.0, 0.0], "wave": "noise", "amp": 0.25, "decay": 0.02, "lp": 5000.0},
	],
	"kill": [
		{"t": 0.0, "dur": 0.2, "f": [110.0, 40.0], "wave": "sine", "amp": 0.6, "decay": 0.07},
		{"t": 0.0, "dur": 0.18, "f": [0.0, 0.0], "wave": "noise", "amp": 0.9, "decay": 0.06, "lp": 600.0},
		{"t": 0.0, "dur": 0.05, "f": [0.0, 0.0], "wave": "noise", "amp": 0.3, "decay": 0.015, "lp": 3000.0},
	],
	"hurt": [
		{"t": 0.0, "dur": 0.22, "f": [200.0, 70.0], "wave": "saw", "amp": 0.5, "decay": 0.1, "lp": 800.0},
		{"t": 0.0, "dur": 0.15, "f": [0.0, 0.0], "wave": "noise", "amp": 0.6, "decay": 0.05, "lp": 1200.0},
		{"t": 0.0, "dur": 0.12, "f": [90.0, 45.0], "wave": "sine", "amp": 0.5, "decay": 0.06},
	],
	# 突進する敵の溜め（溜めの長さに合わせて音程が上がる）と、敵が弾を撃つ音
	"charge": [
		{"t": 0.0, "dur": 0.55, "f": [80.0, 240.0], "wave": "saw", "amp": 0.085, "attack": 0.15, "lp": 1200.0},
		{"t": 0.0, "dur": 0.55, "f": [0.0, 0.0], "wave": "noise", "amp": 0.02, "attack": 0.3},
	],
	"enemy_shoot": [
		{"t": 0.0, "dur": 0.1, "f": [520.0, 260.0], "wave": "sine", "amp": 0.35, "decay": 0.05},
		{"t": 0.0, "dur": 0.05, "f": [0.0, 0.0], "wave": "noise", "amp": 0.15, "decay": 0.015},
	],
	# スキル列のスキルを撃つ音と、前のスキルが付けた状態を使ったとき（連携）の音
	"skill": [
		{"t": 0.0, "dur": 0.16, "f": [0.0, 0.0], "wave": "noise", "amp": 0.22, "attack": 0.03, "decay": 0.06},
		{"t": 0.0, "dur": 0.14, "f": [180.0, 90.0], "wave": "tri", "amp": 0.35, "decay": 0.06},
	],
	"combo": [
		{"t": 0.0, "dur": 0.3, "f": [140.0, 45.0], "wave": "sine", "amp": 0.6, "decay": 0.12},
		{"t": 0.0, "dur": 0.2, "f": [0.0, 0.0], "wave": "noise", "amp": 0.35, "decay": 0.07},
		{"t": 0.02, "dur": 0.18, "f": [880.0, 1320.0], "wave": "square", "amp": 0.08, "decay": 0.08},
	],
	# クレジットを拾う・アイテムを売る。続けて鳴るので短くし、Brotato の素材を拾う音のように上がる音にする
	"coin": [
		{"t": 0.0, "dur": 0.07, "f": [1400.0, 2600.0], "wave": "tri", "amp": 0.3, "decay": 0.04},
	],
	"clear": [
		{"t": 0.0, "dur": 0.12, "f": [523.0, 523.0], "wave": "square", "amp": 0.14, "decay": 0.1},
		{"t": 0.1, "dur": 0.12, "f": [659.0, 659.0], "wave": "square", "amp": 0.14, "decay": 0.1},
		{"t": 0.2, "dur": 0.12, "f": [784.0, 784.0], "wave": "square", "amp": 0.14, "decay": 0.1},
		{"t": 0.3, "dur": 0.6, "f": [1047.0, 1047.0], "wave": "square", "amp": 0.14, "decay": 0.25},
		{"t": 0.3, "dur": 0.6, "f": [523.0, 523.0], "wave": "tri", "amp": 0.3, "decay": 0.25},
	],
	"fail": [
		{"t": 0.0, "dur": 0.22, "f": [392.0, 380.0], "wave": "tri", "amp": 0.4, "decay": 0.15},
		{"t": 0.22, "dur": 0.22, "f": [311.0, 300.0], "wave": "tri", "amp": 0.4, "decay": 0.15},
		{"t": 0.44, "dur": 0.7, "f": [262.0, 220.0], "wave": "tri", "amp": 0.45, "decay": 0.3},
		{"t": 0.44, "dur": 0.7, "f": [131.0, 110.0], "wave": "saw", "amp": 0.15, "decay": 0.3},
	],
	# ツリー・インベントリ
	"unlock": [
		{"t": 0.0, "dur": 0.12, "f": [659.0, 659.0], "wave": "tri", "amp": 0.35, "decay": 0.08},
		{"t": 0.06, "dur": 0.3, "f": [988.0, 988.0], "wave": "tri", "amp": 0.35, "decay": 0.12},
		{"t": 0.06, "dur": 0.3, "f": [1976.0, 1976.0], "wave": "sine", "amp": 0.12, "decay": 0.1},
	],
	"deny": [
		{"t": 0.0, "dur": 0.07, "f": [150.0, 140.0], "wave": "square", "amp": 0.16},
		{"t": 0.1, "dur": 0.09, "f": [150.0, 130.0], "wave": "square", "amp": 0.16},
	],
	"equip": [
		{"t": 0.0, "dur": 0.03, "f": [0.0, 0.0], "wave": "noise", "amp": 0.3, "decay": 0.01},
		{"t": 0.0, "dur": 0.06, "f": [2200.0, 1600.0], "wave": "square", "amp": 0.12, "decay": 0.02},
		{"t": 0.02, "dur": 0.1, "f": [440.0, 400.0], "wave": "tri", "amp": 0.35, "decay": 0.04},
	],
	"merge": [
		{"t": 0.0, "dur": 0.1, "f": [523.0, 523.0], "wave": "tri", "amp": 0.3, "decay": 0.06},
		{"t": 0.07, "dur": 0.1, "f": [784.0, 784.0], "wave": "tri", "amp": 0.3, "decay": 0.06},
		{"t": 0.14, "dur": 0.35, "f": [1047.0, 1047.0], "wave": "tri", "amp": 0.35, "decay": 0.14},
	],
	"click": [
		{"t": 0.0, "dur": 0.035, "f": [1100.0, 900.0], "wave": "tri", "amp": 0.3, "decay": 0.015},
	],
}

## 曲（SynthSong。Am - F - C - G）の調に合わせた音。A マイナー・ペンタトニック（A C D E G）の音で作り、鳴らすときに音程を揺らさない
## 続けて拾うクレジットの音（coin_0 から順に上がる）の数
const COIN_NOTES := 8
## A5（880 Hz）からの半音の数
const COIN_SEMITONES: Array[int] = [0, 3, 5, 7, 10, 12, 15, 17]
static var TUNED := _tuned_sounds()
static var NAMES: Array = SOUNDS.keys() + TUNED.keys()


static func _tuned_sounds() -> Dictionary:
	var sounds := {
		# アイテムを拾う（E6 → A6）
		"pickup": [
			{"t": 0.0, "dur": 0.08, "f": [1318.5, 1318.5], "wave": "tri", "amp": 0.35, "decay": 0.06},
			{"t": 0.07, "dur": 0.14, "f": [1760.0, 1760.0], "wave": "tri", "amp": 0.35, "decay": 0.07},
		],
		# ポーションで HP を回復する（A5 → E6 の柔らかい上がり）
		"potion": [
			{"t": 0.0, "dur": 0.1, "f": [880.0, 880.0], "wave": "sine", "amp": 0.3, "decay": 0.08},
			{"t": 0.06, "dur": 0.2, "f": [1318.5, 1318.5], "wave": "sine", "amp": 0.3, "decay": 0.12},
		],
		# レア以上のドロップが現れた瞬間。レアなほど音が重なり長くなる
		"drop_rare": [
			{"t": 0.0, "dur": 0.3, "f": [880.0, 880.0], "wave": "tri", "amp": 0.35, "decay": 0.12},
			{"t": 0.0, "dur": 0.3, "f": [1760.0, 1760.0], "wave": "sine", "amp": 0.12, "decay": 0.1},
		],
		"drop_epic": [
			{"t": 0.0, "dur": 0.3, "f": [659.3, 659.3], "wave": "tri", "amp": 0.3, "decay": 0.14},
			{"t": 0.08, "dur": 0.5, "f": [880.0, 880.0], "wave": "tri", "amp": 0.35, "decay": 0.2},
			{"t": 0.08, "dur": 0.5, "f": [1760.0, 1760.0], "wave": "sine", "amp": 0.12, "decay": 0.16},
		],
		# レジェンダリー: 低い一撃と、シンバルのような長い雑音と、A マイナーの和音
		"drop_legendary": [
			{"t": 0.0, "dur": 0.4, "f": [110.0, 50.0], "wave": "sine", "amp": 0.6, "decay": 0.15},
			{"t": 0.0, "dur": 1.4, "f": [0.0, 0.0], "wave": "noise", "amp": 0.22, "decay": 0.4},
			{"t": 0.0, "dur": 1.2, "f": [440.0, 440.0], "wave": "tri", "amp": 0.22, "decay": 0.5},
			{"t": 0.0, "dur": 1.2, "f": [523.3, 523.3], "wave": "tri", "amp": 0.18, "decay": 0.5},
			{"t": 0.0, "dur": 1.2, "f": [659.3, 659.3], "wave": "tri", "amp": 0.18, "decay": 0.5},
			{"t": 0.0, "dur": 1.2, "f": [880.0, 880.0], "wave": "square", "amp": 0.05, "decay": 0.5},
		],
	}
	for i in COIN_NOTES:
		var f := 880.0 * pow(2.0, COIN_SEMITONES[i] / 12.0)
		sounds["coin_%d" % i] = [
			{"t": 0.0, "dur": 0.09, "f": [f, f], "wave": "tri", "amp": 0.3, "decay": 0.045},
			{"t": 0.0, "dur": 0.03, "f": [f * 2.0, f * 2.0], "wave": "sine", "amp": 0.08, "decay": 0.01},
		]
	return sounds


static func has(name: String) -> bool:
	return SOUNDS.has(name) or TUNED.has(name)


## 曲の調に合わせた音か（鳴らすときに音程を揺らさない）
static func is_tuned(name: String) -> bool:
	return TUNED.has(name)


## name の効果音を合成して返す。知らない名前なら null。
static func make(name: String) -> AudioStreamWAV:
	if not has(name):
		return null
	# 雑音は名前で決まる乱数にし、同じ名前なら毎回同じ音にする
	return synthesize(SOUNDS[name] if SOUNDS.has(name) else TUNED[name], hash(name))


## 声の並び voices を合成する。seed は雑音の乱数。
static func synthesize(voices: Array, seed: int) -> AudioStreamWAV:
	var length := 0.0
	for voice in voices:
		length = maxf(length, voice["t"] + voice["dur"])
	var buffer := PackedFloat32Array()
	buffer.resize(ceili(length * MIX_RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for voice in voices:
		_add_voice(buffer, voice, rng)
	var data := PackedByteArray()
	data.resize(buffer.size() * 2)
	for i in buffer.size():
		data.encode_s16(i * 2, roundi(clampf(buffer[i], -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream


static func _add_voice(buffer: PackedFloat32Array, voice: Dictionary, rng: RandomNumberGenerator) -> void:
	var start := roundi(voice["t"] * MIX_RATE)
	var count := mini(roundi(voice["dur"] * MIX_RATE), buffer.size() - start)
	var f0: float = voice["f"][0]
	var f1: float = voice["f"][1]
	var amp: float = voice["amp"]
	var decay: float = voice.get("decay", 0.0)
	var attack: float = voice.get("attack", 0.002)
	var duration: float = voice["dur"]
	var phase := 0.0
	# 1次のローパス。係数は lp の周波数から決める
	var lp: float = voice.get("lp", 0.0)
	var smoothing := 1.0 - exp(-TAU * lp / MIX_RATE) if lp > 0.0 else 1.0
	var filtered := 0.0
	for i in count:
		var t := i / float(MIX_RATE)
		var progress := t / duration
		# 周波数は指数的に動かすと、耳には一定の速さで音程が変わって聞こえる
		var freq := f0 * pow(f1 / f0, progress) if f0 > 0.0 and f1 > 0.0 and f0 != f1 else f0
		phase = fmod(phase + freq / MIX_RATE, 1.0)
		var envelope := amp * minf(t / attack, 1.0) * minf((duration - t) / FADE_OUT, 1.0)
		if decay > 0.0:
			envelope *= exp(-t / decay)
		filtered += (_wave(voice["wave"], phase, rng) - filtered) * smoothing
		buffer[start + i] += filtered * envelope


static func _wave(wave: String, phase: float, rng: RandomNumberGenerator) -> float:
	match wave:
		"square":
			return 1.0 if phase < 0.5 else -1.0
		"tri":
			return 4.0 * absf(phase - 0.5) - 1.0
		"saw":
			return 2.0 * phase - 1.0
		"noise":
			return rng.randf_range(-1.0, 1.0)
	return sin(phase * TAU)
