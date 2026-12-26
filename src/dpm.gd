class_name Dpm
extends RefCounted
## DPM（1分あたりのダメージの期待値）。ウェーブで湧く敵の総HPと比べるのに使う。
## crowd は届く所にいる敵の数で、複数に当たる攻撃はその数まで掛ける。
## スタン・烙印を使ったときの上乗せ（骨砕きの衝撃波・薙ぎ払いの3倍）、とげの壁の激突と、貫通・命中時の効果は含めない（下限の見積もり）。


## ステータスが stats のときの、ダメージの元 spec（Skills.damage_spec）の攻撃1回の期待値（クリティカル込み）。
static func hit(stats: Dictionary, spec: Dictionary) -> float:
	var crit_rate := clampf(stats["crit_chance"] / 100.0, 0.0, 1.0)
	return Stats.skill_damage(stats, spec) * (1.0 + crit_rate * (stats["crit_damage"] / 100.0 - 1.0))


## スキル列の skills それぞれの DPM（スキル名 -> DPM）。weapon は装備中の武器（射撃・ストライクのダメージと、武器のステータスに使う）。
static func of_skills(effects: Array, weapon: Dictionary, skills: Array, crowd := 1) -> Dictionary:
	var result := {}
	if skills.is_empty():
		return result
	var stats := Stats.calculate(effects, {}, weapon)
	# 撃つ間隔は曲の拍に固定（攻撃速度は掛からない）。曲がないときの間隔で見積もる
	var casts_per_minute: float = 60.0 / Stage.SKILL_INTERVAL / skills.size()
	for skill: String in skills:
		if not Skills.deals_damage(skill):
			continue
		var count := int(Skills.mod_total(effects, skill, "count"))
		var targets := 1
		match skill:
			"shot":
				targets = mini(int(stats["projectile_count"]), crowd) * Skills.rhythm(weapon).size()
			"thrust_sweep":
				# 突きの1体と、薙ぎの届く敵すべて
				targets = 1 + crowd
			"slam", "blast":
				targets = crowd
			"thorn_wall":
				# 激突は押したときだけ起きる上乗せなので入れない
				targets = 0
			"brand":
				targets = mini(crowd, Skills.BRAND_COUNT + count)
			"sweep":
				targets = mini(crowd, Skills.SWEEP_COUNT + count)
		# 同じスキルが2つの枠にあれば足す
		result[skill] = result.get(skill, 0.0) + hit(stats, Skills.damage_spec(skill, "damage", effects, weapon)) * targets * casts_per_minute
	return result


## スキル列を合わせた DPM。weapons の1つ目を装備中の武器として使う。
static func total(effects: Array, weapons: Array, skills: Array, crowd := 1) -> float:
	var sum := 0.0
	for value in of_skills(effects, weapons[0] if not weapons.is_empty() else {}, skills, crowd).values():
		sum += value
	return sum
