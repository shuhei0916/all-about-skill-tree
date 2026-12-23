extends GutTest
## 2つの武器で戦う: 武器ごとに別々に狙って撃ち、武器の値はその武器の弾だけに効く。

const NO_CRIT := {"type": "override", "stat": "crit_chance", "value": 0}


func _flat(stat: String, value: float) -> Dictionary:
	return {"type": "flat", "stat": stat, "value": value}


func _stage(weapons: Array, effects := []) -> Stage:
	var stage := Stage.new([NO_CRIT] + effects, 1, 1, null, weapons)
	stage.spawning = false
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


func test_武器のダメージはその武器の弾だけに効く():
	var stage := _stage([{"damage": 15}, {"damage": 30}])
	_target(stage, 150)

	var damages := _run(stage, 1.9).map(func(h): return roundi(h["damage"]))

	damages.sort()
	assert_eq(damages, [15, 30])


func test_武器ごとの攻撃間隔で別々に撃つ():
	var stage := _stage([{}, {"interval": 0.4}])
	_target(stage, 100)

	_run(stage, 2.05)

	assert_eq(stage.take_events().count("shoot"), 2 + 5)


func test_射程の短い武器は届くまで撃たず長い武器だけが撃つ():
	var stage := _stage([{"range": 200}, {"range": 400}])
	_target(stage, 350)

	_run(stage, 1.05)

	assert_eq(stage.take_events().count("shoot"), 1)
	assert_eq(stage.attack_range(), 400.0, "表示する射程は長いほう")


func test_全体の効果はどちらの武器にも効く():
	var stage := _stage([{}, {}], [_flat("attack", 70)])
	_target(stage, 150)

	assert_eq(_run(stage, 1.9).map(func(h): return roundi(h["damage"])), [17, 17])


func test_同時に撃っても弾が重ならないよう左右にずらして撃つ():
	var stage := _stage([{}, {}])
	_target(stage, 250)

	while stage.projectiles.is_empty():
		stage.step(1.0 / 60.0, Vector2.ZERO)

	assert_eq(stage.projectiles.size(), 2)
	assert_gt(stage.projectiles[0].position.distance_to(stage.projectiles[1].position), Stage.PROJECTILE_RADIUS * 2.0)


func test_武器がなければ基本の攻撃を1つだけする():
	var stage := _stage([])
	_target(stage, 150)

	assert_eq(_run(stage, 1.9).map(func(h): return roundi(h["damage"])), [10])


func test_武器ごとのライフスティールでその武器の弾だけが回復する():
	var stage := _stage([{"life_steal": 50}, {}])
	stage.player_hp = 50.0
	_target(stage, 150)

	_run(stage, 1.9)

	assert_almost_eq(stage.player_hp, 55.0, 0.01)


func test_衝撃波は強いほうの武器のダメージで決まる():
	var stage := _stage([{"damage": 15}, {"damage": 40}])
	var enemy := _target(stage, 150)

	stage._burst(enemy.position, 50)

	assert_almost_eq(stage.take_hits()[0]["damage"], 20.0, 0.01)


func test_攻撃速度は武器ごとの攻撃間隔を割合で縮める():
	var stage := _stage([{"interval": 2.0}], [_flat("speed", 100)])
	_target(stage, 100)

	_run(stage, 2.05)

	assert_eq(stage.take_events().count("shoot"), 2, "攻撃速度 +100% で2倍速く撃つ")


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


func test_武器は自分の左右の決まった位置にあり弾はそこから出る():
	var stage := _stage([{"damage": 10}, {"damage": 10}])
	_target(stage, 150)

	var left: Vector2 = stage.weapon_position(0)
	var right: Vector2 = stage.weapon_position(1)
	assert_almost_eq(left.distance_to(stage.player_position), Stage.WEAPON_DISTANCE, 0.01)
	assert_lt(left.x, stage.player_position.x)
	assert_gt(right.x, stage.player_position.x)
	_run(stage, 1.05)
	var origins := stage.projectiles.map(func(p: StageProjectile): return p.position.y)
	assert_eq(origins.size(), 2)
	assert_almost_eq(stage.projectiles[0].position.y, left.y, 1.0)


func test_武器が1つなら自分の右にある():
	var stage := _stage([{"damage": 10}])

	assert_gt(stage.weapon_position(0).x, stage.player_position.x)


func test_武器はそれぞれ届く範囲のいちばん近い敵の方を向き撃った時刻を残す():
	var stage := _stage([{"damage": 10, "range": 400}, {"damage": 10, "range": 100}])
	var far := _target(stage, 0)
	far.position = stage.player_position + Vector2(0, -300)

	_run(stage, 1.05)

	assert_almost_eq(stage.weapon_aims[0].angle(), stage.weapon_position(0).direction_to(far.position).angle(), 0.05)
	assert_eq(stage.weapon_aims[1], Vector2.RIGHT, "届く敵がいなければ向きは変えない")
	assert_almost_eq(stage.weapon_fired_at[0], 1.0, 0.02)
	assert_lt(stage.weapon_fired_at[1], 0.0, "撃っていない")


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


func test_射撃の強化は弾のダメージの倍率に足され別の武器のスキルには効かない():
	var stage := _stage([{"damage": 12, "skill": "shot", "range": 400}],
		[{"type": "skill_mod", "skill": "shot", "mod": "percent", "value": 25},
		{"type": "skill_mod", "skill": "strike", "mod": "percent", "value": 100}])
	var enemy := _target(stage, 100)

	_run(stage, 1.3)

	assert_almost_eq(100000.0 - enemy.hp, 15.0, 0.01)


func test_連射の武器は1回の攻撃で決まった数の弾を少しずつ間を空けて撃つ():
	var stage := _stage([{"damage": 5, "interval": 2.0, "burst": 3, "range": 400}])
	var enemy := _target(stage, 60)

	var first := _run(stage, 2.02)
	assert_eq(stage.projectiles.size() + first.size(), 1, "1発目だけ")
	_run(stage, 0.4)

	assert_almost_eq(100000.0 - enemy.hp, 15.0, 0.01, "3発とも当たる")


func test_連射の間に敵が倒れたら次の弾は別の敵を狙う():
	var stage := _stage([{"damage": 5, "interval": 2.0, "burst": 2, "range": 400}])
	var first := _target(stage, 60)
	first.hp = 1.0
	var second := stage.spawn_enemy(stage.player_position + Vector2(0, 90))
	second.hp = 100000.0
	second.move_speed = 0.0
	second.attack = 0.0

	_run(stage, 2.5)

	assert_almost_eq(100000.0 - second.hp, 5.0, 0.01)


func test_貫通するたびにダメージが決まった割合ずつ減る():
	var stage := _stage([{"damage": 10, "interval": 1.0, "range": 400, "pierce": 2, "pierce_falloff": 30}])
	var targets := [_target(stage, 60), _target(stage, 90), _target(stage, 120)]

	_run(stage, 1.3)

	# 10 → 7 → 4.9（四捨五入して 5）
	assert_almost_eq(100000.0 - targets[0].hp, 10.0, 0.01)
	assert_almost_eq(100000.0 - targets[1].hp, 7.0, 0.01)
	assert_almost_eq(100000.0 - targets[2].hp, 5.0, 0.01)


func test_弾を広げる角度は武器ごとに変えられる():
	var stage := _stage([{"damage": 5, "interval": 1.0, "range": 400, "projectile_count": 3, "spread": 20}])
	_target(stage, 200)

	_run(stage, 1.02)

	var angles := stage.projectiles.map(func(p: StageProjectile): return rad_to_deg(p.velocity.angle()))
	angles.sort()
	assert_almost_eq(angles[2] - angles[0], 40.0, 0.5)
