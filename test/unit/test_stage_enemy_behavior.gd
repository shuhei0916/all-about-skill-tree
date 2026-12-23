extends GutTest
## 敵どうしの押し合い、状態異常による動きの変化、敵の種類、湧き方。

const NO_CRIT := {"type": "more", "stat": "crit_chance", "value": -100}


func _stage(number := 1) -> Stage:
	var stage := Stage.new([NO_CRIT], 1, number)
	stage.spawning = false
	# 敵の動きだけを見る。プレイヤーの弾で押さない
	stage.skills.clear()
	stage.duration = 1000.0
	return stage


# 倒れず攻撃しない敵
func _dummy(stage: Stage, offset: Vector2, kind := "chaser") -> StageEnemy:
	var enemy := stage.spawn_enemy(stage.player_position + offset, kind)
	enemy.hp = 100000.0
	enemy.max_hp = enemy.hp
	enemy.attack = 0.0
	return enemy


func _run(stage: Stage, seconds: float, move := Vector2.ZERO) -> void:
	for i in roundi(seconds / 0.05):
		stage.step(0.05, move)


# --- 敵どうしの押し合い ---

func test_重なった敵どうしは押し合って離れる():
	var stage := _stage()
	var a := _dummy(stage, Vector2(-300, 0))
	var b := _dummy(stage, Vector2(-300, 4))
	a.move_speed = 0.0
	b.move_speed = 0.0

	_run(stage, 1.0)

	assert_gt(a.position.distance_to(b.position), (a.radius + b.radius) * 0.9)


func test_まったく同じ位置に重なった敵も離れる():
	var stage := _stage()
	var a := _dummy(stage, Vector2(-300, 0))
	var b := _dummy(stage, Vector2(-300, 0))
	a.move_speed = 0.0
	b.move_speed = 0.0

	_run(stage, 1.0)

	assert_gt(a.position.distance_to(b.position), (a.radius + b.radius) * 0.9)


func test_離れている敵は押し合わない():
	var stage := _stage()
	var a := _dummy(stage, Vector2(-300, 0))
	var b := _dummy(stage, Vector2(-300, 100))
	a.move_speed = 0.0
	b.move_speed = 0.0
	var a_start := a.position

	_run(stage, 1.0)

	assert_eq(a.position, a_start)


# --- 状態異常による動きの変化 ---

func test_盲目の敵はプレイヤーを見失いうろうろする():
	var normal := _stage()
	var blinded := _stage()
	var chaser := _dummy(normal, Vector2(-300, 0))
	var lost := _dummy(blinded, Vector2(-300, 0))
	lost.statuses["blind"] = 1000.0
	var lost_start := lost.position

	_run(normal, 2.0)
	_run(blinded, 2.0)

	var approached := 300.0 - normal.player_position.distance_to(chaser.position)
	var lost_approached := 300.0 - blinded.player_position.distance_to(lost.position)
	assert_almost_eq(approached, chaser.move_speed * 2.0, 1.0)
	assert_ne(lost.position, lost_start, "止まってはいない")
	assert_lt(lost_approached, approached * 0.6, "まっすぐは向かってこない")


func test_盲目の敵はうろつく向きをときどき変える():
	var stage := _stage()
	var lost := _dummy(stage, Vector2(-300, 0))
	lost.statuses["blind"] = 1000.0
	var directions := {}

	for i in 60:
		var before := lost.position
		stage.step(0.05, Vector2.ZERO)
		directions[before.direction_to(lost.position).snapped(Vector2(0.01, 0.01))] = true

	assert_gt(directions.size(), 1)


func test_毒の敵は動きが鈍る():
	var stage := _stage()
	var enemy := _dummy(stage, Vector2(-300, 0))
	enemy.statuses["poison"] = 1000.0
	enemy.poison_dps = 0.0
	var start := enemy.position

	_run(stage, 1.0)

	assert_almost_eq(start.distance_to(enemy.position), enemy.move_speed * Stage.POISON_SLOW, 1.0)


# --- 突進する敵 ---

func test_突進する敵は近づくと溜めてから一気に突っ込む():
	var stage := _stage()
	var charger := _dummy(stage, Vector2(-200, 0), "charger")
	var start := charger.position

	_run(stage, Stage.CHARGE_WINDUP - 0.1)
	assert_eq(charger.position, start, "溜めている間は止まる")
	assert_eq(stage.take_events(), ["charge"])

	_run(stage, 0.2)
	assert_gt(start.distance_to(charger.position), charger.move_speed * Stage.CHARGE_WINDUP, "普段よりずっと速い")


func test_突進は溜めはじめたときの向きにまっすぐ進む():
	var stage := _stage()
	var charger := _dummy(stage, Vector2(-200, 0), "charger")

	_run(stage, Stage.CHARGE_WINDUP - 0.1)
	# 溜めている間にプレイヤーが動いても、突進の向きは変わらない
	stage.player_position += Vector2(0, 150)
	_run(stage, 0.3)

	assert_almost_eq(charger.position.y, Stage.ARENA_SIZE.y / 2.0, 0.5)


func test_突進する敵は遠いうちはふつうに近づく():
	var stage := _stage()
	var charger := _dummy(stage, Vector2(-500, 0), "charger")
	var start := charger.position

	_run(stage, 1.0)

	assert_almost_eq(start.distance_to(charger.position), charger.move_speed, 1.0)
	assert_eq(stage.take_events(), [])


# --- 弾を撃つ敵 ---

func test_弾を撃つ敵は間合いを保ってプレイヤーに向けて弾を撃つ():
	var stage := _stage()
	var shooter := _dummy(stage, Vector2(-Stage.SHOOTER_DISTANCE, 0), "shooter")
	var start := shooter.position

	_run(stage, Stage.SHOOT_INTERVAL + 0.1)

	assert_almost_eq(shooter.position.x, start.x, 1.0, "ちょうどよい間合いなら動かない")
	assert_eq(stage.enemy_projectiles.size(), 1)
	if stage.enemy_projectiles.size() == 1:
		assert_gt(stage.enemy_projectiles[0].velocity.x, 0.0, "プレイヤーの方へ飛ぶ")
	assert_true(stage.take_events().has("enemy_shoot"))


func test_弾を撃つ敵は近づかれると離れる():
	var stage := _stage()
	var shooter := _dummy(stage, Vector2(-100, 0), "shooter")

	_run(stage, 0.5)

	assert_gt(stage.player_position.distance_to(shooter.position), 100.0)


func test_敵の弾に当たるとダメージを受けて弾は消える():
	var stage := _stage()
	var shooter := _dummy(stage, Vector2(-Stage.SHOOTER_DISTANCE, 0), "shooter")
	shooter.attack = 10.0

	_run(stage, Stage.SHOOT_INTERVAL + Stage.SHOOTER_DISTANCE / Stage.ENEMY_PROJECTILE_SPEED + 0.2)

	assert_almost_eq(stage.player_hp, stage.player_max_hp - 10.0, 0.01)
	assert_eq(stage.enemy_projectiles.size(), 0)


func test_敵の弾はよければ当たらず遠くまで飛ぶと消える():
	var stage := _stage()
	var shooter := _dummy(stage, Vector2(-Stage.SHOOTER_DISTANCE, 0), "shooter")
	shooter.attack = 10.0

	_run(stage, Stage.SHOOT_INTERVAL + 0.05)
	stage.enemies.erase(shooter)
	# 横に逃げて弾をかわす
	_run(stage, 1.0, Vector2.DOWN)
	assert_eq(stage.enemy_projectiles.size(), 1, "まだ飛んでいる")
	_run(stage, 3.0)

	assert_eq(stage.player_hp, stage.player_max_hp)
	assert_eq(stage.enemy_projectiles.size(), 0)


func test_盲目の敵は突進も射撃もしない():
	var stage := _stage()
	var charger := _dummy(stage, Vector2(-200, 0), "charger")
	var shooter := _dummy(stage, Vector2(0, -Stage.SHOOTER_DISTANCE), "shooter")
	charger.statuses["blind"] = 1000.0
	shooter.statuses["blind"] = 1000.0

	_run(stage, 4.0)

	var events := stage.take_events()
	assert_false(events.has("charge"))
	assert_false(events.has("enemy_shoot"))
	assert_eq(stage.enemy_projectiles.size(), 0)


# --- 敵の種類の出方 ---

func test_序盤は追いかけてくる敵だけで中盤から突進と射撃の敵が加わる():
	assert_eq(Stage.kind_weights(1).keys(), ["chaser"])
	assert_eq(Stage.kind_weights(Stage.CHARGER_FROM - 1).keys(), ["chaser"])
	assert_true(Stage.kind_weights(Stage.CHARGER_FROM).has("charger"))
	assert_false(Stage.kind_weights(Stage.CHARGER_FROM).has("shooter"))
	assert_true(Stage.kind_weights(Stage.SHOOTER_FROM).has("shooter"))


func test_後のウェーブほど追いかけてくる敵以外の割合が増える():
	var mid := Stage.kind_weights(Stage.SHOOTER_FROM)
	var last := Stage.kind_weights(StageRoute.LENGTH)

	assert_gt(last["charger"] / last["chaser"], mid["charger"] / mid["chaser"])


func test_湧く敵は重みに応じた種類になる():
	var stage := Stage.new([], 3, StageRoute.LENGTH)
	stage.duration = 1000.0
	var kinds := {}
	for i in 1000:
		stage.step(0.1, Vector2.ZERO)
		for enemy in stage.enemies:
			kinds[enemy.kind] = true
		stage.enemies.clear()

	assert_eq(kinds.keys().size(), 3, "湧いた種類: %s" % [kinds.keys()])


func test_種類ごとに強さが違う():
	var stage := _stage()
	var chaser := stage.spawn_enemy(Vector2.ZERO)
	var charger := stage.spawn_enemy(Vector2.ZERO, "charger")
	var shooter := stage.spawn_enemy(Vector2.ZERO, "shooter")

	assert_gt(charger.max_hp, chaser.max_hp)
	assert_lt(shooter.max_hp, chaser.max_hp)


# --- 湧き方 ---

func test_毎秒の湧く数はウェーブの終わりに向けて指数関数的に増える():
	var stage := Stage.new([], 1)
	var start := stage.spawn_rate(0.0)
	var middle := stage.spawn_rate(stage.duration / 2.0)
	var end := stage.spawn_rate(stage.duration)

	assert_almost_eq(end / start, Stage.SPAWN_RATE_END / Stage.SPAWN_RATE_START, 0.001)
	assert_almost_eq(middle / start, end / middle, 0.001, "同じ時間で同じ倍率だけ増える")


func test_必要DPMはウェーブ1を基準にウェーブごとに一定の倍率で増える():
	assert_almost_eq(Stage.required_dpm(1), Stage.REQUIRED_DPM_START, 0.001)
	for number in range(1, StageRoute.LENGTH):
		assert_almost_eq(Stage.required_dpm(number + 1) / Stage.required_dpm(number), Stage.REQUIRED_DPM_GROWTH, 0.0001)


func test_ウェーブの総HPは必要DPMでウェーブの時間だけ削れる量():
	for number in [1, 5, StageRoute.LENGTH]:
		var stage := Stage.new([], 1, number)
		assert_almost_eq(stage.expected_hp(stage.duration), Stage.required_dpm(number) / 60.0 * stage.duration, 0.01)


func test_毎秒の湧く数を積分すると予定の累計になる():
	var stage := Stage.new([], 1, 5)
	var sum := 0.0
	var steps := 2000
	for i in steps:
		sum += stage.spawn_rate(stage.duration * (i + 0.5) / steps) * stage.duration / steps

	assert_almost_eq(sum, stage.expected_spawns(stage.duration), 0.01)
	assert_almost_eq(stage.expected_spawns(0.0), 0.0, 0.0001)


func test_実際に湧いた数は予定の累計に沿う():
	# まとまりで湧くので、数の多いウェーブで形を見る
	var stage := Stage.new([], 1, 5)
	var half := stage.duration / 2.0
	_run_until(stage, half)
	var first_half := stage.spawned

	# まとまりで湧くので、予定より最大でまとまり1つ分（から1体引いた数）だけ先に湧く
	var ahead := Stage.GROUP_SIZE_MAX - 1
	assert_between(float(first_half), stage.expected_spawns(half) - 1.0, stage.expected_spawns(half) + ahead)
	_run_until(stage, stage.duration - 0.05)
	assert_between(float(stage.spawned), stage.expected_spawns(stage.duration - 0.05) - 1.0, stage.expected_spawns(stage.duration - 0.05) + ahead)
	assert_gt(stage.spawned - first_half, first_half * 2, "後半は前半よりずっと多く湧く")


func _run_until(stage: Stage, time: float) -> void:
	while stage.time < time - 0.0001:
		stage.step(0.05, Vector2.ZERO)
		# 倒されないよう、湧いた敵はすぐ片付ける（湧く数だけを見る）
		stage.enemies.clear()


func test_時間ごとの湧いた数と画面上の敵の数を記録する():
	var stage := Stage.new([], 1)
	stage.spawning = false
	stage.duration = 1000.0
	stage.spawn_enemy(Vector2(100, 100))
	_run(stage, 1.0)
	stage.spawn_enemy(Vector2(100, 700))
	_run(stage, 1.0)

	var last: Dictionary = stage.history[-1]
	assert_almost_eq(last["time"], 2.0, Stage.HISTORY_INTERVAL)
	assert_eq(last["alive"], 2)
	assert_gt(stage.history.size(), 3)
	assert_eq(stage.history[0]["alive"], 1)


func test_時間ごとの湧いた敵のHPの累計と画面上の敵のHPの合計を記録する():
	var stage := Stage.new([], 1)
	stage.spawning = false
	stage.duration = 1000.0
	var chaser := stage.spawn_enemy(Vector2(100, 100))
	stage.spawn_enemy(Vector2(100, 700), "charger")
	chaser.hp -= 5.0
	_run(stage, 0.5)

	var full: float = StageEnemy.KINDS["chaser"]["hp"] + StageEnemy.KINDS["charger"]["hp"]
	assert_almost_eq(stage.spawned_hp, full, 0.001, "湧いたときの最大HPで数える")
	assert_almost_eq(stage.history[-1]["spawned_hp"], full, 0.001)
	assert_almost_eq(stage.history[-1]["alive_hp"], full - 5.0, 0.001, "画面上の敵は今のHP")


func test_湧く数の増え方は後のウェーブほど大きくなる():
	var totals := []
	for number in range(1, StageRoute.LENGTH + 1):
		var stage := Stage.new([], 1, number)
		totals.append(stage.expected_spawns(stage.duration))
	for i in range(1, totals.size() - 1):
		assert_gt(totals[i + 1] - totals[i], totals[i] - totals[i - 1])


func test_敵が大勢いても重なった敵はすべて離れていく():
	var stage := _stage()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 200:
		stage.spawn_enemy(Vector2(rng.randf_range(300, 900), rng.randf_range(200, 600)))

	for i in 60:
		stage._separate_enemies(1.0 / 60.0)

	var deepest := 0.0
	for i in stage.enemies.size():
		for j in range(i + 1, stage.enemies.size()):
			var a := stage.enemies[i]
			var b := stage.enemies[j]
			deepest = maxf(deepest, a.radius + b.radius - a.position.distance_to(b.position))
	assert_lt(deepest, 6.0)


func test_予定の湧く敵のHPの累計は予定の数に種類の重みで平均したHPを掛けたもの():
	var stage := _stage(8)
	var weights := Stage.kind_weights(8)
	var total_weight := 0.0
	var weighted_hp := 0.0
	for kind in weights:
		total_weight += weights[kind]
		weighted_hp += weights[kind] * StageEnemy.KINDS[kind]["hp"]

	assert_almost_eq(stage.expected_hp(10.0), stage.expected_spawns(10.0) * weighted_hp / total_weight, 0.001)


## 湧いた順に、同じ時刻に同じ種類で湧いたものを1つのまとまりとして分ける
func _groups(stage: Stage, seconds: float) -> Array:
	var groups := []
	var time := 0.0
	while time < seconds:
		stage.step(0.05, Vector2.ZERO)
		time += 0.05
		var fresh := stage.enemies.duplicate()
		stage.enemies.clear()
		if not fresh.is_empty():
			groups.append(fresh)
	return groups


func test_敵は同じ種類の数体が同じ時刻にばらばらの所から湧く():
	var stage := Stage.new([], 5, StageRoute.LENGTH)
	stage.duration = 1000.0
	var groups := _groups(stage, 30.0)

	assert_gt(groups.size(), 3)
	var sizes := {}
	var spread := 0.0
	for group in groups:
		sizes[group.size()] = true
		assert_between(group.size(), 1, Stage.GROUP_SIZE_MAX)
		for enemy in group:
			assert_eq(enemy.kind, group[0].kind, "同じ時刻に湧くのは同じ種類")
			spread = maxf(spread, enemy.position.distance_to(group[0].position))
	assert_true(sizes.keys().any(func(size): return size >= 3), "数体ずつ湧く: %s" % [sizes.keys()])
	assert_gt(spread, 400.0, "位置は固まらない")


func test_画面上の敵は上限を超えず湧かなかった分はあとで湧く():
	var stage := Stage.new([], 4, StageRoute.LENGTH)
	stage.duration = 1000.0
	var time := 0.0
	while stage.spawned < Stage.MAX_ALIVE + 20:
		stage.step(0.05, Vector2.ZERO)
		time += 0.05
		assert_lte(stage.enemies.size(), Stage.MAX_ALIVE)
		# プレイヤーは倒れない
		stage.player_hp = stage.player_max_hp
		if time > 300.0:
			break
		if stage.enemies.size() >= Stage.MAX_ALIVE:
			# 上限に達したら半分を片付ける。待っていた分が湧く
			for i in Stage.MAX_ALIVE / 2:
				stage.enemies.pop_back()

	assert_gte(stage.spawned, Stage.MAX_ALIVE + 20)


func test_ウェーブ全体で湧く数は予定を超えない():
	var stage := Stage.new([], 2, 3)
	_run_until(stage, stage.duration - 0.01)

	assert_lte(stage.spawned, roundi(stage.expected_spawns(stage.duration)))
	assert_gte(stage.spawned, roundi(stage.expected_spawns(stage.duration)) - Stage.GROUP_SIZE_MAX)


func test_スタンした敵はその場で止まる():
	var stage := _stage()
	var enemy := _dummy(stage, Vector2(-300, 0))
	enemy.statuses["stun"] = 1000.0
	var start := enemy.position

	_run(stage, 1.0)

	assert_eq(enemy.position, start)


func test_スタンした敵は突進も射撃もせず接触ダメージも与えない():
	var stage := _stage()
	var charger := _dummy(stage, Vector2(-200, 0), "charger")
	var shooter := _dummy(stage, Vector2(0, -Stage.SHOOTER_DISTANCE), "shooter")
	var touching := _dummy(stage, Vector2(5, 0))
	touching.attack = 10.0
	for enemy in [charger, shooter, touching]:
		enemy.statuses["stun"] = 1000.0

	_run(stage, 2.0)

	var events := stage.take_events()
	assert_false(events.has("charge"))
	assert_false(events.has("enemy_shoot"))
	assert_eq(stage.player_hp, stage.player_max_hp)
