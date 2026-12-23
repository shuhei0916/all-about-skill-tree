extends GutTest
## コードで合成する曲（試作: ドラムとベースの4小節を繰り返す）。16分音符を1つずつ書き出す。


func _render_bars(song: SynthSong, bars: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in bars * SynthSong.STEPS_PER_BAR:
		out.append_array(song.render_step())
	return out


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
	var peak := 0.0
	for s in samples:
		peak = maxf(peak, absf(s))
	assert_lte(peak, 1.0, "割れない")
	assert_gt(peak, 0.3, "聞こえる大きさ")
	# 拍の頭（キック）の直後は、その前の16分音符の終わりより大きい
	var beat := SynthSong.MIX_RATE / 2
	assert_gt(_rms(samples, beat, 600), _rms(samples, beat - 700, 600))


func test_4小節で繰り返す():
	var samples := _render_bars(SynthSong.new(120.0), 9)
	var bar := SynthSong.MIX_RATE * 2

	assert_eq(samples.slice(bar * 4, bar * 5), samples.slice(bar * 8, bar * 9))
	assert_ne(samples.slice(bar * 4, bar * 5), samples.slice(bar * 5, bar * 6), "小節ごとにベースの音が違う")


func _rms(samples: PackedFloat32Array, from: int, count: int) -> float:
	var sum := 0.0
	for i in count:
		sum += samples[from + i] * samples[from + i]
	return sqrt(sum / count)
