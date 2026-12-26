extends GutTest
## とげの壁と吹き飛ばし。とげの壁は、内側にだけとげの付いた板を1枚ずつ、原点（そのウェーブで最初に撃った位置）を
## 囲む輪の上に足していく（Brotato のエンジニアの設置物に倣う）。壁はウェーブの終わりまで残る。工学を伸ばすと一度に置く枚数が増える。
## 敵は板を越えられないが、板と板の隙間からは入ってこられる（プレイヤーは板も通れる）。
## 押されている敵が内側から板に当たると激突して大ダメージを受ける。吹き飛ばしは周りの敵を大きく押す。

const NO_WEAPON := {"damage": 10.0, "interval": 1000.0}
const NO_CRIT := {"type": "override", "stat": "crit_chance", "value": 0}
const R := Skills.THORN_WALL_RADIUS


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


## 原点の右（輪の1か所目）と左（2か所目）に壁を置いたステージ。スキルは撃たない
func _walled(count := 2) -> Stage:
	var stage := _stage([])
	stage.add_walls(count)
	return stage


func test_最初に撃つとその位置を原点にして輪の右に壁を1枚置く():
	var stage := _stage(["thorn_wall", "", "", ""])
	var origin := stage.player_position

	_run(stage, Stage.SKILL_INTERVAL + 0.05)

	assert_eq(stage.wall_origin, origin)
	assert_eq(stage.walls.size(), 1)
	assert_almost_eq(stage.walls[0]["position"].distance_to(origin + Vector2.RIGHT * R), 0.0, 0.01)
	assert_almost_eq(stage.walls[0]["normal"].distance_to(Vector2.RIGHT), 0.0, 0.001, "外向き")


func test_撃つたびに1枚ずつ向かい合う側から足し原点は最初の位置のまま():
	var stage := _stage(["thorn_wall", "", "", ""])
	var origin := stage.player_position
	_run(stage, Stage.SKILL_INTERVAL + 0.05)
	stage.player_position += Vector2(200, 100)

	_run(stage, Stage.SKILL_INTERVAL * 4)

	assert_eq(stage.wall_origin, origin)
	assert_eq(stage.walls.size(), 2)
	assert_almost_eq(stage.walls[1]["position"].distance_to(origin + Vector2.LEFT * R), 0.0, 0.01)


func test_輪の置き場所が全部埋まるとそれ以上増えずウェーブの間は残る():
	var stage := _stage(["thorn_wall"])

	_run(stage, Stage.SKILL_INTERVAL * (Skills.THORN_WALL_SLOTS + 4) + 0.05)
	assert_eq(stage.walls.size(), Skills.THORN_WALL_SLOTS)
	var directions := {}
	for wall in stage.walls:
		directions[Vector2i((wall["normal"] * 100).round())] = true
	assert_eq(directions.size(), Skills.THORN_WALL_SLOTS, "どれも違う場所")

	_run(stage, 10.0)
	assert_eq(stage.walls.size(), Skills.THORN_WALL_SLOTS)


func test_工学を伸ばすと一度に置く枚数が増える():
	var stage := _stage(["thorn_wall", "", "", ""], [{"type": "flat", "stat": "engineering", "value": Skills.ENGINEERING_PER_WALL}])

	_run(stage, Stage.SKILL_INTERVAL + 0.05)

	assert_eq(stage.walls.size(), 2)


func test_外の敵は板を越えられない():
	var stage := _walled()
	var enemy := _target(stage, Vector2(R + 80, 0), 80.0)

	_run(stage, 3.0)

	assert_almost_eq(enemy.position.x - stage.player_position.x, R + Skills.THORN_WALL_THICKNESS / 2.0 + enemy.radius, 1.0)


func test_板と板の隙間からは入ってこられる():
	var stage := _walled()
	var enemy := _target(stage, Vector2(0, -(R + 80)), 80.0)

	_run(stage, 3.0)

	assert_lt(enemy.position.distance_to(stage.player_position), Stage.PLAYER_RADIUS + enemy.radius + 1.0)


func test_プレイヤーは板を通れる():
	var stage := _walled()
	var start := stage.player_position

	_run(stage, 1.0, Vector2.RIGHT)

	assert_gt(stage.player_position.x - start.x, R + 20)


func test_押された敵が内側から板に当たると激突して大ダメージを受け板の所で止まる():
	var stage := _walled()
	var enemy := _target(stage, Vector2(60, 0))
	enemy.push = Vector2(200, 0)

	_run(stage, 0.5)

	assert_gte(_taken(enemy), float(Skills.DEFS["thorn_wall"]["damage"]["base"]), "激突のダメージ")
	assert_almost_eq(enemy.position.x - stage.player_position.x, R - Skills.THORN_WALL_THICKNESS / 2.0 - enemy.radius, 1.0)
	assert_eq(enemy.push, Vector2.ZERO, "勢いは壁で止まる")


func test_とげは内側にしかないので外から押し当てても激突しない():
	var stage := _walled()
	var enemy := _target(stage, Vector2(R + 60, 0))
	enemy.push = Vector2(-200, 0)

	_run(stage, 0.5)

	assert_eq(_taken(enemy), 0.0)
	assert_gt(enemy.position.x - stage.player_position.x, R, "外に止まる")


func test_押す勢いが弱ければ当たっても激突しない():
	var stage := _walled()
	var enemy := _target(stage, Vector2(R - Skills.THORN_WALL_THICKNESS / 2.0 - 14.0 - 2.0, 0))
	enemy.push = Vector2(Skills.CRASH_MIN_PUSH - 5.0, 0)

	_run(stage, 0.5)

	assert_eq(_taken(enemy), 0.0)


func test_激突は1回押されるごとに1回だけ():
	var stage := _walled()
	var enemy := _target(stage, Vector2(60, 0))
	enemy.push = Vector2(200, 0)
	_run(stage, 0.5)
	var once := _taken(enemy)

	_run(stage, 0.5)

	assert_eq(_taken(enemy), once)


func test_隙間に向けて押した敵は激突せずに抜ける():
	var stage := _walled()
	var enemy := _target(stage, Vector2(0, -60))
	enemy.push = Vector2(0, -200)

	_run(stage, 0.5)

	assert_eq(_taken(enemy), 0.0)
	assert_gt(stage.player_position.y - enemy.position.y, R)


func test_激突した位置を演出用に記録する():
	var stage := _walled()
	var enemy := _target(stage, Vector2(60, 0))
	enemy.push = Vector2(200, 0)

	_run(stage, 0.5)

	var crashes := stage.take_casts().filter(func(c: Dictionary): return c["skill"] == "thorn_wall")
	assert_eq(crashes.size(), 1)
	assert_almost_eq(crashes[0]["bursts"][0].distance_to(enemy.position), 0.0, 0.1)


func test_輪の半径はツリーで延ばせる():
	var stage := _stage(["thorn_wall", "", "", ""], [{"type": "skill_mod", "skill": "thorn_wall", "mod": "radius", "value": 30}])

	_run(stage, Stage.SKILL_INTERVAL + 0.05)

	assert_almost_eq(stage.walls[0]["position"].distance_to(stage.wall_origin), R + 30, 0.01)


func test_クリアすると壁は片付く():
	var stage := _walled()
	stage.time = stage.duration - 0.01

	_run(stage, 0.1)

	assert_eq(stage.walls.size(), 0)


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


func test_壁を置いてから輪の中の敵を吹き飛ばすと叩きつけて倒せる():
	var stage := _stage(["thorn_wall", "blast"])
	var enemy := stage.spawn_enemy(stage.player_position + Vector2(70, 0))
	enemy.move_speed = 0.0
	enemy.attack = 0.0

	_run(stage, Stage.SKILL_INTERVAL * 2 + 0.5)

	assert_false(stage.enemies.has(enemy), "雑魚は激突で倒れる")
	assert_eq(stage.kills, 1)
