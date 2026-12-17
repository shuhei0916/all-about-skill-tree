extends RefCounted
## ツリー画面で、ノードの画面上の位置にマウスを動かす（ツールチップの確認用）。
## 環境変数 KIND（small / notable / keystone、既定 keystone）の種類で、いちばん外側のノードを選ぶ。
## 環境変数 NAME を渡すと、その名前のノード（キーストーンやテーマのノータブル）を持つシードでツリーを作り直し、そのノードを選ぶ。
## 環境変数 CLICK=1 なら、合わせたあとに左クリックする（取得できないときのメッセージの確認用）。
## 選んだノードと、ツールチップの表示状態を出力する。続けて shot: で撮れば見た目も確認できる。
##
## ヘッドレスではウィンドウの大きさが 0 になりマウスの座標が正しく変換されないので、screenshot.sh（描画あり）で動かす。
## 入力はウィンドウの座標で送る（画面の伸縮の分を掛ける）。最初のマウス移動はウィンドウに入ったことの通知に使われてホバーの判定に届かないので、数フレームに分けて送る。


func run(scene: Node) -> void:
	# ゲームは戦闘から始まるので、ツリー画面に切り替えておく
	scene._show_tree_screen()
	# 切り替えた直後はまだ並べ終わっていないので、1フレーム待ってから位置を取る
	await scene.get_tree().process_frame
	var kind := OS.get_environment("KIND") if OS.has_environment("KIND") else "keystone"
	var view: SkillTreeView = scene._view
	var target: SkillNode = null
	if OS.has_environment("NAME"):
		target = await _regenerate_with(scene, OS.get_environment("NAME"))
	else:
		for node in view.tree.nodes:
			if node.kind == kind and (target == null or node.position.length() > target.position.length()):
				target = node
	if target == null:
		printerr("%s のノードがありません" % kind)
		return
	var pos := view.get_global_transform_with_canvas() * view.to_screen(target.position)
	# 入力イベントはウィンドウの座標で送る。画面の伸縮（stretch）の分を掛ける
	var window_pos := scene.get_viewport().get_final_transform() * pos
	for i in 3:
		var ev := InputEventMouseMotion.new()
		ev.position = window_pos + Vector2(i, 0)
		ev.global_position = ev.position
		Input.parse_input_event(ev)
		await scene.get_tree().process_frame
	if OS.get_environment("CLICK") == "1":
		for pressed in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = pressed
			click.position = window_pos + Vector2(2, 0)
			click.global_position = click.position
			Input.parse_input_event(click)
			await scene.get_tree().process_frame
		print("[scenario] クリックした: メッセージ=%s「%s」" % [scene._floating_message.visible, scene._floating_message.text])
	print("[scenario] %s（id %d）にカーソルを合わせた: %s" % [kind, target.id, pos])
	print("[scenario] ツールチップ: 表示=%s 位置=%s\n%s" % [scene._tooltip.visible, scene._tooltip.position, scene._tooltip.text])


## name のノードを持つシードを探してツリーを作り直し、そのノードを返す。
func _regenerate_with(scene: Node, name: String) -> SkillNode:
	for seed in 500:
		for node in SkillTreeGenerator.new().generate(seed).nodes:
			if node.name == name:
				scene._seed_edit.text = str(seed)
				scene._generate()
				await scene.get_tree().process_frame
				print("[scenario] シード %d に %s がある" % [seed, name])
				return scene._view.tree.get_node(node.id)
	printerr("%s のノードを持つシードが見つかりません" % name)
	return null
