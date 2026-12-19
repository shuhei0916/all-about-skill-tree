extends GutTest
## ステータスが何に効くかと、基礎値からどれだけ変わったかの説明。


func _meaning(stat: String, value: float) -> String:
	return "\n".join(StatInfo.meaning(stat, value))


func test_どのステータスにも説明がある():
	for stat in Stats.NAMES:
		assert_ne(_meaning(stat, Stats.BASE[stat]), "", stat)


func test_今の値で実際にどうなるかを書く():
	assert_string_contains(_meaning("attack", 14), "14 ダメージ")
	assert_string_contains(_meaning("speed", 15), "1秒に 1.5 回")
	assert_string_contains(_meaning("crit_chance", 13), "13%")
	assert_string_contains(_meaning("crit_damage", 175), "1.75 倍")
	assert_string_contains(_meaning("hp_regen", 30), "1分に 30")
	assert_string_contains(_meaning("exp_gain", 120), "1.2 倍")
	assert_string_contains(_meaning("projectile_count", 3), "3 発")


func test_防御力は実際に減るダメージの割合で書く():
	assert_string_contains(_meaning("defense", 25), "20% 減る")
	assert_string_contains(_meaning("defense", 0), "0% 減る")
	assert_string_contains(_meaning("defense", -20), "25% 増える")


func test_射程は弾の届く距離も書く():
	assert_string_contains(_meaning("range", 360), "360")
	assert_string_contains(_meaning("range", 360), "540")


func test_貫通は0のときと1以上のときで書き方を変える():
	assert_string_contains(_meaning("pierce", 0), "止まる")
	assert_string_contains(_meaning("pierce", 2), "2 体")


func test_基礎値からの変化を文で書く():
	assert_eq(StatInfo.change("attack", 14), "攻撃力が 4 上昇している")
	assert_eq(StatInfo.change("crit_chance", 13), "クリティカル率が 8% 上昇している")
	assert_eq(StatInfo.change("speed", 7), "素早さが 3 低下している")
	assert_eq(StatInfo.change("hp", 100), "基礎値のまま変化なし")


func test_表示する値で差を取る():
	assert_eq(StatInfo.change("attack", 13.6), "攻撃力が 4 上昇している", "一覧の表示（14）と合わせる")
