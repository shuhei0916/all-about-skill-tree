extends GutTest
## コードで合成する曲。パート（キック・ベース・ハイハット・スネア・和音・アルペジオ・リード）を重ねて、16分音符を1つずつ書き出す。
## 鳴らすパートは小節の頭から変わり、入るときも消えるときも RAMP_BARS 小節かけて少しずつ。


func _render_bars(song: SynthSong, bars: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in bars * SynthSong.STEPS_PER_BAR:
		out.append_array(song.render_step())
	return out


func _bar(samples: PackedFloat32Array, index: int, bpm := 120.0) -> PackedFloat32Array:
	var length := roundi(SynthSong.MIX_RATE * 240.0 / bpm)
	return samples.slice(length * index, length * (index + 1))


func _rms(samples: PackedFloat32Array, from := 0, count := -1) -> float:
	if count < 0:
		count = samples.size() - from
	var sum := 0.0
	for i in count:
		sum += samples[from + i] * samples[from + i]
	return sqrt(sum / maxi(count, 1))


func _peak(samples: PackedFloat32Array) -> float:
	var peak := 0.0
	for s in samples:
		peak = maxf(peak, absf(s))
	return peak


func test_1小節の長さはテンポで決まる():
	assert_eq(_render_bars(SynthSong.new(120.0), 1).size(), SynthSong.MIX_RATE * 2, "BPM 120 の1小節は2秒")
	assert_eq(_render_bars(SynthSong.new(150.0), 1).size(), roundi(SynthSong.MIX_RATE * 1.6))


func test_何小節書き出しても拍の位置はずれない():
	var song := SynthSong.new(138.0)
	var frames := _render_bars(song, 10).size()

	assert_eq(frames, roundi(SynthSong.MIX_RATE * 60.0 / 138.0 * 4 * 10))


func test_テンポの変更は次の小節の頭から効く():
	var song := SynthSong.new(120.0)
	song.render_step()
	song.next_bpm = 150.0

	assert_eq(song.bpm, 120.0)
	for i in SynthSong.STEPS_PER_BAR - 1:
		song.render_step()
	assert_eq(song.bpm, 120.0, "まだ1小節目")
	song.render_step()
	assert_eq(song.bpm, 150.0, "2小節目の頭")


func test_音は割れず拍の頭は鳴っている():
	var samples := _render_bars(SynthSong.new(120.0), 4)
	assert_lte(_peak(samples), 1.0, "割れない")
	assert_gt(_peak(samples), 0.3, "聞こえる大きさ")
	# 拍の頭（キック）の直後は、その前の16分音符の終わりより大きい
	var beat := SynthSong.MIX_RATE / 2
	assert_gt(_rms(samples, beat, 600), _rms(samples, beat - 700, 600))


func test_すべてのパートを重ねても割れない():
	var song := SynthSong.new(120.0, SynthSong.LAYERS)
	song.lead_start_bar = 2
	var samples := _render_bars(song, 8)

	assert_lte(_peak(samples), 1.0)


func test_4小節で繰り返す():
	var samples := _render_bars(SynthSong.new(120.0), 9)

	assert_eq(_bar(samples, 4), _bar(samples, 8))
	assert_ne(_bar(samples, 4), _bar(samples, 5), "小節ごとにベースの音が違う")


func test_パートがなければ無音():
	assert_eq(_peak(_render_bars(SynthSong.new(120.0, []), 2)), 0.0)


func test_パートは次の小節の頭から少しずつ入る():
	var song := SynthSong.new(120.0, [])
	song.render_step()
	song.next_layers = ["kick"]
	var first := PackedFloat32Array()
	for i in SynthSong.STEPS_PER_BAR - 1:
		first.append_array(song.render_step())
	assert_eq(_peak(first), 0.0, "まだ1小節目")

	var entering := _render_bars(song, SynthSong.RAMP_BARS)
	var beat := SynthSong.MIX_RATE / 2
	assert_lt(_rms(entering, 0, 2000), _rms(entering, beat * 3, 2000) * 0.5, "入り始めは小さい")
	var steady := _render_bars(song, 1)
	assert_almost_eq(_rms(steady, 0, 2000), _rms(steady, beat, 2000), 0.0001, "入りきったら一定")


## song を bars 小節進め、パートごとに音が入り始めた小節を返す
func _entry_bars(song: SynthSong, bars: int) -> Dictionary:
	var entered := {}
	for bar in bars:
		for i in SynthSong.STEPS_PER_BAR:
			song.render_step()
		for layer in SynthSong.LAYERS:
			if song._gains[layer] > 0.0 and not entered.has(layer):
				entered[layer] = bar
	return entered


func test_無音から鳴り始めるときはビートから順にパートが入る():
	var song := SynthSong.new(120.0, [])
	_entry_bars(song, 3)
	song.next_layers = ["kick", "bass", "hat", "snare", "chords", "arp"]

	assert_eq(_entry_bars(song, 10), {"kick": 0, "hat": 2, "snare": 2, "bass": 4, "chords": 8, "arp": 8},
		"頼んだ小節から数える")


func test_鳴っている曲に足したパートは順番を待たずに入る():
	var song := SynthSong.new(120.0, [])
	song.next_layers = ["kick", "bass"]
	_entry_bars(song, 12)
	song.next_layers = ["kick", "bass", "chords"]

	assert_eq(_entry_bars(song, 1).get("chords"), 0)


func test_いちど無音に戻すとまたビートから入る():
	var song := SynthSong.new(120.0, ["kick", "bass"])
	song.next_layers = []
	_entry_bars(song, 3)
	song.next_layers = ["kick", "bass"]

	assert_eq(_entry_bars(song, 6), {"kick": 0, "bass": 4})


func test_パートを外すと少しずつ消える():
	var song := SynthSong.new(120.0, ["kick"])
	_render_bars(song, 1)
	song.next_layers = []

	var leaving := _render_bars(song, SynthSong.RAMP_BARS)
	assert_gt(_peak(leaving), 0.0, "すぐには消えない")
	assert_eq(_peak(_render_bars(song, 1)), 0.0, "消えきった")


func test_リードは決めた小節からフレーズを2回くり返して8小節だけ入る():
	assert_eq(SynthSong.LEAD_BARS, 8)
	var song := SynthSong.new(120.0, ["lead"])
	song.lead_start_bar = 2
	var samples := _render_bars(song, 12)

	assert_eq(_bar(samples, 2), _bar(samples, 6), "2回目も同じフレーズ")
	for bar in 12:
		if bar >= 2 and bar < 2 + SynthSong.LEAD_BARS:
			assert_gt(_peak(_bar(samples, bar)), 0.05, "%d 小節目は鳴る" % bar)
		else:
			assert_eq(_peak(_bar(samples, bar)), 0.0, "%d 小節目は鳴らない" % bar)


func test_リードの小節を決めなければ鳴らない():
	assert_eq(_peak(_render_bars(SynthSong.new(120.0, ["lead"]), 8)), 0.0)


func test_静かなときは次の小節の頭からビートを刻まず戻すと小節の頭ですぐ刻む():
	var song := SynthSong.new(120.0, SynthSong.BEAT_LAYERS)
	song.render_step()
	song.next_calm = true
	assert_gt(_peak(_render_bars(song, 1)), 0.0, "小節の途中では変わらない")
	_render_bars(song, 1)

	assert_eq(_peak(_render_bars(song, 2)), 0.0, "ビートだけなら無音")

	song.next_calm = false
	# 1ステップ進んだところから始めたので、次の小節の頭まで残りを進める
	for i in SynthSong.STEPS_PER_BAR - 1:
		song.render_step()
	assert_gt(_peak(song.render_step()), 0.3, "フェードなしで戻る")


func test_静かなときのベースと和音は小節の頭で1回だけ鳴らして伸ばす():
	for layer in ["bass", "chords"]:
		for bar in 4:
			for step in SynthSong.STEPS_PER_BAR:
				var voices := SynthSong._voices(layer, bar, step, -1, true)
				assert_eq(voices.is_empty(), step != 0, "%s %d 小節目 %d" % [layer, bar, step])


func test_静かなときの和音はキックに合わせてうねらない():
	var song := SynthSong.new(120.0, ["chords"])
	song.next_calm = true
	var samples := _render_bars(song, 1)
	var beat := SynthSong.MIX_RATE / 2

	assert_gt(_rms(samples, beat + 100, 2000), _rms(samples, beat + beat * 3 / 4, 2000), "伸ばした音が静かに消えていくだけ")


func test_和音はキックの直後に小さくなりうねる():
	var song := SynthSong.new(120.0, ["chords"])
	var samples := _render_bars(song, 1)
	var beat := SynthSong.MIX_RATE / 2

	# 2拍目の頭（キックの直後）と、2拍目の後ろ半分
	assert_lt(_rms(samples, beat + 100, 400), _rms(samples, beat + beat * 3 / 4, 400) * 0.6)


func test_前もって少しずつ合成しておけば鳴らすときに合成しない():
	SynthSong._notes.clear()
	assert_false(SynthSong.warm(0), "時間がなければ終わらない")
	while not SynthSong.warm(5000):
		pass
	var prepared := SynthSong._notes.size()

	var song := SynthSong.new(150.0, SynthSong.LAYERS)
	song.lead_start_bar = 1
	_render_bars(song, 6)
	song.next_calm = true
	_render_bars(song, 4)
	assert_eq(SynthSong._notes.size(), prepared)
