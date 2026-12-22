extends RefCounted
## 見た目確認用。ツリー画面で、スキル列の1つ目の枠に環境変数 SKILL（既定 slam）を入れ、その説明を出す。
## WEAPON=1 なら、スキル列の先頭の武器の初期スキルの説明を出す。


func run(scene: Node) -> void:
	scene._show_tree_screen()
	await scene.get_tree().process_frame
	if OS.get_environment("WEAPON") == "1":
		scene._skill_bar.slot_hovered.emit(0)
	else:
		var skill := OS.get_environment("SKILL") if OS.has_environment("SKILL") else "slam"
		scene._skills[0] = skill
		scene._refresh_skills()
		scene._skill_bar.slot_hovered.emit(scene._weapon_count())
	await scene.get_tree().process_frame
	print("[scenario] %s" % scene._tooltip.text)
