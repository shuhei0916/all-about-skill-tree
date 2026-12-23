extends GutTest
## BGM。曲のフォルダの曲を流し、曲の時計と拍の格子をウェーブに渡す（スキルを曲の拍で撃つ）。

const FIXTURES := "res://addons/song_analysis/test/fixtures"

var bgm: Bgm


func before_each():
	Bgm.music_dir = FIXTURES
	bgm = add_child_autofree(Bgm.new())
	watch_signals(bgm)


func after_each():
	Bgm.music_dir = Bgm.DEFAULT_MUSIC_DIR


func test_曲がなければ流さず時計も拍もない():
	Bgm.music_dir = "user://no_such_music"
	bgm.play_next()

	assert_false(bgm.has_music())
	assert_false(bgm.player.playing)


func test_曲を流すと曲の時計と解析のBPMの拍の格子ができる():
	bgm.play_next()

	assert_true(bgm.has_music())
	assert_true(bgm.clock is MusicClock)
	assert_eq(bgm.grid.bpm, 100.0)
	assert_eq(bgm.grid.offset, 0.05)
	assert_signal_emitted(bgm, "song_changed")


func test_音楽のバスで鳴らし一時停止で止まる():
	assert_eq(bgm.player.bus, Settings.MUSIC_BUS)
	assert_eq(bgm.player.process_mode, Node.PROCESS_MODE_PAUSABLE)


func test_曲が終わると次の曲を流す():
	bgm.play_next()
	bgm.player.finished.emit()

	assert_signal_emit_count(bgm, "song_changed", 2)
