class_name DebugConsole
extends PanelContainer
## 開発用のコマンド欄。/ で開き、Enter で DebugCommands を実行し、Tab で補完し、Esc で閉じる。

## 残しておく結果の行の数
const LOG_LINES := 8
const WIDTH := 560.0

var main: Node
var _line := LineEdit.new()
var _log := Label.new()
var _lines: Array[String] = []


func _init() -> void:
	hide()
	custom_minimum_size.x = WIDTH
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.07, 0.92)
	style.set_content_margin_all(8)
	add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	add_child(box)
	_log.add_theme_font_size_override("font_size", 14)
	box.add_child(_log)
	_line.placeholder_text = "help でコマンドの一覧"
	_line.text_submitted.connect(submit)
	# Enter で実行したあとも打ち続けられるよう、入力の状態を保つ（既定では Enter で入力が終わり、クリックし直すまで打てない）
	_line.keep_editing_on_text_submit = true
	_line.gui_input.connect(_on_line_input)
	box.add_child(_line)


func open() -> void:
	show()
	_line.text = ""
	_line.grab_focus()


func close() -> void:
	hide()
	_line.release_focus()


## line を実行し、打った行と結果を残す。
func submit(line: String) -> void:
	_lines.append("> " + line)
	var result := DebugCommands.run(main, line)
	if result != "":
		_lines.append_array(result.split("\n"))
	_lines = _lines.slice(-LOG_LINES)
	_log.text = "\n".join(_lines)
	_line.text = ""


func log_text() -> String:
	return _log.text


func _on_line_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed):
		return
	match event.keycode:
		KEY_TAB:
			_line.text = DebugCommands.complete(_line.text)
			_line.caret_column = _line.text.length()
			_line.accept_event()
		KEY_ESCAPE:
			close()
			_line.accept_event()
