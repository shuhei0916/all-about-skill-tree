extends GutTest
## ウェーブの合間の画面の並び。既定のウィンドウの大きさ（1152×648）に、全部が重ならずに収まること。

const SCREEN := Vector2i(1152, 648)

var main: Control


func before_each():
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	viewport.size = SCREEN
	main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	viewport.add_child(main)
	var stage := Stage.new([], 1, 1)
	stage.state = Stage.State.CLEARED
	main._on_stage_finished(stage)
	await wait_process_frames(3)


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
	assert_eq(main._title_label.text, "ウェーブ 1 クリア！")
	assert_eq(main._start_button.text, "GO（ウェーブ 2 / 10）")


func test_ノードの遺伝子の説明はF3のデバッグ表示のときだけ出る():
	var node: SkillNode = main._allocation.tree.nodes.filter(func(n): return not n.genes.is_empty())[0]

	main._on_node_hovered(node)
	assert_false(main._tooltip.text.contains("遺伝子"))

	main._view.debug_visible = true
	main._on_node_hovered(node)
	assert_string_contains(main._tooltip.text, "遺伝子")


func test_今のレベルでのレアリティごとのドロップ率を表示する():
	main._level.level = 7
	main._refresh_status()

	assert_eq(Item.RARITIES.map(func(r): return main._odds_labels[r].text), ["16%", "30%", "43%", "10%", "1%"])
	for rarity in Item.RARITIES:
		assert_true(Rect2(Vector2.ZERO, SCREEN).encloses(main._odds_labels[rarity].get_global_rect()), rarity)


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
