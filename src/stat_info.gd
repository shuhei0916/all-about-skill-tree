class_name StatInfo
extends RefCounted
## ステータスの説明文。何に効くか（今の値で実際にどうなるか）と、基礎値からの変化を表す。


## stat の値が value のとき、戦闘で何が起きるか。1行ずつ返す。
static func meaning(stat: String, value: float) -> Array[String]:
	var shown := roundi(value)
	match stat:
		"hp":
			return ["0になると力尽きる"]
		"attack":
			return ["防御力のない敵に、弾1発で %d ダメージ" % shown]
		"defense":
			# 受けるダメージの式は Stage._damage と同じ
			var rate := roundi((100.0 / (100.0 + value) - 1.0) * 100.0)
			return ["敵から受けるダメージが %d%% %s" % [absi(rate), "増える" if rate > 0 else "減る"]]
		"speed":
			return ["1秒に %s 回攻撃する" % _number(value * 10.0 / Stage.ACTION_GAUGE)]
		"crit_chance":
			return ["弾が %d%% の確率でクリティカルになる" % shown]
		"crit_damage":
			return ["クリティカルのダメージが %s 倍になる" % _number(value / 100.0)]
		"move_speed":
			return ["1秒に %d の距離を動く" % shown]
		"range":
			return ["%d の距離までの敵を攻撃する" % shown, "弾は %d まで飛ぶ" % roundi(value * Stage.PROJECTILE_RANGE_RATIO)]
		"dodge":
			return ["敵の攻撃を %d%% の確率で避ける（上限 %d%%）" % [shown, Stats.CAPS["dodge"]]]
		"hp_regen":
			return ["1分に %d のHPが回復する" % shown]
		"life_steal":
			return ["弾で与えたダメージの %d%% だけHPが回復する" % shown,
				"（1秒に最大HPの %d%% まで）" % roundi(Stage.LIFE_STEAL_LIMIT * 100.0)]
		"exp_gain":
			return ["敵を倒して得るEXPが %s 倍になる" % _number(value / 100.0)]
		"projectile_count":
			return ["1回の攻撃で弾を %d 発撃つ" % shown]
		"pierce":
			return ["弾が敵を %d 体まで突き抜ける" % shown] if shown > 0 else ["弾は最初に当たった敵で止まる"]
	return []


## 基礎値からどれだけ変わったか。一覧に出ている、丸めた値で差を取る。
static func change(stat: String, value: float) -> String:
	var difference := roundi(value) - roundi(Stats.BASE[stat])
	if difference == 0:
		return "基礎値のまま変化なし"
	return "%sが %d%s %sしている" % [Stats.LABELS[stat], absi(difference),
		"%" if Stats.PERCENT_STATS.has(stat) else "", "上昇" if difference > 0 else "低下"]


## ステータスが stats のときの武器の性能。[{"label": 項目名, "text": 値, "trend": 基礎値より良ければ1・悪ければ-1}] を返す。
static func weapon_lines(stats: Dictionary) -> Array:
	var count := int(stats["projectile_count"])
	var lines := [
		{"label": "ダメージ", "text": "%d" % roundi(stats["attack"]) + (" × %d" % count if count > 1 else ""),
			"trend": Stats.compare_to_base("attack", stats["attack"])},
		{"label": "クリティカル", "text": "×%s（確率 %d%%）" % [_number(stats["crit_damage"] / 100.0), roundi(stats["crit_chance"])],
			"trend": Stats.compare_to_base("crit_chance", stats["crit_chance"])},
		{"label": "攻撃間隔", "text": "%s 秒" % _number(Stage.ACTION_GAUGE / (stats["speed"] * 10.0)),
			"trend": Stats.compare_to_base("speed", stats["speed"])},
		{"label": "射程", "text": "%d" % roundi(stats["range"]), "trend": Stats.compare_to_base("range", stats["range"])},
	]
	if int(stats["pierce"]) > 0:
		lines.append({"label": "貫通", "text": "%d 体" % int(stats["pierce"]), "trend": 1})
	return lines


## 小数は2桁まで。1.50 は「1.5」、2.00 は「2」と書く。
static func _number(value: float) -> String:
	return str(roundi(value)) if is_equal_approx(value, roundf(value)) else String.num(value, 2)
