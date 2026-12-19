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


func test_ノードの効果を表示し取得したときの変化は出さない():
	tooltip.show_node(a, allocation)

	assert_true(tooltip.visible)
	assert_string_contains(tooltip.text, "攻撃力 +3")
	assert_false(tooltip.text.contains("→"))
	assert_false(tooltip.text.contains("取得すると"))


func test_名前のないノードは種類名を出さない():
	b.name = ""

	tooltip.show_node(a, allocation)
	assert_false(tooltip.text.contains("小ノード"))
	assert_false(tooltip.text.contains("【"), "名前の行そのものを出さない")

	tooltip.show_node(b, allocation)
	assert_false(tooltip.text.contains("キーストーン"))


func test_効果の行にステータスのアイコンを付ける():
	tooltip.show_node(a, allocation)

	var icon := "[img=%d]%s[/img]" % [NodeTooltip.ICON_SIZE, Stats.icon_path("attack")]
	assert_eq(tooltip.bbcode.count(icon), 1)


func test_名前のあるノードは名前を表示する():
	tooltip.show_node(b, allocation)

	assert_true(tooltip.text.begins_with("散弾\nキーストーン\n"))
	assert_false(tooltip.text.contains("→"))
	assert_false(tooltip.text.contains("まだ取得できません"), "取得できないことはクリックしたときに知らせる")


func test_取得済みのノードは取得済みと表示する():
	allocation.unlock(a.id)

	tooltip.show_node(a, allocation)

	assert_string_contains(tooltip.text, "取得済み")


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


func _rare_bow() -> Item:
	var item := Item.new()
	item.base_name = "短弓"
	item.rarity = "rare"
	item.effects = [{"type": "flat", "stat": "range", "value": 60}, {"type": "flat", "stat": "attack", "value": 3}]
	return item


func test_アイテムの名前と種類と効果を表示し装備したときの変化は出さない():
	var equipment := Equipment.new()

	tooltip.show_item(_rare_bow(), equipment)

	assert_true(tooltip.visible)
	assert_true(tooltip.text.begins_with("短弓\nレア　武器\n"), tooltip.text)
	assert_string_contains(tooltip.text, "射程 +60")
	assert_string_contains(tooltip.text, "攻撃力 +3")
	assert_false(tooltip.text.contains("アイテムレベル"))
	assert_false(tooltip.text.contains("――"), "追加効果がないので区切り線もない")
	assert_false(tooltip.text.contains("装備すると"))
	assert_false(tooltip.text.contains("→"))


func test_長い行も途中で折り返さず説明の幅を広げる():
	add_child(tooltip)
	var item := _rare_bow()
	item.base_name = "とても長い名前の紅玉の指輪"

	tooltip.show_item(item, Equipment.new())
	await wait_process_frames(2)

	var label: RichTextLabel = tooltip._label
	assert_eq(label.get_line_count(), label.get_parsed_text().split("\n").size(), "1行が2行に折り返されていない")
	assert_gt(tooltip.size.x, NodeTooltip.WIDTH, "長い行に合わせて広がる")


func test_短い説明でも幅は最小の幅より狭くならない():
	add_child(tooltip)

	tooltip.show_node(a, allocation)
	await wait_process_frames(2)

	assert_gte(tooltip.size.x, NodeTooltip.WIDTH)


func test_同じ欄に装備しているアイテムがあればShiftで比較できると案内する():
	var inventory := Inventory.new()
	var equipment := Equipment.new()
	var old := _rare_bow()
	inventory.add(old)
	equipment.equip(old, inventory)
	var wand := Item.new()
	wand.base_name = "ワンド"

	tooltip.show_item(wand, equipment)

	assert_string_contains(tooltip.text, "Shift")


func test_比較する装備がなければShiftの案内を出さない():
	tooltip.show_item(_rare_bow(), Equipment.new())

	assert_false(tooltip.text.contains("Shift"))


func test_装備中のアイテムには装備中と表示しShiftの案内は出さない():
	var inventory := Inventory.new()
	var equipment := Equipment.new()
	var bow := _rare_bow()
	inventory.add(bow)
	equipment.equip(bow, inventory)

	tooltip.show_item(bow, equipment)

	assert_string_contains(tooltip.text, "装備中")
	assert_false(tooltip.text.contains("Shift"))


# place_beside は [元の説明の位置, 比較の説明の位置…] を返す
func test_比較の説明は元の説明の左に上端をそろえて並べる():
	var main := Rect2(Vector2(700, 200), Vector2(300, 250))
	var bounds := Rect2(Vector2.ZERO, Vector2(1280, 720))

	var positions := NodeTooltip.place_beside(main, [Vector2(280, 200), Vector2(280, 180)], bounds)

	assert_eq(positions, [Vector2(700, 200), Vector2(700 - NodeTooltip.GAP - 280, 200), Vector2(700 - NodeTooltip.GAP * 2 - 560, 200)])


func test_左に入りきらなければ元の説明ごと右にずらす():
	var main := Rect2(Vector2(100, 200), Vector2(300, 250))
	var bounds := Rect2(Vector2.ZERO, Vector2(1280, 720))

	var positions := NodeTooltip.place_beside(main, [Vector2(280, 200)], bounds)

	assert_eq(positions, [Vector2(280 + NodeTooltip.GAP, 200), Vector2(0, 200)])


func test_いちばん背の高い説明が下にはみ出さない高さで上端をそろえる():
	var main := Rect2(Vector2(700, 500), Vector2(300, 200))
	var bounds := Rect2(Vector2.ZERO, Vector2(1280, 720))

	var positions := NodeTooltip.place_beside(main, [Vector2(280, 300)], bounds)

	assert_eq(positions[0].y, 720.0 - 300.0)
	assert_eq(positions[1].y, 720.0 - 300.0)


func test_ステータスの内訳を表示する():
	allocation.unlock(a.id)
	allocation.extra_sources = [{"label": "鋭い短弓", "effects": [{"type": "flat", "stat": "attack", "value": 4}]}]

	tooltip.show_stat("attack", allocation)

	assert_true(tooltip.visible)
	assert_string_contains(tooltip.text, "攻撃力 17")
	assert_string_contains(tooltip.text, "攻撃力が 7 上昇している")
	assert_string_contains(tooltip.text, "17 ダメージ")
	assert_string_contains(tooltip.text, "基礎：10")
	assert_string_contains(tooltip.text, "スキルツリー：+3")
	assert_string_contains(tooltip.text, "鋭い短弓：+4")
	assert_eq(tooltip.picture.icon, load(Stats.icon_path("attack")))


func test_ステータスが空なら隠れる():
	tooltip.show_stat("attack", allocation)

	tooltip.show_stat("", allocation)

	assert_false(tooltip.visible)


func test_遺伝子を見せるよう頼むとノードの遺伝子を表示し純系ならそう書く():
	a.genes.assign(["attack", "crit_chance"])
	tooltip.show_node(a, allocation, true)
	assert_string_contains(tooltip.text, "遺伝子：攻撃力・クリティカル率")
	assert_false(tooltip.text.contains("純系"))

	a.genes.assign(["attack", "attack"])
	tooltip.show_node(a, allocation, true)
	assert_string_contains(tooltip.text, "遺伝子：攻撃力・攻撃力（純系）")


func test_ふだんは遺伝子を表示しない():
	a.genes.assign(["attack", "crit_chance"])

	tooltip.show_node(a, allocation)

	assert_false(tooltip.text.contains("遺伝子"))


func test_遺伝子のないノードでは遺伝子の行を出さない():
	tooltip.show_node(a, allocation, true)

	assert_false(tooltip.text.contains("遺伝子"))


func test_合成できるアイテムには右クリックで合成できると案内する():
	tooltip.show_item(_rare_bow(), Equipment.new())
	assert_false(tooltip.text.contains("合成"))

	tooltip.show_item(_rare_bow(), Equipment.new(), true)
	assert_string_contains(tooltip.text, "右クリックで合成")


func _colored(text: String, color: Color) -> String:
	return "[color=#%s]%s[/color]" % [color.to_html(false), text]


func test_効果の数値はプラスなら緑マイナスなら赤にする():
	a.effects = [{"type": "flat", "stat": "attack", "value": 9}, {"type": "flat", "stat": "defense", "value": -4},
		{"type": "more", "stat": "speed", "value": -25}, {"type": "more", "stat": "hp", "value": 50}]

	tooltip.show_node(a, allocation)

	assert_string_contains(tooltip.bbcode, "攻撃力 " + _colored("+9", NodeTooltip.COLOR_GOOD))
	assert_string_contains(tooltip.bbcode, "防御力 " + _colored("-4", NodeTooltip.COLOR_BAD))
	assert_string_contains(tooltip.bbcode, "素早さ " + _colored("×0.75", NodeTooltip.COLOR_BAD))
	assert_string_contains(tooltip.bbcode, "HP " + _colored("×1.5", NodeTooltip.COLOR_GOOD))


func test_武器は今のビルドで使ったときの実際の性能を見せる():
	var knives := ItemGenerator.create("throwing_knives", "uncommon")
	var equipment := Equipment.new()

	tooltip.show_item(knives, equipment, false, [{"type": "flat", "stat": "attack", "value": 8}])

	# (10 + ナイフ 2 + ツリー 8) × 0.7 = 14 を2発
	assert_string_contains(tooltip.text, "ダメージ：14 × 2")
	assert_string_contains(tooltip.text, "クリティカル：×1.5（確率 5%）")
	assert_string_contains(tooltip.text, "攻撃間隔：1 秒")
	assert_string_contains(tooltip.text, "射程：300")
	assert_false(tooltip.text.contains("貫通："), "貫通しないなら書かない")


func test_武器の性能には入れ替わる今の武器の効果を含めずほかの装備の効果は含める():
	var inventory := Inventory.new()
	var equipment := Equipment.new()
	for id in ["crossbow", "ruby_ring"]:
		var item := ItemGenerator.create(id, "common")
		inventory.add(item)
		equipment.equip(item, inventory)

	tooltip.show_item(ItemGenerator.create("short_bow", "common"), equipment)

	assert_string_contains(tooltip.text, "ダメージ：12")
	assert_string_contains(tooltip.text, "射程：360")


func test_防具と指輪には武器の性能を書かない():
	tooltip.show_item(ItemGenerator.create("iron_ring", "common"), Equipment.new())

	assert_false(tooltip.text.contains("ダメージ"))
	assert_string_contains(tooltip.text, "HP +10")


func test_アイテムには絵を出し名前のないノードには絵も見出しも出さない():
	tooltip.show_item(ItemGenerator.create("iron_ring", "common"), Equipment.new())
	assert_eq(tooltip.picture.base_id, "iron_ring")

	tooltip.show_node(a, allocation)
	assert_false(tooltip._header.visible)


func test_ステータスは基礎値からの変化を見出しのすぐ下に出す():
	allocation.unlock(a.id)

	tooltip.show_stat("attack", allocation)

	assert_true(tooltip.text.begins_with("攻撃力 13\n攻撃力が 3 上昇している\n"), tooltip.text)


func test_枠の外に出す説明は枠に重ならず高さを行に合わせる():
	var anchor := Rect2(300, 200, 250, 20)

	assert_eq(NodeTooltip.place_side(anchor, SIZE, BOUNDS, false), Vector2(anchor.end.x + NodeTooltip.GAP, 200))
	assert_eq(NodeTooltip.place_side(anchor, SIZE, BOUNDS, true), Vector2(300 - NodeTooltip.GAP - SIZE.x, 200))
	var low := NodeTooltip.place_side(Rect2(300, 580, 250, 20), SIZE, BOUNDS, false)
	assert_eq(low.y, BOUNDS.end.y - SIZE.y, "下にはみ出さない")
