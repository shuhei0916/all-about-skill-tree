extends GutTest

# クリティカルが出ないようにして、ダメージを決定的にする
const NO_CRIT := {"type": "more", "stat": "crit_chance", "value": -100}


# 敵が自動では湧かないウェーブ。テストで置いた敵だけを相手にする
func _stage(effects := []) -> Stage:
	var stage := Stage.new(effects, 1)
	stage.spawning = false
	# 弾と当たりの仕組みを見る。数えやすいよう、拍を BPM 60（1秒に1回撃つ）にする
	stage.beat_grid = BeatGrid.new(60.0)
	return stage


func test_プレイヤーはアリーナの中央から始まり移動方向に移動する():
	var stage := _stage()
	var start := stage.player_position

	stage.step(1.0, Vector2.RIGHT)

	assert_eq(start, Stage.ARENA_SIZE / 2.0)
	assert_almost_eq(stage.player_position.x, start.x + Stats.BASE["move_speed"], 0.001)
	assert_almost_eq(stage.player_position.y, start.y, 0.001)


func test_斜め移動でも速さは変わらない():
	var stage := _stage()
	var start := stage.player_position

	stage.step(1.0, Vector2(1, 1))

	assert_almost_eq(stage.player_position.distance_to(start), Stats.BASE["move_speed"], 0.001)


func test_プレイヤーは移動速度のステータスに応じた速さで動く():
	var stage := _stage([{"type": "increased", "stat": "move_speed", "value": 50}])
	var start := stage.player_position

	stage.step(1.0, Vector2.RIGHT)

	assert_almost_eq(stage.player_position.x, start.x + 300.0, 0.001)


func test_プレイヤーはアリーナの外に出られない():
	var stage := _stage()

	for i in 100:
		stage.step(0.1, Vector2(-1, -1))

	assert_eq(stage.player_position, Vector2(Stage.PLAYER_RADIUS, Stage.PLAYER_RADIUS))


func test_敵はプレイヤーに向かって移動する():
	var stage := _stage()
	var enemy := stage.spawn_enemy(Vector2(100, stage.player_position.y))

	stage.step(1.0, Vector2.ZERO)

	assert_almost_eq(enemy.position.x, 100.0 + enemy.move_speed, 0.001)
	assert_almost_eq(enemy.position.y, stage.player_position.y, 0.001)


func test_敵がプレイヤーに触れるとダメージを与えしばらくは再びダメージを与えない():
	var stage := _stage()
	var enemy := stage.spawn_enemy(stage.player_position + Vector2(20, 0))
	enemy.hp = 100000.0
	var damage := 8.0

	stage.step(0.1, Vector2.ZERO)
	assert_almost_eq(stage.player_hp, 100.0 - damage, 0.001)

	stage.step(0.5, Vector2.ZERO)
	assert_almost_eq(stage.player_hp, 100.0 - damage, 0.001)

	stage.step(0.5, Vector2.ZERO)
	assert_almost_eq(stage.player_hp, 100.0 - damage * 2, 0.001)


# 倒れない的。防御力0なのでダメージは攻撃力そのまま
func _target(stage: Stage, offset: Vector2) -> StageEnemy:
	var enemy := stage.spawn_enemy(stage.player_position + offset)
	enemy.hp = 100000.0
	enemy.max_hp = enemy.hp
	enemy.move_speed = 0.0
	enemy.attack = 0.0
	return enemy


func test_プレイヤーは射程内でいちばん近い敵を攻撃速度に応じた間隔で攻撃する():
	var stage := _stage([NO_CRIT])
	var near := _target(stage, Vector2(100, 0))
	var far := _target(stage, Vector2(-200, 0))

	# 攻撃速度100%なら1秒に1回。1.5秒なら1回だけ攻撃する
	for i in 15:
		stage.step(0.1, Vector2.ZERO)

	assert_almost_eq(near.max_hp - near.hp, 10.0, 0.001)
	assert_eq(far.hp, far.max_hp)


func test_射程のステータスが伸びれば遠くの敵も狙う():
	# 射程 300 + 100 = 400。基礎の射程の外にいる敵が射程に入る
	var stage := _stage([NO_CRIT, {"type": "flat", "stat": "range", "value": 100}])
	_target(stage, Vector2(350, 0))

	for i in 10:
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.projectiles.size(), 1)


func test_HPが0になった敵は消えEXPが入る():
	var stage := _stage([NO_CRIT])
	var enemy := _target(stage, Vector2(100, 0))
	enemy.hp = 10.0
	enemy.exp = 3

	stage.step(1.0, Vector2.ZERO)

	assert_false(stage.enemies.has(enemy))
	assert_eq(stage.exp, 3)
	assert_eq(stage.kills, 1)


func test_倒した敵のEXPにEXP獲得量の倍率が掛かり端数は持ち越す():
	var stage := _stage([NO_CRIT, {"type": "increased", "stat": "exp_gain", "value": 50}])
	var first := _target(stage, Vector2(100, 0))
	first.hp = 10.0
	first.exp = 1

	stage.step(1.0, Vector2.ZERO)
	# 1 × 150% = 1.5。端数の 0.5 は持ち越す
	assert_eq(stage.exp, 1)

	var second := _target(stage, Vector2(100, 0))
	second.hp = 10.0
	second.exp = 1
	stage.step(1.0, Vector2.ZERO)
	assert_eq(stage.exp, 3)


func test_on_hitの状態異常は攻撃した敵に付き条件付き効果はその敵の状態で判定する():
	var effects := [
		NO_CRIT,
		{"type": "on_hit", "chance": 100, "apply": "blind"},
		{"type": "increased", "stat": "attack", "value": 100, "condition": "enemy_blinded"},
	]
	var stage := _stage(effects)
	var enemy := _target(stage, Vector2(100, 0))

	for i in 25:
		stage.step(0.1, Vector2.ZERO)

	# 1回目は盲目を付与する前なので10、2回目は20
	assert_true(enemy.statuses.has("blind"))
	assert_almost_eq(enemy.max_hp - enemy.hp, 30.0, 0.001)


func test_毒は時間経過で敵にダメージを与える():
	var stage := _stage([NO_CRIT, {"type": "on_hit", "chance": 100, "apply": "poison"}])
	var enemy := _target(stage, Vector2(100, 0))

	for i in 25:
		stage.step(0.1, Vector2.ZERO)

	# 攻撃2回で20。それに毒のダメージが加わる
	assert_gt(enemy.max_hp - enemy.hp, 20.0)


func test_盲目の敵は接触ダメージを外すことがある():
	var normal := _stage([NO_CRIT])
	var blinded := _stage([NO_CRIT, {"type": "on_hit", "chance": 100, "apply": "blind"}])
	for stage in [normal, blinded]:
		_target(stage, Vector2(20, 0)).attack = 1.0
		for i in 300:
			stage.step(0.1, Vector2.ZERO)

	assert_gt(blinded.player_hp, normal.player_hp)


# 接触ダメージ1の敵に30秒触れられ続けたあとの、プレイヤーが受けたダメージ（1秒に1回まで）
func _contact_damage_taken(effects: Array) -> float:
	var stage := _stage(effects)
	_target(stage, Vector2(20, 0)).attack = 1.0
	for i in 300:
		stage.step(0.1, Vector2.ZERO)
	return stage.player_max_hp - stage.player_hp


func test_回避率の確率で接触ダメージを避ける():
	var normal := _contact_damage_taken([NO_CRIT])
	var dodging := _contact_damage_taken([NO_CRIT, {"type": "flat", "stat": "dodge", "value": 50}])

	assert_gt(dodging, 0.0, "すべては避けない")
	assert_lt(dodging, normal * 0.8, "半分ほどは避ける")


func test_回避率は60パーセントを超えない():
	var normal := _contact_damage_taken([NO_CRIT])
	var capped := _contact_damage_taken([NO_CRIT, {"type": "flat", "stat": "dodge", "value": 100}])

	# 30回のうち4割ほどは当たる
	assert_gt(capped, normal * 0.2)


func test_HPは毎分のHP回復の分だけ回復し最大HPを超えない():
	var stage := _stage([{"type": "flat", "stat": "hp_regen", "value": 60}])
	# 最大HPまで回復しきるまで、ウェーブが終わらないようにする
	stage.duration = 1000.0
	stage.player_hp = 50.0

	# 毎分60なので、毎秒1回復する
	for i in 10:
		stage.step(0.1, Vector2.ZERO)
	assert_almost_eq(stage.player_hp, 51.0, 0.001)

	for i in 600:
		stage.step(0.1, Vector2.ZERO)
	assert_eq(stage.player_hp, stage.player_max_hp)


func _on_edge(position: Vector2) -> bool:
	return is_zero_approx(position.x) or is_zero_approx(position.y) \
		or is_equal_approx(position.x, Stage.ARENA_SIZE.x) or is_equal_approx(position.y, Stage.ARENA_SIZE.y)


func test_時間とともに敵がアリーナの端に湧く():
	var stage := Stage.new([], 1)

	for i in 50:
		stage.step(0.1, Vector2.ZERO)
		if not stage.enemies.is_empty():
			break

	assert_between(stage.enemies.size(), Stage.GROUP_SIZES["chaser"][0], Stage.GROUP_SIZES["chaser"][1], "まとまりで湧く")
	for enemy in stage.enemies:
		assert_true(_on_edge(enemy.position), "湧いた位置: %s" % enemy.position)


func test_制限時間まで生き延びるとクリアし時間が止まる():
	var stage := _stage()
	stage.duration = 5.0
	assert_eq(stage.state, Stage.State.PLAYING)

	for i in 80:
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.state, Stage.State.CLEARED)
	assert_almost_eq(stage.time, 5.0, 0.001)


func test_HPが0になると失敗し時間が止まる():
	var stage := _stage()
	_target(stage, Vector2(20, 0)).attack = 1000.0

	stage.step(0.1, Vector2.ZERO)
	stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.state, Stage.State.FAILED)
	assert_eq(stage.player_hp, 0.0)
	assert_almost_eq(stage.time, 0.1, 0.001)


func _play(seed: int, seconds: float) -> Stage:
	var stage := Stage.new([], seed)
	for i in roundi(seconds / 0.1):
		# 円を描くように逃げ回る
		stage.step(0.1, Vector2.RIGHT.rotated(i * 0.1))
	return stage


func test_同じシード同じ操作なら同じ結果になる():
	var a := _play(7, 20.0)
	var b := _play(7, 20.0)

	assert_gt(a.kills, 0)
	assert_eq([a.player_hp, a.exp, a.kills, a.enemies.size()], [b.player_hp, b.exp, b.kills, b.enemies.size()])


# 敵が強くなると、こちらが強くなっても火力が伸びた実感がないので、ウェーブの難しさは敵の数で上げる
func test_ウェーブが進んでも敵の強さと倒したときのEXPは変わらない():
	var first := Stage.new([], 1, 1).spawn_enemy(Vector2.ZERO)
	var last := Stage.new([], 1, StageRoute.LENGTH).spawn_enemy(Vector2.ZERO)

	assert_eq(last.max_hp, first.max_hp)
	assert_eq(last.attack, first.attack)
	assert_eq(last.exp, first.exp)


func test_攻撃するといちばん近い敵に向かって弾を撃ち撃った時点ではダメージが入らない():
	var stage := _stage([NO_CRIT])
	var enemy := _target(stage, Vector2(0, -250))

	for i in 10:
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.projectiles.size(), 1)
	# 弾は右に浮かぶ武器から出るので、わずかに斜めになる
	assert_almost_eq(stage.projectiles[0].velocity.normalized().y, -1.0, 0.01)
	assert_eq(enemy.hp, enemy.max_hp)


func test_弾は最初に触れた敵に当たって消える():
	var stage := _stage([NO_CRIT])
	var target := _target(stage, Vector2(250, 0))
	for i in 10:
		stage.step(0.1, Vector2.ZERO)
	assert_eq(stage.projectiles.size(), 1)
	# 撃った後に、弾の通り道へ別の敵が割り込む
	var blocker := _target(stage, Vector2(100, 0))

	stage.step(0.3, Vector2.ZERO)

	assert_almost_eq(blocker.max_hp - blocker.hp, 10.0, 0.001)
	assert_eq(target.hp, target.max_hp)
	assert_true(stage.projectiles.is_empty())


func test_弾は射程の一定倍率まで飛ぶと消える():
	var stage := _stage([NO_CRIT])
	var enemy := _target(stage, Vector2(250, 0))
	for i in 10:
		stage.step(0.1, Vector2.ZERO)
	assert_eq(stage.projectiles.size(), 1)
	# 撃った後に的が射程の外へ逃げる
	enemy.position = stage.player_position + Vector2(0, 2000)

	stage.step(Stats.BASE["range"] * Stage.PROJECTILE_RANGE_RATIO / Stage.PROJECTILE_SPEED + 0.01, Vector2.ZERO)

	assert_true(stage.projectiles.is_empty())


func test_射程が伸びれば弾の飛距離も伸びる():
	# 射程 300 + 100 = 400 なので、弾は 600 まで飛ぶ
	var stage := _stage([NO_CRIT, {"type": "flat", "stat": "range", "value": 100}])
	var enemy := _target(stage, Vector2(250, 0))
	for i in 10:
		stage.step(0.1, Vector2.ZERO)
	assert_eq(stage.projectiles.size(), 1)
	var shot := stage.projectiles[0]
	enemy.position = stage.player_position + Vector2(0, 2000)

	# 基礎の射程なら消えている距離（450）を越えても、まだ飛んでいる
	stage.step(500.0 / Stage.PROJECTILE_SPEED, Vector2.ZERO)
	assert_true(stage.projectiles.has(shot))

	stage.step(110.0 / Stage.PROJECTILE_SPEED, Vector2.ZERO)
	assert_false(stage.projectiles.has(shot))


func test_投射物の数だけ狙った敵を中心に扇状に弾を撃つ():
	# 投射物の数 1 × 3 = 3
	var stage := _stage([NO_CRIT, {"type": "more", "stat": "projectile_count", "value": 200}])
	_target(stage, Vector2(250, 0))

	for i in 10:
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.projectiles.size(), 3)
	var angles: Array = stage.projectiles.map(func(p: StageProjectile): return p.velocity.angle())
	angles.sort()
	# 真ん中の弾は的（右）へ向かい、両側の弾は同じ角度だけ開く
	assert_almost_eq(angles[1], 0.0, 0.001)
	assert_gt(angles[2], 0.0)
	assert_almost_eq(angles[0], -angles[2], 0.001)


func test_弾は貫通の数だけ敵を貫く():
	var stage := _stage([NO_CRIT, {"type": "flat", "stat": "pierce", "value": 1}])
	var enemies := [Vector2(100, 0), Vector2(160, 0), Vector2(220, 0)].map(
		func(offset: Vector2): return _target(stage, offset))

	# 1秒で1発撃ち、さらに0.5秒で 300 進む
	for i in 15:
		stage.step(0.1, Vector2.ZERO)

	var damages: Array = enemies.map(func(e: StageEnemy): return e.max_hp - e.hp)
	assert_eq(damages, [10.0, 10.0, 0.0], "1体目を貫き、2体目で止まる")
	assert_true(stage.projectiles.is_empty())


func test_貫通した弾は同じ敵に二度当たらない():
	var stage := _stage([NO_CRIT, {"type": "flat", "stat": "pierce", "value": 3}])
	var enemy := _target(stage, Vector2(100, 0))
	enemy.radius = 40.0

	# 1秒で1発撃つ。弾は 0.05 秒ごとに 30 ずつ進み、的の中を何度も通る
	for i in 10:
		stage.step(0.1, Vector2.ZERO)
	for i in 10:
		stage.step(0.05, Vector2.ZERO)

	assert_eq(enemy.max_hp - enemy.hp, 10.0)


func test_クリティカル率をoverrideで0にするとクリティカル率をいくら上げてもクリティカルが出ない():
	var stage := _stage([
		{"type": "flat", "stat": "crit_chance", "value": 200},
		{"type": "override", "stat": "crit_chance", "value": 0},
	])
	var target := _target(stage, Vector2(100, 0))

	# 10回攻撃する。クリティカルが1回でも出れば 10 を超えるダメージが入る
	for i in 105:
		stage.step(0.1, Vector2.ZERO)

	assert_almost_eq(target.max_hp - target.hp, 100.0, 0.001)


func test_制限時間は1ウェーブ目が20秒で5秒ずつ伸び9ウェーブ目から60秒になり小節の頭まで伸ばす():
	# 曲がなければ BPM 120 で、1小節は2秒
	var expected := {1: 20.0, 2: 26.0, 5: 40.0, 8: 56.0, 9: 60.0, 19: 60.0, 30: 60.0}
	for number in expected:
		assert_eq(Stage.new([], 1, number).duration, expected[number], "ウェーブ %d" % number)


func test_弾が当たると当たった位置とダメージとクリティカルかどうかを記録し取り出すと空になる():
	var stage := _stage([{"type": "flat", "stat": "crit_chance", "value": 200}])
	var target := _target(stage, Vector2(100, 0))

	for i in 15:
		stage.step(0.1, Vector2.ZERO)

	var hits: Array = stage.take_hits()
	assert_eq(hits.size(), 1)
	if hits.is_empty():
		return
	assert_eq(hits[0]["position"], target.position)
	assert_almost_eq(hits[0]["damage"], 15.0, 0.001)
	assert_true(hits[0]["crit"])
	assert_true(stage.take_hits().is_empty())


func test_毒のダメージは当たりとして記録しない():
	var stage := _stage([NO_CRIT])
	var target := _target(stage, Vector2(1000, 0))
	target.statuses["poison"] = 10.0
	target.poison_dps = 5.0

	for i in 10:
		stage.step(0.1, Vector2.ZERO)

	assert_lt(target.hp, target.max_hp)
	assert_true(stage.take_hits().is_empty())


func test_敵を倒すとドロップ率の確率でアイテムが落ちる():
	var stage := Stage.new([NO_CRIT], 1, 4)
	stage.spawning = false
	stage._effects.append({"type": "override", "stat": "drop_rate", "value": 100})
	var enemy := _target(stage, Vector2(100, 0))
	enemy.hp = 1.0

	stage.step(1.0, Vector2.ZERO)

	assert_eq(stage.drops.size(), 1)
	assert_eq(stage.drops[0].position, enemy.position)
	assert_ne(stage.drops[0].item.base_id, "")


func test_ドロップを止めるとアイテムは落ちない():
	var stage := _stage([NO_CRIT])
	stage.dropping = false
	stage._effects.append({"type": "override", "stat": "drop_rate", "value": 100})
	var enemy := _target(stage, Vector2(100, 0))
	enemy.hp = 1.0

	stage.step(1.0, Vector2.ZERO)

	assert_eq(stage.kills, 1)
	assert_eq(stage.drops.size(), 0)


func test_敵の種類ごとにドロップ率がある():
	assert_eq(StageEnemy.new(Vector2.ZERO, "chaser").drop_rate, 10.0)
	assert_eq(StageEnemy.new(Vector2.ZERO, "charger").drop_rate, 15.0)
	assert_eq(StageEnemy.new(Vector2.ZERO, "shooter").drop_rate, 15.0)


func test_落ちる確率は敵のドロップ率とステータスの和を落ちた数で割ったもの():
	# Brotato の箱と同じく、1つ落ちると半分、2つ落ちると3分の1になる
	assert_almost_eq(Stage.drop_chance(10.0, 0.0, 0), 0.1, 0.0001)
	assert_almost_eq(Stage.drop_chance(10.0, 5.0, 0), 0.15, 0.0001)
	assert_almost_eq(Stage.drop_chance(10.0, 5.0, 1), 0.075, 0.0001)
	assert_almost_eq(Stage.drop_chance(15.0, 0.0, 2), 0.05, 0.0001)


func test_落ちる確率は0から1に収める():
	assert_eq(Stage.drop_chance(10.0, 200.0, 0), 1.0)
	assert_eq(Stage.drop_chance(10.0, -50.0, 0), 0.0)


func test_ウェーブで落ちた数が増えるほど落ちにくくなる():
	var stage := _stage()
	for i in 400:
		stage._defeat(stage.spawn_enemy(Vector2.ZERO))

	# 期待値はおよそ sqrt(2 × 0.1 × 400) ≈ 9。減らなければ 40 前後になる
	assert_between(stage.items_dropped, 4, 16)
	assert_eq(stage.items_dropped, stage.drops.size())


func test_拾っても落ちた数は減らない():
	var stage := _stage()
	stage._effects.append({"type": "override", "stat": "drop_rate", "value": 100})
	stage._defeat(stage.spawn_enemy(stage.player_position))
	stage.drops[0].reveal_at = -INF
	stage.step(0.01, Vector2.ZERO)

	assert_eq(stage.drops.size(), 0)
	assert_eq(stage.items_dropped, 1)


func test_落ちたアイテムに近づくと拾う():
	var stage := _stage()
	var item := Item.new()
	stage.drops.append(StageDrop.new(stage.player_position + Vector2(200, 0), item))

	stage.step(0.1, Vector2.ZERO)
	assert_eq(stage.loot, [])

	# 移動速度200なので、1秒で拾える距離まで近づく
	stage.step(1.0, Vector2.RIGHT)
	assert_eq(stage.loot, [item])
	assert_eq(stage.drops.size(), 0)


func test_クリアすると地面に残ったアイテムもすべて拾う():
	var stage := _stage()
	var item := Item.new()
	stage.drops.append(StageDrop.new(Vector2.ZERO, item))

	stage.step(stage.duration, Vector2.ZERO)

	assert_eq(stage.state, Stage.State.CLEARED)
	assert_eq(stage.loot, [item])
	assert_eq(stage.drops.size(), 0)


func test_クリアすると画面上の敵と弾を消し撃破数とEXPには入れない():
	var stage := _stage([NO_CRIT])
	var enemy := _target(stage, Vector2(250, 0))
	stage.step(stage.duration - 0.2, Vector2.ZERO)
	# 飛んでいる途中の弾
	stage.projectiles.append(StageProjectile.new(stage.player_position, Vector2.LEFT * Stage.PROJECTILE_SPEED))
	stage.projectiles[-1].max_distance = 10000.0
	var kills := stage.kills
	var exp := stage.exp

	stage.step(0.3, Vector2.ZERO)

	assert_eq(stage.state, Stage.State.CLEARED)
	assert_eq(stage.enemies.size(), 0)
	assert_eq(stage.projectiles.size(), 0)
	# 消えた敵は演出用に残す
	assert_eq(stage.despawned, [enemy])
	assert_eq(stage.kills, kills)
	assert_eq(stage.exp, exp)


func test_撃つと当たると倒すと出来事を記録し取り出すと空になる():
	var stage := _stage([NO_CRIT])
	var target := _target(stage, Vector2(100, 0))
	target.hp = 1.0

	for i in 15:
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.take_events(), ["shoot", "hit", "kill"])
	assert_eq(stage.take_events(), [])


func test_クリティカルで当たると会心の出来事を記録する():
	var stage := _stage([{"type": "flat", "stat": "crit_chance", "value": 200}])
	_target(stage, Vector2(100, 0))

	for i in 15:
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.take_events(), ["shoot", "crit"])


func test_投射物が複数でも1回の攻撃で撃つ出来事は1つ():
	var stage := _stage([NO_CRIT, {"type": "flat", "stat": "projectile_count", "value": 2}])
	_target(stage, Vector2(200, 0))

	for i in 11:
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.take_events().count("shoot"), 1)


func test_接触ダメージを受けると被弾の出来事を記録する():
	var stage := _stage()
	_target(stage, Vector2(20, 0)).attack = 8.0

	stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.take_events(), ["hurt"])


func test_アイテムを拾うと拾得の出来事を記録する():
	var stage := _stage()
	stage.drops.append(StageDrop.new(stage.player_position, Item.new()))

	stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.take_events(), ["pickup"])


func test_クリアと失敗の出来事を記録する():
	var cleared := _stage()
	cleared.step(cleared.duration, Vector2.ZERO)
	var failed := _stage()
	_target(failed, Vector2(20, 0)).attack = 1000.0
	failed.step(0.1, Vector2.ZERO)

	assert_eq(cleared.take_events().filter(func(e: String): return e != "shoot"), ["clear"], "敵がいなくても撃つ")
	assert_eq(failed.take_events(), ["hurt", "fail"])


func _drops_at_level(level: int, exp_in_stage := 0) -> Dictionary:
	var player := PlayerLevel.new()
	player.level = level
	var stage := Stage.new([], 1, 1, player)
	stage.spawning = false
	stage._effects.append({"type": "override", "stat": "drop_rate", "value": 100})
	stage.exp = exp_in_stage
	var rarities := {}
	for i in 400:
		stage._defeat(stage.spawn_enemy(Vector2.ZERO))
		stage.exp = exp_in_stage
	for drop in stage.drops:
		rarities[drop.item.rarity] = true
	return rarities


func test_落ちるアイテムのレアリティはプレイヤーのレベルで決まる():
	assert_eq(_drops_at_level(1).keys(), ["common"])
	assert_true(_drops_at_level(11).has("legendary"))


func test_ウェーブの途中で上がったレベルも落ちるアイテムに効く():
	assert_true(_drops_at_level(1, 1000).has("legendary"))


func test_敵を倒すとときどきクレジットを落とす():
	var stage := Stage.new([], 5)
	for i in 1000:
		stage._defeat(stage.spawn_enemy(Vector2(50, 50)))

	assert_almost_eq(stage.coins.size() / 1000.0, Stage.CREDIT_RATE, 0.04)
	assert_eq(stage.credits, 0, "拾うまでは増えない")


func test_クレジットは近づくと拾い離れていれば残る():
	var stage := Stage.new([], 1)
	stage.coins.assign([stage.player_position, stage.player_position + Vector2(200, 0)])

	stage.step(0.01, Vector2.ZERO)

	assert_eq(stage.credits, 1)
	assert_eq(stage.coins.size(), 1)
	assert_has(stage.take_events(), "coin_0")


func test_クリアすると拾い忘れたクレジットもすべて手に入る():
	var stage := Stage.new([], 1)
	stage.coins.assign([Vector2.ZERO, Vector2.ZERO])

	stage._clear_field()

	assert_eq(stage.credits, 2)
	assert_eq(stage.coins.size(), 0)
