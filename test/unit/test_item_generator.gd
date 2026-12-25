extends GutTest
## アイテムの性能は「種類×レアリティ」だけで決まる（Brotato の武器のティアに倣う）。


func _rng(seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return rng


func _weapons() -> Array:
	return ItemGenerator.BASES.filter(func(b: Dictionary): return b["slot"] == "weapon")


func test_同じシードと同じレベルからは同じアイテムができる():
	for seed in 20:
		var a := ItemGenerator.generate(_rng(seed), 5)
		var b := ItemGenerator.generate(_rng(seed), 5)
		assert_eq(a.base_id, b.base_id)
		assert_eq(a.rarity, b.rarity)
		assert_eq(a.effects, b.effects)
		assert_eq(a.weapon, b.weapon)


func test_種類とレアリティが同じならどのレベルで落ちても性能は同じ():
	for seed in 200:
		var item := ItemGenerator.generate(_rng(seed), 1 + seed % 10)
		assert_eq(item.effects, ItemGenerator.create(item.base_id, item.rarity).effects)


func test_種類とレアリティを指定してアイテムを作れる():
	var item := ItemGenerator.create("leather_armor", "common")

	assert_eq(item.base_id, "leather_armor")
	assert_eq(item.base_name, "革の鎧")
	assert_eq(item.slot, "armor")
	assert_eq(item.rarity, "common")
	assert_eq(item.size, Vector2i(2, 3))
	assert_eq(item.effects, [{"type": "flat", "stat": "defense", "value": 1}])


func test_作ったアイテムの効果を書き換えても次に作るものは変わらない():
	ItemGenerator.create("leather_armor", "common").effects[0]["value"] = 99

	assert_eq(ItemGenerator.create("leather_armor", "common").effects[0]["value"], 1)


func test_レアリティが1つ上がるとどの種類も性能が上がり下がる効果はない():
	for base in ItemGenerator.BASES:
		var rarities := ItemGenerator.rarities_of(base)
		for i in range(1, rarities.size()):
			var before := _values(ItemGenerator.create(base["id"], rarities[i - 1]))
			var after := _values(ItemGenerator.create(base["id"], rarities[i]))
			var grew := false
			for key in after:
				assert_gte(after[key], before.get(key, 0.0), "%s（%s）: %s" % [base["name"], rarities[i], key])
				grew = grew or after[key] > before.get(key, 0.0)
			assert_true(grew, "%s の %s と %s が同じ" % [base["name"], rarities[i - 1], rarities[i]])


## 効果や武器の値 -> 強さ
func _values(item: Item) -> Dictionary:
	var result := {}
	for effect in item.effects:
		result["%s %s" % [effect["type"], effect["stat"]]] = float(effect["value"])
	for key in item.weapon:
		var value = item.weapon[key]
		if value is String:
			continue
		if value is Dictionary:
			for stat in value:
				result["%s %s" % [key, stat]] = float(value[stat])
			continue
		# 攻撃間隔は短いほど強い
		result[key] = 1.0 / value if key == "interval" else float(value)
	return result


func _dps(item: Item) -> float:
	var s := Stats.calculate(item.effects, {}, item.weapon)
	return Stats.weapon_damage(s, item.weapon) * s["projectile_count"] * Skills.rhythm(item.weapon).size() * (1.0 + s["crit_chance"] / 100.0 * (s["crit_damage"] / 100.0 - 1.0))


func test_武器の威力はレアリティが1つ上がるごとに2割以上上がる():
	for base in _weapons():
		var rarities := ItemGenerator.rarities_of(base)
		for i in range(1, rarities.size()):
			var ratio := _dps(ItemGenerator.create(base["id"], rarities[i])) / _dps(ItemGenerator.create(base["id"], rarities[i - 1]))
			assert_gt(ratio, 1.2, "%s（%s）" % [base["name"], rarities[i]])


func test_同じレアリティの武器どうしの威力は大きくは離れない():
	for rarity in Item.RARITIES:
		var powers := _weapons().filter(func(b): return ItemGenerator.rarities_of(b).has(rarity)) \
			.map(func(b): return _dps(ItemGenerator.create(b["id"], rarity)))
		assert_lt(powers.max() / powers.min(), 1.6, rarity)


func test_途中のレアリティから出る種類があり低いレアリティでは出ない():
	var late := ItemGenerator.BASES.filter(func(b): return not ItemGenerator.rarities_of(b).has("common"))
	assert_gt(late.size(), 0)
	for seed in 300:
		var item := ItemGenerator.generate(_rng(seed), 1 + seed % 10)
		assert_has(ItemGenerator.rarities_of(ItemGenerator.find_base(item.base_id)), item.rarity)


func test_どの種類もレジェンダリーまである():
	for base in ItemGenerator.BASES:
		assert_eq(ItemGenerator.rarities_of(base).back(), "legendary", base["name"])


func test_レベルごとの落ちやすさはTFTの表と同じで合計は100():
	for row in [[1, [100, 0, 0, 0, 0]], [3, [75, 25, 0, 0, 0]], [5, [45, 33, 20, 2, 0]], [7, [16, 30, 43, 10, 1]],
			[11, [1, 2, 12, 50, 35]]]:
		assert_eq(ItemGenerator.rarity_odds(row[0]), row[1], "レベル %d" % row[0])
	for level in range(1, 12):
		assert_eq(ItemGenerator.rarity_odds(level).reduce(func(a, b): return a + b), 100, "レベル %d" % level)


func test_表より高いレベルでは最後の行と同じ():
	assert_eq(ItemGenerator.rarity_odds(30), ItemGenerator.rarity_odds(11))


func test_低いレベルではコモンだけが落ちる():
	for seed in 200:
		assert_eq(ItemGenerator.generate(_rng(seed), 1 + seed % 2).rarity, "common")


func test_レベルの表のとおりの割合で落ちる():
	var counts := {}
	for seed in 2000:
		var rarity := ItemGenerator.generate(_rng(seed), 9).rarity
		counts[rarity] = counts.get(rarity, 0) + 1

	for i in Item.RARITIES.size():
		assert_almost_eq(counts[Item.RARITIES[i]] / 2000.0, ItemGenerator.rarity_odds(9)[i] / 100.0, 0.04, Item.RARITIES[i])


func test_レアリティを指定して生成できる():
	for seed in 50:
		assert_eq(ItemGenerator.generate(_rng(seed), 1, "legendary").rarity, "legendary")


func test_生成したアイテムの効果はスキルツリーと同じ語彙として読み込める():
	var serializer := SkillTreeSerializer.new()
	for base in ItemGenerator.BASES:
		for rarity in ItemGenerator.rarities_of(base):
			var tree := serializer.from_dict({"version": SkillTreeSerializer.VERSION, "nodes": [
				{"id": 0, "parent": -1, "kind": "root", "effects": []},
				{"id": 1, "parent": 0, "kind": "small", "effects": ItemGenerator.create(base["id"], rarity).effects},
			]})
			assert_not_null(tree, "\n".join(serializer.errors))


func test_アイテムのスロットは種類で決まり武器と防具と指輪が出る():
	var slots := {}
	for seed in 200:
		var item := ItemGenerator.generate(_rng(seed), 10)
		assert_eq(item.slot, ItemGenerator.find_base(item.base_id)["slot"])
		slots[item.slot] = true
	assert_eq(slots.size(), 3)




func test_どの武器も攻撃の値をひと通り自分で持ち装備の効果では攻撃を変えない():
	for base in _weapons():
		var item := ItemGenerator.create(base["id"], "legendary")
		for key in ["damage", "range", "knockback", "projectile_count", "pierce", "life_steal"]:
			assert_has(item.weapon, key, base["name"])
		assert_false(item.weapon.has("crit_chance") or item.weapon.has("crit_damage"), "クリティカルはプレイヤーのステータス")
		assert_false(item.weapon.has("interval"), "ほかのスキルと同じ間隔で撃つので、武器ごとの間隔はない")
		for effect in item.effects:
			assert_false(Stats.is_bonus(effect["stat"]), base["name"])


func test_防具と指輪は武器の値を持たない():
	assert_eq(ItemGenerator.create("iron_ring", "common").weapon, {})


func test_アイテムにステータスに応じて別のステータスが伸びる効果はない():
	for base in ItemGenerator.BASES:
		for effect in base.get("effects", []):
			assert_ne(effect["type"], "per", base["name"])


func test_武器はそれぞれ初期スキルを持つ():
	for base in ItemGenerator.BASES.filter(func(b): return b["slot"] == "weapon"):
		var skill: String = ItemGenerator.create(base["id"], ItemGenerator.rarities_of(base)[0]).weapon.get("skill", "")
		assert_true(Skills.WEAPON_SKILLS.has(skill), "%s: %s" % [base["id"], skill])
	assert_eq(ItemGenerator.create("short_bow", "common").weapon["skill"], "shot")
	assert_eq(ItemGenerator.create("mist_dagger", "common").weapon["skill"], "strike")


# --- Brotato に倣った武器 ---

func test_どの武器もダメージが伸びるステータスを持つ():
	for base in ItemGenerator.BASES:
		if base["slot"] == "weapon":
			var scaling: Dictionary = base["weapon"].get("scaling", {})
			assert_false(scaling.is_empty(), base["id"])
			for stat in scaling:
				assert_has(Stats.DAMAGE_STATS + ["attack"], stat, base["id"])


func test_二連散弾銃は遠距離ダメージの80パーセントで伸びる4ダメージの弾を4発広げて撃ち貫くたびに弱まる():
	var weapon := ItemGenerator.create("double_barrel", "uncommon").weapon

	assert_eq([weapon["damage"], weapon["projectile_count"], weapon["scaling"]], [4, 4, {"ranged_damage": 80}])
	assert_eq([weapon["pierce"], weapon["pierce_falloff"]], [2, 30])
	assert_eq(ItemGenerator.create("double_barrel", "legendary").weapon["projectile_count"], 6)


func test_三連銃は1回の攻撃で3発続けて撃つ():
	var weapon := ItemGenerator.create("burst_rifle", "common").weapon

	assert_eq(weapon["burst"], 3)
	assert_eq(weapon["scaling"], {"ranged_damage": 100})


func test_近距離の武器は近距離ダメージで伸びる():
	for id in ["mist_dagger", "blood_sickle", "keen_needle", "sword"]:
		assert_true(ItemGenerator.create(id, "common").weapon["scaling"].has("melee_damage"), id)


func test_クリティカルの得意な武器は装備するとプレイヤーのクリティカル率と倍率を上げる():
	var needle := ItemGenerator.create("keen_needle", "legendary")

	assert_eq(needle.effects, [
		{"type": "flat", "stat": "crit_chance", "value": 35},
		{"type": "flat", "stat": "crit_damage", "value": 110}])


func test_剣は2回で近距離ダメージの100パーセントになるよう半分ずつ伸びる():
	var weapon := ItemGenerator.create("sword", "common").weapon

	assert_eq([weapon["skill"], weapon["scaling"]], ["thrust_sweep", {"melee_damage": 50}])
	assert_eq(Skills.rhythm(weapon), [0.0, 0.75] as Array[float], "付点8分音符＋16分音符")
