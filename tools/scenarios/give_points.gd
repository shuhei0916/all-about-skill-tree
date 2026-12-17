extends RefCounted
## ツリー画面に切り替え、スキルポイントを環境変数 POINTS（既定 3）だけ持たせる（取得可能なノードの見た目の確認用）。


func run(scene: Node) -> void:
	scene._show_tree_screen()
	scene._allocation.points += int(OS.get_environment("POINTS")) if OS.has_environment("POINTS") else 3
	scene._refresh_status()
	scene._view.queue_redraw()
	await scene.get_tree().process_frame
	print("[scenario] スキルポイント %d" % scene._allocation.points)
