extends RefCounted
## 見た目確認用。ツリー画面で、AT=x,y（表示領域に対する割合、既定 0.5,0.5）にカーソルを置いてホイールを STEPS（既定 6）目盛り回す。


func run(scene: Node) -> void:
	scene._show_tree_screen()
	await scene.get_tree().process_frame
	var view: SkillTreeView = scene._view
	var at := (OS.get_environment("AT") if OS.has_environment("AT") else "0.5,0.5").split_floats(",")
	for i in (int(OS.get_environment("STEPS")) if OS.has_environment("STEPS") else 6):
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_WHEEL_UP
		event.pressed = true
		event.position = view.size * Vector2(at[0], at[1])
		view._gui_input(event)
	print("[scenario] 倍率 %.2f　表示領域 %s" % [view.zoom, view.get_global_rect()])
