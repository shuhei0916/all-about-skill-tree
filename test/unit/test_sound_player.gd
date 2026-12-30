extends GutTest

## テストで素材を置く場所（ユーザーの手元の素材は使わない）
const SAMPLES := "user://test_sound_samples"


func before_each():
	SoundPlayer.samples_dir = ""


func after_each():
	SoundPlayer.samples_dir = SoundSamples.DIR
	SoundSamples.clear_cache()
	DirAccess.remove_absolute(SoundSamples.path("crit", SAMPLES))


func _player() -> SoundPlayer:
	var player := SoundPlayer.new()
	add_child_autofree(player)
	return player


func test_効果音を鳴らすと空いている再生器でその音を流す():
	var player := _player()

	assert_true(player.play("hit"))

	var playing := player.playing_streams()
	assert_eq(playing.size(), 1)
	if playing.size() == 1:
		assert_eq(playing[0].data, Sfx.make("hit").data)


func test_同じ音は最短間隔より短い間には重ねて鳴らさない():
	var player := _player()

	assert_true(player.play("hit"))
	assert_false(player.play("hit"))
	player.advance(SoundPlayer.MIN_INTERVAL)
	assert_true(player.play("hit"))


func test_違う音は同時に鳴らせる():
	var player := _player()

	assert_true(player.play("hit"))
	assert_true(player.play("kill"))
	assert_eq(player.playing_streams().size(), 2)


func test_再生器がすべてふさがっていれば鳴らさない():
	var player := _player()
	# 1秒ほど続く長い音で埋める
	for i in SoundPlayer.VOICES:
		player.advance(SoundPlayer.MIN_INTERVAL)
		assert_true(player.play("fail"))

	player.advance(SoundPlayer.MIN_INTERVAL)
	assert_false(player.play("fail"))


func test_鳴らすたびに音程が少しだけ揺れる():
	var player := _player()
	var pitches := {}
	for i in 10:
		player.advance(SoundPlayer.MIN_INTERVAL)
		player.play("shoot")
	for voice in player.get_children():
		if voice is AudioStreamPlayer and voice.stream != null:
			assert_between(voice.pitch_scale, 1.0 - SoundPlayer.PITCH_VARIATION, 1.0 + SoundPlayer.PITCH_VARIATION)
			pitches[voice.pitch_scale] = true
	assert_gt(pitches.size(), 1)


func test_知らない音は鳴らさない():
	assert_false(_player().play("nothing"))


func test_起動したときにすべての音を合成しておき初めて鳴らすときに止まらない():
	var player := _player()

	assert_eq(player._streams.size(), Sfx.NAMES.size())


func test_効果音は効果音のバスで鳴らす():
	var player := _player()

	for voice in player._voices:
		assert_eq(voice.bus, Settings.SFX_BUS)


func test_素材の置き場に音のファイルがあれば合成した音の代わりにそれを鳴らす():
	var path := SoundSamples.path("crit", SAMPLES)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	# 合成した crit と見分けられるよう、長さの違う音を置く
	Sfx.make("fail").save_to_wav(path)
	SoundPlayer.samples_dir = SAMPLES
	var player := _player()

	assert_true(player.play("crit"))

	var playing := player.playing_streams()
	assert_eq(playing.size(), 1)
	if playing.size() == 1:
		assert_almost_eq(playing[0].get_length(), Sfx.make("fail").get_length(), 0.01)


func test_素材の置き場にファイルがなければ合成した音を鳴らす():
	SoundPlayer.samples_dir = SAMPLES
	var player := _player()

	assert_true(player.play("crit"))

	assert_eq(player.playing_streams()[0].data, Sfx.make("crit").data)


func test_素材を割り当てるのは合成した音にもある名前で曲の調に合わせた音は合成のままにする():
	for name in SoundSamples.FILES:
		assert_true(Sfx.has(name), name)
		assert_false(Sfx.is_tuned(name), name)


func test_素材を鳴らすときはその素材の音量の補正を足して合成した音と大きさを揃える():
	var path := SoundSamples.path("crit", SAMPLES)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	Sfx.make("fail").save_to_wav(path)
	SoundPlayer.samples_dir = SAMPLES
	var player := _player()

	player.play("crit")

	assert_ne(SoundSamples.volume_db("crit"), 0.0)
	assert_almost_eq(player._voices[0].volume_db, SoundPlayer.VOLUME_DB + SoundSamples.volume_db("crit"), 0.001)


func test_合成した音を鳴らすときは補正を足さない():
	var player := _player()

	player.play("crit")

	assert_almost_eq(player._voices[0].volume_db, SoundPlayer.VOLUME_DB, 0.001)


func test_素材を割り当てた音にはすべて音量の補正がある():
	for name in SoundSamples.FILES:
		assert_true(SoundSamples.VOLUME_DB.has(name), name)
