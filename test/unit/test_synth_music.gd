extends GutTest
## 合成した曲を流す係。書き出した音の量と鳴り終えた量から、曲の時計と拍の格子を出す。

var music: SynthMusic


func before_each():
	music = SynthMusic.new()
	add_child_autofree(music)
	music.start(120.0)


func test_始めると曲の時計と拍の格子を持つ():
	assert_true(music.has_music())
	assert_eq(music.grid.bpm, 120.0)
	assert_eq(music.clock.time(), 0.0)


func test_時計は鳴り終えた音の量で進む():
	music.take_frames(SynthSong.MIX_RATE)
	music.set_played(SynthSong.MIX_RATE / 2)

	assert_almost_eq(music.clock.time(), 0.5, 0.0001)


func test_テンポを変えると次の小節の頭が鳴った瞬間に新しい時計と格子に替わる():
	watch_signals(music)
	music.take_frames(SynthSong.MIX_RATE)
	music.set_bpm(150.0)
	# 1小節目（BPM 120 で2秒）の残りと、2小節目の頭を書き出す
	music.take_frames(SynthSong.MIX_RATE * 2)

	music.set_played(SynthSong.MIX_RATE * 2 - 10)
	assert_signal_not_emitted(music, "song_changed")
	assert_eq(music.grid.bpm, 120.0)
	music.set_played(SynthSong.MIX_RATE * 2 + 100)
	assert_signal_emitted(music, "song_changed")
	assert_eq(music.grid.bpm, 150.0)
	assert_almost_eq(music.clock.time(), 100.0 / SynthSong.MIX_RATE, 0.0001, "替わった小節の頭から数える")


func test_同じテンポを頼んでも替えない():
	watch_signals(music)
	music.set_bpm(120.0)
	music.take_frames(SynthSong.MIX_RATE * 3)
	music.set_played(SynthSong.MIX_RATE * 3)

	assert_signal_not_emitted(music, "song_changed")


func test_曲の時刻から何小節目かを出すテンポが変わっても数え続ける():
	assert_eq(music.bar_at(4.0), 2)
	music.take_frames(SynthSong.MIX_RATE)
	music.set_bpm(150.0)
	music.take_frames(SynthSong.MIX_RATE * 2)
	music.set_played(SynthSong.MIX_RATE * 2 + 10)

	# 1小節目から BPM 150（1小節 1.6 秒）。新しい時計の 3.2 秒は、そこから2小節あと
	assert_eq(music.bar_at(3.2), 3)
