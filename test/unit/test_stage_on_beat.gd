extends GutTest
## ウェーブの出来事を曲の区切りに乗せる: ドロップはレアなほど大きな区切りまで待って現れ、ウェーブは小節の頭で終わる。
## 続けて拾うクレジットの音は、曲の調の音階で上がっていく。

const BAR := 2.0  # BPM 120 の1小節


func _stage() -> Stage:
	var stage := Stage.new([], 1)
	stage.spawning = false
	stage.skills.clear()
	return stage


func _item(rarity: String) -> Item:
	var item := Item.new()
	item.rarity = rarity
	return item


func _run(stage: Stage, seconds: float) -> void:
	for i in roundi(seconds * 100.0):
		stage.step(0.01, Vector2.ZERO)


func test_コモンのドロップは次の8分音符で現れそれまで拾えない():
	var stage := _stage()
	_run(stage, 0.1)
	var drop := stage.drop_item(stage.player_position, _item("common"))

	assert_false(stage.is_revealed(drop))
	stage.step(0.01, Vector2.ZERO)
	assert_eq(stage.drops.size(), 1, "現れる前は拾えない")
	_run(stage, 0.15)
	assert_true(stage.is_revealed(drop), "0.25 秒の線を越えた")
	assert_eq(stage.loot.size(), 1, "現れたら拾える")


func test_レジェンダリーは次の小節の頭で現れ現れた瞬間に1度だけ知らせる():
	var stage := _stage()
	_run(stage, 0.3)
	var drop := stage.drop_item(stage.player_position + Vector2(300, 0), _item("legendary"))
	stage.take_events()

	_run(stage, BAR - 0.3 - 0.02)
	assert_false(stage.is_revealed(drop))
	assert_does_not_have(stage.take_events(), "drop_legendary")
	_run(stage, 0.04)
	assert_true(stage.is_revealed(drop))
	assert_eq(stage.take_events().count("drop_legendary"), 1)
	_run(stage, 0.5)
	assert_does_not_have(stage.take_events(), "drop_legendary")


func test_レアは次の拍エピックは2拍目の線で現れる():
	var stage := _stage()
	_run(stage, 0.1)
	var rare := stage.drop_item(stage.player_position + Vector2(300, 0), _item("rare"))
	var epic := stage.drop_item(stage.player_position + Vector2(300, 0), _item("epic"))

	_run(stage, 0.42)
	assert_true(stage.is_revealed(rare), "0.5 秒の線")
	assert_false(stage.is_revealed(epic))
	_run(stage, 0.5)
	assert_true(stage.is_revealed(epic), "1 秒の線")


func test_ウェーブは小節の頭で終わる():
	var clock := TimerClock.new(1000.0)
	clock.advance(0.3)
	var stage := _stage()
	stage.use_music(clock, BeatGrid.new(120.0))

	# 20 秒後（曲の時刻 20.3 秒）のあとの小節の頭は 22 秒。ウェーブの時刻では 21.7 秒
	assert_almost_eq(stage.duration, 21.7, 0.0001)


func test_曲が替わってもウェーブは新しい曲の小節の頭で終わる():
	var stage := _stage()
	_run(stage, 1.0)
	var clock := TimerClock.new(1000.0)
	stage.use_music(clock, BeatGrid.new(150.0))

	# 残り 19 秒のあとの、BPM 150 の小節（1.6 秒）の頭は 19.2 秒
	assert_almost_eq(stage.duration - stage.time, 19.2, 0.0001)


func test_続けて拾うクレジットの音は音階で上がり間があくと戻る():
	var stage := _stage()
	for i in 3:
		stage.coins.append(stage.player_position)
		stage.step(0.1, Vector2.ZERO)
	assert_eq(stage.take_events().filter(func(e: String): return e.begins_with("coin")), ["coin_0", "coin_1", "coin_2"])

	_run(stage, Stage.COIN_CHAIN_TIME + 0.1)
	stage.coins.append(stage.player_position)
	stage.step(0.1, Vector2.ZERO)
	assert_has(stage.take_events(), "coin_0")


func test_音階の上まで来たらいちばん上の音のまま():
	var stage := _stage()
	for i in Sfx.COIN_NOTES + 2:
		stage.coins.append(stage.player_position)
		stage.step(0.05, Vector2.ZERO)

	assert_has(stage.take_events(), "coin_%d" % (Sfx.COIN_NOTES - 1))
