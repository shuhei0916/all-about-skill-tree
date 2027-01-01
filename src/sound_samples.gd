class_name SoundSamples
extends RefCounted
## 効果音の素材（録音したワンショットの音）。置き場に名前の決まったファイルがあれば、合成した音（Sfx）の代わりに鳴らす。
## 素材は市販のゲームのものでコミットしない（.gitignore 済み）。ない環境では合成した音のまま鳴る。
## 曲の調に合わせた音（Sfx.TUNED）は合成のままにする。
## 素材を使うのは武器の音と被弾の音だけ。ほかは合成のまま（2026-12-29・30、聞いたユーザーが判断した。
## 敵に当たる音・倒す音・クリアは素材がうるさく、ほかは合成でも問題なかった）

## 素材の置き場。.gdignore を置き、Godot に取り込ませずにファイルから直に読む
const DIR := "res://assets/nc_sounds"

## 音の名前 -> 置き場からのパス
const FILES := {
	# 自分の攻撃
	"shoot": "Weapons/Bolt/sndCrossbow.wav",
	"strike": "Weapons/Melee/sndWrench.wav",
	"skill": "Weapons/Melee/sndHammer.wav",
	"combo": "Weapons/Melee/sndLightningHit.wav",
	# 被弾
	"crit": "Mutations/sndImpWristHit.wav",
	"hurt": "Mutants/Fish/sndMutant1Hurt.wav",
}

## 音の名前 -> 鳴らすときに足す音量（dB）。素材はどれもピークが 0dBFS に揃えてあり、そのままでは合成した音より大きい。
## 50ms ごとの最大の音量が、合成した同じ名前の音と同じになる値（2026-12-30 に wav を解析して決めた）。
## 上げる方向は 0 で止める（組み合わせは合成より 6.6dB 小さいが、上げるとピークが上限を超えて割れる）
const VOLUME_DB := {
	"shoot": -24.3,
	"strike": -22.3,
	"skill": -15.5,
	"combo": 0.0,
	"crit": -7.3,
	"hurt": -7.3,
}

## パス -> 読んだ音（ファイルがなければ null）。一度だけ読む
static var _cache := {}


## name の素材のパス。素材を割り当てていない名前や、置き場が空なら ""。
static func path(name: String, dir: String) -> String:
	if dir == "" or not FILES.has(name):
		return ""
	return dir.path_join(FILES[name])


## name の素材を dir から読んで返す。なければ null。
static func load_stream(name: String, dir: String) -> AudioStream:
	var file := path(name, dir)
	if file == "":
		return null
	if not _cache.has(file):
		_cache[file] = _read(file)
	return _cache[file]


## name の素材を鳴らすときに足す音量（dB）。
static func volume_db(name: String) -> float:
	return VOLUME_DB.get(name, 0.0)


static func clear_cache() -> void:
	_cache.clear()


static func _read(file: String) -> AudioStream:
	if not FileAccess.file_exists(file):
		return null
	match file.get_extension().to_lower():
		"wav":
			return AudioStreamWAV.load_from_file(file)
		"ogg":
			return AudioStreamOggVorbis.load_from_file(file)
	return null
