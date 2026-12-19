extends GutTest
## アイテムの性能は「種類×レアリティ」だけで決まる（Brotato の武器のティアに倣う）。


func _rng(seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return rng


func _weapons() -> Array:
	return ItemGenerator.BASES.filter(func(b: Dictionary): return b["slot"] == "weapon")


func test_同じシードと同じウェーブからは同じアイテムができる():
	for seed in 20:
		var a := ItemGenerator.generate(_rng(seed), 5)
		var b := ItemGenerator.generate(_rng(seed), 5)
		assert_eq(a.base_id, b.base_id)
		assert_eq(a.rarity, b.rarity)
		assert_eq(a.effects, b.effects)


func test_種類とレアリティが同じならどのウェーブで落ちても性能は同じ():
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
	assert_eq(item.effects, [{"type": "flat", "stat": "defense", "value": 8}])


func test_作ったアイテムの効果を書き換えても次に作るものは変わらない():
	ItemGenerator.create("leather_armor", "common").effects[0]["value"] = 99

	assert_eq(ItemGenerator.create("leather_armor", "common").effects[0]["value"], 8)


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


## 効果 -> 強さ。「N 増えるごとに V」は、N が小さいほど強いので V / N で比べる
func _values(item: Item) -> Dictionary:
	var result := {}
	for effect in item.effects:
		result["%s %s" % [effect["type"], effect["stat"]]] = effect["value"] / float(effect.get("unit", 1))
	return result


func _dps(item: Item) -> float:
	var s := Stats.calculate(item.effects)
	return s["attack"] * s["speed"] * s["projectile_count"] * (1.0 + s["crit_chance"] / 100.0 * (s["crit_damage"] / 100.0 - 1.0))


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


func test_最初のウェーブではコモンだけが落ちる():
	for seed in 200:
		assert_eq(ItemGenerator.generate(_rng(seed), 1).rarity, "common")


func test_ウェーブが進むほど高いレアリティが落ちやすくなる():
	var previous := 0.0
	for wave in range(1, StageRoute.LENGTH + 1):
		var chances := ItemGenerator.rarity_chances(wave)
		var total := 0.0
		var average := 0.0
		for i in Item.RARITIES.size():
			var chance: float = chances[Item.RARITIES[i]]
			assert_between(chance, 0.0, 1.0)
			total += chance
			average += chance * i
		assert_almost_eq(total, 1.0, 0.0001, "ウェーブ %d の合計" % wave)
		if wave > 1:
			assert_gt(average, previous, "ウェーブ %d" % wave)
		previous = average


func test_最後のウェーブではどのレアリティも落ちレジェンダリーがいちばん珍しい():
	var counts := {"common": 0, "uncommon": 0, "rare": 0, "legendary": 0}
	for seed in 1000:
		counts[ItemGenerator.generate(_rng(seed), StageRoute.LENGTH).rarity] += 1

	for rarity in Item.RARITIES:
		assert_almost_eq(counts[rarity] / 1000.0, ItemGenerator.rarity_chances(StageRoute.LENGTH)[rarity], 0.05, rarity)
	assert_gt(counts["legendary"], 0)
	assert_eq(counts.values().min(), counts["legendary"])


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


func test_威力の元になるステータスがそれぞれ違う武器が8種ある():
	var sources := {}
	for base in _weapons():
		for effect in base["effects"]:
			if effect["type"] == "per":
				sources[effect["from"]] = base["name"]

	assert_eq(sources.size(), 8)
