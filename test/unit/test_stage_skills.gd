extends GutTest
## スキル列: 並べたスキルを左から順に一定間隔で自動で撃ち、最後まで行ったら最初に戻る。
## 前のスキルが敵に残した状態（スタン・烙印）を、後のスキルが使う。状態はすぐに消えるので、並べる順番で強さが変わる。

## 武器は撃たせない（スキルだけを見る）。スキルのダメージはこの武器のダメージを基にする
const WEAPON_DAMAGE := 10.0
const NO_WEAPON := {"damage": WEAPON_DAMAGE, "interval": 1000.0}
const NO_CRIT := {"type": "override", "stat": "crit_chance", "value": 0}


func _stage(skills: Array, effects := [], weapon := NO_WEAPON) -> Stage:
	var stage := Stage.new([NO_CRIT] + effects, 1, 1, null, [weapon])
	stage.spawning = false
	stage.skills.assign(skills)
	# 撃つ枠は線の番号で決まる。最初にまたぐ線（0.5 秒）を小節の頭にして、1番目の枠から順に撃つようにする
	stage.beat_grid = BeatGrid.new(Stage.DEFAULT_BPM, Stage.SKILL_INTERVAL)
	return stage


## 動かず倒れない的を、プレイヤーから offset の所に置く
func _target(stage: Stage, offset: Vector2) -> StageEnemy:
	var enemy := stage.spawn_enemy(stage.player_position + offset)
	enemy.hp = 100000.0
	enemy.move_speed = 0.0
	enemy.attack = 0.0
	return enemy


func _run(stage: Stage, seconds: float) -> Array[String]:
	var casts: Array[String] = []
	for i in roundi(seconds * 60.0):
		stage.step(1.0 / 60.0, Vector2.ZERO)
		casts.append_array(stage.take_casts().map(func(c: Dictionary): return c["skill"]))
	return casts


func _taken(enemy: StageEnemy) -> float:
	return 100000.0 - enemy.hp


func test_スキル列は左から順に一定間隔で撃ち最後まで行ったら最初に戻る():
	var stage := _stage(["slam", "brand", "sweep"])
	_target(stage, Vector2(60, 0))

	assert_eq(_run(stage, Stage.SKILL_INTERVAL * 4 + 0.05), ["slam", "brand", "sweep", "slam"])


func test_届く敵がいなくても間隔ごとに撃って空振りする():
	var stage := _stage(["shatter", "brand"])

	assert_eq(_run(stage, Stage.SKILL_INTERVAL * 2 + 0.05), ["shatter", "brand"], "列は止まらない")


func test_叩きつけは周りの敵すべてにダメージを与えてスタンさせる():
	var stage := _stage(["slam"])
	var near := _target(stage, Vector2(60, 0))
	var other := _target(stage, Vector2(-70, 30))
	var far := _target(stage, Vector2(Skills.SLAM_RADIUS + 60, 0))

	_run(stage, Stage.SKILL_INTERVAL + 0.05)

	for enemy in [near, other]:
		assert_gt(_taken(enemy), 0.0)
		assert_true(enemy.statuses.has("stun"))
	assert_eq(_taken(far), 0.0)
	assert_false(far.statuses.has("stun"))


func test_骨砕きはスタンした敵に当たるとスタンを使って周りにも衝撃波を出す():
	var stage := _stage(["shatter"])
	var target := _target(stage, Vector2(100, 0))
	var beside := _target(stage, Vector2(100, 50))
	target.statuses["stun"] = 5.0

	_run(stage, Stage.SKILL_INTERVAL + 0.05)

	assert_false(target.statuses.has("stun"), "スタンは使うと消える")
	assert_gt(_taken(beside), 0.0, "衝撃波が隣の敵にも当たる")


func test_スタンしていない敵に骨砕きを当てても衝撃波は出ない():
	var stage := _stage(["shatter"])
	var target := _target(stage, Vector2(100, 0))
	var beside := _target(stage, Vector2(100, 50))

	_run(stage, Stage.SKILL_INTERVAL + 0.05)

	assert_gt(_taken(target), 0.0)
	assert_eq(_taken(beside), 0.0)


func test_烙印は近い敵から決まった数に付く():
	var stage := _stage(["brand"])
	var targets: Array[StageEnemy] = []
	for i in Skills.BRAND_COUNT + 1:
		targets.append(_target(stage, Vector2(80 + i * 30, 0)))

	_run(stage, Stage.SKILL_INTERVAL + 0.05)

	for i in Skills.BRAND_COUNT:
		assert_true(targets[i].statuses.has("mark"), str(i))
	assert_false(targets.back().statuses.has("mark"), "いちばん遠い敵には付かない")


func test_薙ぎ払いは烙印の敵に大きなダメージを与え烙印を使う():
	var stage := _stage(["sweep"])
	var plain := _target(stage, Vector2(80, 0))
	var branded := _target(stage, Vector2(0, 80))
	branded.statuses["mark"] = 5.0

	_run(stage, Stage.SKILL_INTERVAL + 0.05)

	assert_almost_eq(_taken(branded), _taken(plain) * Skills.BRAND_MULTIPLIER, 0.01)
	assert_false(branded.statuses.has("mark"))


func test_スタンはすぐに消えるので間を空けると骨砕きの衝撃波が出ない():
	var adjacent := _stage(["slam", "shatter", "brand"])
	var apart := _stage(["slam", "brand", "shatter"])
	var beside_adjacent := _target(adjacent, Vector2(100, 40))
	var beside_apart := _target(apart, Vector2(100, 40))
	_target(adjacent, Vector2(80, 0))
	_target(apart, Vector2(80, 0))

	_run(adjacent, Stage.SKILL_INTERVAL * 3 + 0.05)
	_run(apart, Stage.SKILL_INTERVAL * 3 + 0.05)

	assert_gt(_taken(beside_adjacent), _taken(beside_apart), "叩きつけの直後に骨砕きを撃つほうが強い")


func test_曲がなければBPM120の1拍つまり0点5秒ごとに撃つ():
	assert_eq(Stage.BEATS_PER_CAST, 1.0)
	assert_eq(Stage.SKILL_INTERVAL, 0.5)
	assert_eq(Stage.DEFAULT_BPM * Stage.SKILL_INTERVAL / 60.0, Stage.BEATS_PER_CAST)


func test_スキルは曲の拍の線で1拍ごとに撃つ():
	var stage := _stage(["slam"])
	stage.beat_grid = BeatGrid.new(140.0, 0.3)
	var times: Array[float] = []

	for i in 150:
		stage.step(1.0 / 120.0, Vector2.ZERO)
		if not stage.take_casts().is_empty():
			times.append(stage.time)

	var step := 60.0 / 140.0 * Stage.BEATS_PER_CAST
	assert_eq(times.size(), 3)
	for i in times.size():
		assert_almost_eq(times[i], 0.3 + step * i, 1.0 / 120.0 + 0.0001, str(i))


func test_拍は曲の時計で数えるのでウェーブの途中から始まっても曲に合う():
	var stage := _stage(["slam"])
	stage.beat_grid = BeatGrid.new(120.0, 0.0)
	var clock := TimerClock.new(1000.0)
	clock.advance(10.7)
	stage.clock = clock

	_run(stage, 0.25)
	assert_eq(stage.take_casts().size(), 0)
	assert_eq(_run(stage, 0.1).size(), 1, "曲の 11 秒（拍の線）で撃つ")


func test_曲の時計と拍を替えると前の時計とは比べずに新しい拍で数え直す():
	var stage := _stage(["slam"])
	_run(stage, 0.9)
	var clock := TimerClock.new(1000.0)
	clock.advance(0.2)

	stage.use_music(clock, BeatGrid.new(30.0, 0.0))

	assert_eq(_run(stage, 0.5).size(), 0, "時計が巻き戻っても撃たず、余分にも撃たない")
	assert_eq(_run(stage, 1.4).size(), 1, "曲の 2 秒（BPM 30 の1拍目）で撃つ")


func test_攻撃速度を上げても撃つ間隔は拍に固定する():
	var stage := _stage(["slam"], [{"type": "flat", "stat": "speed", "value": 100}])

	assert_eq(_run(stage, Stage.SKILL_INTERVAL + 0.05).size(), 1)


func test_次に撃つまでの溜まり具合は次の拍の線までの割合():
	var stage := _stage(["slam"])
	_run(stage, Stage.SKILL_INTERVAL * 2.5)

	assert_almost_eq(stage.skill_charge(), 0.5, 0.02)


func test_スキルのダメージには攻撃力が掛かる():
	var weak := _stage(["slam"])
	var strong := _stage(["slam"], [{"type": "flat", "stat": "attack", "value": 100}])
	var a := _target(weak, Vector2(60, 0))
	var b := _target(strong, Vector2(60, 0))

	_run(weak, Stage.SKILL_INTERVAL + 0.05)
	_run(strong, Stage.SKILL_INTERVAL + 0.05)

	assert_almost_eq(_taken(b), _taken(a) * 2.0, 0.01)


func test_付けた状態を使ったときだけ連携の出来事を出す():
	var stage := _stage(["shatter"])
	var target := _target(stage, Vector2(100, 0))

	_run(stage, Stage.SKILL_INTERVAL + 0.05)
	assert_false(stage.take_events().has("combo"), "スタンしていなければ連携ではない")

	target.statuses["stun"] = 5.0
	_run(stage, Stage.SKILL_INTERVAL)
	assert_true(stage.take_events().has("combo"))


func test_スキル列のスキルのダメージは武器に関係なく基礎値とステータスで決まる():
	var weak := _stage(["slam"])
	var strong := _stage(["slam"], [], {"damage": WEAPON_DAMAGE * 3, "interval": 1000.0})
	var melee := _stage(["slam"], [{"type": "flat", "stat": "melee_damage", "value": 4}])
	var a := _target(weak, Vector2(60, 0))
	var b := _target(strong, Vector2(60, 0))
	var c := _target(melee, Vector2(60, 0))

	for stage in [weak, strong, melee]:
		_run(stage, Stage.SKILL_INTERVAL + 0.05)

	assert_almost_eq(_taken(a), 12.0, 0.01)
	assert_almost_eq(_taken(b), 12.0, 0.01, "武器を強くしても変わらない")
	assert_almost_eq(_taken(c), 18.0, 0.01, "12 + 4 × 150%")


func test_スキルの命中にもクリティカルが乗る():
	var plain := _stage(["slam"])
	var crit := _stage(["slam"], [{"type": "override", "stat": "crit_chance", "value": 100}])
	var a := _target(plain, Vector2(60, 0))
	var b := _target(crit, Vector2(60, 0))

	_run(plain, Stage.SKILL_INTERVAL + 0.05)
	_run(crit, Stage.SKILL_INTERVAL + 0.05)

	assert_almost_eq(_taken(b), _taken(a) * Stats.BASE["crit_damage"] / 100.0, 0.01)


func test_スキルの命中にも命中時の効果とライフスティールが効く():
	var stage := _stage(["slam"], [{"type": "on_hit", "chance": 100, "apply": "poison"}, {"type": "flat", "stat": "life_steal", "value": 50}])
	var enemy := _target(stage, Vector2(60, 0))
	stage.player_hp = 50.0

	_run(stage, Stage.SKILL_INTERVAL + 0.05)

	assert_true(enemy.statuses.has("poison"))
	assert_gt(stage.player_hp, 50.0)



func _mod(skill: String, mod: String, value: int) -> Dictionary:
	return {"type": "skill_mod", "skill": skill, "mod": mod, "value": value}


func test_スキルの強化でダメージの倍率が足される():
	var plain := _stage(["slam"])
	var modded := _stage(["slam"], [_mod("slam", "percent", 60)])
	var a := _target(plain, Vector2(60, 0))
	var b := _target(modded, Vector2(60, 0))

	_run(plain, Stage.SKILL_INTERVAL + 0.05)
	_run(modded, Stage.SKILL_INTERVAL + 0.05)

	assert_almost_eq(_taken(b), roundf(_taken(a) * 1.6), 0.01)


func test_スキルの強化で叩きつけの範囲が広がる():
	var stage := _stage(["slam"], [_mod("slam", "radius", 50)])
	var enemy := _target(stage, Vector2(Skills.SLAM_RADIUS + 40, 0))

	_run(stage, Stage.SKILL_INTERVAL + 0.05)

	assert_gt(_taken(enemy), 0.0)


func test_スキルの強化で烙印を付ける数が増える():
	var stage := _stage(["brand"], [_mod("brand", "count", 2)])
	var targets: Array[StageEnemy] = []
	for i in Skills.BRAND_COUNT + 2:
		targets.append(_target(stage, Vector2(80 + i * 30, 0)))

	_run(stage, Stage.SKILL_INTERVAL + 0.05)

	assert_true(targets.all(func(e: StageEnemy): return e.statuses.has("mark")))


func test_スキルの強化で付けた状態が長く残る():
	var stage := _stage(["slam"], [_mod("slam", "duration", 5)])
	var enemy := _target(stage, Vector2(60, 0))

	_run(stage, Stage.SKILL_INTERVAL + 0.05)

	assert_almost_eq(enemy.statuses["stun"], Stage.STATUS_DURATION["stun"] + 0.5 - 0.05, 0.05, "duration は 0.1 秒単位")


func test_撃った直後はその枠が脈打ち拍の半分ほどで収まる():
	var stage := _stage(["slam", "brand"])
	_run(stage, Stage.SKILL_INTERVAL + 0.01)

	assert_gt(stage.skill_pulse(0), 0.9, "いま撃った枠")
	assert_eq(stage.skill_pulse(1), 0.0, "撃っていない枠")
	_run(stage, Stage.PULSE_TIME)
	assert_eq(stage.skill_pulse(0), 0.0)


func test_ウェーブが終わると曲の時計が進んでも溜まらない():
	var stage := _stage(["slam", "brand"])
	var clock := TimerClock.new(1000.0)
	stage.use_music(clock, BeatGrid.new(120.0))
	stage.step(stage.duration, Vector2.ZERO)
	assert_eq(stage.state, Stage.State.CLEARED)

	clock.advance(0.3)
	assert_eq(stage.skill_charge(), 0.0)


# --- 小節の何拍目かで撃つ枠が決まる（空いた枠は休み） ---

## 曲の時刻 start から seconds 秒のあいだに撃ったスキル
func _casts_on_beat(stage: Stage, start: float, seconds: float) -> Array[String]:
	var clock := TimerClock.new(1000.0)
	clock.advance(start)
	stage.use_music(clock, BeatGrid.new(120.0))
	return _run(stage, seconds)


func test_小節の何拍目かで撃つ枠が決まり小節の頭はいつも1番目の枠():
	var stage := _stage(["slam", "brand", "shatter", "sweep"])

	# 0.6 秒（小節の2拍目のあと）から始めると、3拍目・4拍目・次の小節の頭の順に撃つ
	assert_eq(_casts_on_beat(stage, 0.6, 1.5), ["shatter", "sweep", "slam"] as Array[String])


func test_空いた枠は休み():
	var stage := _stage(["slam", "brand", "", ""])

	# 0.5・1.0・1.5・2.0 秒の線は、2・3・4拍目と次の小節の頭
	assert_eq(_casts_on_beat(stage, 0.0, 2.01), ["brand", "slam"] as Array[String])


func test_ポーションはHPを回復し満タンなら何もしない():
	var stage := _stage(["potion"])
	stage.player_hp = 50.0
	_run(stage, Stage.SKILL_INTERVAL + 0.01)
	assert_eq(stage.player_hp, 50.0 + Skills.POTION_HEAL)
	assert_has(stage.take_events(), "potion")

	stage.player_hp = stage.player_max_hp
	_run(stage, Stage.SKILL_INTERVAL)
	assert_eq(stage.player_hp, stage.player_max_hp)
	assert_does_not_have(stage.take_events(), "potion", "満タンなら音も鳴らさない")
