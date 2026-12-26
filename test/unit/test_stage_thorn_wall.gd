extends GutTest
## とげの壁と吹き飛ばし。とげの壁は自分を囲む輪を置き、敵は輪を越えられない（プレイヤーは通れる）。
## 押されている敵が輪に当たると激突して大ダメージを受ける。吹き飛ばしは周りの敵を大きく押す。
## 壁を置いてから輪の中の敵を吹き飛ばすと、輪に叩きつけて倒せる。

const NO_WEAPON := {"damage": 10.0, "interval": 1000.0}
const NO_CRIT := {"type": "override", "stat": "crit_chance", "value": 0}


func _stage(skills: Array, effects := []) -> Stage:
	var stage := Stage.new([NO_CRIT] + effects, 1, 1, null, [NO_WEAPON])
	stage.spawning = false
	stage.skills.assign(skills)
	stage.beat_grid = BeatGrid.new(Stage.DEFAULT_BPM, Stage.SKILL_INTERVAL)
	return stage


## 攻撃してこない的を、プレイヤーから offset の所に置く
func _target(stage: Stage, offset: Vector2, speed := 0.0) -> StageEnemy:
	var enemy := stage.spawn_enemy(stage.player_position + offset)
	enemy.hp = 100000.0
	enemy.move_speed = speed
	enemy.attack = 0.0
	return enemy


func _run(stage: Stage, seconds: float, move := Vector2.ZERO) -> void:
	for i in roundi(seconds * 60.0):
		stage.step(1.0 / 60.0, move)


func _taken(enemy: StageEnemy) -> float:
	return 100000.0 - enemy.hp


func test_とげの壁を撃つとプレイヤーを中心に輪が置かれる():
	var stage := _stage(["thorn_wall"])
	var center := stage.player_position

	_run(stage, Stage.SKILL_INTERVAL + 0.05)

	assert_eq(stage.walls.size(), 1)
	assert_eq(stage.walls[0]["center"], center)
	assert_eq(stage.walls[0]["radius"], Skills.THORN_WALL_RADIUS)


func test_撃ち直すと前の輪は消えて今の位置に置き直す():
	var stage := _stage(["thorn_wall", ""])
	_run(stage, Stage.SKILL_INTERVAL + 0.05)
	stage.player_position += Vector2(200, 0)
	var moved := stage.player_position

	_run(stage, Stage.SKILL_INTERVAL * 2)

	assert_eq(stage.walls.size(), 1)
	assert_eq(stage.walls[0]["center"], moved)


func test_輪は決まった時間で消える():
	var stage := _stage(["thorn_wall", "", "", "", "", "", "", "", "", "", "", "", "", "", "", ""])
	_run(stage, Stage.SKILL_INTERVAL + 0.05)

	_run(stage, Skills.THORN_WALL_DURATION - 0.1)
	assert_eq(stage.walls.size(), 1, "まだ残っている")
	_run(stage, 0.2)
	assert_eq(stage.walls.size(), 0)


func test_外の敵は輪を越えて入れない():
	var stage := _stage(["thorn_wall"])
	var enemy := _target(stage, Vector2(Skills.THORN_WALL_RADIUS + 60, 0), 80.0)

	_run(stage, 3.0)

	var distance := enemy.position.distance_to(stage.player_position)
	assert_almost_eq(distance, Skills.THORN_WALL_RADIUS + enemy.radius, 1.0, "輪の外側で止まる")


func test_中の敵は輪を越えて出られない():
	var stage := _stage([])
	stage.walls.append({"center": stage.player_position, "radius": 100.0, "time_left": 10.0})
	var enemy := _target(stage, Vector2(50, 0))
	enemy.statuses["blind"] = 100.0
	enemy.move_speed = 200.0

	for i in 300:
		stage.step(1.0 / 60.0, Vector2.ZERO)
		assert_lte(enemy.position.distance_to(stage.player_position), 100.0 - enemy.radius + 0.01)


func test_プレイヤーは輪を自由に通れる():
	var stage := _stage([])
	var start := stage.player_position
	stage.walls.append({"center": start, "radius": 100.0, "time_left": 10.0})

	_run(stage, 1.0, Vector2.RIGHT)

	assert_gt(stage.player_position.distance_to(start), 100.0)


func test_押された敵が輪に当たると激突して大ダメージを受け輪の所で止まる():
	var stage := _stage([])
	stage.walls.append({"center": stage.player_position, "radius": 120.0, "time_left": 10.0})
	var enemy := _target(stage, Vector2(60, 0))
	enemy.push = Vector2(200, 0)

	_run(stage, 0.5)

	assert_gte(_taken(enemy), Skills.DEFS["thorn_wall"]["damage"]["base"], "激突のダメージ")
	assert_almost_eq(enemy.position.distance_to(stage.player_position), 120.0 - enemy.radius, 1.0)
	assert_eq(enemy.push, Vector2.ZERO, "勢いは壁で止まる")


func test_押す勢いが弱ければ当たっても激突しない():
	var stage := _stage([])
	stage.walls.append({"center": stage.player_position, "radius": 120.0, "time_left": 10.0})
	var enemy := _target(stage, Vector2(120.0 - 14.0 - 2.0, 0))
	enemy.push = Vector2(Skills.CRASH_MIN_PUSH - 5.0, 0)

	_run(stage, 0.5)

	assert_eq(_taken(enemy), 0.0)


func test_激突は1回押されるごとに1回だけ():
	var stage := _stage([])
	stage.walls.append({"center": stage.player_position, "radius": 120.0, "time_left": 10.0})
	var enemy := _target(stage, Vector2(60, 0))
	enemy.push = Vector2(200, 0)
	_run(stage, 0.5)
	var once := _taken(enemy)

	_run(stage, 0.5)

	assert_eq(_taken(enemy), once)


func test_吹き飛ばしは周りの敵を武器のノックバックの上限より遠くへ押す():
	var stage := _stage(["blast"])
	var enemy := _target(stage, Vector2(60, 0))

	_run(stage, Stage.SKILL_INTERVAL + 1.0)

	assert_gt(_taken(enemy), 0.0)
	assert_gt(enemy.position.x - (stage.player_position.x + 60), Stage.KNOCKBACK_LIMIT, "押す向きはプレイヤーから離れる向き")


func test_吹き飛ばしの範囲の外の敵は押されない():
	var stage := _stage(["blast"])
	var far := _target(stage, Vector2(Skills.BLAST_RADIUS + 60, 0))
	var start := far.position

	_run(stage, Stage.SKILL_INTERVAL + 0.5)

	assert_eq(far.position, start)
	assert_eq(_taken(far), 0.0)


func test_押されにくい敵は吹き飛ばしでもそのぶん押されにくい():
	# 押されにくい敵は範囲に残るので、1回だけ撃つ
	var stage := _stage(["blast", "", "", ""])
	var light := _target(stage, Vector2(0, 60))
	var heavy := _target(stage, Vector2(0, -60))
	heavy.knockback_resistance = 0.8

	_run(stage, Stage.SKILL_INTERVAL + 1.0)

	var light_moved := light.position.y - (stage.player_position.y + 60)
	var heavy_moved := (stage.player_position.y - 60) - heavy.position.y
	assert_almost_eq(heavy_moved, light_moved * 0.2, 2.0)


func test_吹き飛ばしの押す距離はツリーで延ばせる():
	var plain := _stage(["blast"])
	var plain_enemy := _target(plain, Vector2(60, 0))
	var strong := _stage(["blast"], [{"type": "skill_mod", "skill": "blast", "mod": "push", "value": 40}])
	var strong_enemy := _target(strong, Vector2(60, 0))

	_run(plain, Stage.SKILL_INTERVAL + 1.0)
	_run(strong, Stage.SKILL_INTERVAL + 1.0)

	assert_almost_eq(strong_enemy.position.x - plain_enemy.position.x, 40.0, 1.0)


func test_とげの壁の範囲と時間はツリーで延ばせる():
	var stage := _stage(["thorn_wall"], [
		{"type": "skill_mod", "skill": "thorn_wall", "mod": "radius", "value": 30},
		{"type": "skill_mod", "skill": "thorn_wall", "mod": "duration", "value": 10}])

	_run(stage, Stage.SKILL_INTERVAL + 0.05)

	assert_eq(stage.walls[0]["radius"], Skills.THORN_WALL_RADIUS + 30)
	assert_almost_eq(stage.walls[0]["time_left"], Skills.THORN_WALL_DURATION + 1.0, 0.1)


func test_壁を置いてから輪の中の敵を吹き飛ばすと叩きつけて倒せる():
	var stage := _stage(["thorn_wall", "blast"])
	var enemy := stage.spawn_enemy(stage.player_position + Vector2(70, 0))
	enemy.move_speed = 0.0
	enemy.attack = 0.0

	_run(stage, Stage.SKILL_INTERVAL * 2 + 0.5)

	assert_false(stage.enemies.has(enemy), "雑魚は激突で倒れる")
	assert_eq(stage.kills, 1)


func test_激突した位置を演出用に記録する():
	var stage := _stage([])
	stage.walls.append({"center": stage.player_position, "radius": 120.0, "time_left": 10.0})
	var enemy := _target(stage, Vector2(60, 0))
	enemy.push = Vector2(200, 0)

	_run(stage, 0.5)

	var crashes := stage.take_casts().filter(func(c: Dictionary): return c["skill"] == "thorn_wall")
	assert_eq(crashes.size(), 1)
	assert_almost_eq(crashes[0]["bursts"][0].distance_to(enemy.position), 0.0, 0.1)
