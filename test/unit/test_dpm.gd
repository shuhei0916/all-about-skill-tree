extends GutTest
## DPM（1分あたりのダメージの期待値）。敵の総HPと比べてウェーブの難しさを決めるのに使う。
## crowd は届く所にいる敵の数で、複数に当たるスキルはその数まで掛ける。

const WEAPON := {"damage": 10.0, "interval": 1.0}
const NO_CRIT := {"type": "override", "stat": "crit_chance", "value": 0}


func test_1発の期待値はクリティカルの率と倍率を掛けたもの():
	var stats := Stats.calculate([
		{"type": "override", "stat": "crit_chance", "value": 50},
		{"type": "override", "stat": "crit_damage", "value": 200},
	])

	# 10 × (1 + 0.5 × (2 - 1)) = 15
	assert_almost_eq(Dpm.hit(stats, WEAPON, 100.0), 15.0, 0.001)
	assert_almost_eq(Dpm.hit(stats, WEAPON, 50.0), 7.5, 0.001)


func test_ストライクは1分の攻撃回数だけ1体に当たる():
	var weapon := WEAPON.merged({"skill": "strike"})

	assert_almost_eq(Dpm.of_weapon([NO_CRIT], weapon), 600.0, 0.001)
	assert_almost_eq(Dpm.of_weapon([NO_CRIT], weapon, 5), 600.0, 0.001, "囲まれても1体だけ")


func test_射撃は弾の数まで敵に当たる():
	var effects := [NO_CRIT, {"type": "flat", "stat": "projectile_count", "value": 2}]

	assert_almost_eq(Dpm.of_weapon(effects, WEAPON), 600.0, 0.001, "敵が1体なら1発分")
	assert_almost_eq(Dpm.of_weapon(effects, WEAPON, 5), 1800.0, 0.001)


func test_攻撃速度と攻撃力が掛かる():
	var effects := [NO_CRIT, {"type": "flat", "stat": "speed", "value": 50}, {"type": "flat", "stat": "attack", "value": 100}]

	# 20 ダメージ × 毎秒1.5回 × 60
	assert_almost_eq(Dpm.of_weapon(effects, WEAPON), 1800.0, 0.001)


func test_スキル列のスキルは順番に撃つので1つあたりの回数は並べた数で割る():
	var dpm := Dpm.of_skills([NO_CRIT], WEAPON, ["shatter", "slam"])
	var per_minute := 60.0 / Stage.SKILL_INTERVAL / 2.0

	assert_almost_eq(dpm["shatter"], 10.0 * Skills.SHATTER_PERCENT / 100.0 * per_minute, 0.001)
	assert_almost_eq(dpm["slam"], 10.0 * Skills.SLAM_PERCENT / 100.0 * per_minute, 0.001)


func test_複数に当たるスキルは届く敵の数とスキルの数の少ない方だけ掛ける():
	var per_minute := 60.0 / Stage.SKILL_INTERVAL

	assert_almost_eq(Dpm.of_skills([NO_CRIT], WEAPON, ["slam"], 8)["slam"], 10.0 * Skills.SLAM_PERCENT / 100.0 * per_minute * 8, 0.001, "叩きつけは周りすべて")
	assert_almost_eq(Dpm.of_skills([NO_CRIT], WEAPON, ["brand"], 8)["brand"], 10.0 * Skills.BRAND_PERCENT / 100.0 * per_minute * Skills.BRAND_COUNT, 0.001)
	assert_almost_eq(Dpm.of_skills([NO_CRIT], WEAPON, ["sweep"], 2)["sweep"], 10.0 * Skills.SWEEP_PERCENT / 100.0 * per_minute * 2, 0.001)


func test_スキルの強化が倍率と数に効く():
	var effects := [NO_CRIT,
		{"type": "skill_mod", "skill": "sweep", "mod": "percent", "value": 50},
		{"type": "skill_mod", "skill": "sweep", "mod": "count", "value": 1}]
	var per_minute := 60.0 / Stage.SKILL_INTERVAL

	assert_almost_eq(Dpm.of_skills(effects, WEAPON, ["sweep"], 10)["sweep"], 10.0 * 1.5 * per_minute * (Skills.SWEEP_COUNT + 1), 0.001)


func test_合計は武器とスキル列のDPMを足したもの():
	var weapons := [WEAPON, WEAPON.merged({"skill": "strike"})]

	assert_almost_eq(Dpm.total([NO_CRIT], weapons, ["shatter"]), 600.0 + 600.0 + 10.0 * Skills.SHATTER_PERCENT / 100.0 * 60.0 / Stage.SKILL_INTERVAL, 0.001)


func test_ウェーブのDPMは持っている武器とスキル列から計算する():
	var stage := Stage.new([NO_CRIT], 1, 1, null, [WEAPON])
	stage.skills.assign(["slam"])

	assert_almost_eq(stage.dpm(), Dpm.total([NO_CRIT], [WEAPON], ["slam"]), 0.001)
	assert_almost_eq(stage.dpm(4), Dpm.total([NO_CRIT], [WEAPON], ["slam"], 4), 0.001)


func test_武器の初期スキルの強化がDPMに効く():
	var effects := [NO_CRIT, {"type": "skill_mod", "skill": "strike", "mod": "percent", "value": 50}]

	assert_almost_eq(Dpm.of_weapon(effects, WEAPON.merged({"skill": "strike"})), 900.0, 0.001)
	assert_almost_eq(Dpm.of_weapon(effects, WEAPON), 600.0, 0.001, "射撃には効かない")


func test_連射の武器は連射の数だけ当たる():
	assert_almost_eq(Dpm.of_weapon([NO_CRIT], WEAPON.merged({"burst": 3})), 1800.0, 0.001)
