extends GutTest
## ウェーブの合間の画面の並び。既定のウィンドウの大きさ（1152×648）に、全部が重ならずに収まること。

const SCREEN := Vector2i(1152, 648)

const SAVE := "user://test_run.json"
## テストで使うツリーのシード。起動のたびに乱数でツリーを作ると、ツリーによって結果が変わる（スキルのノードの数など）ので固定する
const TREE_SEED := "1"

var main: Control


func before_each():
	# 遊んでいる途中のセーブを、テストで読んだり上書きしたりしない
	RunSave.path = SAVE
	RunSave.remove()
	Settings.path = ""
	Bgm.autoplay = false
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	viewport.size = SCREEN
	main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	viewport.add_child(main)
	main._seed_edit.text = TREE_SEED
	main._generate()
	var stage := Stage.new([], 1, 1)
	stage.state = Stage.State.CLEARED
	main._on_stage_finished(stage)
	await wait_process_frames(3)


func after_each():
	RunSave.remove()
	RunSave.path = RunSave.DEFAULT_PATH
	Settings.path = Settings.DEFAULT_PATH
	Bgm.autoplay = true


## 同じセーブを読む、別の起動
func _launch() -> Control:
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	viewport.size = SCREEN
	var again: Control = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	viewport.add_child(again)
	return again


func test_ウェーブの合間の画面にステータスとツリーとインベントリが同時に左から並ぶ():
	var parts: Array = [main._stat_panel, main._view, main._inventory_view]

	for i in parts.size():
		assert_true(parts[i].is_visible_in_tree(), "%d が見えている" % i)
		assert_true(Rect2(Vector2.ZERO, SCREEN).encloses(parts[i].get_global_rect()),
			"%d が画面に収まる: %s" % [i, parts[i].get_global_rect()])
		if i > 0:
			assert_lte(parts[i - 1].get_global_rect().end.x, parts[i].get_global_rect().position.x, "左から順に並ぶ")


func test_次へ進むボタンも画面に収まりインベントリと重ならない():
	var button: Rect2 = main._start_button.get_global_rect()

	assert_true(Rect2(Vector2.ZERO, SCREEN).encloses(button), str(button))
	assert_false(button.intersects(main._inventory_view.get_global_rect()))


func test_長い結果の文が出てもツリーの幅は変わらない():
	var width: float = main._view.size.x

	main._message_label.text = "100体撃破　".repeat(20)
	await wait_process_frames(2)

	assert_eq(main._view.size.x, width)


func test_画面の言葉はステージではなくウェーブと呼ぶ():
	assert_true(main._title_label.text.ends_with("クリア！"), main._title_label.text)
	assert_eq(main._start_button.text, "GO（ウェーブ 2 / 10）")


func test_ノードの遺伝子の説明はF3のデバッグ表示のときだけ出る():
	var node: SkillNode = main._allocation.tree.nodes.filter(func(n): return not n.genes.is_empty())[0]

	main._on_node_hovered(node)
	assert_false(main._tooltip.text.contains("遺伝子"))

	main._view.debug_visible = true
	main._on_node_hovered(node)
	assert_string_contains(main._tooltip.text, "遺伝子")


func test_ドロップ率にカーソルを合わせると今のレベルでのレアリティごとの確率を出す():
	main._level.level = 7
	main._refresh_status()

	main._on_stat_hovered("drop_rate")

	var text: String = main._tooltip.text
	var odds := [16, 30, 43, 10, 1]
	for i in Item.RARITIES.size():
		assert_string_contains(text, "%s：%d%%" % [Item.RARITY_LABELS[Item.RARITIES[i]], odds[i]])
	assert_string_contains(main._tooltip.bbcode, Item.RARITY_COLORS["epic"].to_html(false), "レアリティの色で出す")


func test_合成するとステータスに反映される():
	for i in 2:
		main._inventory.add(ItemGenerator.create("ruby_ring", "common"))
	main._equipment.equip(main._inventory.items[0], main._inventory)
	main._on_equipment_changed()
	var before: String = main._stat_panel._value_labels["attack"].text

	var result := ItemMerge.merge_with_partner(main._inventory.items[0], main._inventory, main._equipment)
	main._on_items_merged(result)

	assert_gt(int(main._stat_panel._value_labels["attack"].text), int(before))


func test_ステータスの説明は一覧を隠さずその右に出す():
	main._on_stat_hovered("defense")
	await wait_process_frames(1)

	assert_true(main._tooltip.visible)
	assert_false(main._tooltip.get_global_rect().intersects(main._stat_panel.get_global_rect()))


func test_アイテムの説明は装備とインベントリを隠さずその左に出す():
	main._on_item_hovered(main._equipment.get_item("weapon"))
	await wait_process_frames(1)

	assert_true(main._tooltip.visible)
	assert_false(main._tooltip.get_global_rect().intersects(main._inventory_view.get_global_rect()))


func test_2つの指輪と比べても説明は画面に収まり重ならない():
	for id in ["ruby_ring", "gold_ring", "iron_ring"]:
		main._inventory.add(ItemGenerator.create(id, "legendary"))
	main._equipment.equip(main._inventory.items[0], main._inventory)
	main._equipment.equip(main._inventory.items[0], main._inventory)
	main._on_equipment_changed()
	main._on_item_hovered(main._inventory.items[0])
	var press := InputEventKey.new()
	press.physical_keycode = KEY_SHIFT
	press.keycode = KEY_SHIFT
	press.pressed = true
	Input.parse_input_event(press)
	Input.flush_buffered_events()
	main._update_compare()
	await wait_process_frames(2)

	var rects: Array = ([main._tooltip] + main._compare_tooltips).map(func(t): return t.get_global_rect())
	for i in rects.size():
		assert_true(main._compare_tooltips.all(func(t): return t.visible))
		assert_true(Rect2(Vector2.ZERO, SCREEN).encloses(rects[i]), str(rects[i]))
		for j in range(i + 1, rects.size()):
			assert_false(rects[i].intersects(rects[j]))
	press.pressed = false
	Input.parse_input_event(press)
	Input.flush_buffered_events()


func _press_alt(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_ALT
	event.keycode = KEY_ALT
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_Altを押している間だけスキルの状態の意味を出し枠に重ならない():
	main._skills[3] = "slam"
	main._refresh_skills()
	main._skill_bar.slot_hovered.emit(3)
	var meaning: String = Skills.KEYWORDS["スタン"]
	assert_false(main._tooltip.text.contains(meaning))

	_press_alt(true)
	await wait_process_frames(3)
	assert_string_contains(main._tooltip.text, meaning)
	var rect: Rect2 = main._tooltip.get_global_rect()
	assert_true(Rect2(Vector2.ZERO, SCREEN).encloses(rect), str(rect))
	assert_false(rect.intersects(main._skill_bar.get_global_rect()), "行が増えても枠を隠さない")

	_press_alt(false)
	await wait_process_frames(3)
	assert_false(main._tooltip.text.contains(meaning))


func test_戦闘中のスキルの説明もAltで詳しくなる():
	main._skills[3] = "slam"
	main._refresh_skills()
	main._start_stage()
	main._stage_view.skill_bar.slot_hovered.emit(3)

	_press_alt(true)
	await wait_process_frames(3)
	var shown: String = main._battle_tooltip.text
	_press_alt(false)

	assert_string_contains(shown, Skills.KEYWORDS["スタン"])


func test_次のウェーブに装備中の武器を渡す():
	main._inventory.add(ItemGenerator.create("wand", "common"))
	main._equipment.equip(main._inventory.items[0], main._inventory)

	main._start_stage()

	assert_eq(main._stage_view.stage.weapons, main._equipment.weapons())
	assert_eq(main._stage_view.stage.weapons.size(), 1)
	assert_eq(main._stage_view.stage.weapons[0]["base_id"], "wand")


func test_分類したステータスの行がすべて画面に収まる():
	var controls: Array = []
	for group in Stats.GROUPS:
		for stat in group["stats"]:
			controls.append_array(main._stat_panel.row_controls(stat))
	for control in controls:
		assert_true(Rect2(Vector2.ZERO, SCREEN).encloses(control.get_global_rect()), str(control.get_global_rect()))


func test_ウェーブをクリアすると自動で保存され次の起動で続きから始められる():
	main._allocation.points = 1
	var node: SkillNode = main._allocation.tree.children_of(0)[0]
	main._allocation.unlock(node.id)
	main._on_node_unlocked(node)
	main._inventory.add(ItemGenerator.create("wand", "rare"))
	main._equipment.equip(main._inventory.items[0], main._inventory)
	main._on_equipment_changed()

	var again := _launch()

	assert_true(again._resume_menu.visible)
	assert_false(again._stage_view.visible, "選ぶまで戦闘は始まらない")
	again._resume()
	assert_false(again._resume_menu.visible)
	assert_true(again._tree_screen.visible)
	assert_eq(again._stage_number, 2)
	assert_true(again._allocation.is_unlocked(node.id))
	assert_eq(again._equipment.get_item("weapon").base_id, "wand")
	assert_eq(again._allocation.stats(), main._allocation.stats())
	assert_eq(again._start_button.text, "GO（ウェーブ 2 / 10）")


func test_最初からを選ぶと新しいランの戦闘が始まる():
	var again := _launch()

	again._start_new_run()

	assert_false(again._resume_menu.visible)
	assert_true(again._stage_view.visible)
	assert_eq(again._stage_number, 1)
	assert_eq(again._stage_view.stage.number, 1)


func test_保存がなければ選ばずに戦闘から始まる():
	RunSave.remove()

	var fresh := _launch()

	assert_false(fresh._resume_menu.visible)
	assert_true(fresh._stage_view.visible)


func test_力尽きたら新しいツリーでウェーブ1から新しいランを始める():
	var old_tree: SkillTree = main._allocation.tree
	var old_seed: String = main._seed_edit.text
	var stage := Stage.new([], 1, 2)
	stage.state = Stage.State.FAILED
	main._on_stage_finished(stage)

	assert_ne(main._allocation.tree, old_tree)
	assert_ne(main._seed_edit.text, old_seed, "新しいシード")
	assert_eq(main._stage_number, 1)
	var again := _launch()
	assert_eq(again._stage_number, 1)
	assert_eq(again._allocation.tree.nodes.size(), main._allocation.tree.nodes.size(), "新しいツリーのランを続けられる")


func _clear(configure: Callable) -> void:
	var stage := Stage.new([], 1, 2)
	stage.state = Stage.State.CLEARED
	configure.call(stage)
	main._on_stage_finished(stage)


func test_左の欄にはレベルとスキルポイントを書かない():
	var texts: Array[String] = []
	for node in main._stat_panel.get_parent().find_children("*", "Control", true, false):
		if node is Label or node is Button:
			texts.append(node.text)
	var joined := " ".join(texts)
	for word in ["レベル", "スキルポイント"]:
		assert_false(joined.contains(word), word)


func test_力尽きたら見出しだけを出す():
	var stage := Stage.new([], 1, 2)
	stage.state = Stage.State.FAILED
	main._on_stage_finished(stage)
	assert_eq(main._title_label.text, "ウェーブ %d で力尽きた" % stage.number)
	assert_eq(main._message_label.text, "")


func test_ウェーブで拾ったクレジットでEXPを買える():
	assert_true(main._exp_button.disabled)

	_clear(func(stage: Stage): stage.credits = Shop.EXP_PRICE * 2)

	assert_eq(main._shop_view.credits_text(), "クレジット %d" % (Shop.EXP_PRICE * 2))
	assert_false(main._exp_button.disabled)
	var points: int = main._allocation.points
	main._buy_exp()
	main._buy_exp()
	assert_eq(main._level.level, 2)
	assert_eq(main._allocation.points, points + 1)
	assert_true(main._exp_button.disabled)
	assert_eq(RunSave.load_run()["level"].level, 2, "買ったことも保存する")


func test_EXPを買うボタンは左の欄のステータスの表の上に収まる():
	assert_true(Rect2(Vector2.ZERO, SCREEN).encloses(main._exp_button.get_global_rect()))
	assert_lte(main._exp_button.get_global_rect().end.y, main._stat_panel.get_global_rect().position.y)


func test_アイテムを売るとステータスとクレジットに反映される():
	var armor: Item = main._equipment.get_item("armor")

	main._inventory_view.sell_requested.emit(armor)

	assert_null(main._equipment.get_item("armor"))
	assert_eq(main._shop_view.credits_text(), "クレジット 1")
	assert_eq(main._stat_panel._value_labels["defense"].text, "0")
	assert_eq(RunSave.load_run()["shop"].credits, 1)


func test_ウェーブをクリアしたら見出しだけを出し撃破数などは書かない():
	_clear(func(stage: Stage): stage.credits = 3)

	assert_true(main._title_label.text.ends_with("クリア！"), main._title_label.text)
	assert_eq(main._message_label.text, "")


func test_入りきらないアイテムは売却しレアリティの高いものを優先して残す():
	for i in 63:
		main._inventory.add(ItemGenerator.create("iron_ring", "common"))

	_clear(func(stage: Stage): stage.loot.assign([ItemGenerator.create("ruby_ring", "uncommon"), ItemGenerator.create("ruby_ring", "epic")]))

	assert_eq(main._inventory.items.back().rarity, "epic")
	assert_eq(main._shop.credits, 2)
	assert_string_contains(main._message_label.text, "入りきらない1個を売却")


func test_やり直すとクレジットは0に戻る():
	main._shop.credits = 5

	main._reset()

	assert_eq(main._shop_view.credits_text(), "クレジット 0")


func test_ウェーブをクリアすると店に品が並び買うとインベントリに入る():
	_clear(func(stage: Stage): stage.credits = 50)
	var item: Item = main._shop.offers[0]
	assert_not_null(item)

	main._shop_view.buy_requested.emit(0)

	assert_true(main._inventory.items.has(item))
	assert_eq(main._shop_view.credits_text(), "クレジット %d" % (50 - Shop.buy_price(item)))
	assert_null(RunSave.load_run()["shop"].offers[0], "買ったことも保存する")


func test_クレジットが足りないと店の品は買えず理由が出る():
	main._shop.credits = 0

	main._shop_view.buy_requested.emit(0)

	assert_eq(main._inventory.items.size(), 0)
	assert_eq(main._floating_message.text, "クレジットが足りない")


func test_リロールのボタンで品ぞろえが替わり値段が上がる():
	main._shop.credits = 10
	main._refresh_status()
	var price: int = main._shop.reroll_price()
	assert_string_contains(main._reroll_button.text, str(price))

	main._reroll_button.pressed.emit()

	assert_eq(main._shop.credits, 10 - price)
	assert_string_contains(main._reroll_button.text, str(price + Shop.REROLL_STEP))


func test_店は中央の列でツリーの下に収まる():
	var shop: Rect2 = main._shop_view.get_global_rect()

	assert_true(Rect2(Vector2.ZERO, SCREEN).encloses(shop), str(shop))
	assert_lte(main._view.get_global_rect().end.y, shop.position.y)
	assert_lte(main._stat_panel.get_global_rect().end.x, shop.position.x)
	assert_lte(shop.end.x, main._inventory_view.get_global_rect().position.x)


## ツリーのアクティブスキルのノードを、ルートからの道ごと取得する。取得したスキル名を返す
func _unlock_skill(index := 0) -> String:
	var tree: SkillTree = main._allocation.tree
	var skill_nodes := tree.nodes.filter(func(n: SkillNode): return n.kind == "skill")
	assert_gt(skill_nodes.size(), index, "シード %s のツリーにスキルのノードが %d 個以上ある" % [TREE_SEED, index + 1])
	var node: SkillNode = skill_nodes[index]
	var path: Array[SkillNode] = []
	var at := node
	while at.kind != "root":
		path.push_front(at)
		at = tree.get_node(at.parent_id)
	main._allocation.points += path.size()
	for n in path:
		if main._allocation.unlock(n.id):
			main._view.node_unlocked.emit(n)
	return node.effects[0]["skill"]


func test_ランの始めはスキル列が射撃とポーションの交互で埋まっている():
	main._reset()

	assert_eq(main._skills, [Skills.WEAPON, "potion", Skills.WEAPON, "potion"])
	main._start_stage()
	assert_eq(main._stage_view.stage.skills, ["shot", "potion", "shot", "potion"] as Array[String], "武器の枠は装備中の武器の初期スキルになる")
	main._show_tree_screen()


func test_アクティブスキルのノードを取得するとスキル列の空いた枠に入りウェーブに渡る():
	main._reset()
	var skill := _unlock_skill()

	assert_eq(main._skills, [Skills.WEAPON, skill, Skills.WEAPON, "potion"], "最初に置いてあった枠を左から置き換える")
	assert_eq(main._skill_bar.entries[_slot(0)]["skill"], skill)
	main._start_stage()
	assert_eq(main._stage_view.stage.skills, ["shot", skill, "shot", "potion"] as Array[String])
	main._show_tree_screen()


func test_スキル列の枠をクリックすると持っているスキルの選択肢を枠の上に出す():
	main._reset()
	var first := _unlock_skill(0)
	var second := _unlock_skill(1)
	assert_eq(main._skills, [Skills.WEAPON, first, second, "potion"])

	main._skill_bar.slot_pressed.emit(3)

	var picker: SkillPicker = main._skill_picker
	assert_true(picker.visible)
	assert_eq(picker.slot, 3)
	assert_eq(picker.options.map(func(o): return o["option"]), [Skills.WEAPON, "potion", first, second])
	assert_eq(picker.options.map(func(o): return o["slot"]), [0, 3, 1, 2], "入っている枠の番号")
	assert_eq(picker.options[0]["skill"], "shot", "武器の枠は武器の初期スキルのアイコン")


func test_コマンドで枠に入れたスキルも選択肢に出す():
	main._reset()
	DebugCommands.run(main, "skill blast 2")

	main._skill_bar.slot_pressed.emit(3)

	assert_has(main._skill_picker.options.map(func(o): return o["option"]), "blast")


func test_選択肢から選ぶと枠に入りほかの枠のスキルなら入れ替えて保存する():
	main._reset()
	var first := _unlock_skill(0)
	var second := _unlock_skill(1)
	main._skill_bar.slot_pressed.emit(3)

	main._skill_picker.chosen.emit(3, first)

	assert_eq(main._skills, [Skills.WEAPON, "potion", second, first])
	assert_eq(main._skill_bar.entries[3]["skill"], first)
	assert_eq(RunSave.load_run()["skills"], main._skills)


func test_同じ枠をもう一度クリックすると選択肢を閉じる():
	main._reset()
	main._skill_bar.slot_pressed.emit(1)
	main._skill_bar.slot_pressed.emit(1)
	assert_false(main._skill_picker.visible)

	main._skill_bar.slot_pressed.emit(1)
	main._skill_bar.slot_pressed.emit(2)
	assert_true(main._skill_picker.visible, "別の枠ならその枠で開き直す")
	assert_eq(main._skill_picker.slot, 2)


func test_選択肢にカーソルを合わせるとそのスキルの説明が出る():
	main._reset()
	main._skill_bar.slot_pressed.emit(1)

	main._skill_picker.option_hovered.emit("potion")
	assert_true(main._tooltip.visible)
	assert_string_contains(main._tooltip.text, Skills.label("potion"))

	main._skill_picker.option_hovered.emit("")
	assert_false(main._tooltip.visible)


func test_ツリーの画面ではスキル列を拍に合わせて光らせ撃ったときの音を小さく鳴らす():
	main._reset()
	main._show_tree_screen()
	main._skills.assign([Skills.WEAPON, "slam", "", "potion"])
	main._refresh_skills()
	var beat: float = main._preview.grid.seconds_per_beat()
	main._update_preview(0.0)

	var sounds := []
	var lit := []
	for i in 4:
		main._update_preview(beat)
		sounds.append(main._preview_sound)
		lit.append(main._skill_bar.entries.map(func(e): return e.get("pulse", 0.0) > 0.0).find(true))
		main._preview_sound = ""

	assert_eq(lit, [1, 2, 3, 0], "拍ごとに次の枠が光る")
	assert_eq(sounds, ["skill", "", "potion", "shoot"], "空いた枠は休み")


func test_戦闘中はツリーの画面の試しの音を鳴らさない():
	main._reset()
	main._start_stage()
	var beat: float = main._preview.grid.seconds_per_beat()
	main._update_preview(0.0)
	main._update_preview(beat)

	assert_eq(main._preview_sound, "")


func test_状態を付けるスキルの直後に使うスキルを並べると枠に組み合わせの印が付く():
	main._reset()
	main._skills.assign([Skills.WEAPON, "slam", "shatter", "potion"])
	main._refresh_skills()

	assert_eq(main._skill_bar.entries.map(func(e): return e["link"]), [false, true, false, false])


func test_スキル列は保存して続きから元どおりになる():
	main._reset()
	_unlock_skill()
	main._skill_picker.chosen.emit(_slot(1), Skills.WEAPON)
	var skills: Array[String] = main._skills.duplicate()

	var again := _launch()
	again._resume()

	assert_eq(again._skills, skills)


func test_スキル列の武器の枠には装備している武器の初期スキルを出す():
	main._reset()

	assert_eq(main._skill_bar.entries.size(), Skills.SLOT_COUNT)
	assert_eq(main._skill_bar.entries[0]["skill"], main._equipment.weapons()[0].get("skill", "shot"))
	assert_true(main._skill_bar.entries[0]["weapon"])
	main._skill_picker.chosen.emit(0, "potion")
	assert_eq(main._skills, ["potion", "potion", Skills.WEAPON, "potion"], "武器のスキルの枠も替えられる")


func test_武器を持ち替えると武器の枠のスキルも替わる():
	main._reset()
	main._inventory.add(ItemGenerator.create("mist_dagger", "common"))
	main._equipment.equip(main._inventory.items[0], main._inventory)
	main._on_equipment_changed()

	assert_eq(main._skill_bar.entries[0]["skill"], "strike")


func test_戦闘中もスキル列の枠にカーソルを合わせるとスキルの説明が出る():
	main._start_stage()
	var bar: SkillBar = main._stage_view.skill_bar

	bar.slot_hovered.emit(0)
	assert_true(main._battle_tooltip.visible)
	assert_string_contains(main._battle_tooltip.text, Skills.label(main._stage_view.stage.skills[0]))
	bar.slot_hovered.emit(-1)
	assert_false(main._battle_tooltip.visible)
	bar.slot_hovered.emit(0)
	main._show_tree_screen()
	assert_false(main._battle_tooltip.visible, "戦闘が終わったら消す")


func test_スキル列の枠と武器の初期スキルにカーソルを合わせるとスキルの説明が出る():
	main._reset()
	var skill := _unlock_skill()

	main._skill_bar.slot_hovered.emit(_slot(0))
	assert_true(main._tooltip.visible)
	assert_string_contains(main._tooltip.text, Skills.label(skill))
	assert_string_contains(main._tooltip.text, "のダメージ")
	main._skill_bar.slot_hovered.emit(-1)
	assert_false(main._tooltip.visible)

	main._skill_bar.slot_hovered.emit(0)
	assert_string_contains(main._tooltip.text, Skills.label(main._equipment.weapons()[0].get("skill", "shot")))
	main._skills[3] = ""
	main._refresh_skills()
	main._skill_bar.slot_hovered.emit(3)
	assert_false(main._tooltip.visible, "空き枠（古い保存の休み）では出さない")


func test_スキルバーは画面の下の中央に収まる():
	var rect: Rect2 = main._skill_bar.get_global_rect()
	assert_true(Rect2(Vector2.ZERO, SCREEN).encloses(rect), str(rect))
	assert_lte(main._view.get_global_rect().end.y, rect.position.y + 1.0)
	var slots: Array[Rect2] = main._skill_bar.slot_rects()
	var middle: float = rect.position.x + (slots[0].position.x + slots[-1].end.x) / 2.0
	assert_almost_eq(middle, main._view.get_global_rect().get_center().x, 2.0, "ツリーの下の中央")


## 武器の枠を除いたスキル列の index 番目の枠の、スキルバーでの番号（初めは先頭が武器の枠）
func _slot(index: int) -> int:
	return index + 1


func test_スキル列の枠をドラッグすると順番が入れ替わり保存される():
	main._reset()
	var first := _unlock_skill(0)
	var second := _unlock_skill(1)

	main._skill_bar.slot_dragged.emit(_slot(0), _slot(2))
	assert_eq(main._skills, [Skills.WEAPON, "potion", second, first])
	main._skill_bar.slot_dragged.emit(_slot(1), _slot(0))
	assert_eq(main._skills, [Skills.WEAPON, second, "potion", first])
	assert_eq(main._skill_bar.entries[_slot(0)]["skill"], second)

	var again := _launch()
	again._resume()
	assert_eq(again._skills, [Skills.WEAPON, second, "potion", first])


func test_武器のスキルの枠もドラッグしてほかのスキルと順番を入れ替えられる():
	main._reset()
	var first := _unlock_skill(0)

	main._skill_bar.slot_dragged.emit(0, _slot(0))
	assert_eq(main._skills, [first, Skills.WEAPON, Skills.WEAPON, "potion"])
	main._start_stage()
	assert_eq(main._stage_view.stage.skills, [first, "shot", "shot", "potion"] as Array[String])
	main._show_tree_screen()


func test_一時停止メニューからオプションを開き戻ると一時停止メニューに戻る():
	main._toggle_pause()
	var button: Button = main._pause_menu.find_children("*", "Button", true, false).filter(func(b: Button): return b.text == "オプション")[0]
	button.pressed.emit()

	assert_true(main._options_menu.visible)
	assert_false(main._pause_menu.visible)
	main._options_menu.back_button.pressed.emit()
	assert_false(main._options_menu.visible)
	assert_true(main._pause_menu.visible)
	assert_true(main.get_tree().paused)
	main._toggle_pause()


func test_曲が流れていればウェーブに曲の時計と拍を渡す():
	main._bgm.play()
	main._start_stage()

	var stage: Stage = main._stage_view.stage
	assert_eq(stage.clock, main._bgm.clock)
	assert_eq(stage.beat_grid, main._bgm.grid)


func test_ステータスが変わるとツリーの画面でもすぐに曲のテンポを合わせる():
	main._bgm.play()
	main._bgm.set_tempo(90.0)
	main._refresh_status()

	assert_eq(main._bgm.synth_music.song.next_bpm, Bgm.tempo(main._allocation.stats()["speed"]))


func test_ウェーブの終わりの4小節でリードを鳴らす():
	main._bgm.play()
	main._start_stage()

	var stage: Stage = main._stage_view.stage
	var end_bar: int = main._bgm.synth_music.bar_at(stage.clock.time() + stage.duration - stage.time)
	assert_eq(main._bgm.synth_music.song.lead_start_bar, end_bar - SynthSong.LEAD_BARS)


func test_ショップの画面でスキル列を変えても曲のパートは変えない():
	main._bgm.play()
	main._skills[1] = "slam"
	main._refresh_skills()

	assert_eq(main._bgm.synth_music.song.next_layers, [], "パートが変わるのは戦闘中")


func test_ツリーのスキルを入れたウェーブから曲が始まりウェーブごとに楽器が1つ増える():
	main._bgm.play()
	main._start_stage()
	assert_eq(main._bgm.synth_music.song.next_layers, [], "ツリーのスキルがなければ無音")

	main._skills[1] = "slam"
	for step in [1, 2, 3]:
		main._start_stage()
		assert_eq(main._bgm.synth_music.song.next_layers, Bgm.layers_for(step))


func test_曲の段階は続きから始めても残り新しいランでは最初に戻る():
	main._skills[1] = "slam"
	main._start_stage()
	main._start_stage()
	main._autosave()

	var again := _launch()
	assert_eq(again._music_step, 2)

	again._generate()
	assert_eq(again._music_step, 0)


func test_ショップの画面では曲をくぐもらせウェーブでは戻す():
	main._show_tree_screen()
	assert_true(main._bgm.is_muffled())
	main._start_stage()
	assert_false(main._bgm.is_muffled())


func test_ウェーブを始めると攻撃速度に合わせて曲のテンポを頼む():
	main._bgm.play()
	main._start_stage()

	var speed: float = main._stage_view.stage._stats()["speed"]
	assert_eq(main._bgm.synth_music.song.next_bpm, Bgm.tempo(speed))
