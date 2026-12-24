extends RefCounted
## 戦闘中のスキルバーの、環境変数 SLOT（既定 0）番目の枠にマウスを合わせ、説明の表示状態と文章を出力する。**screenshot.sh で動かす**


func run(scene: Node) -> void:
	await scene.get_tree().create_timer(0.3).timeout
	var bar: SkillBar = scene._stage_view.skill_bar
	var index := int(OS.get_environment("SLOT")) if OS.has_environment("SLOT") else 0
	var rect := bar.slot_rects()[index]
	var target := bar.get_global_transform_with_canvas() * rect.get_center()
	var window := scene.get_viewport().get_final_transform() * target
	for i in 4:
		var motion := InputEventMouseMotion.new()
		motion.position = window + Vector2(i - 3, 0)
		motion.global_position = motion.position
		Input.parse_input_event(motion)
		await scene.get_tree().process_frame
		await scene.get_tree().process_frame
	print("[scenario] カーソルの下: ", scene.get_viewport().gui_get_hovered_control())
	print("[scenario] 説明: ", scene._battle_tooltip.visible, " ", scene._battle_tooltip.text.replace("\n", " / "))
