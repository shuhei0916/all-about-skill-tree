extends RefCounted
## 合成した曲の確認用。曲を流して時計とテンポの変わり目を出し、1小節の書き出しにかかる時間を測る。
## 環境変数 OUT（フォルダの絶対パス）を渡すと、BPM 120 と 150 の8小節ずつを WAV に書き出す（聞く用）。


func run(scene: Node) -> void:
	var bgm: Bgm = scene._bgm
	Bgm.synth = true
	bgm.play_next()
	await scene.get_tree().create_timer(1.5).timeout
	print("[scenario] BPM %.0f / 時計 %.2f 秒（1.5 秒待った）" % [bgm.grid.bpm, bgm.clock.time()])
	bgm.set_tempo(150.0)
	await bgm.song_changed
	print("[scenario] テンポが替わった: BPM %.0f / 新しい時計 %.3f 秒" % [bgm.grid.bpm, bgm.clock.time()])
	var song := SynthSong.new(120.0)
	var started := Time.get_ticks_usec()
	for i in SynthSong.STEPS_PER_BAR:
		song.render_step()
	print("[scenario] 1小節（2秒分）の書き出し: %.1f ミリ秒" % ((Time.get_ticks_usec() - started) / 1000.0))
	var out := OS.get_environment("OUT")
	if out != "":
		for bpm in [120.0, 150.0]:
			_save(SynthSong.new(bpm), "%s/synth_%d.wav" % [out, bpm])


func _save(song: SynthSong, path: String) -> void:
	var samples := PackedFloat32Array()
	for i in 8 * SynthSong.STEPS_PER_BAR:
		samples.append_array(song.render_step())
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, roundi(samples[i] * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SynthSong.MIX_RATE
	wav.data = data
	wav.save_to_wav(path)
	print("[scenario] 書き出した: ", path)
