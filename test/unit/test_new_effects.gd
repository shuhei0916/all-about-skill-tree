extends GutTest
## 「〜に応じて伸びる」(per)・「ウェーブ中に育つ」(grow)・「きっかけで発動」(trigger) と、動きの条件、ライフスティール

const NO_CRIT := {"type": "override", "stat": "crit_chance", "value": 0}


func _flat(stat: String, value: int, condition := "") -> Dictionary:
	var effect := {"type": "flat", "stat": stat, "value": value}
	if condition != "":
		effect["condition"] = condition
	return effect


func _per(from: String, unit: int, stat: String, value: int) -> Dictionary:
	return {"type": "per", "from": from, "unit": unit, "stat": stat, "value": value}


func _trigger(on: String, action: String, value: int, chance := 100) -> Dictionary:
	return {"type": "trigger", "on": on, "do": action, "value": value, "chance": chance}


func _stage(effects := []) -> Stage:
	var stage := Stage.new(effects + [{"type": "override", "stat": "drop_rate", "value": 0}], 1)
	stage.spawning = false
	return stage


func _target(stage: Stage, offset: Vector2, hp := 100000.0) -> StageEnemy:
	var enemy := stage.spawn_enemy(stage.player_position + offset)
	enemy.hp = hp
	enemy.max_hp = hp
	enemy.move_speed = 0.0
	enemy.attack = 0.0
	return enemy


# --- per ---

func test_基礎から増えた分に応じて別のステータスが伸び元のステータスは減らない():
	var stats := Stats.calculate([_flat("move_speed", 50), _per("move_speed", 20, "attack", 1)])

	assert_eq(stats["attack"], 102.0, "50 増えたので 20 ごとに +1 で +2")
	assert_eq(stats["move_speed"], 250.0)


func test_元のステータスが基礎以下なら伸びない():
	assert_eq(Stats.calculate([_per("move_speed", 20, "attack", 1)])["attack"], 100.0)
	assert_eq(Stats.calculate([_flat("move_speed", -60), _per("move_speed", 20, "attack", 1)])["attack"], 100.0)


func test_応じて伸びる効果どうしは連鎖しない():
	var stats := Stats.calculate([_flat("move_speed", 20), _per("move_speed", 20, "range", 100), _per("range", 10, "attack", 1)])

	assert_eq(stats["range"], 400.0)
	assert_eq(stats["attack"], 100.0)


func test_応じて伸びる効果も条件付き効果や割合の効果のあとの値を見る():
	var effects := [_flat("defense", 10, "low_hp"), _per("defense", 5, "attack", 1)]

	assert_eq(Stats.calculate(effects)["attack"], 100.0)
	assert_eq(Stats.calculate(effects, {"low_hp": true})["attack"], 102.0)


# --- grow ---

func test_時間や撃破数で育つ効果はその回数だけ足される():
	var by_time := [{"type": "grow", "by": "time", "every": 10, "stat": "speed", "value": 1}]
	var by_kills := [{"type": "grow", "by": "kills", "every": 12, "stat": "attack", "value": 2}]

	assert_eq(Stats.calculate(by_time)["speed"], 100.0, "ウェーブの外では伸びない")
	assert_eq(Stats.calculate(by_time, {"time": 29.9})["speed"], 102.0)
	assert_eq(Stats.calculate(by_kills, {"kills": 24})["attack"], 104.0)


func test_ウェーブの中で時間とともに射程が育つ():
	var stage := _stage([{"type": "grow", "by": "time", "every": 1, "stat": "range", "value": 10}])
	for i in 31:
		stage.step(0.1, Vector2.ZERO)

	assert_eq(stage.attack_range(), 330.0)


# --- 下限とマイナスの表示 ---

func test_代償を重ねても動けなくなったり攻撃できなくなったりしない():
	var stats := Stats.calculate([_flat("speed", -500), _flat("hp", -500), _flat("attack", -500), _flat("move_speed", -500),
		_flat("range", -900), _flat("life_steal", -5), _flat("hp_regen", -50)])

	for stat in ["speed", "hp", "attack", "move_speed", "range"]:
		assert_gt(stats[stat], 0.0, stat)
	assert_eq(stats["life_steal"], 0.0)
	assert_eq(stats["hp_regen"], 0.0)


func test_マイナスの足し算はマイナスだけを付けて表す():
	assert_eq(Stats.describe([_flat("defense", -8)]), "防御力 -8")
	assert_eq(Stats.describe([_flat("crit_chance", -3)]), "クリティカル率 -3%")


# --- 説明 ---

func test_新しい効果を文章で表す():
	assert_eq(Stats.describe([_per("move_speed", 20, "attack", 1)]), "移動速度 20 ごとに攻撃力 +1%")
	assert_eq(Stats.describe([_per("crit_chance", 2, "crit_damage", 5)]), "クリティカル率 2% ごとにクリティカルダメージ +5%")
	assert_eq(Stats.describe([{"type": "grow", "by": "time", "every": 10, "stat": "speed", "value": 1}]),
		"10秒ごとに攻撃速度 +1%（ウェーブ終了まで）")
	assert_eq(Stats.describe([{"type": "grow", "by": "kills", "every": 12, "stat": "attack", "value": 1}]),
		"12体倒すごとに攻撃力 +1%（ウェーブ終了まで）")
	assert_eq(Stats.describe([_trigger("dodge", "heal", 3)]), "回避したとき HPを 3 回復")
	assert_eq(Stats.describe([_trigger("kill", "burst", 60, 25)]), "敵を倒したとき 25%で衝撃波（武器のダメージの60%）")
	assert_eq(Stats.describe([_flat("defense", 10, "standing_still")]), "立ち止まっている間 防御力 +10")
	assert_eq(Stats.describe([_flat("speed", 2, "moving")]), "動いている間 攻撃速度 +2%")


func test_内訳に応じて伸びる効果と育つ効果も出す():
	var lines := Stats.breakdown("attack", [{"label": "追い風", "effects": [_per("move_speed", 20, "attack", 1), _trigger("kill", "heal", 1)]}])

	assert_eq(lines, ["追い風　移動速度 20 ごとに +1%"])


func test_新しい効果もツリーのファイルから読み込める():
	var serializer := SkillTreeSerializer.new()
	var effects := [_per("dodge", 4, "attack", 1), _trigger("crit", "burst", 50, 20),
		{"type": "grow", "by": "time", "every": 10, "stat": "speed", "value": 1}, _flat("life_steal", 2, "moving")]
	var data := {"version": 2, "nodes": [{"id": 0, "parent": -1, "kind": "root", "effects": []},
		{"id": 1, "parent": 0, "kind": "small", "effects": effects}]}

	var tree := serializer.from_json(JSON.stringify(data))

	assert_eq(serializer.errors, [] as Array[String])
	assert_eq(tree.get_node(1).effects, effects as Array[Dictionary])


func test_新しい効果の書き方が間違っていればエラーになる():
	for wrong in [_per("magic", 4, "attack", 1), _per("dodge", 0, "attack", 1), _per("attack", 4, "attack", 1),
			_trigger("sleep", "heal", 1), _trigger("kill", "dance", 1), _trigger("kill", "heal", 1, 0), _trigger("kill", "heal", 0),
			{"type": "grow", "by": "luck", "every": 1, "stat": "attack", "value": 1},
			{"type": "grow", "by": "time", "every": 0, "stat": "attack", "value": 1}]:
		var serializer := SkillTreeSerializer.new()
		assert_null(serializer.from_dict({"version": 2, "nodes": [{"id": 0, "parent": -1, "kind": "root", "effects": []},
			{"id": 1, "parent": 0, "kind": "small", "effects": [wrong]}]}), str(wrong))


# --- 動きの条件 ---

func test_立ち止まっている間と動いている間で条件付き効果が切り替わる():
	var stage := _stage([_flat("range", 50, "standing_still"), _flat("range", 90, "moving")])

	stage.step(0.1, Vector2.ZERO)
	assert_eq(stage.attack_range(), 350.0)
	stage.step(0.1, Vector2.RIGHT)
	assert_eq(stage.attack_range(), 390.0)


func test_HPが少ないときの条件付きの攻撃力は撃った弾のダメージに効く():
	var plain := _stage([NO_CRIT])
	var desperate := _stage([NO_CRIT, _flat("attack", 100, "low_hp")])
	var damage := []
	for stage in [plain, desperate]:
		_target(stage, Vector2(200, 0))
		stage.player_hp = 1.0
		for i in 15:
			stage.step(0.1, Vector2.ZERO)
		damage.append(stage.take_hits()[0]["damage"])

	assert_almost_eq(damage[1], damage[0] * 2.0, 0.001)


# --- ライフスティール ---

func test_ライフスティールは与えたダメージの割合だけHPを回復する():
	var stage := _stage([NO_CRIT, _flat("life_steal", 20)])
	var target := _target(stage, Vector2(40, 0))
	target.defense = 0.0
	stage.player_hp = 50.0
	while stage.take_hits().is_empty():
		stage.step(0.05, Vector2.ZERO)

	assert_almost_eq(stage.player_hp, 52.0, 0.001, "攻撃力10の20%")


func test_ライフスティールは敵の残りHPより多くは吸えず最大HPも超えない():
	var stage := _stage([NO_CRIT, _flat("life_steal", 100)])
	_target(stage, Vector2(40, 0), 4.0).defense = 0.0
	stage.player_hp = 50.0
	while stage.take_hits().is_empty():
		stage.step(0.05, Vector2.ZERO)
	assert_almost_eq(stage.player_hp, 54.0, 0.001)

	stage.player_hp = stage.player_max_hp - 1.0
	_target(stage, Vector2(40, 0))
	for i in 30:
		stage.step(0.05, Vector2.ZERO)
	assert_eq(stage.player_hp, stage.player_max_hp)


func test_ライフスティールで1秒に回復できる量には上限がある():
	var stage := _stage([NO_CRIT, _flat("life_steal", 100), _flat("attack", 50000)])
	_target(stage, Vector2(40, 0), 1000000.0)
	stage.player_hp = 1.0
	for i in 60:
		stage.step(0.05, Vector2.ZERO)

	assert_lte(stage.player_hp, 1.0 + stage.player_max_hp * Stage.LIFE_STEAL_LIMIT * 4.0 + 0.001)
	assert_gt(stage.player_hp, 1.0)


# --- trigger ---

func test_敵を倒したときに回復する():
	var stage := _stage([NO_CRIT, _trigger("kill", "heal", 5)])
	_target(stage, Vector2(40, 0), 1.0)
	stage.player_hp = 50.0
	for i in 30:
		stage.step(0.05, Vector2.ZERO)

	assert_eq(stage.kills, 1)
	assert_almost_eq(stage.player_hp, 55.0, 0.001)


func test_回避したときに回復しダメージを受けたときには回復しない():
	var stage := _stage([_flat("dodge", 60), _trigger("dodge", "heal", 1)])
	_target(stage, Vector2(20, 0)).attack = 0.001
	stage.player_hp = 10.0
	for i in 200:
		stage.step(0.1, Vector2.ZERO)
	var hurts := stage.take_events().count("hurt")

	assert_gt(hurts, 0)
	assert_almost_eq(stage.player_hp, 10.0 + (20 - hurts), 1.1, "接触は1秒ごと。当たらなかった回数だけ回復する")


func test_衝撃波は近くの敵だけにダメージを与え撃破の衝撃波は連鎖しない():
	var stage := _stage([NO_CRIT, _trigger("kill", "burst", 100)])
	_target(stage, Vector2(60, 0), 1.0)
	var near := _target(stage, Vector2(60, 70), 1.0)
	var chained := _target(stage, Vector2(60, 70 + Stage.BURST_RADIUS), 1.0)
	while stage.kills == 0:
		stage.step(0.02, Vector2.ZERO)

	assert_false(stage.enemies.has(near))
	assert_true(stage.enemies.has(chained), "衝撃波で倒しても次の衝撃波は出ない")
	assert_eq(stage.take_bursts().size(), 1)
	assert_eq(stage.take_bursts().size(), 0, "取り出すと空になる")


func test_クリティカルの衝撃波で倒しても二重に数えない():
	var stage := _stage([_flat("crit_chance", 100), _trigger("crit", "burst", 500)])
	for i in 4:
		_target(stage, Vector2(60, i * 5), 12.0)
	for i in 60:
		stage.step(0.05, Vector2.ZERO)

	assert_eq(stage.kills, 4)
	assert_eq(stage.enemies.size(), 0)


func test_応じて伸びる効果は武器の元の値を数えず画面に出ている上乗せの分だけを数える():
	var effects := [_flat("pierce", 2), _per("pierce", 1, "knockback", 3)]

	assert_eq(Stats.calculate(effects, {}, {"pierce": 1, "knockback": 5})["knockback"], 11.0)
	effects = [_flat("crit_chance", 4), _per("crit_chance", 1, "crit_damage", 3)]
	assert_eq(Stats.describe([effects[1]]), "クリティカル率 1% ごとにクリティカルダメージ +3%")
