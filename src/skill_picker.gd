class_name SkillPicker
extends Control
## スキル列の枠をクリックしたときに、枠の上に出す選択肢。持っているスキル（武器・ポーション・ツリーで取ったスキル）を
## 横に並べ、1クリックで選ぶ（chosen）。ほかの枠に入っているスキルには、その枠の番号を付ける（選ぶとその枠と入れ替わる）。
## カーソルを合わせた選択肢は option_hovered で知らせる（外れたら ""）。外をクリックするか Esc で閉じる。

signal chosen(slot: int, option: String)
signal option_hovered(option: String)

## 選択肢の1辺、隙間、外枠との余白、枠との隙間
const OPTION := 44.0
const GAP := 6.0
const PADDING := 6.0
const OFFSET := 8.0
const COLOR_BACK := Color(0.02, 0.02, 0.03, 0.95)
const COLOR_BORDER := Color("5b6070")
const COLOR_OPTION := Color(0.08, 0.08, 0.1)
const COLOR_CURRENT := Color("f2c14e")
const COLOR_BADGE := Color("eae2a6")

## 開いている枠の番号
var slot := -1
## 選択肢 {option（列に入れる名前。武器の枠は Skills.WEAPON）, skill（アイコンにするスキル）, slot（入っている枠。なければ -1）}
var options: Array = []
var _anchor := Rect2()
var _hovered := -1


func _init() -> void:
	top_level = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()


## index 番目の枠（anchor、画面の座標）の上に、p_options を並べて出す
func open(index: int, p_options: Array, anchor: Rect2) -> void:
	slot = index
	options = p_options
	_anchor = anchor
	_hovered = -1
	size = Vector2(options.size() * (OPTION + GAP) - GAP + PADDING * 2, OPTION + PADDING * 2)
	var pos := Vector2(anchor.get_center().x - size.x / 2.0, anchor.position.y - OFFSET - size.y)
	var screen := get_viewport_rect().size if is_inside_tree() else Vector2(INF, INF)
	global_position = pos.clamp(Vector2.ZERO, (screen - size).max(Vector2.ZERO))
	show()
	queue_redraw()


func close() -> void:
	if not visible:
		return
	hide()
	slot = -1
	if _hovered >= 0:
		_hovered = -1
		option_hovered.emit("")


## 選択肢の位置（このコントロールの座標）
func option_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for i in options.size():
		rects.append(Rect2(Vector2(PADDING + i * (OPTION + GAP), PADDING), Vector2.ONE * OPTION))
	return rects


func option_at(position: Vector2) -> int:
	var rects := option_rects()
	for i in rects.size():
		if rects[i].has_point(position):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_set_hovered(option_at(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var index := option_at(event.position)
		if index >= 0:
			var picked: int = slot
			var option: String = options[index]["option"]
			close()
			chosen.emit(picked, option)
		accept_event()


## 外のクリックと Esc で閉じる。開いた枠の上のクリックはスキルバーに任せる（同じ枠ならそこで閉じる）
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		var at: Vector2 = event.position
		if not get_global_rect().has_point(at) and not _anchor.has_point(at):
			close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_set_hovered(-1)


func _set_hovered(index: int) -> void:
	if index == _hovered:
		return
	_hovered = index
	queue_redraw()
	option_hovered.emit(options[index]["option"] if index >= 0 else "")


func _draw() -> void:
	var back := StyleBoxFlat.new()
	back.bg_color = COLOR_BACK
	back.border_color = COLOR_BORDER
	back.set_border_width_all(2)
	back.set_corner_radius_all(8)
	draw_style_box(back, Rect2(Vector2.ZERO, size))
	var font := ThemeDB.fallback_font
	var rects := option_rects()
	for i in rects.size():
		var rect := rects[i]
		var entry: Dictionary = options[i]
		var current: bool = entry["slot"] == slot
		draw_rect(rect, COLOR_OPTION)
		draw_texture_rect(SkillBar.icon(entry["skill"]), rect.grow(-5.0), false)
		var color: Color = SkillBar.COLORS.get(entry["skill"], Color.WHITE)
		if current:
			color = COLOR_CURRENT
		elif i != _hovered:
			color = Color(color, 0.4)
		draw_rect(rect, color, false, 2.5 if current or i == _hovered else 1.5)
		if entry["slot"] >= 0 and not current:
			# ほかの枠に入っている: その枠の番号（1から）を右下に出す
			var badge := Rect2(rect.end - Vector2(15, 15), Vector2(15, 15))
			draw_rect(badge, Color(0, 0, 0, 0.8))
			draw_string(font, badge.position + Vector2(0, 12), str(entry["slot"] + 1), HORIZONTAL_ALIGNMENT_CENTER, badge.size.x, 12, COLOR_BADGE)
