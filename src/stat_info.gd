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
			return ["武器のダメージに掛かる"]
		"defense":
			var rate := roundi((Stats.damage_rate(value) - 1.0) * 100.0)
			return ["敵から受けるダメージが %d%% %s" % [absi(rate), "増える" if rate > 0 else "減る"]]
		"speed":
			return ["スキルを撃つ速さに掛かる"]
		"crit_chance":
			return ["攻撃が %d%% の確率でクリティカルになる" % shown]
		"crit_damage":
			return ["クリティカルのダメージが %s 倍になる" % _number(value / 100.0)]
		"move_speed":
			return ["1秒に %d の距離を動く" % shown]
		"range":
			return ["武器の射程に加わる"]
		"knockback":
			return ["武器のノックバックに加わる"]
		"dodge":
			return ["敵の攻撃を %d%% の確率で避ける（上限 %d%%）" % [shown, Stats.CAPS["dodge"]]]
		"hp_regen":
			return ["1分に %d のHPが回復する" % shown]
		"life_steal":
			return ["武器のライフスティールに加わる",
				"（回復は1秒に最大HPの %d%% まで）" % roundi(Stage.LIFE_STEAL_LIMIT * 100.0)]
		"exp_gain":
			return ["敵を倒して得るEXPが %s 倍になる" % _number(value / 100.0)]
		"melee_damage":
			return ["近距離の武器のダメージに、武器ごとの割合で加わる"]
		"ranged_damage":
			return ["遠距離の武器のダメージに、武器ごとの割合で加わる"]
		"elemental_damage":
			return ["属性の武器のダメージに、武器ごとの割合で加わる"]
		"drop_rate":
			return ["敵ごとのアイテムが落ちる確率に +%d%%" % shown,
				"1つ落ちるたびに、そのウェーブでは落ちにくくなる"]
		"projectile_count":
			return ["武器の弾の数に加わる"]
		"pierce":
			return ["武器の貫通に加わる"]
		"engineering":
			return ["とげの壁を一度に %d 枚置く" % Skills.walls_per_cast(value)]
	return []


## 基礎値からどれだけ変わったか。一覧に出ている、丸めた値で差を取る。
static func change(stat: String, value: float) -> String:
	var difference := roundi(value) - roundi(Stats.BASE[stat])
	if difference == 0:
		return "基礎値のまま変化なし"
	return "%sが %d%s %sしている" % [Stats.LABELS[stat], absi(difference),
		"%" if Stats.PERCENT_STATS.has(stat) else "", "上昇" if difference > 0 else "低下"]


## 攻撃の値が weapon（Item.weapon）の武器の、ツリーと装備の効果 effects を合わせた最終的な性能。[{"label": 項目名, "text": 値, "trend": 良くなっていれば1・悪ければ-1}] を返す。
## 武器の元の値と比べて良し悪しを決める。
static func weapon_lines(weapon: Dictionary, effects: Array) -> Array:
	var stats := Stats.calculate(effects, {}, weapon)
	var own := Stats.calculate([], {}, weapon)
	var count := int(stats["projectile_count"])
	var hits := Skills.rhythm(weapon).size()
	var lines := [
		{"label": "スキル", "text": Skills.label(weapon.get("skill", "shot")), "trend": 0},
		_weapon_line("ダメージ", "%d" % roundi(Stats.weapon_damage(stats, weapon)) + (" × %d" % count if count > 1 else "") \
			+ (" × %d%s" % [hits, "連撃" if Skills.is_melee(weapon.get("skill", "shot")) else "連射"] if hits > 1 else "") + _scaling_text(weapon),
			["attack", "projectile_count"] + weapon.get("scaling", {}).keys(), stats, own),
		_weapon_line("射程", "%d" % roundi(stats["range"]), ["range"], stats, own),
	]
	if roundi(stats["knockback"]) > 0:
		lines.append(_weapon_line("ノックバック", "%d" % roundi(stats["knockback"]), ["knockback"], stats, own))
	if int(stats["pierce"]) > 0:
		var falloff: float = weapon.get("pierce_falloff", 0)
		lines.append(_weapon_line("貫通", "%d 体" % int(stats["pierce"]) + ("（1体ごとに -%d%%）" % roundi(falloff) if falloff > 0 else ""),
			["pierce"], stats, own))
	if roundi(stats["life_steal"]) > 0:
		lines.append(_weapon_line("ライフスティール", "%d%%" % roundi(stats["life_steal"]), ["life_steal"], stats, own))
	return lines


## 武器のダメージの計算式（formula）。
static func _scaling_text(weapon: Dictionary) -> String:
	return formula({"base": weapon.get("damage", Stats.BASE_DAMAGE), "scaling": weapon.get("scaling", {}), "multiplier": 1.0})


## ダメージの元 spec（Skills.damage_spec）の計算式。「（12 + 1.5×[近距離のアイコン]）」のように、基礎値に
## ステータスごとの係数とアイコンを足した形で書く。係数が1ならアイコンだけ。強化の倍率は基礎値と係数に掛けて書き、
## 攻撃力はすべてに掛かるので式には入れない。伸びるステータスがなければ ""。
static func formula(spec: Dictionary) -> String:
	var scaling: Dictionary = spec["scaling"]
	if scaling.is_empty():
		return ""
	var multiplier: float = spec.get("multiplier", 1.0)
	var parts := PackedStringArray([_number(spec["base"] * multiplier)])
	for stat in scaling:
		var coefficient: float = scaling[stat] / 100.0 * multiplier
		var icon := "[img=16]%s[/img]" % Stats.icon_path(stat)
		parts.append(icon if is_equal_approx(coefficient, 1.0) else "%s×%s" % [_number(coefficient), icon])
	return "（%s）" % " + ".join(parts)


## names のうち、own から変わった最初のステータスで良し悪しを決める。
static func _weapon_line(label: String, text: String, names: Array, stats: Dictionary, own: Dictionary) -> Dictionary:
	var trend := 0
	for stat in names:
		if trend == 0 and not is_equal_approx(stats[stat], own[stat]):
			trend = 1 if stats[stat] > own[stat] else -1
	return {"label": label, "text": text, "trend": trend}


## 小数は2桁まで。1.50 は「1.5」、2.00 は「2」と書く。
static func _number(value: float) -> String:
	return str(roundi(value)) if is_equal_approx(value, roundf(value)) else str(snappedf(value, 0.01))
