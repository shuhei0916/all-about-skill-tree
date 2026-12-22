extends GutTest
## 手触りの演出に使う記録: 命中した時刻・倒した敵・プレイヤーが受けたダメージ・クリアで拾ったものの位置。

const NO_CRIT := {"type": "override", "stat": "crit_chance", "value": 0}


func _stage() -> Stage:
	var stage := Stage.new([NO_CRIT], 1)
	stage.spawning = false
	return stage


func _run(stage: Stage, seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		stage.step(1.0 / 60.0, Vector2.ZERO)


func test_弾が当たった敵は当たった時刻を覚える():
	var stage := _stage()
	var enemy := stage.spawn_enemy(stage.player_position + Vector2(150, 0))
	enemy.hp = 1000.0
	enemy.move_speed = 0.0
	assert_lt(enemy.hit_at, 0.0)

	_run(stage, 1.5)

	assert_between(enemy.hit_at, 1.0, 1.5)


func test_倒した敵の位置と種類と大きさを取り出せる():
	var stage := _stage()
	var enemy := stage.spawn_enemy(stage.player_position + Vector2(150, 0), "charger")
	enemy.hp = 1.0
	enemy.move_speed = 0.0

	_run(stage, 1.5)
	var deaths: Array[Dictionary] = stage.take_deaths()

	assert_eq(deaths.size(), 1)
	assert_eq(deaths[0]["kind"], "charger")
	assert_eq(deaths[0]["radius"], enemy.radius)
	assert_almost_eq(deaths[0]["position"].x, enemy.position.x, 0.01)
	assert_eq(stage.take_deaths().size(), 0, "取り出したら空になる")


func test_プレイヤーが受けたダメージの量を取り出せる():
	var stage := _stage()
	var enemy := stage.spawn_enemy(stage.player_position)
	enemy.attack = 3.0

	_run(stage, 0.1)
	var hurts: Array[float] = stage.take_hurts()

	assert_eq(hurts.size(), 1)
	assert_almost_eq(hurts[0], 3.0, 0.01)
	assert_gte(stage.player_hit_at, 0.0)


func test_クリアしたときに拾った落とし物の位置を残す():
	var stage := _stage()
	stage.coins.append(Vector2(100, 100))
	stage.drops.append(StageDrop.new(Vector2(200, 100), ItemGenerator.create("wand", "common")))
	stage.time = stage.duration - 0.01

	_run(stage, 0.05)

	assert_eq(stage.state, Stage.State.CLEARED)
	assert_eq(stage.collected, [Vector2(100, 100), Vector2(200, 100)])
