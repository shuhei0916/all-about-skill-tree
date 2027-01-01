extends RefCounted
## 見た目確認用。インベントリにアイテムを入れ、左上のマスのアイテムにカーソルを合わせて説明を出す。


func run(scene: Node) -> void:
	scene._show_tree_screen()
	scene._inventory.add(ItemGenerator.create("long_bow", "rare"))
	scene._refresh_status()
	await scene.get_tree().process_frame
	var view: InventoryView = scene._inventory_view
	var motion := InputEventMouseMotion.new()
	motion.position = view.cell_center(Vector2i(0, 0))
	view.gui_input.emit(motion)
	view._gui_input(motion)
	for i in 3:
		await scene.get_tree().process_frame
	print("[scenario] %s / 案内: %s" % [scene._tooltip.text.replace("\n", " / "), scene._tooltip.hint])
