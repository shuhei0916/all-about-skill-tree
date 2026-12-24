extends GutTest


func _samples(stream: AudioStreamWAV) -> PackedInt32Array:
	var samples := PackedInt32Array()
	var data := stream.data
	for i in range(0, data.size(), 2):
		samples.append(data.decode_s16(i))
	return samples


func test_どの効果音も16bitモノラルの音声になる():
	for sound in Sfx.NAMES:
		var stream := Sfx.make(sound)
		assert_not_null(stream, sound)
		if stream == null:
			continue
		assert_eq(stream.format, AudioStreamWAV.FORMAT_16_BITS, sound)
		assert_false(stream.stereo, sound)
		assert_eq(stream.mix_rate, Sfx.MIX_RATE, sound)


func test_どの効果音も短く無音ではない():
	for sound in Sfx.NAMES:
		var samples := _samples(Sfx.make(sound))
		var seconds := samples.size() / float(Sfx.MIX_RATE)
		var peak := 0
		for s in samples:
			peak = maxi(peak, absi(s))
		assert_between(seconds, 0.02, 1.5, sound)
		assert_gt(peak, 3000, sound)


func test_どの効果音も音の終わりは0に戻りプツッと鳴らない():
	for sound in Sfx.NAMES:
		var samples := _samples(Sfx.make(sound))
		assert_lt(absi(samples[samples.size() - 1]), 100, sound)


func test_同じ名前なら毎回同じ音になる():
	assert_eq(Sfx.make("hit").data, Sfx.make("hit").data)


func test_知らない名前ならnullを返す():
	assert_null(Sfx.make("nothing"))


## 符号が変わる回数。高い音ほど多い
func _crossings(samples: PackedInt32Array) -> int:
	var count := 0
	for i in range(1, samples.size()):
		if (samples[i - 1] < 0) != (samples[i] < 0):
			count += 1
	return count


func test_声にローパスを掛けると高い音が減りこもった音になる():
	var plain := {"t": 0.0, "dur": 0.2, "f": [0.0, 0.0], "wave": "noise", "amp": 0.5}
	var muffled := plain.duplicate()
	muffled["lp"] = 400.0

	var a := _crossings(_samples(Sfx.synthesize([plain], 1)))
	var b := _crossings(_samples(Sfx.synthesize([muffled], 1)))

	assert_lt(b, a / 3)


func _rms(name: String) -> float:
	var sum := 0.0
	var samples := _samples(Sfx.make(name))
	for s in samples:
		sum += (s / 32768.0) * (s / 32768.0)
	return sqrt(sum / samples.size())


func test_突進の溜めの音は長く何体も重なって鳴るのでプレイヤーの射撃の音より大きくしない():
	assert_lte(_rms("charge"), _rms("shoot"))


func test_クレジットとドロップの音は曲の調の音で作れる():
	for i in Sfx.COIN_NOTES:
		assert_true(Sfx.has("coin_%d" % i))
		assert_not_null(Sfx.make("coin_%d" % i))
	for rarity in ["rare", "epic", "legendary"]:
		assert_not_null(Sfx.make("drop_" + rarity))
	assert_false(Sfx.has("coin_%d" % Sfx.COIN_NOTES))
	assert_ne(Sfx.make("coin_0").data, Sfx.make("coin_1").data, "音程が違う")
	assert_gt(Sfx.make("drop_legendary").get_length(), Sfx.make("drop_rare").get_length(), "レアなほど長く派手")


func test_曲の調に合わせた音は音程を揺らさない():
	var sound: SoundPlayer = add_child_autofree(SoundPlayer.new())
	assert_true(Sfx.is_tuned("coin_3"))
	assert_true(Sfx.is_tuned("pickup"))
	assert_false(Sfx.is_tuned("hit"))
	sound.play("coin_3")

	assert_eq(sound._voices[0].pitch_scale, 1.0)
