extends RefCounted
## 環境変数 STAGE（既定 5）のステージを、COUNT 個（既定 6）のアイテムを拾ってクリアした状態にし、インベントリを開く。
## EQUIP=1 なら、インベントリの最初のアイテムをクリックして装備し、ステータスの変化を出力する。
## SHIFT=1 なら（HOVER と一緒に使う）、最後に HOVER のアイテムへ合わせ直して Shift を押し、装備中のアイテムとの比較を出す。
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
	if OS.get_environment("EQUIP_ALL") == "1":
		# 装備できるものを、空いている装備欄にすべて装備する（スクショ用）
		for item in scene._inventory.items.duplicate():
			if scene._equipment.get_item(scene._equipment.default_slot(item)) == null:
				scene._equipment.equip(item, scene._inventory)
		scene._on_equipment_changed()
		scene._inventory_view.queue_redraw()
	if OS.has_environment("DRAG"):
		# DRAG=x1,y1:x2,y2 で、マス (x1, y1) のアイテムを掴んでマス (x2, y2) まで動かしたところで止める（スクショ用）
		var view: InventoryView = scene._inventory_view
		await scene.get_tree().process_frame
		var cells := OS.get_environment("DRAG").split(":")
		var from := cells[0].split(",")
		var to := cells[1].split(",")
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		press.position = view.cell_center(Vector2i(int(from[0]), int(from[1])))
		view._gui_input(press)
		var motion := InputEventMouseMotion.new()
		motion.position = view.cell_center(Vector2i(int(to[0]), int(to[1])))
		view._gui_input(motion)
	if OS.get_environment("SHIFT") == "1" and OS.has_environment("HOVER"):
		# HOVER のアイテムに合わせ直してから Shift を押し、装備中のアイテムとの比較を出す（スクショ用）
		var view: InventoryView = scene._inventory_view
		scene._on_item_hovered(view._hovered)
		var shift := InputEventKey.new()
		shift.keycode = KEY_SHIFT
		shift.physical_keycode = KEY_SHIFT
		shift.pressed = true
		Input.parse_input_event(shift)
		await scene.get_tree().process_frame
		await scene.get_tree().process_frame
		print("[scenario] 合わせたアイテム: %s" % scene._tooltip.text.replace("\n", " / "))
		for compare in scene._compare_tooltips:
			if compare.visible:
				print("[scenario] 比較: %s at %s" % [compare.text.replace("\n", " / "), compare.position])
