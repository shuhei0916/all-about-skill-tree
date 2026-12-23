extends RefCounted
## 見た目確認用。ツリー画面で開発用のコマンド欄を開き、環境変数 CMD（; 区切り、既定 "give burst_rifle rare;wave 6;help"）を打った状態にする。


func run(scene: Node) -> void:
	var lines := OS.get_environment("CMD") if OS.has_environment("CMD") else "give burst_rifle rare;wave 6;help"
	scene._show_tree_screen()
	scene._debug_console.open()
	for line in lines.split(";", false):
		scene._debug_console.submit(line)
		print("[scenario] > %s" % line)
	scene._debug_console._line.text = "give bur"
