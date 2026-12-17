extends GutTest


func _rng(seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return rng


func _count(item: Item, kind: String) -> int:
	return item.affixes.filter(func(a: Dictionary): return a["kind"] == kind).size()


func test_同じシードと同じアイテムレベルからは同じアイテムができる():
	for seed in 20:
		var a := ItemGenerator.generate(_rng(seed), 5)
		var b := ItemGenerator.generate(_rng(seed), 5)
		assert_eq(a.base_id, b.base_id)
		assert_eq(a.rarity, b.rarity)
		assert_eq(a.affixes, b.affixes)
		assert_eq(a.display_name(), b.display_name())


func test_ノーマルは接辞を持たずベースの暗黙の効果だけを持つ():
	for seed in 20:
		var item := ItemGenerator.generate(_rng(seed), 10, "normal")
		assert_eq(item.affixes, [])
		assert_eq(item.effects(), ItemGenerator.find_base(item.base_id)["implicits"])


func test_マジックは接辞を1から2個持ちプレフィックスとサフィックスは各1個まで():
	var counts := {}
	for seed in 100:
		var item := ItemGenerator.generate(_rng(seed), 10, "magic")
		assert_between(item.affixes.size(), 1, 2)
		assert_lte(_count(item, "prefix"), 1)
		assert_lte(_count(item, "suffix"), 1)
		counts[item.affixes.size()] = true
	# 1個のものも2個のものも出る
	assert_eq(counts.size(), 2)


func test_レアは接辞を3から4個持ちプレフィックスとサフィックスは各2個まで():
	for level in [1, 10]:
		for seed in 100:
			var item := ItemGenerator.generate(_rng(seed), level, "rare")
			assert_between(item.affixes.size(), 3, 4)
			assert_lte(_count(item, "prefix"), 2)
			assert_lte(_count(item, "suffix"), 2)


func test_同じ接辞は1つのアイテムに2回付かない():
	for seed in 100:
		var item := ItemGenerator.generate(_rng(seed), 10, "rare")
		var ids := {}
		for affix in item.affixes:
			assert_false(ids.has(affix["id"]), "接辞 %s が重複している" % affix["id"])
			ids[affix["id"]] = true


func test_アイテムレベルが足りない段階の接辞とベースは出ない():
	for seed in 200:
		var item := ItemGenerator.generate(_rng(seed), 2, "rare")
		assert_lte(ItemGenerator.find_base(item.base_id)["level"], 2)
		for affix in item.affixes:
			assert_lte(affix["level"], 2, "接辞 %s の段階" % affix["id"])


func test_アイテムレベルが高ければ高い段階の接辞やベースも出る():
	var max_affix_level := 0
	var max_base_level := 0
	for seed in 200:
		var item := ItemGenerator.generate(_rng(seed), 10, "rare")
		max_base_level = maxi(max_base_level, ItemGenerator.find_base(item.base_id)["level"])
		for affix in item.affixes:
			max_affix_level = maxi(max_affix_level, affix["level"])
	assert_gt(max_affix_level, 2)
	assert_gt(max_base_level, 2)


func test_接辞の値は段階の範囲に収まる():
	for seed in 100:
		var item := ItemGenerator.generate(_rng(seed), 10, "rare")
		for affix in item.affixes:
			var tier := ItemGenerator.find_tier(affix["id"], affix["level"])
			var value: int = affix["effect"]["chance"] if affix["effect"]["type"] == "on_hit" else affix["effect"]["value"]
			assert_between(value, tier["min"], tier["max"])


func test_アイテムレベルとベースの大きさが入る():
	var item := ItemGenerator.generate(_rng(1), 4)

	assert_eq(item.item_level, 4)
	assert_eq(item.size, ItemGenerator.find_base(item.base_id)["size"])


func test_ノーマルの名前はベース名():
	var item := ItemGenerator.generate(_rng(1), 5, "normal")

	assert_eq(item.display_name(), item.base_name)


func test_マジックの名前はサフィックスとプレフィックスの名前をベース名の前に付ける():
	for seed in 50:
		var item := ItemGenerator.generate(_rng(seed), 5, "magic")
		var expected := ""
		for kind in ["suffix", "prefix"]:
			for affix in item.affixes:
				if affix["kind"] == kind:
					expected += affix["name"]
		assert_eq(item.display_name(), expected + item.base_name)


func test_レアの名前はベース名とは別の名前():
	var item := ItemGenerator.generate(_rng(1), 5, "rare")

	assert_ne(item.rare_name, "")
	assert_eq(item.display_name(), item.rare_name)


func test_レアリティを指定しなければノーマルがいちばん多くレアがいちばん少ない():
	var counts := {"normal": 0, "magic": 0, "rare": 0}
	for seed in 300:
		counts[ItemGenerator.generate(_rng(seed), 5).rarity] += 1

	assert_gt(counts["normal"], counts["magic"])
	assert_gt(counts["magic"], counts["rare"])
	assert_gt(counts["rare"], 0)


func test_生成したアイテムの効果はスキルツリーと同じ語彙として読み込める():
	var serializer := SkillTreeSerializer.new()
	for seed in 100:
		var item := ItemGenerator.generate(_rng(seed), 10)
		var tree := serializer.from_dict({"version": SkillTreeSerializer.VERSION, "nodes": [
			{"id": 0, "parent": -1, "kind": "root", "effects": []},
			{"id": 1, "parent": 0, "kind": "small", "effects": item.effects()},
		]})
		assert_not_null(tree, "\n".join(serializer.errors))


func test_アイテムのスロットはベースで決まり防具と指輪も出る():
	var slots := {}
	for seed in 200:
		var item := ItemGenerator.generate(_rng(seed), 10)
		assert_eq(item.slot, ItemGenerator.find_base(item.base_id)["slot"])
		slots[item.slot] = true
	assert_eq(slots.keys().size(), 3)
	assert_true(slots.has("armor"))
	assert_true(slots.has("ring"))


func test_接辞はそのスロットに付くものだけが付く():
	for seed in 300:
		var item := ItemGenerator.generate(_rng(seed), 10, "rare")
		for affix in item.affixes:
			assert_true(ItemGenerator.find_affix(affix["id"])["slots"].has(item.slot),
				"%s が %s に付いた" % [affix["id"], item.slot])


func test_ベースを指定して接辞のないノーマルのアイテムを作れる():
	var item := ItemGenerator.create("leather_armor")

	assert_eq(item.base_id, "leather_armor")
	assert_eq(item.base_name, "革の鎧")
	assert_eq(item.slot, "armor")
	assert_eq(item.rarity, "normal")
	assert_eq(item.item_level, 1)
	assert_eq(item.size, Vector2i(2, 3))
	assert_eq(item.implicits, [{"type": "flat", "stat": "defense", "value": 8}])
	assert_eq(item.affixes, [])
	# ベースの定義を書き換えないよう、効果は複製する
	item.implicits[0]["value"] = 99
	assert_eq(ItemGenerator.find_base("leather_armor")["implicits"][0]["value"], 8)
