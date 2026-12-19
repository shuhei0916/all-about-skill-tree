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
			return ["どちらの武器のダメージにも加わる"]
		"defense":
			# 受けるダメージの式は Stage._damage と同じ
			var rate := roundi((100.0 / (100.0 + value) - 1.0) * 100.0)
			return ["敵から受けるダメージが %d%% %s" % [absi(rate), "増える" if rate > 0 else "減る"]]
		"speed":
			return ["どちらの武器も速く撃てるようになる"]
		"crit_chance":
			return ["どちらの武器のクリティカル率にも加わる"]
		"crit_damage":
			return ["どちらの武器のクリティカルの倍率にも加わる"]
		"move_speed":
			return ["1秒に %d の距離を動く" % shown]
		"range":
			return ["どちらの武器の射程にも加わる"]
		"dodge":
			return ["敵の攻撃を %d%% の確率で避ける（上限 %d%%）" % [shown, Stats.CAPS["dodge"]]]
		"hp_regen":
			return ["1分に %d のHPが回復する" % shown]
		"life_steal":
			return ["どちらの武器のライフスティールにも加わる",
				"（回復は1秒に最大HPの %d%% まで）" % roundi(Stage.LIFE_STEAL_LIMIT * 100.0)]
		"exp_gain":
			return ["敵を倒して得るEXPが %s 倍になる" % _number(value / 100.0)]
		"projectile_count":
			return ["どちらの武器の弾の数にも加わる"]
		"pierce":
			return ["どちらの武器の貫通にも加わる"]
	return []


## 基礎値からどれだけ変わったか。一覧に出ている、丸めた値で差を取る。
static func change(stat: String, value: float) -> String:
	var difference := roundi(value) - roundi(Stats.BASE[stat])
	if difference == 0:
		return "基礎値のまま変化なし"
	return "%sが %d%s %sしている" % [Stats.LABELS[stat], absi(difference),
		"%" if Stats.PERCENT_STATS.has(stat) else "", "上昇" if difference > 0 else "低下"]


## ステータスが stats のときの武器の性能。[{"label": 項目名, "text": 値, "trend": 良くなっていれば1・悪ければ-1}] を返す。
## own はその武器だけを持ったときのステータスで、これと比べて良し悪しを決める。
static func weapon_lines(stats: Dictionary, own: Dictionary) -> Array:
	var count := int(stats["projectile_count"])
	var lines := [
		_weapon_line("ダメージ", "%d" % roundi(stats["attack"]) + (" × %d" % count if count > 1 else ""),
			["attack", "projectile_count"], stats, own),
		_weapon_line("クリティカル", "×%s（確率 %d%%）" % [_number(stats["crit_damage"] / 100.0), roundi(stats["crit_chance"])],
			["crit_chance", "crit_damage"], stats, own),
		_weapon_line("攻撃間隔", "%s 秒" % _number(Stage.ACTION_GAUGE / (stats["speed"] * 10.0)), ["speed"], stats, own),
		_weapon_line("射程", "%d" % roundi(stats["range"]), ["range"], stats, own),
	]
	if int(stats["pierce"]) > 0:
		lines.append(_weapon_line("貫通", "%d 体" % int(stats["pierce"]), ["pierce"], stats, own))
	if roundi(stats["life_steal"]) > 0:
		lines.append(_weapon_line("ライフスティール", "%d%%" % roundi(stats["life_steal"]), ["life_steal"], stats, own))
	return lines


## names のうち、own から変わった最初のステータスで良し悪しを決める。
static func _weapon_line(label: String, text: String, names: Array, stats: Dictionary, own: Dictionary) -> Dictionary:
	var trend := 0
	for stat in names:
		if trend == 0 and not is_equal_approx(stats[stat], own[stat]):
			trend = 1 if stats[stat] > own[stat] else -1
	return {"label": label, "text": text, "trend": trend}


## 効果が weapon_lines の数字に含まれていて、別に書かなくてよいか。
static func is_in_weapon_lines(effect: Dictionary) -> bool:
	return ["flat", "increased", "more"].has(effect["type"]) and Stats.WEAPON_STATS.has(effect["stat"]) \
		and not effect.has("condition")


## 小数は2桁まで。1.50 は「1.5」、2.00 は「2」と書く。
static func _number(value: float) -> String:
	return str(roundi(value)) if is_equal_approx(value, roundf(value)) else String.num(value, 2)
