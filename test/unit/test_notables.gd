extends GutTest


func test_名前付きノータブルは30種以上で名前が重ならない():
	var names := {}
	for template in Notables.ALL:
		assert_false(names.has(template["name"]), template["name"])
		names[template["name"]] = true
	for template in SkillTreeGenerator.KEYSTONES:
		assert_false(names.has(template["name"]), "キーストーンと同じ名前: %s" % template["name"])

	assert_gte(names.size(), 30)


func test_どの遺伝子にも合うノータブルが2種以上ある():
	for gene in SkillTreeGenerator.FLAT_RANGE:
		assert_gte(Notables.ALL.filter(func(t): return t["gene"] == gene).size(), 2, gene)


func test_効果はどれもツリーのファイルとして正しい書き方():
	for template in Notables.ALL:
		var serializer := SkillTreeSerializer.new()
		serializer.from_dict({"version": 2, "nodes": [{"id": 0, "parent": -1, "kind": "root", "effects": []},
			{"id": 1, "parent": 0, "kind": "notable", "name": template["name"], "effects": template["effects"]}]})
		assert_eq(serializer.errors, [] as Array[String], template["name"])


func test_ツリーの名前付きノータブルは遺伝子に合い1つのツリーに同じものは出ない():
	var gene_of := {}
	for template in Notables.ALL:
		gene_of[template["name"]] = template["gene"]
	var seen := {}
	for seed in 150:
		var in_tree := {}
		for node in SkillTreeGenerator.new().generate(seed).nodes:
			if node.kind == "notable" and gene_of.has(node.name):
				assert_has(node.genes, gene_of[node.name], "seed %d: %s" % [seed, node.name])
				assert_false(in_tree.has(node.name), "seed %d: %s が2つある" % [seed, node.name])
				in_tree[node.name] = true
				seen[node.name] = true

	assert_gte(seen.size(), Notables.ALL.size() - 2, "ほぼすべての種類が出る")


func test_貫通とEXPとドロップ率以外のどの家系にも合うキーストーンがある():
	var genes := SkillTreeGenerator.KEYSTONES.map(func(k): return k["gene"])
	for gene in SkillTreeGenerator.FLAT_RANGE:
		if not gene in ["pierce", "exp_gain", "drop_rate"]:
			assert_has(genes, gene)


func test_応じて伸びる効果はどれも1ごとで画面に0から出るステータスを数える():
	var templates: Array = Notables.ALL + SkillTreeGenerator.KEYSTONES
	for template in templates:
		for effect in template["effects"]:
			if effect["type"] == "per":
				assert_eq(effect["unit"], 1, template["name"])
				# クリティカル率は基礎値 5% を超えた分を数える
				assert_true(Stats.is_bonus(effect["from"]) or Stats.BASE[effect["from"]] == 0 or effect["from"] == "crit_chance", template["name"])
