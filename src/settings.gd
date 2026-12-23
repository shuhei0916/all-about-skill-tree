class_name Settings
extends RefCounted
## オプションの設定（全体の音量・効果音の音量・フルスクリーン）。ランの保存（RunSave）とは別のファイルに残す。

const DEFAULT_PATH := "user://settings.cfg"
## 効果音を流すバス。音量を全体とは別に変えられるよう、Master とは分ける
const SFX_BUS := "SFX"

## 保存する場所。"" なら保存も読み込みもしない（動作確認のツールとテスト用）
static var path := DEFAULT_PATH

## 音量（0〜1）
var master_volume := 1.0
var sfx_volume := 1.0
var fullscreen := false


static func load_settings() -> Settings:
	var settings := Settings.new()
	var file := ConfigFile.new()
	if path == "" or file.load(path) != OK:
		return settings
	settings.master_volume = clampf(float(file.get_value("audio", "master_volume", 1.0)), 0.0, 1.0)
	settings.sfx_volume = clampf(float(file.get_value("audio", "sfx_volume", 1.0)), 0.0, 1.0)
	settings.fullscreen = bool(file.get_value("display", "fullscreen", false))
	return settings


func save() -> void:
	if path == "":
		return
	var file := ConfigFile.new()
	file.set_value("audio", "master_volume", master_volume)
	file.set_value("audio", "sfx_volume", sfx_volume)
	file.set_value("display", "fullscreen", fullscreen)
	file.save(path)


func apply() -> void:
	apply_audio()
	apply_display()


func apply_audio() -> void:
	_set_volume(AudioServer.get_bus_index("Master"), master_volume)
	_set_volume(sfx_bus(), sfx_volume)


## ウィンドウがない（ヘッドレス）ときは何もしない
func apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


## 効果音のバスの番号。なければ Master に流れるバスとして作る
static func sfx_bus() -> int:
	var index := AudioServer.get_bus_index(SFX_BUS)
	if index >= 0:
		return index
	AudioServer.add_bus()
	index = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, SFX_BUS)
	AudioServer.set_bus_send(index, "Master")
	return index


static func _set_volume(bus: int, volume: float) -> void:
	AudioServer.set_bus_mute(bus, volume <= 0.0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.0001)))
