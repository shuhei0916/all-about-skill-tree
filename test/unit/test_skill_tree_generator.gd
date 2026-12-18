extends GutTest

var generator: SkillTreeGenerator


func before_each():
	generator = SkillTreeGenerator.new()


func test_生成されたツリーにはルートノードが1つだけある():
	var tree := generator.generate(1)

	var roots := tree.nodes.filter(func(n: SkillNode): return n.parent_id == -1)
	assert_eq(roots.size(), 1)


func test_ルート以外にもノードが生成される():
	var tree := generator.generate(1)

	assert_gt(tree.nodes.size(), 1)


func test_ルート以外のノードはすべて存在する親を持つ():
	var tree := generator.generate(1)
	var ids := tree.nodes.map(func(n: SkillNode): return n.id)

	for node in tree.nodes:
		if node.parent_id == -1:
			continue
		assert_has(ids, node.parent_id, "ノード%dの親が存在しない" % node.id)


func test_すべてのノードの深さは最大深さ以下である():
	generator.max_depth = 3
	var tree := generator.generate(1)

	for node in tree.nodes:
		assert_lte(node.depth, 3)


func test_同じシードからは同じツリーが生成される():
	var a := generator.generate(42)
	var b := generator.generate(42)

	assert_eq(_structure_of(a), _structure_of(b))


func test_異なるシードからは異なるツリーが生成される():
	var a := generator.generate(1)
	var b := generator.generate(2)

	assert_ne(_structure_of(a), _structure_of(b))


# ツリーの形を比較できるよう、各ノードの親IDの並びに変換する
func _structure_of(tree: SkillTree) -> Array:
	return tree.nodes.map(func(n: SkillNode): return n.parent_id)


func test_ルートは中心に配置される():
	var tree := generator.generate(1)

	assert_eq(tree.root().position, Vector2.ZERO)


func test_ノードは親よりも中心から遠くに配置される():
	var tree := generator.generate(1)

	for node in tree.nodes:
		if node.parent_id == -1:
			continue
		var parent := tree.get_node(node.parent_id)
		assert_gt(node.position.length(), parent.position.length())


func test_ルート以外のノードは効果を持つ():
	var tree := generator.generate(1)

	for node in tree.nodes:
		if node.parent_id == -1:
			continue
		assert_false(node.effects.is_empty(), "ノード%dに効果がない" % node.id)


func test_生成したツリーは読み込み時の検証を通る():
	var serializer := SkillTreeSerializer.new()
	for seed in 20:
		var data := serializer.to_dict(generator.generate(seed))

		assert_not_null(serializer.from_dict(data), "seed %d: %s" % [seed, " / ".join(serializer.errors)])


func test_ルートは効果を持たない():
	var tree := generator.generate(1)

	assert_true(tree.root().effects.is_empty())


func _nodes_of_kind(tree: SkillTree, kind: String) -> Array:
	return tree.nodes.filter(func(n: SkillNode): return n.kind == kind)


func test_生成されたツリーにはsmall・notable・keystoneが含まれる():
	for seed in 20:
		var tree := generator.generate(seed)

		assert_eq(tree.root().kind, "root")
		assert_false(_nodes_of_kind(tree, "small").is_empty(), "seed %d" % seed)
		assert_false(_nodes_of_kind(tree, "notable").is_empty(), "seed %d" % seed)
		assert_false(_nodes_of_kind(tree, "keystone").is_empty(), "seed %d" % seed)


func test_keystoneは枝の末端に置かれる():
	for seed in 20:
		var tree := generator.generate(seed)

		for node in _nodes_of_kind(tree, "keystone"):
			assert_true(tree.children_of(node.id).is_empty(), "seed %d: ノード%dの先にまだノードがある" % [seed, node.id])


func _count_over_seeds(predicate: Callable) -> int:
	var count := 0
	for seed in 20:
		var tree := generator.generate(seed)
		count += tree.nodes.filter(func(n: SkillNode): return predicate.call(tree, n)).size()
	return count


func test_notableは枝の途中にも置かれる():
	var count := _count_over_seeds(func(tree: SkillTree, n: SkillNode):
		return n.kind == "notable" and not tree.children_of(n.id).is_empty())

	assert_gt(count, 0)


func test_末端にはsmallも置かれる():
	var count := _count_over_seeds(func(tree: SkillTree, n: SkillNode):
		return n.kind == "small" and tree.children_of(n.id).is_empty())

	assert_gt(count, 0)


func test_notableはルート以外のノードの3割以下():
	var notables := _count_over_seeds(func(_t: SkillTree, n: SkillNode): return n.kind == "notable")
	var non_root := _count_over_seeds(func(_t: SkillTree, n: SkillNode): return n.kind != "root")

	assert_lte(float(notables) / non_root, 0.3)


# Brotato のアイテムのように、ステータスは足し算で伸ばす。掛け算（increased・more）は使わない
func test_ツリーには掛け算の効果がない():
	for seed in 30:
		for effect in _all_effects(generator.generate(seed)):
			assert_does_not_have(["increased", "more"], effect["type"], "seed %d: %s" % [seed, effect])


func test_smallはflatを1つ持つ():
	var tree := generator.generate(1)

	for node in _nodes_of_kind(tree, "small"):
		assert_eq(node.effects.size(), 1)
		assert_eq(node.effects[0]["type"], "flat")
		assert_gt(node.effects[0]["value"], 0)


func test_smallのflatにはすべてのステータスが出るが投射物の数は出ない():
	var flat_stats := {}
	for seed in 30:
		for node in _nodes_of_kind(generator.generate(seed), "small"):
			flat_stats[node.effects[0]["stat"]] = true

	for stat in Stats.NAMES:
		if stat == "projectile_count":
			assert_does_not_have(flat_stats, stat, "投射物の数は強すぎるので小ノードには出さない")
		else:
			assert_has(flat_stats, stat)


func test_テーマのないnotableは違うステータスのflatを2つ持ち小ノードより値が大きい():
	var checked := 0
	for seed in 20:
		var tree := generator.generate(seed)
		for node in _nodes_of_kind(tree, "notable").filter(func(n: SkillNode): return n.name == ""):
			checked += 1
			assert_eq(node.effects.size(), 2)
			assert_ne(node.effects[0]["stat"], node.effects[1]["stat"])
			for effect in node.effects:
				assert_eq(effect["type"], "flat")
				assert_gte(effect["value"], SkillTreeGenerator.FLAT_RANGE[effect["stat"]][1])
	assert_gt(checked, 0)


func test_keystoneは名前を持ちプラスの足し算とマイナスの足し算を両方持つ():
	for seed in 50:
		for node in _nodes_of_kind(generator.generate(seed), "keystone"):
			assert_ne(node.name, "")
			# ルールを変えるキーストーン（override・convert）は、利得と代償が足し算の形をとらない
			if node.effects.any(func(e): return e["type"] in ["override", "convert"]):
				continue
			var flats: Array = node.effects.filter(func(e): return e["type"] == "flat").map(func(e): return e["value"])
			assert_true(flats.any(func(v): return v > 0), "%s に利得がない" % node.name)
			assert_true(flats.any(func(v): return v < 0), "%s に代償がない" % node.name)


## どれかのシードで生成されたツリーから、その名前のキーストーンを探す
func _find_keystone(name: String) -> SkillNode:
	for seed in 50:
		for node in _nodes_of_kind(generator.generate(seed), "keystone"):
			if node.name == name:
				return node
	return null


func test_キーストーン散弾は投射物の数を増やし攻撃力を下げる():
	var found := _find_keystone("散弾")
	assert_not_null(found, "どのシードにも散弾が出ない")
	if found == null:
		return

	var stats := Stats.calculate(found.effects)
	assert_gt(stats["projectile_count"], Stats.BASE["projectile_count"])
	assert_lt(stats["attack"], Stats.BASE["attack"])


func test_キーストーン確実な一撃はクリティカル率を0にし攻撃力を上げる():
	var found := _find_keystone("確実な一撃")
	assert_not_null(found, "どのシードにも確実な一撃が出ない")
	if found == null:
		return

	var effects := found.effects.duplicate()
	effects.append({"type": "flat", "stat": "crit_chance", "value": 30})
	var stats := Stats.calculate(effects)
	assert_eq(stats["crit_chance"], 0.0)
	assert_gt(stats["attack"], Stats.BASE["attack"])


func test_キーストーン鉄の反射は回避率を0にしその分防御力を上げる():
	var found := _find_keystone("鉄の反射")
	assert_not_null(found, "どのシードにも鉄の反射が出ない")
	if found == null:
		return

	var effects := found.effects.duplicate()
	effects.append({"type": "flat", "stat": "dodge", "value": 10})
	var stats := Stats.calculate(effects)
	assert_eq(stats["dodge"], 0.0)
	assert_gt(stats["defense"], Stats.BASE["defense"])


func _all_effects(tree: SkillTree) -> Array:
	var effects := []
	for node in tree.nodes:
		effects.append_array(node.effects)
	return effects


func test_生成されたツリーには条件付き効果を持つノードが含まれる():
	for seed in 20:
		var effects := _all_effects(generator.generate(seed))

		assert_true(effects.any(func(e): return e.has("condition")), "seed %d" % seed)


func test_敵の状態異常を条件とする効果があれば付与する手段もある():
	var condition_to_status := {"enemy_blinded": "blind", "enemy_poisoned": "poison"}
	for seed in 30:
		var effects := _all_effects(generator.generate(seed))
		var applied := effects.filter(func(e): return e["type"] == "on_hit").map(func(e): return e["apply"])

		for effect in effects:
			var status = condition_to_status.get(effect.get("condition"))
			if status != null:
				assert_has(applied, status, "seed %d: %s を付与する手段がない" % [seed, status])


func _branch_of(tree: SkillTree, node: SkillNode) -> SkillNode:
	while node.depth > 1:
		node = tree.get_node(node.parent_id)
	return node


func test_ルート以外のノードはすべて系統を持ちルートは持たない():
	var tree := generator.generate(1)

	for node in tree.nodes:
		if node.kind == "root":
			assert_eq(node.archetype, "")
		else:
			assert_has(Archetype.NAMES, node.archetype, "node %d" % node.id)


func test_ルート直下の枝には3つの系統がひとかたまりずつ並ぶ():
	for seed in 20:
		var tree := generator.generate(seed)
		var branches := tree.children_of(tree.root().id)
		var order: Array = branches.map(func(n: SkillNode): return n.archetype)

		# 円周を一周したとき、系統が切り替わるのはちょうど3回（それぞれひとかたまり）
		var changes := 0
		for i in order.size():
			if order[i] != order[(i + 1) % order.size()]:
				changes += 1
		assert_eq(changes, 3, "seed %d: %s" % [seed, order])


func test_子ノードはたいてい親の系統を受け継ぎときどき変わる():
	var inherited := 0
	var total := 0
	for seed in 40:
		var tree := generator.generate(seed)
		for node in tree.nodes:
			if node.depth < 2:
				continue
			total += 1
			if node.archetype == tree.get_node(node.parent_id).archetype:
				inherited += 1
	var ratio := float(inherited) / total

	assert_almost_eq(ratio, 1.0 - SkillTreeGenerator.MUTATION_CHANCE, 0.05)
	assert_lt(inherited, total, "突然変異も起きる")


func test_小ノードのステータスはたいていその系統のステータス():
	var matched := 0
	var total := 0
	for seed in 40:
		for node in generator.generate(seed).nodes:
			if node.kind != "small":
				continue
			total += 1
			if Archetype.STAT_WEIGHTS[node.archetype].has(node.effects[0]["stat"]):
				matched += 1

	assert_gt(float(matched) / total, 0.8)


func test_名前のないノータブルのステータスはその系統のステータス():
	for seed in 20:
		for node in generator.generate(seed).nodes:
			if node.kind != "notable" or node.name != "":
				continue
			for effect in node.effects:
				assert_true(Archetype.STAT_WEIGHTS[node.archetype].has(effect["stat"]),
					"seed %d: %s の %s" % [seed, node.archetype, effect["stat"]])


func test_キーストーンはたいていその枝の系統のもの():
	var by_name := {}
	for template in SkillTreeGenerator.KEYSTONES:
		by_name[template["name"]] = template["archetype"]
	var matched := 0
	var total := 0
	for seed in 40:
		for node in generator.generate(seed).nodes:
			if node.kind == "keystone":
				total += 1
				if by_name[node.name] == node.archetype:
					matched += 1

	assert_gt(float(matched) / total, 0.9)


func test_テーマの付与する側は活かす側と同じ枝のより浅いところに置かれる():
	var same_branch := 0
	var total := 0
	for seed in 40:
		var tree := generator.generate(seed)
		for theme in SkillTreeGenerator.THEMES:
			if theme["enabler"].is_empty():
				continue
			var enabler := _find_named(tree, theme["enabler"]["name"])
			if enabler == null:
				continue
			for payoff in theme["payoffs"]:
				var node := _find_named(tree, payoff["name"])
				assert_lte(enabler.depth, node.depth, "seed %d: %s" % [seed, payoff["name"]])
				total += 1
				if _branch_of(tree, enabler) == _branch_of(tree, node):
					same_branch += 1

	assert_gt(total, 0)
	assert_gt(float(same_branch) / total, 0.8)


func _find_named(tree: SkillTree, node_name: String) -> SkillNode:
	for node in tree.nodes:
		if node.name == node_name:
			return node
	return null
