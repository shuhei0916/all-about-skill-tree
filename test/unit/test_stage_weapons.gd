extends GutTest
## 武器で戦う: 武器の初期スキル（射撃・ストライク）はスキル列の順番に入り、ほかのスキルと同じ間隔で撃つ。

## テストの拍（BPM 60）で撃つ間隔（秒）
const BEAT := 1.0
const NO_CRIT := {"type": "override", "stat": "crit_chance", "value": 0}


func _flat(stat: String, value: float) -> Dictionary:
	return {"type": "flat", "stat": stat, "value": value}


func _stage(weapons: Array, effects := []) -> Stage:
	var stage := Stage.new([NO_CRIT] + effects, 1, 1, null, weapons)
	stage.spawning = false
	# 武器の仕組みを見る。数えやすいよう、拍を BPM 60（1秒に1回撃つ）にする
	# 最初にまたぐ線（1 秒）を小節の頭にして、1番目の枠から順に撃つようにする
	stage.beat_grid = BeatGrid.new(60.0, 1.0)
	return stage


## 動かず倒れない的を、プレイヤーから右に distance 離して置く
func _target(stage: Stage, distance: float) -> StageEnemy:
	var enemy := stage.spawn_enemy(stage.player_position + Vector2(distance, 0))
	enemy.hp = 100000.0
	enemy.move_speed = 0.0
	enemy.attack = 0.0
	return enemy


func _run(stage: Stage, seconds: float) -> Array[Dictionary]:
	var hits: Array[Dictionary] = []
	for i in roundi(seconds * 60.0):
		stage.step(1.0 / 60.0, Vector2.ZERO)
		hits.append_array(stage.take_hits())
	return hits


func test_武器のスキルはスキル列の間隔で撃つ():
	var stage := _stage([{"damage": 15}])
	_target(stage, 150)

	var damages := _run(stage, 2.5).map(func(h): return roundi(h["damage"]))

	assert_eq(stage.skills, ["shot"] as Array[String], "スキル列を渡さなければ武器のスキルだけを撃つ")
	assert_eq(damages, [15, 15], "1秒に1回")


func test_武器のスキルもほかのスキルと順番に撃つ():
	var stage := _stage([{"damage": 15}])
	stage.skills.assign(["shot", "slam"])
	_target(stage, 60)

	_run(stage, 2.05)

	assert_eq(stage.take_events().count("shoot"), 1)
	assert_eq(stage.take_casts().map(func(c): return c["skill"]), ["shot", "slam"])


func test_射程の中に敵がいなければ撃つたびに向きを変えて撃つ():
	var stage := _stage([{"range": 200}])
	stage.weapon_aims[0] = Vector2.UP

	_run(stage, BEAT + 0.05)
	assert_eq(stage.take_events().count("shoot"), 1, "敵がいなくても撃つ")
	var first: Vector2 = stage.projectiles[0].velocity.normalized()
	assert_almost_eq(first, Vector2.UP.rotated(Stage.IDLE_AIM_TURN), Vector2.ONE * 0.001, "向いていた方向から回す")

	_run(stage, BEAT)
	var second: Vector2 = stage.projectiles.back().velocity.normalized()
	assert_almost_eq(second, first.rotated(Stage.IDLE_AIM_TURN), Vector2.ONE * 0.001, "同じ所を続けて撃たない")


func test_連射の武器は敵がいなくても続けて撃つ():
	var stage := _stage([{"range": 200, "burst": 3}])

	_run(stage, BEAT * 2 - 0.05)

	assert_eq(stage.take_events().count("shoot"), 3)


func test_近接の武器は敵がいなくても空振りする():
	var stage := _stage([{"range": 80, "skill": "strike"}])

	_run(stage, BEAT + 0.05)

	assert_eq(stage.take_events().count("strike"), 1)


func test_武器がなければ基本の攻撃をする():
	var stage := _stage([])
	_target(stage, 150)

	assert_eq(_run(stage, 1.5).map(func(h): return roundi(h["damage"])), [10])


func test_武器のライフスティールで回復する():
	var stage := _stage([{"life_steal": 50}])
	stage.player_hp = 50.0
	_target(stage, 150)

	_run(stage, 1.5)

	assert_almost_eq(stage.player_hp, 55.0, 0.01)


func test_衝撃波は武器のダメージで決まる():
	var stage := _stage([{"damage": 40}])
	var enemy := _target(stage, 150)

	stage._burst(enemy.position, 50)

	assert_almost_eq(stage.take_hits()[0]["damage"], 20.0, 0.01)


func test_攻撃速度を上げても武器のスキルを撃つ間隔は変わらない():
	var stage := _stage([{}], [_flat("speed", 100)])
	_target(stage, 100)

	_run(stage, 2.05)

	assert_eq(stage.take_events().count("shoot"), 2, "曲の拍に合わせるので固定")


func _pushed(weapon: Dictionary, effects := [], resistance := 0.0) -> float:
	var stage := _stage([weapon], effects)
	var enemy := _target(stage, 150)
	enemy.knockback_resistance = resistance
	var before := enemy.position
	_run(stage, 1.9)
	assert_almost_eq(enemy.position.y, before.y, 0.01, "弾の向きに押される")
	return enemy.position.x - before.x


func test_当たった敵は武器のノックバックの分だけ弾の向きに押される():
	assert_almost_eq(_pushed({"knockback": 10}), 10 * Stage.KNOCKBACK_DISTANCE, 0.5)
	assert_almost_eq(_pushed({}), 0.0, 0.01)


func test_ノックバックのステータスは武器の値に加わり敵の耐性で減る():
	assert_almost_eq(_pushed({"knockback": 10}, [_flat("knockback", 5)]), 15 * Stage.KNOCKBACK_DISTANCE, 0.5)
	assert_almost_eq(_pushed({"knockback": 10}, [], 0.8), 2 * Stage.KNOCKBACK_DISTANCE, 0.5)
	assert_eq(_pushed({"knockback": 10}, [], 1.0), 0.0)


func test_続けて当てても押される距離には上限があり戦場の外には出ない():
	var stage := _stage([{"knockback": 1000}])
	var enemy := _target(stage, 150)
	var before := enemy.position.x
	_run(stage, 1.9)
	assert_lte(enemy.position.x - before, Stage.KNOCKBACK_LIMIT + 0.01)

	enemy.position.x = Stage.ARENA_SIZE.x - enemy.radius - 1.0
	enemy.push = Vector2(100, 0)
	_run(stage, 0.3)
	assert_lte(enemy.position.x, Stage.ARENA_SIZE.x - enemy.radius + 0.01)


func test_重い敵ほどノックバックに強い():
	assert_eq(StageEnemy.new(Vector2.ZERO, "chaser").knockback_resistance, 0.0)
	assert_gt(StageEnemy.new(Vector2.ZERO, "charger").knockback_resistance, 0.5)


func test_武器の向きは撃った向きのまま変えない():
	var stage := _stage([{"damage": 10, "range": 400}])
	var enemy := _target(stage, 0)
	enemy.position = stage.player_position + Vector2(0, -300)
	_run(stage, BEAT + 0.05)
	var shot: Vector2 = stage.projectiles[0].velocity.normalized()

	# 敵が動いても、次に撃つまでは弓を矢の向き（弓と垂直）から動かさない
	enemy.position = stage.player_position + Vector2(300, 0)
	_run(stage, 0.1)

	assert_almost_eq(stage.weapon_aims[0], shot, Vector2.ONE * 0.001)


func test_撃つときは自分と武器と敵が一直線に並ぶ():
	var stage := _stage([{"damage": 10, "range": 400}])
	var enemy := _target(stage, 0)
	enemy.position = stage.player_position + Vector2(-120, -200)

	_run(stage, BEAT + 0.05)

	var to_enemy := stage.player_position.direction_to(enemy.position)
	var to_weapon := stage.player_position.direction_to(stage.weapon_position(0))
	assert_almost_eq(to_weapon, to_enemy, Vector2.ONE * 0.01, "武器は自分から敵の方へ離れた所にある")
	assert_almost_eq(stage.player_position.distance_to(stage.weapon_position(0)), Stage.WEAPON_DISTANCE, 0.01)
	assert_almost_eq(stage.projectiles[0].velocity.normalized(), to_enemy, Vector2.ONE * 0.01, "矢も同じ線の上を飛ぶ")


func test_撃つ前の武器は自分の右にある():
	var stage := _stage([{"damage": 10}])

	assert_gt(stage.weapon_position(0).x, stage.player_position.x)


func test_武器は届く範囲のいちばん近い敵の方を向き撃った時刻を残す():
	var stage := _stage([{"damage": 10, "range": 400}])
	var far := _target(stage, 0)
	far.position = stage.player_position + Vector2(0, -300)

	_run(stage, 1.05)

	assert_almost_eq(stage.weapon_aims[0].angle(), stage.weapon_position(0).direction_to(far.position).angle(), 0.05)
	assert_almost_eq(stage.weapon_fired_at[0], 1.0, 0.02)


func test_ストライクの武器は弾を出さず射程内のいちばん近い敵をすぐに打つ():
	var stage := _stage([{"damage": 12, "skill": "strike", "range": 200}])
	var near := _target(stage, 150)
	var far := _target(stage, 190)

	_run(stage, 1.02)

	assert_eq(stage.projectiles.size(), 0)
	assert_almost_eq(100000.0 - near.hp, 12.0, 0.01)
	assert_eq(far.hp, 100000.0)
	assert_almost_eq(stage.weapon_fired_at[0], 1.0, 0.02)


func test_ストライクは射程の外の敵は打たない():
	var stage := _stage([{"damage": 12, "skill": "strike", "range": 100}])
	var enemy := _target(stage, 160)

	_run(stage, 2.0)

	assert_eq(enemy.hp, 100000.0)


func test_ストライクは打った敵までの距離を残す():
	var stage := _stage([{"damage": 12, "skill": "strike", "range": 200}])
	_target(stage, 150)

	_run(stage, 1.02)

	assert_almost_eq(stage.weapon_reach[0], stage.weapon_position(0).distance_to(stage.player_position + Vector2(150, 0)), 0.5)


func test_ストライクの強化はストライクのダメージの倍率に足される():
	var stage := _stage([{"damage": 12, "skill": "strike", "range": 200}],
		[{"type": "skill_mod", "skill": "strike", "mod": "percent", "value": 50}])
	var enemy := _target(stage, 150)

	_run(stage, 1.02)

	assert_almost_eq(100000.0 - enemy.hp, 18.0, 0.01)


func test_射撃の強化は弾のダメージの倍率に足されストライクの強化は効かない():
	var stage := _stage([{"damage": 12, "skill": "shot", "range": 400}],
		[{"type": "skill_mod", "skill": "shot", "mod": "percent", "value": 25},
		{"type": "skill_mod", "skill": "strike", "mod": "percent", "value": 100}])
	var enemy := _target(stage, 100)

	_run(stage, 1.3)

	assert_almost_eq(100000.0 - enemy.hp, 15.0, 0.01)


## 撃った時刻（秒）。撃つ出来事が出たフレームのステージの時刻
func _shot_times(stage: Stage, seconds: float) -> Array[float]:
	var times: Array[float] = []
	for i in roundi(seconds * 120.0):
		stage.step(1.0 / 120.0, Vector2.ZERO)
		for event in stage.take_events():
			if event == "shoot":
				times.append(stage.time)
	return times


func test_3連射は1拍を3つに割った3連符で撃つ():
	var stage := _stage([{"burst": 3}])

	var times := _shot_times(stage, BEAT * 2 - 0.05)

	assert_eq(times.size(), 3)
	for i in times.size():
		assert_almost_eq(times[i], BEAT + BEAT / 3.0 * i, 1.0 / 120.0 + 0.0001, str(i))


func test_4連射は16分音符で撃ち2連射は8分音符で撃つ():
	var sixteenth := _shot_times(_stage([{"burst": 4}]), BEAT * 2 - 0.05)
	var eighth := _shot_times(_stage([{"burst": 2}]), BEAT * 2 - 0.05)

	assert_eq(sixteenth.size(), 4)
	assert_almost_eq(sixteenth[3] - sixteenth[0], BEAT * 3.0 / 4.0, 2.0 / 120.0)
	assert_eq(eighth.size(), 2)
	assert_almost_eq(eighth[1] - eighth[0], BEAT / 2.0, 2.0 / 120.0)


func test_連射の刻みは曲のBPMに合わせる():
	var stage := _stage([{"burst": 3}])
	stage.beat_grid = BeatGrid.new(120.0)

	var times := _shot_times(stage, 0.9)

	assert_eq(times.size(), 3)
	assert_almost_eq(times[2] - times[0], 0.5 * 2.0 / 3.0, 2.0 / 120.0, "BPM 120 の1拍 0.5 秒の3連符")


func test_連射の武器は1回の攻撃で決まった数の弾を少しずつ間を空けて撃つ():
	var stage := _stage([{"damage": 5, "burst": 3, "range": 400}])
	var enemy := _target(stage, 60)

	var first := _run(stage, 1.02)
	assert_eq(stage.projectiles.size() + first.size(), 1, "1発目だけ")
	_run(stage, 0.9)

	assert_almost_eq(100000.0 - enemy.hp, 15.0, 0.01, "3発とも当たる")


func test_連射の間に敵が倒れたら次の弾は別の敵を狙う():
	var stage := _stage([{"damage": 5, "burst": 2, "range": 400}])
	var first := _target(stage, 60)
	first.hp = 1.0
	var second := stage.spawn_enemy(stage.player_position + Vector2(0, 90))
	second.hp = 100000.0
	second.move_speed = 0.0
	second.attack = 0.0

	# 2発目は8分音符（半拍）あとに撃ち、届くまで待つ。次の拍（2秒）の前に止める
	_run(stage, 1.8)

	assert_almost_eq(100000.0 - second.hp, 5.0, 0.01)


func test_貫通するたびにダメージが決まった割合ずつ減る():
	var stage := _stage([{"damage": 10, "range": 400, "pierce": 2, "pierce_falloff": 30}])
	var targets := [_target(stage, 60), _target(stage, 90), _target(stage, 120)]

	_run(stage, 1.3)

	# 10 → 7 → 4.9（四捨五入して 5）
	assert_almost_eq(100000.0 - targets[0].hp, 10.0, 0.01)
	assert_almost_eq(100000.0 - targets[1].hp, 7.0, 0.01)
	assert_almost_eq(100000.0 - targets[2].hp, 5.0, 0.01)


func test_弾を広げる角度は武器ごとに変えられる():
	var stage := _stage([{"damage": 5, "range": 400, "projectile_count": 3, "spread": 20}])
	_target(stage, 200)

	_run(stage, 1.02)

	var angles := stage.projectiles.map(func(p: StageProjectile): return rad_to_deg(p.velocity.angle()))
	angles.sort()
	assert_almost_eq(angles[2] - angles[0], 40.0, 0.5)


# --- 剣（拍ごとに1回、回転斬りで射程内の敵すべてを薙ぐ） ---

const SWORD := {"damage": 6, "skill": "spin_slash", "range": 200}


func test_剣は拍ごとに1回射程内の敵すべてを薙ぐ():
	var stage := _stage([SWORD])
	var near := _target(stage, 100)
	var middle := _target(stage, 150)
	var outside := _target(stage, 260)

	_run(stage, BEAT + 0.9)

	assert_almost_eq(100000.0 - near.hp, 6.0, 0.01, "1拍に1回だけ")
	assert_almost_eq(100000.0 - middle.hp, 6.0, 0.01)
	assert_eq(outside.hp, 100000.0, "射程の外には当たらない")
	assert_eq(stage.projectiles.size(), 0)


func test_剣の薙ぎは届く範囲を演出用に記録する():
	var stage := _stage([SWORD])

	_run(stage, BEAT + 0.1)

	var slashes := stage.take_casts().filter(func(c): return c["skill"] == "spin_slash" and c.has("radius"))
	assert_eq(slashes.size(), 1)
	assert_almost_eq(float(slashes[0]["radius"]), 200.0, 0.01)