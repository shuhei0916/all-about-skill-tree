class_name Dpm
extends RefCounted
## DPM（1分あたりのダメージの期待値）。ウェーブで湧く敵の総HPと比べるのに使う。
## crowd は届く所にいる敵の数で、複数に当たる攻撃はその数まで掛ける。
## 崩し・烙印を使ったときの上乗せ（骨砕きの衝撃波・薙ぎ払いの3倍）と、貫通・命中時の効果は含めない（下限の見積もり）。


## ステータスが stats のときの、weapon のダメージの percent% の攻撃1回の期待値（クリティカル込み）。
static func hit(stats: Dictionary, weapon: Dictionary, percent: float) -> float:
	var crit_rate := clampf(stats["crit_chance"] / 100.0, 0.0, 1.0)
	return Stats.weapon_damage(stats, weapon) * percent / 100.0 * (1.0 + crit_rate * (stats["crit_damage"] / 100.0 - 1.0))


## weapon の初期スキル（射撃・ストライク）の DPM。
static func of_weapon(effects: Array, weapon: Dictionary, crowd := 1) -> float:
	var stats := Stats.calculate(effects, {}, weapon)
	var skill: String = weapon.get("skill", "shot")
	var targets := 1
	if skill == "shot":
		targets = mini(int(stats["projectile_count"]), crowd)
	return hit(stats, weapon, 100.0 + Skills.mod_total(effects, skill, "percent")) * targets * weapon.get("burst", 1) \
		* Stats.attacks_per_second(stats, weapon) * 60.0


## スキル列の skills それぞれの DPM（スキル名 -> DPM）。ダメージは weapon（1つ目の武器）を基にする。
static func of_skills(effects: Array, weapon: Dictionary, skills: Array, crowd := 1) -> Dictionary:
	var result := {}
	if skills.is_empty():
		return result
	var stats := Stats.calculate(effects, {}, weapon)
	var casts_per_minute: float = stats["speed"] / 100.0 / Stage.SKILL_INTERVAL * 60.0 / skills.size()
	for skill in skills:
		var percent := Skills.mod_total(effects, skill, "percent")
		var count := int(Skills.mod_total(effects, skill, "count"))
		var targets := 1
		match skill:
			"slam":
				percent += Skills.SLAM_PERCENT
				targets = crowd
			"brand":
				percent += Skills.BRAND_PERCENT
				targets = mini(crowd, Skills.BRAND_COUNT + count)
			"shatter":
				percent += Skills.SHATTER_PERCENT
			"sweep":
				percent += Skills.SWEEP_PERCENT
				targets = mini(crowd, Skills.SWEEP_COUNT + count)
		result[skill] = hit(stats, weapon, percent) * targets * casts_per_minute
	return result


## 武器すべてとスキル列を合わせた DPM。スキル列は1つ目の武器を使う。
static func total(effects: Array, weapons: Array, skills: Array, crowd := 1) -> float:
	var sum := 0.0
	for weapon in weapons:
		sum += of_weapon(effects, weapon, crowd)
	if not weapons.is_empty():
		for value in of_skills(effects, weapons[0], skills, crowd).values():
			sum += value
	return sum
