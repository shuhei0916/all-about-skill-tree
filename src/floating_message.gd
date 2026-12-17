class_name FloatingMessage
extends Label
## カーソルのそばに一瞬だけ出す短いメッセージ（取得できないノードをクリックしたときの理由など）。
## 出してから DURATION 秒で、少し浮き上がりながら消える。

const DURATION := 1.2
## 消え始めるまでの時間
const FADE_START := 0.7
## 1秒に浮き上がるピクセル
const RISE_SPEED := 24.0
## カーソルとメッセージの下端の間
const CURSOR_GAP := 0.0

var _time := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_color_override("font_color", Color("ff8a80"))
	add_theme_color_override("font_outline_color", Color("101216"))
	add_theme_constant_override("outline_size", 6)
	add_theme_font_size_override("font_size", 18)
	hide()


## text を、下端の中央が pos に来るように出す。
func popup(p_text: String, pos: Vector2) -> void:
	text = p_text
	reset_size()
	position = pos - Vector2(size.x / 2.0, size.y + CURSOR_GAP)
	_time = 0.0
	modulate.a = 1.0
	show()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _time >= DURATION:
		hide()
		return
	position.y -= RISE_SPEED * delta
	modulate.a = 1.0 - clampf((_time - FADE_START) / (DURATION - FADE_START), 0.0, 1.0)
