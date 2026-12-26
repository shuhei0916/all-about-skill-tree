extends GutTest
## スキルのダメージ。TFT の書き方に倣い、スキルごとの基礎値に、ステータス × 割合を足す。
## 射撃・ストライクは基礎値と割合を装備中の武器から取り、ほかのスキルは武器に関係なく自分の値を持つ。


func test_スキル列のスキルは武器に関係なく自分の基礎値と割合を持つ():
	var spec := Skills.damage_spec("slam", "damage", [], {"damage": 99, "scaling": {"ranged_damage": 100}})

	assert_eq(spec, {"base": 12, "scaling": {"melee_damage": 150}, "multiplier": 1.0})


func test_射撃とストライクは武器の基礎ダメージと割合を使う():
	var weapon := {"damage": 5, "scaling": {"ranged_damage": 80}, "skill": "shot"}

	assert_eq(Skills.damage_spec("shot", "damage", [], weapon), {"base": 5, "scaling": {"ranged_damage": 80}, "multiplier": 1.0})
	assert_eq(Skills.damage_spec("shot", "damage", [], {})["base"], Stats.BASE_DAMAGE, "武器がなければ基本の攻撃")


func test_スキルの強化のダメージは倍率として掛かる():
	var effects := [{"type": "skill_mod", "skill": "shatter", "mod": "percent", "value": 30}]

	assert_almost_eq(Skills.damage_spec("shatter", "damage", effects, {})["multiplier"], 1.3, 0.001)
	assert_almost_eq(Skills.damage_spec("shatter", "burst", effects, {})["multiplier"], 1.3, 0.001)
	assert_eq(Skills.damage_spec("shatter", "burst", [], {})["base"], 30)


func test_薙ぎ払いの烙印の敵へのダメージは倍率が3倍():
	assert_almost_eq(Skills.damage_spec("sweep", "branded", [], {})["multiplier"], Skills.BRAND_MULTIPLIER, 0.001)


func test_スキルのダメージは基礎値とステータスと攻撃力から計算する():
	var stats := Stats.calculate([{"type": "flat", "stat": "melee_damage", "value": 4}, {"type": "flat", "stat": "attack", "value": 50}])

	# (12 + 4 × 150%) × 150% = 27
	assert_eq(Stats.skill_damage(stats, Skills.damage_spec("slam", "damage", [], {})), 27.0)


func test_とげの壁の説明には一度に置く枚数を入れ工学で増える():
	assert_eq(Skills.skill_values("thorn_wall", [], {})["count"], 1)
	var engineered := [{"type": "flat", "stat": "engineering", "value": Skills.ENGINEERING_PER_WALL * 2 + 1}]
	assert_eq(Skills.skill_values("thorn_wall", engineered, {})["count"], 3)


func test_吹き飛ばしの説明には押す距離を入れる():
	var farther := [{"type": "skill_mod", "skill": "blast", "mod": "push", "value": 40}]
	assert_eq(str(Skills.skill_values("blast", farther, {})["push"]), "300")
