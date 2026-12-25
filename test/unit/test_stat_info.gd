extends GutTest
## ステータスが何に効くかと、基礎値からどれだけ変わったかの説明。


func _meaning(stat: String, value: float) -> String:
	return "\n".join(StatInfo.meaning(stat, value))


func test_どのステータスにも説明がある():
	for stat in Stats.NAMES:
		assert_ne(_meaning(stat, Stats.BASE[stat]), "", stat)


func test_今の値で実際にどうなるかを書く():
	assert_string_contains(_meaning("hp_regen", 30), "1分に 30")
	assert_string_contains(_meaning("exp_gain", 120), "1.2 倍")


func test_防御力は実際に減るダメージの割合で書く():
	assert_string_contains(_meaning("defense", 12), "44% 減る")
	assert_string_contains(_meaning("defense", 0), "0% 減る")
	assert_string_contains(_meaning("defense", -15), "50% 増える")


func test_基礎値からの変化を文で書く():
	assert_eq(StatInfo.change("attack", 104), "攻撃力が 4% 上昇している")
	assert_eq(StatInfo.change("crit_chance", 13), "クリティカル率が 8% 上昇している")
	assert_eq(StatInfo.change("speed", 97), "攻撃速度が 3% 低下している")
	assert_eq(StatInfo.change("hp", 100), "基礎値のまま変化なし")


func test_表示する値で差を取る():
	assert_eq(StatInfo.change("attack", 103.6), "攻撃力が 4% 上昇している", "一覧の表示（+4%）と合わせる")


func test_武器の攻撃に効くステータスは武器に効くと書く():
	for stat in Stats.WEAPON_STATS:
		assert_string_contains(_meaning(stat, Stats.BASE[stat]), "武器の", stat)
	assert_eq(_meaning("range", 400), "武器の射程に加わる")


func test_クリティカルはすべての攻撃に効くと書く():
	assert_eq(_meaning("crit_chance", 13), "攻撃が 13% の確率でクリティカルになる")
	assert_eq(_meaning("crit_damage", 150), "クリティカルのダメージが 1.5 倍になる")


func test_近距離と遠距離と属性のダメージは武器ごとの割合で加わると書く():
	assert_eq(_meaning("ranged_damage", 3), "遠距離の武器のダメージに、武器ごとの割合で加わる")
	assert_eq(_meaning("melee_damage", 3), "近距離の武器のダメージに、武器ごとの割合で加わる")
	assert_eq(_meaning("elemental_damage", 3), "属性の武器のダメージに、武器ごとの割合で加わる")


func test_攻撃速度とドロップ率が実際に何をするかを書く():
	assert_string_contains(_meaning("speed", 130), "スキルを撃つ速さに掛かる")
	assert_string_contains(_meaning("drop_rate", 12), "+12%")
	assert_string_contains(_meaning("drop_rate", 12), "落ちにくくなる")
