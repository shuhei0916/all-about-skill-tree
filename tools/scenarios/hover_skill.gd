extends RefCounted
## 見た目確認用。ツリー画面で、スキル列の2つ目の枠（1つ目は武器の枠）に環境変数 SKILL（既定 slam）を入れ、その説明を出す。
## WEAPON=1 なら、武器の枠の初期スキルの説明を出す。EQUIP（例: sword）で先に武器を持ち替える。


func run(scene: Node) -> void:
	scene._show_tree_screen()
	await scene.get_tree().process_frame
	if OS.has_environment("EQUIP"):
		var item := ItemGenerator.create(OS.get_environment("EQUIP"), "common")
		scene._inventory.add(item)
		scene._equipment.equip(item, scene._inventory)
		scene._on_equipment_changed()
		scene._inventory_view.queue_redraw()
	if OS.get_environment("WEAPON") == "1":
		scene._skill_bar.slot_hovered.emit(0)
	else:
		var skill := OS.get_environment("SKILL") if OS.has_environment("SKILL") else "slam"
		scene._skills[1] = skill
		scene._refresh_skills()
		scene._skill_bar.slot_hovered.emit(1)
	await scene.get_tree().process_frame
	print("[scenario] %s" % scene._tooltip.text)
