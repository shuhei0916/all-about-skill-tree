extends RefCounted
## 環境変数 STAGE（既定 5）のステージを、COUNT 個（既定 6）のアイテムを拾ってクリアした状態にし、インベントリを開く。
## EQUIP=1 なら、インベントリの最初のアイテムをクリックして装備し、ステータスの変化を出力する。
## 乱数のシードは SEED（既定 1）。


func run(scene: Node) -> void:
	var number := int(OS.get_environment("STAGE")) if OS.has_environment("STAGE") else 5
	var count := int(OS.get_environment("COUNT")) if OS.has_environment("COUNT") else 6
	var rng := RandomNumberGenerator.new()
	rng.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 1
	scene._stage_number = number
	var stage := Stage.new([], 1, number)
	stage.state = Stage.State.CLEARED
	stage.exp = 5
	for i in count:
		stage.loot.append(ItemGenerator.generate(rng, number, ["normal", "magic", "rare"][i % 3]))
	await scene._on_stage_finished(stage)
	scene._show_page(true)
	print("[scenario] メッセージ: %s" % scene._message_label.text)
	print("[scenario] タブ: %s" % scene._inventory_tab.text)
	for item in scene._inventory.items:
		print("[scenario] %s（%s）at %s: %s" % [item.display_name(), item.base_name, scene._inventory.position_of(item),
			Stats.describe(item.effects()).replace("\n", " / ")])
	if OS.get_environment("EQUIP") == "1":
		var view: InventoryView = scene._inventory_view
		await scene.get_tree().process_frame
		var before: Dictionary = scene._allocation.stats()
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = true
		event.position = view.cell_center(Vector2i(0, 0))
		view._gui_input(event)
		var release := event.duplicate()
		release.pressed = false
		view._gui_input(release)
		var after: Dictionary = scene._allocation.stats()
		for slot in Equipment.SLOTS:
			var equipped: Item = scene._equipment.get_item(slot)
			if equipped != null:
				print("[scenario] 装備（%s）: %s" % [slot, equipped.display_name()])
		for stat in Stats.NAMES:
			if roundi(before[stat]) != roundi(after[stat]):
				print("[scenario]   %s %s → %s" % [Stats.LABELS[stat], before[stat], after[stat]])
		print("[scenario] ステータス欄の攻撃力: %s" % scene._stat_panel._value_labels["attack"].text)
		print("[scenario] 次のステージに渡す効果の数: %d" % scene._allocation.all_effects().size())
	if OS.has_environment("HOVER"):
		# HOVER=x,y のマスのアイテムにカーソルを合わせたときの説明を出す（スクショ用）
		var parts := OS.get_environment("HOVER").split(",")
		var view: InventoryView = scene._inventory_view
		await scene.get_tree().process_frame
		var cell := Vector2i(int(parts[0]), int(parts[1]))
		scene._cursor = view.get_global_transform_with_canvas() * view.cell_center(cell)
		view._hovered = view.item_at(view.cell_center(cell))
		view.queue_redraw()
		scene._on_item_hovered(view._hovered)
