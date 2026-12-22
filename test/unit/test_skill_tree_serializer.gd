extends GutTest

var serializer: SkillTreeSerializer


func before_each():
	serializer = SkillTreeSerializer.new()


# root(0) ─ a(1) ─ b(2)
func _make_tree() -> SkillTree:
	var tree := SkillTree.new()
	var root := tree.add_node(-1, 0)
	var a := tree.add_node(root.id, 1)
	a.effects = [_flat("attack", 3)]
	var b := tree.add_node(a.id, 2)
	b.kind = "keystone"
	b.name = "ガラスの大砲"
	b.effects = [_more("attack", 80), _more("hp", -50)]
	return tree


func _flat(stat: String, value: int) -> Dictionary:
	return {"type": "flat", "stat": stat, "value": value}


func _more(stat: String, value: int) -> Dictionary:
	return {"type": "more", "stat": stat, "value": value}


func _root_entry() -> Dictionary:
	return {"id": 0, "parent": -1, "kind": "root", "effects": []}


func _entry(id: Variant, parent: Variant, effects: Variant = [_flat("hp", 10)], kind: Variant = "small") -> Dictionary:
	return {"id": id, "parent": parent, "kind": kind, "effects": effects}


func test_ツリーを辞書に変換すると各ノードのid・親・種類・名前・効果が含まれる():
	var data := serializer.to_dict(_make_tree())

	assert_eq(data["version"], 3)
	assert_eq(data["nodes"], [
		{"id": 0, "parent": -1, "kind": "root", "effects": []},
		{"id": 1, "parent": 0, "kind": "small", "effects": [_flat("attack", 3)]},
		{"id": 2, "parent": 1, "kind": "keystone", "name": "ガラスの大砲", "effects": [_more("attack", 80), _more("hp", -50)]},
	])


func test_辞書から読み込んだツリーは元のツリーと同じ構造と効果を持つ():
	var original := _make_tree()

	var loaded := serializer.from_dict(serializer.to_dict(original))

	assert_eq(serializer.to_dict(loaded), serializer.to_dict(original))


func test_読み込み時に深さと座標が計算される():
	var loaded := serializer.from_dict(serializer.to_dict(_make_tree()))

	assert_eq(loaded.nodes.map(func(n: SkillNode): return n.depth), [0, 1, 2])
	assert_eq(loaded.root().position, Vector2.ZERO)
	assert_gt(loaded.get_node(2).position.length(), loaded.get_node(1).position.length())


func test_IDが連番でなく親が子より後に書かれていても読み込める():
	var data := {"version": 3, "nodes": [
		_entry(70, 30, [_flat("hp", 10)]),
		_entry(30, 5, [_flat("attack", 1)]),
		{"id": 5, "parent": -1, "kind": "root", "effects": []},
	]}

	var loaded := serializer.from_dict(data)

	# ルートが0番、それ以外はファイルに書かれた順（70→1, 30→2）
	assert_eq(loaded.nodes.map(func(n: SkillNode): return n.parent_id), [-1, 2, 0])
	assert_eq(loaded.nodes.map(func(n: SkillNode): return n.depth), [0, 2, 1])


func test_JSON由来の小数は整数として扱う():
	var data: Dictionary = JSON.parse_string(JSON.stringify(serializer.to_dict(_make_tree())))

	var loaded := serializer.from_dict(data)

	assert_typeof(loaded.get_node(1).effects[0]["value"], TYPE_INT)


func test_idとparentで整数と小数が混在していても読み込める():
	var loaded := serializer.from_dict({"version": 3, "nodes": [_root_entry(), _entry(1, 0.0)]})

	assert_not_null(loaded, " / ".join(serializer.errors))


func _assert_rejected(nodes: Array, expected_message: String) -> void:
	var loaded := serializer.from_dict({"version": 3, "nodes": nodes})

	assert_null(loaded)
	assert_string_contains(" / ".join(serializer.errors), expected_message)


func test_ルートがない場合はエラーになる():
	_assert_rejected([_entry(1, 2)], "ルート")


func test_ルートが複数ある場合はエラーになる():
	_assert_rejected([_root_entry(), {"id": 1, "parent": -1, "kind": "root", "effects": []}], "ルート")


func test_存在しない親を指すノードがある場合はエラーになる():
	_assert_rejected([_root_entry(), _entry(1, 99)], "99")


func test_ルートから辿れないノードがある場合はエラーになる():
	# 1と2が互いを親にしていて、ルートにつながらない
	_assert_rejected([_root_entry(), _entry(1, 2), _entry(2, 1)], "辿れない")


func test_IDが重複している場合はエラーになる():
	_assert_rejected([_root_entry(), _entry(1, 0), _entry(1, 0)], "重複")


func test_必須項目がないノードがある場合はエラーになる():
	_assert_rejected([_root_entry(), {"id": 1, "kind": "small", "effects": []}], "parent")


func test_idが整数でない場合はエラーになる():
	_assert_rejected([_root_entry(), _entry("fire", 0)], "id")


func test_エラーがなければerrorsは空になる():
	serializer.from_dict({"version": 3, "nodes": [_entry(1, 2)]})

	serializer.from_dict(serializer.to_dict(_make_tree()))

	assert_eq(serializer.errors, [])


func test_未知の種類はエラーになる():
	_assert_rejected([_root_entry(), _entry(1, 0, [_flat("hp", 10)], "legendary")], "legendary")


func test_effectsが配列でない場合はエラーになる():
	_assert_rejected([_root_entry(), _entry(1, 0, "attack+3")], "effects")


func test_未知の効果の型はエラーになる():
	_assert_rejected([_root_entry(), _entry(1, 0, [{"type": "double", "stat": "hp", "value": 2}])], "double")


func test_未知のステータスはエラーになる():
	_assert_rejected([_root_entry(), _entry(1, 0, [_flat("magic", 10)])], "magic")


func test_整数でない効果の値はエラーになる():
	_assert_rejected([_root_entry(), _entry(1, 0, [{"type": "flat", "stat": "attack", "value": 2.5}])], "attack")


func test_flatとincreasedは0だとエラーになる():
	_assert_rejected([_root_entry(), _entry(1, 0, [{"type": "increased", "stat": "hp", "value": 0}])], "hp")
	_assert_rejected([_root_entry(), _entry(1, 0, [_flat("attack", 0)])], "attack")


func test_flatはキーストーンの代償としてマイナスにできる():
	var loaded := serializer.from_dict({"version": 3, "nodes": [
		_root_entry(), _entry(1, 0, [_flat("attack", 8), _flat("defense", -8)])]})

	assert_not_null(loaded, " / ".join(serializer.errors))


func test_moreは0やマイナス100以下だとエラーになる():
	_assert_rejected([_root_entry(), _entry(1, 0, [_more("speed", 0)])], "speed")
	_assert_rejected([_root_entry(), _entry(1, 0, [_more("speed", -100)])], "speed")


func test_旧形式のbonusesはflat効果として読み込める():
	var loaded := serializer.from_dict({"version": 1, "nodes": [
		{"id": 0, "parent": -1, "bonuses": {}},
		{"id": 1, "parent": 0, "bonuses": {"attack": 3, "hp": 20}},
	]})

	assert_not_null(loaded, " / ".join(serializer.errors))
	assert_eq(loaded.get_node(1).kind, "small")
	assert_eq(loaded.get_node(1).effects, [_flat("attack", 3), _flat("hp", 20)])


func test_ファイルに保存して読み込むと同じツリーに戻る():
	var path := "user://test_skill_tree.json"
	var original := _make_tree()

	assert_eq(serializer.save(original, path), OK)
	var loaded := serializer.load_file(path)
	DirAccess.remove_absolute(path)

	assert_eq(serializer.to_dict(loaded), serializer.to_dict(original))


func test_存在しないファイルを読み込むとエラーになる():
	assert_null(serializer.load_file("user://does_not_exist.json"))
	assert_false(serializer.errors.is_empty())


func test_不正なJSON文字列はエラーになる():
	assert_null(serializer.from_json("{nodes: [}"))
	assert_string_contains(" / ".join(serializer.errors), "JSON")


func test_JSONの最上位がオブジェクトでない場合はエラーになる():
	assert_null(serializer.from_json("[1, 2, 3]"))
	assert_false(serializer.errors.is_empty())


func test_生成したツリーを保存して読み込むとIDも含めて元に戻る():
	var original := SkillTreeGenerator.new().generate(777)

	var loaded := serializer.from_json(serializer.to_json(original))

	assert_eq(serializer.to_dict(loaded), serializer.to_dict(original))


func test_条件付き効果とon_hitを保存して読み込める():
	var tree := _make_tree()
	tree.get_node(1).effects = [
		{"type": "increased", "stat": "crit_chance", "value": 25, "condition": "enemy_blinded"},
		{"type": "on_hit", "chance": 20, "apply": "blind"},
	]

	var loaded := serializer.from_json(serializer.to_json(tree))

	assert_not_null(loaded, " / ".join(serializer.errors))
	assert_eq(loaded.get_node(1).effects, tree.get_node(1).effects)
	assert_typeof(loaded.get_node(1).effects[1]["chance"], TYPE_INT)


func test_移動速度と射程の効果を保存して読み込める():
	var tree := _make_tree()
	tree.get_node(1).effects = [_flat("move_speed", 15), {"type": "increased", "stat": "range", "value": 10}]

	var loaded := serializer.from_json(serializer.to_json(tree))

	assert_not_null(loaded, " / ".join(serializer.errors))
	assert_eq(loaded.get_node(1).effects, tree.get_node(1).effects)


func test_未知の条件はエラーになる():
	var effect := {"type": "increased", "stat": "attack", "value": 10, "condition": "rainy_day"}
	_assert_rejected([_root_entry(), _entry(1, 0, [effect])], "rainy_day")


func test_未知の状態異常はエラーになる():
	_assert_rejected([_root_entry(), _entry(1, 0, [{"type": "on_hit", "chance": 10, "apply": "freeze"}])], "freeze")


func test_on_hitの確率が1から100の整数でなければエラーになる():
	_assert_rejected([_root_entry(), _entry(1, 0, [{"type": "on_hit", "chance": 0, "apply": "blind"}])], "chance")
	_assert_rejected([_root_entry(), _entry(1, 0, [{"type": "on_hit", "chance": 101, "apply": "blind"}])], "chance")
	_assert_rejected([_root_entry(), _entry(1, 0, [{"type": "on_hit", "chance": 12.5, "apply": "blind"}])], "chance")


func test_overrideとconvertを保存して読み込める():
	var tree := _make_tree()
	tree.get_node(2).effects = [
		{"type": "override", "stat": "crit_chance", "value": 0},
		{"type": "convert", "from": "dodge", "to": "defense", "ratio": 200},
	]

	var loaded := serializer.from_json(serializer.to_json(tree))

	assert_not_null(loaded, " / ".join(serializer.errors))
	if loaded == null:
		return
	assert_eq(loaded.get_node(2).effects, tree.get_node(2).effects)
	assert_typeof(loaded.get_node(2).effects[1]["ratio"], TYPE_INT)


func test_overrideは未知のステータスや負の値だとエラーになる():
	_assert_rejected([_root_entry(), _entry(1, 0, [{"type": "override", "stat": "magic", "value": 0}])], "magic")
	_assert_rejected([_root_entry(), _entry(1, 0, [{"type": "override", "stat": "hp", "value": -1}])], "hp")


func test_convertは未知のステータスや同じステータスへの変換や正でないratioだとエラーになる():
	_assert_rejected([_root_entry(), _entry(1, 0, [{"type": "convert", "from": "magic", "to": "hp", "ratio": 100}])], "magic")
	_assert_rejected([_root_entry(), _entry(1, 0, [{"type": "convert", "from": "hp", "to": "mana", "ratio": 100}])], "mana")
	_assert_rejected([_root_entry(), _entry(1, 0, [{"type": "convert", "from": "hp", "to": "hp", "ratio": 100}])], "hp")
	_assert_rejected([_root_entry(), _entry(1, 0, [{"type": "convert", "from": "dodge", "to": "hp", "ratio": 0}])], "ratio")


func test_系統を保存して読み込める():
	var tree := _make_tree()
	tree.get_node(1).archetype = "warrior"
	tree.get_node(2).archetype = "assassin"

	var data := serializer.to_dict(tree)
	var loaded := serializer.from_dict(data)

	assert_eq(data["nodes"][1]["archetype"], "warrior")
	assert_false(data["nodes"][0].has("archetype"), "系統のないノードには書かない")
	assert_eq(loaded.get_node(1).archetype, "warrior")
	assert_eq(loaded.get_node(2).archetype, "assassin")
	assert_eq(loaded.get_node(0).archetype, "")


func test_未知の系統はエラーになる():
	var entry := _entry(1, 0)
	entry["archetype"] = "mage"

	var tree := serializer.from_dict({"version": 3, "nodes": [_root_entry(), entry]})

	assert_null(tree)
	assert_string_contains(" ".join(serializer.errors), "archetype")


func test_遺伝子と見えない親の遺伝子を保存して読み込める():
	var tree := _make_tree()
	tree.get_node(1).genes.assign(["attack", "hp"])
	tree.get_node(1).partner_genes.assign(["crit_chance", "attack"])

	var data := serializer.to_dict(tree)
	var loaded := serializer.from_dict(data)

	assert_false(data["nodes"][0].has("genes"), "遺伝子のないノードには書かない")
	assert_false(data["nodes"][0].has("partner_genes"))
	assert_eq(loaded.get_node(1).genes, tree.get_node(1).genes)
	assert_eq(loaded.get_node(1).partner_genes, tree.get_node(1).partner_genes)
	assert_eq(loaded.get_node(2).genes.size(), 0)


func test_遺伝子が知っているステータス2つでなければエラーになる():
	for key in ["genes", "partner_genes"]:
		for wrong in [["attack"], ["attack", "magic"], "attack", [1, 2]]:
			var entry := _entry(1, 0)
			entry[key] = wrong

			assert_null(serializer.from_dict({"version": 3, "nodes": [_root_entry(), entry]}), "%s: %s" % [key, wrong])
			assert_string_contains(" ".join(serializer.errors), key)


func test_防御力の式が変わる前の版は防御力の値を新しい式に合わせて読み込む():
	var data := {"version": 2, "nodes": [_root_entry(),
		_entry(1, 0, [_flat("defense", 15), _flat("hp", 20)]),
		_entry(2, 1, [_flat("defense", 1), _flat("defense", -8)]),
		_entry(3, 2, [{"type": "convert", "from": "dodge", "to": "defense", "ratio": 200}])]}

	var tree := serializer.from_dict(data)

	assert_eq(tree.get_node(1).effects, [_flat("defense", 2), _flat("hp", 20)])
	assert_eq(tree.get_node(2).effects, [_flat("defense", 1), _flat("defense", -1)], "0にはしない")
	assert_eq(tree.get_node(3).effects[0]["ratio"], 30)
	assert_eq(data["nodes"][1]["effects"][0]["value"], 15, "渡したデータは変えない")



func test_アクティブスキルのノードとスキルの強化を保存して読み込める():
	var tree := SkillTreeGenerator.new().generate(5)
	var serializer := SkillTreeSerializer.new()

	var loaded := serializer.from_json(serializer.to_json(tree))

	assert_not_null(loaded, str(serializer.errors))
	var skills := loaded.nodes.filter(func(n: SkillNode): return n.kind == "skill")
	assert_gt(skills.size(), 0)


func test_知らないスキルや強化は読み込めない():
	var serializer := SkillTreeSerializer.new()
	var data := {"version": SkillTreeSerializer.VERSION, "nodes": [
		{"id": 0, "parent": -1, "kind": "root", "effects": []},
		{"id": 1, "parent": 0, "kind": "skill", "effects": [{"type": "skill", "skill": "nothing"}]},
		{"id": 2, "parent": 1, "kind": "small", "effects": [{"type": "skill_mod", "skill": "slam", "mod": "nothing", "value": 1}]}]}

	assert_null(serializer.from_dict(data))
	assert_eq(serializer.errors.size(), 2, str(serializer.errors))
