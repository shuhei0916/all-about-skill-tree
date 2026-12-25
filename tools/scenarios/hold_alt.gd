extends RefCounted
## 見た目確認用。Alt を押したままにする（先に hover_skill.gd などで説明を出しておく）。


func run(scene: Node) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_ALT
	event.keycode = KEY_ALT
	event.pressed = true
	Input.parse_input_event(event)
	for i in 3:
		await scene.get_tree().process_frame
	print("[scenario] %s" % scene._tooltip.text)
