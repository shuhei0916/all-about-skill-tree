class_name SoundSamples
extends RefCounted
## 効果音の素材（録音したワンショットの音）。置き場に名前の決まったファイルがあれば、合成した音（Sfx）の代わりに鳴らす。
## 素材は市販のゲームのものでコミットしない（.gitignore 済み）。ない環境では合成した音のまま鳴る。
## 曲の調に合わせた音（Sfx.TUNED）は合成のままにする。

## 素材の置き場。.gdignore を置き、Godot に取り込ませずにファイルから直に読む
const DIR := "res://assets/nc_sounds"

## 音の名前 -> 置き場からのパス
const FILES := {
	# ウェーブ
	"shoot": "Weapons/Bolt/sndCrossbow.wav",
	"strike": "Weapons/Melee/sndWrench.wav",
	"skill": "Weapons/Melee/sndHammer.wav",
	"hit": "Enemies/Desert/sndBanditHit.wav",
	"crit": "Mutations/sndImpWristHit.wav",
	"kill": "Enemies/Desert/sndBanditDie.wav",
	"hurt": "Mutants/Fish/sndMutant1Hurt.wav",
	"charge": "Enemies/Scrapyard/sndSalamanderCharge.wav",
	"enemy_shoot": "Enemies/Desert/sndScorpionFire.wav",
	"combo": "Weapons/Melee/sndLightningHit.wav",
	"clear": "Props/sndPortalOpen.wav",
	"fail": "Unused/sndPlayerDeath.wav",
	# ツリー・インベントリ
	"coin": "Props/sndMoneyPileBreak.wav",
	"unlock": "Mutations/sndMut.wav",
	"deny": "UI/sndNoSelect.wav",
	"equip": "Weapons/sndSwapSword.wav",
	"merge": "Mutations/sndStrongSpiritGain.wav",
	"click": "UI/sndClick.wav",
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
