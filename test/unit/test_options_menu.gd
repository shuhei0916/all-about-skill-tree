extends GutTest
## オプションの画面。動かすとすぐに効き、保存される。

const PATH := "user://test_settings.cfg"

var settings: Settings
var menu: OptionsMenu


func before_each():
	Settings.path = PATH
	DirAccess.remove_absolute(PATH)
	settings = Settings.new()
	menu = add_child_autofree(OptionsMenu.new(settings))
	watch_signals(menu)


func after_each():
	DirAccess.remove_absolute(PATH)
	Settings.path = Settings.DEFAULT_PATH
	Settings.new().apply_audio()


func test_開くと今の設定を出す():
	settings.sfx_volume = 0.3
	menu.open()

	assert_true(menu.visible)
	assert_almost_eq(menu.sfx_slider.value, 0.3, 0.0001)
	assert_eq(menu.fullscreen_check.button_pressed, false)


func test_音量を動かすと設定が変わって保存される():
	menu.open()
	menu.master_slider.value = 0.6
	menu.sfx_slider.value = 0.2

	assert_almost_eq(settings.master_volume, 0.6, 0.0001)
	assert_almost_eq(settings.sfx_volume, 0.2, 0.0001)
	assert_almost_eq(Settings.load_settings().sfx_volume, 0.2, 0.0001)
	assert_almost_eq(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Settings.SFX_BUS)), linear_to_db(0.2), 0.01)


func test_音楽の音量も変えられる():
	menu.open()
	menu.music_slider.value = 0.4

	assert_almost_eq(settings.music_volume, 0.4, 0.0001)


func test_戻るで閉じてclosedを出す():
	menu.open()
	menu.back_button.pressed.emit()

	assert_false(menu.visible)
	assert_signal_emitted(menu, "closed")


func test_フルスクリーンはオンとオフを文字で出す():
	menu.open()
	assert_eq(menu.fullscreen_check.text, "オフ")

	menu.fullscreen_check.button_pressed = true

	assert_eq(menu.fullscreen_check.text, "オン")
	assert_true(settings.fullscreen)
