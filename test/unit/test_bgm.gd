extends GutTest
## BGM。コードで合成した曲を流し、曲の時計と拍の格子をウェーブに渡す（スキルを曲の拍で撃つ）。
## 攻撃速度でテンポが上がる。ショップ（ツリー）の画面では、小さく、水の中のようにくぐもらせる。

var bgm: Bgm


func before_each():
	bgm = add_child_autofree(Bgm.new())
	watch_signals(bgm)


func after_each():
	bgm.muffle(false, 0.0)


func test_流すと基準のテンポの格子と合成の曲の時計ができる():
	bgm.play()

	assert_true(bgm.has_music())
	assert_eq(bgm.grid.bpm, Stage.DEFAULT_BPM)
	assert_true(bgm.clock is SynthMusic.SynthClock)
	assert_signal_emitted(bgm, "song_changed")


func test_流す前は時計も拍もない():
	assert_false(bgm.has_music())


func test_音楽のバスで鳴らし一時停止で止まる():
	assert_eq(bgm.synth_music.player.bus, Settings.MUSIC_BUS)
	assert_eq(bgm.process_mode, Node.PROCESS_MODE_PAUSABLE)


func test_テンポは攻撃速度に比例し上限と下限がある():
	assert_eq(Bgm.tempo(100.0), Stage.DEFAULT_BPM)
	assert_eq(Bgm.tempo(125.0), 150.0)
	assert_eq(Bgm.tempo(1000.0), Bgm.MAX_BPM)
	assert_eq(Bgm.tempo(10.0), Bgm.MIN_BPM)


func test_テンポを頼むと次の小節から変わり替わったら知らせる():
	bgm.play()
	bgm.set_tempo(150.0)
	var music := bgm.synth_music
	music.take_frames(SynthSong.MIX_RATE * 3)
	music.set_played(SynthSong.MIX_RATE * 2 + 10)

	assert_eq(bgm.grid.bpm, 150.0)
	assert_eq(bgm.clock, music.clock)
	assert_signal_emit_count(bgm, "song_changed", 2)


func test_くぐもらせると小さく高い音を削りもどすと元に戻る():
	bgm.muffle(true, 0.0)

	assert_lt(bgm.synth_music.player.volume_db, -5.0, "小さく")
	assert_lt(bgm.low_pass().cutoff_hz, 1000.0, "高い音を削る")
	assert_true(bgm.is_muffled())
	bgm.muffle(false, 0.0)
	assert_eq(bgm.synth_music.player.volume_db, 0.0)
	assert_gt(bgm.low_pass().cutoff_hz, 15000.0)
	assert_false(bgm.is_muffled())


func test_くぐもらせている間はビートを刻まない():
	bgm.muffle(true, 0.0)
	bgm.play()
	assert_true(bgm.synth_music.song.next_calm, "流す前にくぐもらせた分も効く")

	bgm.muffle(false, 0.0)
	assert_false(bgm.synth_music.song.next_calm)
	bgm.muffle(true, 0.0)
	assert_true(bgm.synth_music.song.next_calm)


# --- スキルがそろうほど曲が豪華になる ---

func test_ツリーのスキルが入るまでは曲を鳴らさない():
	assert_eq(Bgm.layers_for(["shot", "potion", "shot", "potion"]), [], "ランの始めのスキル列")
	assert_eq(Bgm.layers_for(["shot", "", "", ""]), [])


func test_スキルごとに系統の楽器が加わる():
	var layers := Bgm.layers_for(["shot", "slam", "shot", "potion"])
	for layer in ["kick", "bass", "hat", "snare"]:
		assert_has(layers, layer)
	assert_does_not_have(layers, "arp")
	assert_does_not_have(layers, "lead", "リードはスキル列が埋まってから")
	assert_has(Bgm.layers_for(["strike", "brand", "potion", "potion"]), "arp", "暗殺者はアルペジオ")
	assert_has(Bgm.layers_for(["strike", "sweep", "potion", "potion"]), "chords", "狩人は和音")
	assert_does_not_have(Bgm.layers_for(["potion", "sweep", "potion", "potion"]), "hat", "武器のスキルがなければハイハットもない")


func test_流す前に頼んだパートも流すと使う():
	bgm.set_skills(["shot", "slam", "shot", "potion"])
	bgm.play()

	assert_eq(bgm.synth_music.song.next_layers, Bgm.layers_for(["shot", "slam", "shot", "potion"]))


func test_音楽のバスに軽い残響を掛ける():
	bgm.play()
	var bus := Settings.music_bus()
	var found := false
	for i in AudioServer.get_bus_effect_count(bus):
		found = found or AudioServer.get_bus_effect(bus, i) is AudioEffectReverb
	assert_true(found)


func test_毎フレーム曲の音を少しずつ合成しておく():
	SynthSong._notes.clear()
	bgm._process(0.016)

	assert_gt(SynthSong._notes.size(), 0)


func test_武器の枠のほかがすべてツリーのスキルで埋まるとリードが加わる():
	assert_eq(Skills.SLOT_COUNT, 4)
	assert_has(Bgm.layers_for(["shot", "slam", "brand", "sweep"]), "lead")
	assert_does_not_have(Bgm.layers_for(["shot", "slam", "brand", "potion"]), "lead")
	assert_does_not_have(Bgm.layers_for(["shot", "slam", "brand", "shot"]), "lead")


func test_リードは山場の時刻の小節から鳴らす():
	bgm.play()
	# BPM 120 の1小節は2秒。曲の時刻 10 秒は5小節目の頭
	bgm.set_climax(10.0)

	assert_eq(bgm.synth_music.song.lead_start_bar, 5)
