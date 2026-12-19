extends RefCounted
## 合成の確認用。合成できるアイテムとできないアイテムをインベントリに入れ、RIGHT=x,y（既定 0,0）のマスを右クリックする。
## HOLD=x1,y1:x2,y2 なら右クリックはせず、掴んで動かしたところで止める（合成の印のスクショ用）。


func run(scene: Node) -> void:
	scene._show_tree_screen()
	scene._level.level = 7
	for id in ["short_bow", "wand", "wand", "iron_ring", "iron_ring", "robe"]:
		scene._inventory.add(ItemGenerator.create(id, "common"))
	for id in ["ruby_ring", "ruby_ring", "long_bow"]:
		scene._inventory.add(ItemGenerator.create(id, "epic"))
	scene._refresh_status()
	await scene.get_tree().process_frame
	var view: InventoryView = scene._inventory_view
	if OS.has_environment("HOLD"):
		var cells := Array(OS.get_environment("HOLD").split(":")).map(func(t): return t.split(","))
		_send(view, MOUSE_BUTTON_LEFT, Vector2i(int(cells[0][0]), int(cells[0][1])))
		var motion := InputEventMouseMotion.new()
		motion.position = view.cell_center(Vector2i(int(cells[1][0]), int(cells[1][1])))
		view._gui_input(motion)
		return
	var right := (OS.get_environment("RIGHT") if OS.has_environment("RIGHT") else "0,0").split(",")
	_send(view, MOUSE_BUTTON_RIGHT, Vector2i(int(right[0]), int(right[1])))
	print("[scenario] 装備: %s" % _names(Equipment.SLOTS.map(func(s): return scene._equipment.get_item(s)).filter(func(i): return i != null)))
	print("[scenario] インベントリ: %s" % _names(scene._inventory.items))
	print("[scenario] 攻撃力 %s　説明: %s" % [scene._stat_panel._value_labels["attack"].text, scene._tooltip.text.replace("\n", " / ")])


func _send(view: InventoryView, button: MouseButton, cell: Vector2i) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.position = view.cell_center(cell)
	# 実際の操作と同じく、gui_input のシグナルも通してカーソル位置を知らせる
	var motion := InputEventMouseMotion.new()
	motion.position = event.position
	view.gui_input.emit(motion)
	view._gui_input(event)


func _names(items: Array) -> String:
	return ", ".join(items.map(func(i: Item): return "%s（%s）" % [i.base_name, Item.RARITY_LABELS[i.rarity]]))
