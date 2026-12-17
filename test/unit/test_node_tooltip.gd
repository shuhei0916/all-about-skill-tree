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
	assert_string_contains(tooltip.text, "攻撃力 +3")
	assert_string_contains(tooltip.text, "攻撃力 10 → 13")


func test_名前のないノードは種類名を出さない():
	b.name = ""

	tooltip.show_node(a, allocation)
	assert_false(tooltip.text.contains("小ノード"))
	assert_false(tooltip.text.contains("【"), "名前の行そのものを出さない")

	tooltip.show_node(b, allocation)
	assert_false(tooltip.text.contains("キーストーン"))


func test_効果と変化の行にステータスのアイコンを付ける():
	tooltip.show_node(a, allocation)

	var icon := "[img=%d]%s[/img]" % [NodeTooltip.ICON_SIZE, Stats.icon_path("attack")]
	assert_eq(tooltip.bbcode.count(icon), 2, "効果の行と変化の行")


func test_名前のあるノードは名前を表示する():
	tooltip.show_node(b, allocation)

	assert_string_contains(tooltip.text, "【散弾】")
	assert_string_contains(tooltip.text, "投射物の数 1 → 3")
	assert_false(tooltip.text.contains("まだ取得できません"), "取得できないことはクリックしたときに知らせる")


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


const BOUNDS := Rect2(0, 0, 1000, 600)
const SIZE := Vector2(200, 100)


func test_カーソルの右下に出す():
	var pos := NodeTooltip.place(Vector2(100, 100), SIZE, BOUNDS)

	assert_eq(pos, Vector2(100, 100) + NodeTooltip.CURSOR_OFFSET)


func test_右にはみ出すときはカーソルの左に出す():
	var pos := NodeTooltip.place(Vector2(900, 100), SIZE, BOUNDS)

	assert_eq(pos.x, 900 - NodeTooltip.CURSOR_OFFSET.x - SIZE.x)


func test_下にはみ出すときはカーソルの上に出す():
	var pos := NodeTooltip.place(Vector2(100, 550), SIZE, BOUNDS)

	assert_eq(pos.y, 550 - NodeTooltip.CURSOR_OFFSET.y - SIZE.y)


func test_どちらに出してもはみ出すときは画面の内側に収める():
	# 高さが画面とほぼ同じなので、上下どちらに出してもはみ出す
	var pos := NodeTooltip.place(Vector2(100, 300), Vector2(200, 580), BOUNDS)

	assert_eq(pos.y, 0.0)


func _magic_bow() -> Item:
	var item := Item.new()
	item.base_name = "短弓"
	item.rarity = "magic"
	item.item_level = 3
	item.implicits = [{"type": "flat", "stat": "range", "value": 60}]
	item.affixes = [{"id": "attack_flat", "kind": "prefix", "name": "鋭い", "level": 1,
		"effect": {"type": "flat", "stat": "attack", "value": 3}}]
	return item


func test_アイテムの名前と種類と効果と装備したときの変化を表示する():
	var equipment := Equipment.new()

	tooltip.show_item(_magic_bow(), allocation, equipment)

	assert_true(tooltip.visible)
	assert_string_contains(tooltip.text, "【鋭い短弓】")
	assert_string_contains(tooltip.text, "短弓　マジック　アイテムレベル 3")
	assert_string_contains(tooltip.text, "射程 +60")
	assert_string_contains(tooltip.text, "攻撃力 +3")
	assert_string_contains(tooltip.text, "装備すると")
	assert_string_contains(tooltip.text, "攻撃力 10 → 13")
	assert_string_contains(tooltip.text, "射程 300 → 360")


func test_装備中の武器と入れ替えたときの変化を表示する():
	var inventory := Inventory.new()
	var equipment := Equipment.new()
	var old := _magic_bow()
	inventory.add(old)
	equipment.equip(old, inventory)
	allocation.extra_sources = equipment.sources()
	var wand := Item.new()
	wand.base_name = "ワンド"

	tooltip.show_item(wand, allocation, equipment)

	assert_string_contains(tooltip.text, "攻撃力 13 → 10")
	assert_string_contains(tooltip.text, "射程 360 → 300")


func test_装備中の武器には装備中と表示する():
	var inventory := Inventory.new()
	var equipment := Equipment.new()
	var bow := _magic_bow()
	inventory.add(bow)
	equipment.equip(bow, inventory)
	allocation.extra_sources = equipment.sources()

	tooltip.show_item(bow, allocation, equipment)

	assert_string_contains(tooltip.text, "装備中")
	assert_false(tooltip.text.contains("装備すると"))


func test_指輪は空いている指輪欄に入れたときの変化を表示する():
	var inventory := Inventory.new()
	var equipment := Equipment.new()
	var ring := Item.new()
	ring.slot = "ring"
	ring.base_name = "紅玉の指輪"
	ring.implicits = [{"type": "flat", "stat": "attack", "value": 2}]
	inventory.add(ring)
	equipment.equip(ring, inventory)
	allocation.extra_sources = equipment.sources()
	var new_ring := Item.new()
	new_ring.slot = "ring"
	new_ring.implicits = [{"type": "flat", "stat": "attack", "value": 3}]

	tooltip.show_item(new_ring, allocation, equipment)

	# 1つ目の指輪はそのままで、2つ目の指輪欄に入る
	assert_string_contains(tooltip.text, "攻撃力 12 → 15")


func test_ステータスの内訳を表示する():
	allocation.unlock(a.id)
	allocation.extra_sources = [{"label": "鋭い短弓", "effects": [{"type": "flat", "stat": "attack", "value": 4}]}]

	tooltip.show_stat("attack", allocation)

	assert_true(tooltip.visible)
	assert_string_contains(tooltip.text, "攻撃力 17")
	assert_string_contains(tooltip.text, "基礎 10")
	assert_string_contains(tooltip.text, "スキルツリー　+3")
	assert_string_contains(tooltip.text, "鋭い短弓　+4")
	assert_string_contains(tooltip.bbcode, Stats.icon_path("attack"))


func test_ステータスが空なら隠れる():
	tooltip.show_stat("attack", allocation)

	tooltip.show_stat("", allocation)

	assert_false(tooltip.visible)
