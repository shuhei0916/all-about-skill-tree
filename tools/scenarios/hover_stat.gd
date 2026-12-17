extends RefCounted
## ツリー画面で、右のステータス一覧の行にマウスを動かす（ステータスの内訳の確認用）。
## 環境変数 STAT（既定 attack）のステータスの名前の上に合わせ、ツールチップの表示状態を出力する。
## 続けて shot: で撮れば見た目も確認できる。
##
## hover_node.gd と同じく、screenshot.sh（描画あり）で動かす。入力はウィンドウの座標で、数フレームに分けて送る。


func run(scene: Node) -> void:
	scene._show_tree_screen()
	await scene.get_tree().process_frame
	var stat := OS.get_environment("STAT") if OS.has_environment("STAT") else "attack"
	var label: Control = scene._stat_panel.row_controls(stat)[1]
	var pos := label.get_global_transform_with_canvas() * (label.size / 2)
	var window_pos := scene.get_viewport().get_final_transform() * pos
	for i in 3:
		var ev := InputEventMouseMotion.new()
		ev.position = window_pos + Vector2(i, 0)
		ev.global_position = ev.position
		Input.parse_input_event(ev)
		await scene.get_tree().process_frame
	print("[scenario] %s の行にカーソルを合わせた: %s" % [stat, pos])
	print("[scenario] ツールチップ: 表示=%s 位置=%s\n%s" % [scene._tooltip.visible, scene._tooltip.position, scene._tooltip.text])
