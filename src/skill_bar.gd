class_name SkillBar
extends Control
## 画面の下の中央に出すスキルバー（Soulstone Survivors に倣う）。
## 武器の初期スキルとスキル列の枠を、同じ隙間でアイコンで並べる。戦闘中は枠の下に HP、いちばん下に細い EXP のバーも出す（show_bars）。
## 枠をクリックすると slot_pressed、ドラッグして別の枠で離すと slot_dragged、カーソルを合わせると slot_hovered（外れたら -1）を出す。

signal slot_pressed(index: int)
signal slot_dragged(from: int, to: int)
signal slot_hovered(index: int)

## 枠の1辺、枠どうしの隙間
const SLOT := 56.0
const GAP := 8.0
## これより動かしてから離すとドラッグ、動かさなければクリック
const DRAG_THRESHOLD := 6.0
## 撃った枠が脈打つとき（pulse 1）に大きくする割合と、重ねる白の濃さ
const PULSE_GROW := 0.18
const PULSE_FLASH := 0.6
## HP・EXP のバーの最小の幅と高さ、枠との隙間
const BAR_MIN_WIDTH := 420.0
const HP_HEIGHT := 22.0
const EXP_HEIGHT := 6.0
const BAR_GAP := 8.0
const COLOR_SLOT := Color(0.06, 0.06, 0.08, 0.85)
const COLOR_EMPTY_FRAME := Color(1, 1, 1, 0.18)
const COLOR_OUTLINE := Color(0, 0, 0, 0.85)
const COLOR_HP := Color("d83a3a")
const COLOR_EXP := Color.WHITE
const COLOR_BAR_BACK := Color(0.12, 0.12, 0.14, 0.9)
## スキルごとの枠の色
const COLORS := {"slam": Color("ffcf5a"), "shatter": Color("ffe9a8"), "brand": Color("ff5a6e"), "sweep": Color("ffb0bb"),
	"thorn_wall": Color("9be07a"), "blast": Color("ffffff"),
	"shot": Color("9fd3ff"), "strike": Color("d9dce6"), "spin_slash": Color("d9dce6"), "potion": Color("e04a5a")}

## 組み合わせ（状態を付けるスキルの直後に使うスキル。Skills.links）の印の大きさと色。印は枠と枠の間に出し、撃つ向き（右）を指す
const LINK_SIZE := Vector2(16, 26)
const COLOR_LINK := Color("ffd86a")

## 並べる枠。{skill（"" は空き枠）, weapon（武器の初期スキルか）, charge（次に撃つまでの溜まり具合 0〜1）, active（溜めている最中か）,
## link（その枠と次の枠が組み合わせになるか。なくてもよい）}
var entries: Array = []:
	set(value):
		entries = value
		update_minimum_size()
		queue_redraw()
var show_bars := false:
	set(value):
		show_bars = value
		update_minimum_size()
		queue_redraw()
var hp := 0.0
var max_hp := 1.0
## 被弾した直後に HP のバーを白く光らせる
var hp_flash := false
var level := 1
var exp_ratio := 0.0

## クリック・ドラッグを受けるか。戦闘中は受けず、カーソルを合わせた知らせ（説明を出す）だけ出す
var interactive := true
var _hovered := -1
## 押した枠（押していなければ -1）、押した位置、今のカーソルの位置、ドラッグ中か
var _pressed := -1
var _press_position := Vector2.ZERO
var _cursor := Vector2.ZERO
var _dragging := false
static var _icons := {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


## skill のアイコン。
static func icon(skill: String) -> Texture2D:
	if not _icons.has(skill):
		_icons[skill] = load("res://assets/icons/skills/%s.svg" % skill)
	return _icons[skill]


func _row_width() -> float:
	return maxf(entries.size() * (SLOT + GAP) - GAP, 0.0)


func _bar_width() -> float:
	return maxf(_row_width(), BAR_MIN_WIDTH)


func _get_minimum_size() -> Vector2:
	var height := SLOT + (HP_HEIGHT + EXP_HEIGHT + BAR_GAP * 2 if show_bars else 0.0)
	return Vector2(_bar_width() if show_bars else _row_width(), height)


## 枠の位置（このコントロールの座標）。横は中央にそろえる。
func slot_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var x := (size.x - _row_width()) / 2.0
	for i in entries.size():
		rects.append(Rect2(Vector2(x, 0.0), Vector2.ONE * SLOT))
		x += SLOT + GAP
	return rects


## 組み合わせの印の位置。つながる2つの枠の間に置く。最後の枠と最初の枠のつながりは、列が回ることを表すよう右端と左端に1つずつ置く
func link_marks() -> Array[Rect2]:
	var marks: Array[Rect2] = []
	var rects := slot_rects()
	for i in entries.size():
		if not entries[i].get("link", false):
			continue
		var y := rects[i].get_center().y
		if i + 1 < rects.size():
			marks.append(_link_rect(Vector2((rects[i].end.x + rects[i + 1].position.x) / 2.0, y)))
		else:
			marks.append(_link_rect(Vector2(rects[i].end.x + GAP / 2.0, y)))
			marks.append(_link_rect(Vector2(rects[0].position.x - GAP / 2.0, y)))
	return marks


func _link_rect(center: Vector2) -> Rect2:
	return Rect2(center - LINK_SIZE / 2.0, LINK_SIZE)


func hp_rect() -> Rect2:
	return Rect2(Vector2((size.x - _bar_width()) / 2.0, SLOT + BAR_GAP), Vector2(_bar_width(), HP_HEIGHT))


func exp_rect() -> Rect2:
	return Rect2(Vector2((size.x - _bar_width()) / 2.0, SLOT + BAR_GAP + HP_HEIGHT + BAR_GAP), Vector2(_bar_width(), EXP_HEIGHT))


## position にある枠の番号。なければ -1。
func slot_at(position: Vector2) -> int:
	var rects := slot_rects()
	for i in rects.size():
		if rects[i].has_point(position):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_set_hovered(slot_at(event.position))
		_cursor = event.position
		if _pressed >= 0 and event.position.distance_to(_press_position) > DRAG_THRESHOLD:
			_dragging = true
		if _dragging:
			queue_redraw()
	elif interactive and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var index := slot_at(event.position)
		if event.pressed:
			_pressed = index
			_press_position = event.position
			_cursor = event.position
			_dragging = false
		elif _pressed >= 0:
			if _dragging or event.position.distance_to(_press_position) > DRAG_THRESHOLD:
				if index >= 0 and index != _pressed:
					slot_dragged.emit(_pressed, index)
			elif index == _pressed:
				slot_pressed.emit(index)
			_pressed = -1
			_dragging = false
			queue_redraw()
		if index >= 0:
			accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_set_hovered(-1)


func _set_hovered(index: int) -> void:
	if index == _hovered:
		return
	_hovered = index
	queue_redraw()
	slot_hovered.emit(index)


## index 番目の枠を描く大きさ。撃った直後（entry の pulse）は真ん中を中心に少し大きくする
func slot_draw_rect(index: int) -> Rect2:
	var rect := slot_rects()[index]
	var pulse: float = entries[index].get("pulse", 0.0) if index < entries.size() else 0.0
	if pulse <= 0.0:
		return rect
	return rect.grow(rect.size.x * PULSE_GROW * pulse / 2.0)


func _draw() -> void:
	var rects := slot_rects()
	for i in rects.size():
		_draw_slot(slot_draw_rect(i), entries[i], i == _hovered)
	for mark in link_marks():
		_draw_link(mark)
	if _dragging and _pressed >= 0 and _pressed < entries.size() and entries[_pressed]["skill"] != "":
		# ドラッグ中のスキルをカーソルに付けて描く
		draw_texture_rect(icon(entries[_pressed]["skill"]), Rect2(_cursor - Vector2.ONE * SLOT * 0.4, Vector2.ONE * SLOT * 0.8), false, Color(1, 1, 1, 0.8))
	if show_bars:
		_draw_bar(hp_rect(), hp / maxf(max_hp, 1.0), Color.WHITE if hp_flash else COLOR_HP,
			"%d / %d" % [ceili(hp), roundi(max_hp)], HORIZONTAL_ALIGNMENT_CENTER, 15)
		_draw_bar(exp_rect(), exp_ratio, COLOR_EXP, "", HORIZONTAL_ALIGNMENT_LEFT, 0)
		var font := ThemeDB.fallback_font
		var pos := exp_rect().position + Vector2(-46, EXP_HEIGHT - 1)
		draw_string_outline(font, pos, "LV.%d" % level, HORIZONTAL_ALIGNMENT_RIGHT, 40, 15, 4, COLOR_OUTLINE)
		draw_string(font, pos, "LV.%d" % level, HORIZONTAL_ALIGNMENT_RIGHT, 40, 15, Color.WHITE)


func _draw_slot(rect: Rect2, entry: Dictionary, hovered: bool) -> void:
	draw_rect(rect, COLOR_SLOT)
	var skill: String = entry["skill"]
	if skill == "":
		draw_rect(rect, COLOR_EMPTY_FRAME.lightened(0.3) if hovered else COLOR_EMPTY_FRAME, false, 2.0)
		return
	var color: Color = COLORS.get(skill, Color.WHITE)
	draw_texture_rect(icon(skill), rect.grow(-6.0), false)
	if entry["active"]:
		# 溜まっていない分を上から暗く覆う（クールダウンの表示）
		var cover := rect.size.y * (1.0 - clampf(entry["charge"], 0.0, 1.0))
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, cover)), Color(0, 0, 0, 0.55))
	else:
		draw_rect(rect, Color(0, 0, 0, 0.45))
	var pulse: float = entry.get("pulse", 0.0)
	if pulse > 0.0:
		# 撃った瞬間に白く光らせる（拍の表示）
		draw_rect(rect, Color(1, 1, 1, PULSE_FLASH * pulse))
	var frame := color if entry["active"] or hovered or pulse > 0.0 else Color(color, 0.4)
	draw_rect(rect, COLOR_OUTLINE, false, 4.0)
	draw_rect(rect.grow(-1.0), frame, false, 2.5 if entry["active"] or pulse > 0.0 else 1.5)


## 組み合わせの印: 枠の縁にかかる小さな札に、右向きの矢じり
func _draw_link(rect: Rect2) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_LINK
	style.border_color = COLOR_OUTLINE
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	draw_style_box(style, rect)
	var c := rect.get_center()
	draw_polyline(PackedVector2Array([c + Vector2(-3, -6), c + Vector2(3, 0), c + Vector2(-3, 6)]), COLOR_OUTLINE, 2.5, true)


func _draw_bar(rect: Rect2, ratio: float, color: Color, text: String, align: HorizontalAlignment, font_size: int) -> void:
	draw_rect(rect.grow(2.0), COLOR_OUTLINE)
	draw_rect(rect, COLOR_BAR_BACK)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(ratio, 0.0, 1.0), rect.size.y)), color)
	if text == "":
		return
	var font := ThemeDB.fallback_font
	var pos := rect.position + Vector2(8, rect.size.y / 2.0 + font_size * 0.36)
	draw_string_outline(font, pos, text, align, rect.size.x - 16, font_size, 4, COLOR_OUTLINE)
	draw_string(font, pos, text, align, rect.size.x - 16, font_size, Color.WHITE)
