extends GutTest

# root(0) ─ a(1) ─ b(2)
var tree: SkillTree
var a: SkillNode
var b: SkillNode
var allocation: SkillAllocation
var tooltip: NodeTooltip


func before_each():
	tree = SkillTree.new()
	var root := tree.add_node(-1, 0)
	a = tree.add_node(root.id, 1)
	a.effects = [{"type": "flat", "stat": "attack", "value": 3}]
	b = tree.add_node(a.id, 2)
	b.kind = "keystone"
	b.name = "散弾"
	b.effects = [{"type": "more", "stat": "projectile_count", "value": 200}]
	allocation = SkillAllocation.new(tree, 5)
	tooltip = autofree(NodeTooltip.new())


func test_ノードの名前と効果と取得したときの変化を表示する():
	tooltip.show_node(a, allocation)

	assert_true(tooltip.visible)
	assert_string_contains(tooltip.text, "【小ノード】")
	assert_string_contains(tooltip.text, "攻撃力 +3")
	assert_string_contains(tooltip.text, "攻撃力 10 → 13")


func test_名前のあるノードは名前を表示する():
	tooltip.show_node(b, allocation)

	assert_string_contains(tooltip.text, "【散弾】")
	assert_string_contains(tooltip.text, "投射物の数 1 → 3")
	assert_string_contains(tooltip.text, "（まだ取得できません）")


func test_取得済みのノードは取得済みと表示する():
	allocation.unlock(a.id)

	tooltip.show_node(a, allocation)

	assert_string_contains(tooltip.text, "取得済み")
	assert_false(tooltip.text.contains("→"), "取得済みなら変化は出さない")


func test_ルートはスタート地点と表示する():
	tooltip.show_node(tree.get_node(0), allocation)

	assert_eq(tooltip.text, "スタート地点")


func test_ノードがなければ隠れる():
	tooltip.show_node(a, allocation)

	tooltip.show_node(null, allocation)

	assert_false(tooltip.visible)
