extends RefCounted
## 見た目確認用。スキル列を SKILLS（, 区切り。既定 weapon,slam,shatter,brand）にし、SLOT（既定 3）番目の枠（0から。-1 なら押さない）をクリックして選択肢を出す。
## 組み合わせの印（状態を付けるスキルの直後に使うスキル）も見られる。


func run(scene: Node) -> void:
	scene._show_tree_screen()
	var names := (OS.get_environment("SKILLS") if OS.has_environment("SKILLS") else "weapon,slam,shatter,brand").split(",")
	scene._skills.assign(Array(names))
	scene._refresh_skills()
	await scene.get_tree().process_frame
	var slot := int(OS.get_environment("SLOT")) if OS.has_environment("SLOT") else 3
	if slot >= 0:
		scene._skill_bar.slot_pressed.emit(slot)
	await scene.get_tree().process_frame
	print("[scenario] 列: %s　選択肢: %s" % [scene._skills, scene._skill_picker.options.map(func(o): return o["option"])])
