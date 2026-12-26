extends GutTest
## DPM（1分あたりのダメージの期待値）。敵の総HPと比べてウェーブの難しさを決めるのに使う。
## crowd は届く所にいる敵の数で、複数に当たるスキルはその数まで掛ける。

## 曲がないとき（BPM 120 の1拍ごと）に1分で撃つ回数
const PER_MINUTE := 60.0 / Stage.SKILL_INTERVAL
const WEAPON := {"damage": 10.0}
const NO_CRIT := {"type": "override", "stat": "crit_chance", "value": 0}


func test_1発の期待値はクリティカルの率と倍率を掛けたもの():
	var stats := Stats.calculate([
		{"type": "override", "stat": "crit_chance", "value": 50},
		{"type": "override", "stat": "crit_damage", "value": 200},
	])

	# 10 × (1 + 0.5 × (2 - 1)) = 15
	assert_almost_eq(Dpm.hit(stats, {"base": 10, "scaling": {}, "multiplier": 1.0}), 15.0, 0.001)


func test_ストライクは1分に撃つ回数だけ1体に当たる():
	var weapon := WEAPON.merged({"skill": "strike"})

	assert_almost_eq(Dpm.of_skills([NO_CRIT], weapon, ["strike"])["strike"], 10.0 * PER_MINUTE, 0.001)
	assert_almost_eq(Dpm.of_skills([NO_CRIT], weapon, ["strike"], 5)["strike"], 10.0 * PER_MINUTE, 0.001, "囲まれても1体だけ")


func test_射撃は弾の数と連射の数まで敵に当たる():
	var effects := [NO_CRIT, {"type": "flat", "stat": "projectile_count", "value": 2}]

	assert_almost_eq(Dpm.of_skills(effects, WEAPON, ["shot"])["shot"], 10.0 * PER_MINUTE, 0.001, "敵が1体なら1発分")
	assert_almost_eq(Dpm.of_skills(effects, WEAPON, ["shot"], 5)["shot"], 30.0 * PER_MINUTE, 0.001)
	assert_almost_eq(Dpm.of_skills([NO_CRIT], WEAPON.merged({"burst": 3}), ["shot"])["shot"], 30.0 * PER_MINUTE, 0.001)


func test_攻撃力は掛かり攻撃速度は掛からない():
	var effects := [NO_CRIT, {"type": "flat", "stat": "speed", "value": 50}, {"type": "flat", "stat": "attack", "value": 100}]

	# 20 ダメージ × 1分に撃つ回数（撃つ間隔は曲の拍に固定）
	assert_almost_eq(Dpm.of_skills(effects, WEAPON, ["shot"])["shot"], 20.0 * PER_MINUTE, 0.001)


func test_スキル列のスキルは順番に撃つので1つあたりの回数は並べた数で割る():
	var dpm := Dpm.of_skills([NO_CRIT], WEAPON, ["shatter", "slam"])
	var per_minute := 60.0 / Stage.SKILL_INTERVAL / 2.0

	assert_almost_eq(dpm["shatter"], 20.0 * per_minute, 0.001)
	assert_almost_eq(dpm["slam"], 12.0 * per_minute, 0.001)


func test_複数に当たるスキルは届く敵の数とスキルの数の少ない方だけ掛ける():
	var per_minute := 60.0 / Stage.SKILL_INTERVAL

	assert_almost_eq(Dpm.of_skills([NO_CRIT], WEAPON, ["slam"], 8)["slam"], 10.0 * 1.2 * per_minute * 8, 0.001, "叩きつけは周りすべて")
	assert_almost_eq(Dpm.of_skills([NO_CRIT], WEAPON, ["brand"], 8)["brand"], 4.0 * per_minute * Skills.BRAND_COUNT, 0.001)
	assert_almost_eq(Dpm.of_skills([NO_CRIT], WEAPON, ["sweep"], 2)["sweep"], 10.0 * per_minute * 2, 0.001)


func test_スキルの強化が倍率と数に効く():
	var effects := [NO_CRIT,
		{"type": "skill_mod", "skill": "sweep", "mod": "percent", "value": 50},
		{"type": "skill_mod", "skill": "sweep", "mod": "count", "value": 1}]
	var per_minute := 60.0 / Stage.SKILL_INTERVAL

	assert_almost_eq(Dpm.of_skills(effects, WEAPON, ["sweep"], 10)["sweep"], 15.0 * per_minute * (Skills.SWEEP_COUNT + 1), 0.001)


func test_合計はスキル列のスキルのDPMを足したもの():
	assert_almost_eq(Dpm.total([NO_CRIT], [WEAPON], ["shot", "shatter"]), (10.0 + 20.0) * 60.0 / Stage.SKILL_INTERVAL / 2.0, 0.001)


func test_ウェーブのDPMは持っている武器とスキル列から計算する():
	var stage := Stage.new([NO_CRIT], 1, 1, null, [WEAPON])
	stage.skills.assign(["slam"])

	assert_almost_eq(stage.dpm(), Dpm.total([NO_CRIT], [WEAPON], ["slam"]), 0.001)
	assert_almost_eq(stage.dpm(4), Dpm.total([NO_CRIT], [WEAPON], ["slam"], 4), 0.001)


func test_武器の初期スキルの強化がDPMに効く():
	var effects := [NO_CRIT, {"type": "skill_mod", "skill": "strike", "mod": "percent", "value": 50}]

	assert_almost_eq(Dpm.of_skills(effects, WEAPON.merged({"skill": "strike"}), ["strike"])["strike"], 15.0 * PER_MINUTE, 0.001)
	assert_almost_eq(Dpm.of_skills(effects, WEAPON, ["shot"])["shot"], 10.0 * PER_MINUTE, 0.001, "射撃には効かない")


func test_同じスキルが2つの枠にあれば足しポーションと休みはダメージがない():
	var weapon := {"damage": 10}
	var one := Dpm.total([], [weapon], ["shot", "", "", ""])
	var two := Dpm.total([], [weapon], ["shot", "potion", "shot", "potion"])

	assert_almost_eq(two, one * 2.0, 0.001)
	assert_eq(Dpm.of_skills([], weapon, ["potion", "", "", ""]).get("potion", 0.0), 0.0)


func test_剣は突きの1体と薙ぎの届く敵すべてに当たる():
	var weapon := WEAPON.merged({"skill": "thrust_sweep"})

	assert_almost_eq(Dpm.of_skills([NO_CRIT], weapon, ["thrust_sweep"])["thrust_sweep"], 20.0 * PER_MINUTE, 0.001)
	assert_almost_eq(Dpm.of_skills([NO_CRIT], weapon, ["thrust_sweep"], 5)["thrust_sweep"], 60.0 * PER_MINUTE, 0.001)


func test_とげの壁の激突は見積もりに入れない():
	# 激突は吹き飛ばしなどで押したときだけ起きる上乗せなので、骨砕きの衝撃波と同じく下限の見積もりには入れない
	assert_eq(Dpm.of_skills([NO_CRIT], WEAPON, ["thorn_wall"], 5).get("thorn_wall", 0.0), 0.0)


func test_吹き飛ばしは届く敵すべてに当たる():
	var one: float = Dpm.of_skills([NO_CRIT], WEAPON, ["blast"])["blast"]

	assert_almost_eq(Dpm.of_skills([NO_CRIT], WEAPON, ["blast"], 5)["blast"], one * 5, 0.001)
