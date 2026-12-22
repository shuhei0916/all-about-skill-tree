class_name StatPanel
extends VBoxContainer
## ステータスを分類（Stats.GROUPS）ごとに、「アイコン・名前・値」の行で並べる（Brotato のステータス画面に倣う）。
## 基礎値より高ければ緑、低ければ赤で出す。武器に加わるものは、上乗せの分だけを出す。
## 行にカーソルを合わせると stat_hovered でそのステータスを、外れると "" を知らせる（内訳を出すため）。

signal stat_hovered(stat: String)

const ICON_SIZE := 18
const FONT_SIZE := 15
## 分類の見出しの文字の大きさ。行より大きくして、どこからどこまでが同じ分類かを一目で分かるようにする
const GROUP_FONT_SIZE := 19
const COLOR_GROUP := Color("eae2a6")
const COLOR_GROUP_LINE := Color(0.92, 0.89, 0.65, 0.35)
const COLOR_UP := Color("7ee07e")
const COLOR_DOWN := Color("ff6b6b")
const COLOR_SAME := Color("e8e8e8")

## 分類の名前 -> 見出し
var _group_labels := {}
var _name_labels := {}
var _value_labels := {}
## ステータス -> その行のアイコン・名前・値
var _rows := {}


func _init() -> void:
	add_theme_constant_override("separation", 2)
	for group in Stats.GROUPS:
		var header := Label.new()
		header.text = group["label"]
		header.add_theme_font_size_override("font_size", GROUP_FONT_SIZE)
		header.add_theme_color_override("font_color", COLOR_GROUP)
		# 見出しの下に、分類の色の細い線を引く
		var underline := StyleBoxLine.new()
		underline.color = COLOR_GROUP_LINE
		underline.thickness = 1
		underline.vertical = false
		var style := StyleBoxEmpty.new()
		header.add_theme_stylebox_override("normal", style)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 0)
		box.add_child(header)
		var line := HSeparator.new()
		line.add_theme_stylebox_override("separator", underline)
		line.add_theme_constant_override("separation", 2)
		box.add_child(line)
		add_child(box)
		_group_labels[group["label"]] = header
		add_child(_make_rows(group["stats"]))


func _make_rows(stats: Array) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 0)
	for stat in stats:
		var icon := TextureRect.new()
		icon.texture = load(Stats.icon_path(stat))
		icon.custom_minimum_size = Vector2.ONE * ICON_SIZE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		grid.add_child(icon)
		var name_label := Label.new()
		name_label.text = Stats.LABELS[stat]
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_font_size_override("font_size", FONT_SIZE)
		grid.add_child(name_label)
		_name_labels[stat] = name_label
		var value_label := Label.new()
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value_label.add_theme_font_size_override("font_size", FONT_SIZE)
		grid.add_child(value_label)
		_value_labels[stat] = value_label
		_rows[stat] = [icon, name_label, value_label]
		for control: Control in _rows[stat]:
			control.mouse_filter = Control.MOUSE_FILTER_STOP
			control.mouse_entered.connect(func(): stat_hovered.emit(stat))
			control.mouse_exited.connect(func(): stat_hovered.emit(""))
	return grid


## stat の行のアイコン・名前・値
func row_controls(stat: String) -> Array:
	return _rows[stat]


func show_stats(stats: Dictionary) -> void:
	for stat in _rows:
		var color: Color = {1: COLOR_UP, 0: COLOR_SAME, -1: COLOR_DOWN}[Stats.compare_to_base(stat, stats[stat])]
		_value_labels[stat].text = Stats.panel_value(stat, stats[stat])
		_value_labels[stat].add_theme_color_override("font_color", color)
		_name_labels[stat].add_theme_color_override("font_color", color)
