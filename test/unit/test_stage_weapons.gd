extends GutTest
## 2つの武器で戦う: 武器ごとに別々に狙って撃ち、武器の効果はその武器の弾だけに効く。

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


func test_武器の攻撃力はその武器の弾だけに効く():
	var stage := _stage([[_flat("attack", 5)], [_flat("attack", 20)]])
	_target(stage, 150)

	var damages := _run(stage, 1.9).map(func(h): return roundi(h["damage"]))

	damages.sort()
	assert_eq(damages, [15, 30])


func test_武器ごとの素早さで別々に撃つ():
	var stage := _stage([[], [_flat("speed", 20)]])
	_target(stage, 100)

	_run(stage, 2.05)

	assert_eq(stage.take_events().count("shoot"), 2 + 6)


func test_射程の短い武器は届くまで撃たず長い武器だけが撃つ():
	var stage := _stage([[_flat("range", -100)], [_flat("range", 100)]])
	_target(stage, 350)

	_run(stage, 1.05)

	assert_eq(stage.take_events().count("shoot"), 1)
	assert_eq(stage.attack_range(), 400.0, "表示する射程は長いほう")


func test_全体の効果はどちらの武器にも効く():
	var stage := _stage([[], []], [_flat("attack", 7)])
	_target(stage, 150)

	assert_eq(_run(stage, 1.9).map(func(h): return roundi(h["damage"])), [17, 17])


func test_同時に撃っても弾が重ならないよう左右にずらして撃つ():
	var stage := _stage([[], []])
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
	var stage := _stage([[_flat("life_steal", 50)], []])
	stage.player_hp = 50.0
	_target(stage, 150)

	_run(stage, 1.9)

	assert_almost_eq(stage.player_hp, 55.0, 0.01)


func test_衝撃波は強いほうの武器のダメージで決まる():
	var stage := _stage([[_flat("attack", 5)], [_flat("attack", 30)]])
	var enemy := _target(stage, 150)

	stage._burst(enemy.position, 50)

	assert_almost_eq(stage.take_hits()[0]["damage"], 20.0, 0.01)
