extends GutTest
## オプションの設定（音量・フルスクリーン）。ランの保存とは別のファイルに残す。

const PATH := "user://test_settings.cfg"


func before_each():
	# 遊んでいる人の設定を、テストで読んだり上書きしたりしない
	Settings.path = PATH
	DirAccess.remove_absolute(PATH)


func after_each():
	DirAccess.remove_absolute(PATH)
	Settings.path = Settings.DEFAULT_PATH
	Settings.new().apply_audio()


func test_既定は音量が最大でフルスクリーンではない():
	var settings := Settings.load_settings()

	assert_eq(settings.master_volume, 1.0)
	assert_eq(settings.sfx_volume, 1.0)
	assert_eq(settings.music_volume, Settings.DEFAULT_MUSIC_VOLUME)
	assert_false(settings.fullscreen)


func test_保存して読み込むと同じ値になる():
	var settings := Settings.new()
	settings.master_volume = 0.4
	settings.sfx_volume = 0.7
	settings.music_volume = 0.3
	settings.fullscreen = true
	settings.save()

	var loaded := Settings.load_settings()
	assert_almost_eq(loaded.master_volume, 0.4, 0.0001)
	assert_almost_eq(loaded.sfx_volume, 0.7, 0.0001)
	assert_almost_eq(loaded.music_volume, 0.3, 0.0001)
	assert_true(loaded.fullscreen)


func test_読み込んだ音量は0から1に収める():
	var file := ConfigFile.new()
	file.set_value("audio", "master_volume", 3.0)
	file.set_value("audio", "sfx_volume", -1.0)
	file.save(PATH)

	var loaded := Settings.load_settings()
	assert_eq(loaded.master_volume, 1.0)
	assert_eq(loaded.sfx_volume, 0.0)


func test_保存先が空なら保存しない():
	Settings.path = ""
	Settings.new().save()

	assert_false(FileAccess.file_exists(PATH))


func test_音量は全体と効果音のバスに掛かり0なら消音する():
	var settings := Settings.new()
	settings.master_volume = 0.5
	settings.sfx_volume = 0.0
	settings.apply_audio()

	var master := AudioServer.get_bus_index("Master")
	var sfx := AudioServer.get_bus_index(Settings.SFX_BUS)
	assert_gt(sfx, 0, "効果音のバスがある")
	assert_almost_eq(AudioServer.get_bus_volume_db(master), linear_to_db(0.5), 0.01)
	assert_false(AudioServer.is_bus_mute(master))
	assert_true(AudioServer.is_bus_mute(sfx))
	var music := AudioServer.get_bus_index(Settings.MUSIC_BUS)
	assert_gt(music, 0, "音楽のバスがある")
	assert_almost_eq(AudioServer.get_bus_volume_db(music), linear_to_db(settings.music_volume), 0.01)
