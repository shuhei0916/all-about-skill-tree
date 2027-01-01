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
	assert_string_contains(tooltip.text, "攻撃力 +3%")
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
	assert_string_contains(tooltip.text, "ダメージ：10")
	assert_string_contains(tooltip.text, "射程：360")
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
	assert_string_contains(tooltip.text, "攻撃力 +7%")
	assert_string_contains(tooltip.text, "武器のダメージに掛かる")
	assert_string_contains(tooltip.text, "スキルツリー：+3%")
	assert_string_contains(tooltip.text, "鋭い短弓：+4%")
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


func _colored(text: String, color: Color) -> String:
	return "[color=#%s]%s[/color]" % [color.to_html(false), text]


func test_効果の数値はプラスなら緑マイナスなら赤にする():
	a.effects = [{"type": "flat", "stat": "attack", "value": 9}, {"type": "flat", "stat": "defense", "value": -4},
		{"type": "more", "stat": "speed", "value": -25}, {"type": "more", "stat": "hp", "value": 50}]

	tooltip.show_node(a, allocation)

	assert_string_contains(tooltip.bbcode, "攻撃力 " + _colored("+9%", NodeTooltip.COLOR_GOOD))
	assert_string_contains(tooltip.bbcode, "防御力 " + _colored("-4", NodeTooltip.COLOR_BAD))
	assert_string_contains(tooltip.bbcode, "攻撃速度 " + _colored("×0.75", NodeTooltip.COLOR_BAD))
	assert_string_contains(tooltip.bbcode, "HP " + _colored("×1.5", NodeTooltip.COLOR_GOOD))


func test_武器の性能には入れ替わる今の武器の効果を含めずほかの装備の効果は含める():
	var inventory := Inventory.new()
	var equipment := Equipment.new()
	for id in ["crossbow", "ruby_ring"]:
		var item := ItemGenerator.create(id, "common")
		inventory.add(item)
		equipment.equip(item, inventory)

	tooltip.show_item(ItemGenerator.create("short_bow", "common"), equipment)

	assert_string_contains(tooltip.text, "ダメージ：11")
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


func test_ステータスは見出しのすぐ下に上乗せなら分類をほかは基礎値からの変化を出す():
	allocation.unlock(a.id)

	tooltip.show_stat("attack", allocation)

	assert_true(tooltip.text.begins_with("攻撃力 +3%\n火力\n"), tooltip.text)

	allocation.extra_sources = [{"label": "革の鎧", "effects": [{"type": "flat", "stat": "defense", "value": 8}]}]
	tooltip.show_stat("defense", allocation)
	assert_true(tooltip.text.begins_with("防御力 8\n防御力が 8 上昇している\n"), tooltip.text)
	assert_string_contains(tooltip.text, "基礎：0")


func test_枠の外に出す説明は枠に重ならず高さを行に合わせる():
	var anchor := Rect2(300, 200, 250, 20)

	assert_eq(NodeTooltip.place_side(anchor, SIZE, BOUNDS, false), Vector2(anchor.end.x + NodeTooltip.GAP, 200))
	assert_eq(NodeTooltip.place_side(anchor, SIZE, BOUNDS, true), Vector2(300 - NodeTooltip.GAP - SIZE.x, 200))
	var low := NodeTooltip.place_side(Rect2(300, 580, 250, 20), SIZE, BOUNDS, false)
	assert_eq(low.y, BOUNDS.end.y - SIZE.y, "下にはみ出さない")


func test_武器は最終的な性能を1つにまとめ足し引きの行や空行や前置きを出さない():
	tooltip.show_item(ItemGenerator.create("throwing_knives", "uncommon"), Equipment.new(),
		[{"type": "flat", "stat": "attack", "value": 100}])

	# ナイフ 7 × (1 + 100%) = 14 を2発
	assert_eq(tooltip.text, "\n".join(["投げナイフ", "アンコモン　武器", "攻撃：射撃", "ダメージ：14 × 2（7 + 0.8× ）",
		"射程：260", "ノックバック：3",
		"  クリティカル率 +5%", "  クリティカルダメージ +50%"]))


func test_武器は攻撃の型の名前を書く():
	tooltip.show_item(ItemGenerator.create("mist_dagger", "common"), Equipment.new())

	assert_string_contains(tooltip.text, "攻撃：ストライク")


func test_武器の数字はその武器だけのときより良くなっていれば緑にする():
	var sickle := ItemGenerator.create("blood_sickle", "common")
	tooltip.show_item(sickle, Equipment.new())
	assert_string_contains(tooltip.bbcode, _colored("220", Color.WHITE), "射程の短さは武器の持ち味なので赤くしない")

	tooltip.show_item(sickle, Equipment.new(), [{"type": "flat", "stat": "range", "value": 30}])
	assert_string_contains(tooltip.bbcode, _colored("250", NodeTooltip.COLOR_GOOD))


func test_比較で横に出す説明にだけ装備中と書く():
	var ring := ItemGenerator.create("iron_ring", "common")

	tooltip.show_item(ring, Equipment.new())
	assert_false(tooltip.text.contains("装備中"))

	tooltip.show_item(ring, Equipment.new(), [], true)
	assert_string_contains(tooltip.text, "コモン　指輪　装備中")


func test_アイテムの説明の外の右下にだけ操作の案内を出す():
	var ring := ItemGenerator.create("iron_ring", "common")

	tooltip.show_item(ring, Equipment.new())
	assert_eq(tooltip.hint, "Shift で比較　Alt で詳細")
	assert_false(tooltip.text.contains("Shift"), "案内は本文に入れない")

	tooltip.show_item(ring, Equipment.new(), [], true)
	assert_eq(tooltip.hint, "", "比較で横に出す説明には出さない")

	tooltip.show_node(a, allocation)
	assert_eq(tooltip.hint, "", "ノードの説明には出さない")


func test_武器に付いた体への効果は性能に続けて書く():
	tooltip.show_item(ItemGenerator.create("shield_bow", "common"), Equipment.new())
	assert_true(tooltip.text.ends_with("防御力 +1"), tooltip.text)

	tooltip.show_item(ItemGenerator.create("blood_sickle", "common"), Equipment.new())
	assert_string_contains(tooltip.text, "ライフスティール：6%")
	assert_false(tooltip.text.contains("ごとに"))


func test_何も上乗せしていないステータスの説明は空行で終わらない():
	tooltip.show_stat("range", allocation)

	assert_false(tooltip.text.ends_with("\n"), tooltip.text)


# --- スキルの説明（計算した値の後ろの括弧に、倍率と効いているステータスのアイコンを出す。Brotato・TFT に倣う） ---

const SKILL_WEAPON := {"damage": 10.0, "interval": 1.0}


func test_スキルの説明は名前と計算したダメージと括弧の中に倍率を出す():
	tooltip.show_skill("slam", [], SKILL_WEAPON)

	assert_true(tooltip.visible)
	assert_string_contains(tooltip.text, Skills.label("slam"))
	assert_string_contains(tooltip.text, "周りの敵すべてに 12（12 + 1.5×", "括弧には計算式を出す")
	assert_string_contains(tooltip.bbcode, Stats.icon_path("melee_damage"), "割合には伸びるステータスのアイコンを付ける")
	assert_false(tooltip.bbcode.contains(Stats.icon_path("attack")), "攻撃力はすべてに掛かるので括弧には出さない")
	assert_eq(tooltip.text.split("\n").size(), 3, "名前・種類・説明だけ")


func test_状態の言葉には下線を引き意味は詳しい説明のときだけ出す():
	for row in [["slam", "スタン"], ["shatter", "スタン"], ["brand", "烙印"], ["sweep", "烙印"]]:
		tooltip.detailed = false
		tooltip.show_skill(row[0], [], SKILL_WEAPON)
		assert_string_contains(tooltip.bbcode, "[u]%s[/u]" % row[1], row[0])
		assert_false(tooltip.text.contains(Skills.KEYWORDS[row[1]]), "普段は意味を出さない")

		tooltip.detailed = true
		assert_string_contains(tooltip.text, "%s：%s" % [row[1], Skills.KEYWORDS[row[1]]], "出ている説明がその場で変わる")

		tooltip.detailed = false
		assert_false(tooltip.text.contains(Skills.KEYWORDS[row[1]]), "戻すと消える")


func test_状態に関わらない説明は詳しくしても変わらない():
	tooltip.show_skill("strike", [], SKILL_WEAPON)
	var before := tooltip.bbcode

	tooltip.detailed = true

	assert_eq(tooltip.bbcode, before)
	assert_false(before.contains("[u]"))


func test_ノードの効果の状態にも下線を引き同じ状態の意味は1回だけ出す():
	a.effects = [{"type": "on_hit", "chance": 20, "apply": "poison"},
		{"type": "flat", "stat": "attack", "value": 20, "condition": "enemy_poisoned"},
		{"type": "flat", "stat": "attack", "value": 20, "condition": "enemy_blinded"}]
	tooltip.detailed = true

	tooltip.show_node(a, allocation)

	assert_eq(tooltip.bbcode.count("[u]毒[/u]"), 2)
	assert_eq(tooltip.text.count(Skills.KEYWORDS["毒"]), 1)
	assert_eq(tooltip.text.count(Skills.KEYWORDS["盲目"]), 1)


func test_隠れている説明は詳しくしても現れない():
	tooltip.show_skill("slam", [], SKILL_WEAPON)
	tooltip.hide()

	tooltip.detailed = true

	assert_false(tooltip.visible)


func test_スキルのダメージには攻撃力とスキルの強化が効く():
	var effects := [{"type": "flat", "stat": "melee_damage", "value": 2},
		{"type": "skill_mod", "skill": "slam", "mod": "percent", "value": 30}]

	tooltip.show_skill("slam", effects, SKILL_WEAPON)

	# (12 + 2 × 1.5) × 1.3 = 19.5 → 20。式は強化の倍率を掛けた形にする
	assert_string_contains(tooltip.text, "周りの敵すべてに 20（15.6 + 1.95×")


func test_数を強化するスキルは強化した数を出す():
	tooltip.show_skill("sweep", [{"type": "skill_mod", "skill": "sweep", "mod": "count", "value": 1}], SKILL_WEAPON)

	assert_string_contains(tooltip.text, "近い敵%d体" % (Skills.SWEEP_COUNT + 1))
	assert_string_contains(tooltip.text, "敵に烙印があるとき：", "条件")
	assert_string_contains(tooltip.text, "30（30 + 3×", "10 × 3倍")


func test_武器の初期スキルの説明はその武器のダメージで計算する():
	tooltip.show_skill("strike", [{"type": "flat", "stat": "melee_damage", "value": 5}],
		{"damage": 14.0, "interval": 1.0, "skill": "strike", "scaling": {"melee_damage": 80}})

	assert_string_contains(tooltip.text, "18（14 + 0.8×", "14 + 5 × 0.8")


func test_すべてのスキルに説明の型がある():
	for skill in Skills.DEFS.keys() + Skills.WEAPON_SKILLS.keys():
		var texts: Array = Skills.cases(skill).map(func(c): return c["detail"])
		texts.append(Skills.definition(skill).get("detail", ""))
		assert_string_contains("".join(texts), "{damage}", skill)


func test_場合分けのあるスキルは条件と効果を1行ずつ書く():
	var tooltip: NodeTooltip = autofree(NodeTooltip.new())
	tooltip.show_skill("potion", [], {})

	var lines := Array(tooltip.text.split("\n").slice(2)).map(func(l: String): return l.strip_edges())
	assert_eq(lines, ["HPが満タンでないとき：", "HPを %d 回復する" % Skills.POTION_HEAL,
		"HPが満タンのとき：", "何もしない"])
	assert_string_contains(tooltip.bbcode, _colored("HPが満タンでないとき：", NodeTooltip.COLOR_CONDITION), "条件は条件の色")
	assert_ne(NodeTooltip.COLOR_CONDITION, NodeTooltip.COLOR_LABEL, "種類（基本のスキルなど）とは別の色にする")
	assert_string_contains(tooltip.bbcode, "[indent]HPを %d 回復する[/indent]" % Skills.POTION_HEAL, "効果は条件の下に字下げする")
	assert_string_contains(tooltip.bbcode, "[indent]何もしない[/indent]")


func test_場合分けの前に共通の説明があれば先に書く():
	tooltip.show_skill("sweep", [], SKILL_WEAPON)

	var lines := Array(tooltip.text.split("\n")).map(func(l: String): return l.strip_edges())
	assert_eq(lines[2], "近い敵%d体を打つ" % Skills.SWEEP_COUNT)
	assert_false(tooltip.bbcode.contains("[indent]近い敵"), "共通の説明は字下げしない")
	assert_eq(lines[3], "敵に烙印がないとき：")
	assert_eq(lines[5], "敵に烙印があるとき：")


func test_射撃の説明はダメージと放つものだけを書き放つものを決めていない武器は弾にする():
	tooltip.show_skill("shot", [], {"damage": 10.0, "interval": 1.0, "skill": "shot", "scaling": {"ranged_damage": 100}})

	assert_string_contains(tooltip.text, "10（10 + ")
	assert_string_contains(tooltip.text, "のダメージを与える弾を放つ")


func test_武器の攻撃の説明は見出しに武器の名前と武器の攻撃であることを出す():
	tooltip.show_weapon_attack(ItemGenerator.create("short_bow", "common"), [])

	var lines := tooltip.text.split("\n")
	assert_eq(lines[0], "短弓")
	assert_eq(lines[1], "武器の攻撃")


func test_武器の攻撃の説明は武器ごとに放つものを書く():
	var expected := {"short_bow": "矢", "crossbow": "矢", "throwing_knives": "ナイフ", "giant_sling": "石", "wand": "魔弾",
		"revolver": "弾"}
	for id in expected:
		var base := ItemGenerator.find_base(id)
		tooltip.show_weapon_attack(ItemGenerator.create(id, base["from_rarity"]), [])
		assert_string_contains(tooltip.text, "のダメージを与える%sを放つ" % expected[id], id)


func test_近接の武器の攻撃の説明はその武器の攻撃の型で書く():
	tooltip.show_weapon_attack(ItemGenerator.create("sword", "common"), [])

	assert_eq(tooltip.text.split("\n")[0], "剣")
	assert_string_contains(tooltip.text, "射程内の敵すべて")


func test_場合分けのないスキルはそのまま1行で書く():
	assert_eq(Skills.cases("slam"), [])


func test_武器のダメージの後ろの括弧に伸びるステータスの割合とアイコンを出す():
	var item := Item.new()
	item.base_name = "テストの散弾銃"
	item.slot = "weapon"
	item.rarity = "common"
	item.weapon = {"damage": 3, "interval": 1.37, "projectile_count": 4, "scaling": {"ranged_damage": 80}, "skill": "shot"}

	tooltip.show_item(item, Equipment.new(), [{"type": "flat", "stat": "ranged_damage", "value": 5}])

	# 3 + 5 × 80% = 7 を4発
	assert_string_contains(tooltip.text, "ダメージ：7 × 4（3 + 0.8×")
	assert_string_contains(tooltip.bbcode, Stats.icon_path("ranged_damage"))


func test_連射の武器はダメージの後ろに連射の数を書く():
	tooltip.show_item(ItemGenerator.create("burst_rifle", "common"), Equipment.new())

	assert_string_contains(tooltip.text, "ダメージ：%d × 3連射" % ItemGenerator.create("burst_rifle", "common").weapon["damage"])


func test_1回だけ打つ剣はダメージの後ろに連撃と書かない():
	var sword := ItemGenerator.create("sword", "common")
	tooltip.show_item(sword, Equipment.new())

	assert_string_contains(tooltip.text, "ダメージ：%d（" % sword.weapon["damage"])
	assert_false(tooltip.text.contains("連撃"))


func test_貫くたびに弱まる武器は貫通の行に減り方を書く():
	tooltip.show_item(ItemGenerator.create("double_barrel", "uncommon"), Equipment.new())

	assert_string_contains(tooltip.text, "ダメージ：4 × 4（4 + 0.8×")
	assert_string_contains(tooltip.text, "貫通：2 体（1体ごとに -30%）")


func test_割合が1のステータスは係数を書かずアイコンだけを出す():
	tooltip.show_skill("sweep", [], SKILL_WEAPON)

	assert_string_contains(tooltip.bbcode, "（10 + [img")
	assert_false(tooltip.text.contains("1×"))
	assert_string_contains(tooltip.bbcode, Stats.icon_path("ranged_damage"))


func test_ポーションの説明は基本のスキルと出し回復する量を出す():
	var tooltip: NodeTooltip = autofree(NodeTooltip.new())
	tooltip.show_skill("potion", [], {})

	assert_string_contains(tooltip.text, "基本のスキル")
	assert_string_contains(tooltip.text, "HPを %d 回復する" % Skills.POTION_HEAL)
	assert_false(tooltip.text.contains("満タンなら"), "場合分けして書くので文の中には書かない")
