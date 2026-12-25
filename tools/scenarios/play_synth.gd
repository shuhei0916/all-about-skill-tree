extends RefCounted
## 合成した曲の確認用。曲を流して時計とテンポの変わり目を出し、書き出しにかかる時間を測る（初めての合成と、使い回すとき）。
## 環境変数 OUT（フォルダの絶対パス）を渡すと、スキルが増えるにつれてパートが加わる20小節（synth_demo.wav）と、
## 戦闘4小節 → ショップ4小節 → 戦闘2小節（calm_demo.wav）を書き出す（聞く用）。


func run(scene: Node) -> void:
	var bgm: Bgm = scene._bgm
	bgm.set_skills(["shot", "slam"])
	bgm.play()
	await scene.get_tree().create_timer(1.5).timeout
	print("[scenario] BPM %.0f / 時計 %.2f 秒（1.5 秒待った）" % [bgm.grid.bpm, bgm.clock.time()])
	bgm.set_tempo(150.0)
	await bgm.song_changed
	print("[scenario] テンポが替わった: BPM %.0f / 新しい時計 %.3f 秒" % [bgm.grid.bpm, bgm.clock.time()])
	SynthSong._notes.clear()
	var song := SynthSong.new(120.0, SynthSong.LAYERS)
	song.lead_start_bar = 12
	var started := Time.get_ticks_usec()
	for i in SynthSong.STEPS_PER_BAR * 16:
		song.render_step()
	print("[scenario] すべてのパートの16小節（32秒分）を初めて書き出す: %.0f ミリ秒" % ((Time.get_ticks_usec() - started) / 1000.0))
	started = Time.get_ticks_usec()
	song = SynthSong.new(120.0, SynthSong.LAYERS)
	song.lead_start_bar = 12
	for i in SynthSong.STEPS_PER_BAR * 16:
		song.render_step()
	print("[scenario] 同じ16小節を音を使い回して書き出す: %.0f ミリ秒" % ((Time.get_ticks_usec() - started) / 1000.0))
	var out := OS.get_environment("OUT")
	if out != "":
		_save_demo("%s/synth_demo.wav" % out)
		_save_calm_demo("%s/calm_demo.wav" % out)


## スキルが増えるにつれてパートが加わる20小節（BPM 128）。0小節目: 射撃と叩きつけ / 4小節目: 烙印 / 8小節目: 薙ぎ払い（スキル列が埋まりリードが加わる）。
## 16〜19小節目をウェーブの山場とし、リードの決めのフレーズを鳴らす
func _save_demo(path: String) -> void:
	var song := SynthSong.new(128.0, [])
	song.lead_start_bar = 16
	var plan := {0: ["shot", "slam"], 4: ["shot", "slam", "brand"], 8: ["shot", "slam", "brand", "sweep"]}
	var samples := PackedFloat32Array()
	for bar in 20:
		if plan.has(bar):
			song.next_layers = Bgm.layers_for(plan[bar])
		for i in SynthSong.STEPS_PER_BAR:
			samples.append_array(song.render_step())
	_save_wav(samples, path)


## ショップの画面での音量とくぐもりは音楽のバスで掛けるので、ここには入らない
func _save_calm_demo(path: String) -> void:
	var song := SynthSong.new(120.0, SynthSong.LAYERS)
	var samples := PackedFloat32Array()
	for bar in 10:
		song.next_calm = bar >= 4 and bar < 8
		for i in SynthSong.STEPS_PER_BAR:
			samples.append_array(song.render_step())
	_save_wav(samples, path)


func _save_wav(samples: PackedFloat32Array, path: String) -> void:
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
